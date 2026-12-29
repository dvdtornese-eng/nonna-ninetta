extends GutTest
## Il ricettario su dati veri (14 schede salvate dall'API dell'anteprima, senza dati personali):
## filtri, ricerca, porzioni, timer, ripresa della cucina, rete assente, sola lettura, risposte senza IA.

const DATI := "res://prove/dati/ricettario.json"
const CHIAVI := ["ninetta-cache", "ninetta-locale", "ninetta-coda", "ninetta"]  ## più nn-cucina-<slug> di ogni ricetta dei dati


## Una rete finta: risponde dai dati salvati, o non risponde affatto
class ReteFinta:
	extends RicettarioRete
	var spenta := false
	var cadute := 0  ## quante delle prossime «tutte» non arrivano
	var account := false
	var rifiuta := 0  ## quante delle prossime scritture trovano il gettone scaduto
	var no_ia: Array = []  ## le risposte storte alle prossime domande alla nonna
	var richieste: Array = []
	var dati: Dictionary = {}

	func richiesta(url: String, corpo: Variant = null, _intestazioni: PackedStringArray = [], _attesa: float = 20.0) -> Dictionary:
		richieste.append([url, corpo])
		await (Engine.get_main_loop() as SceneTree).process_frame
		if spenta:
			return {"rete": false, "codice": 0, "dati": null}
		if cadute > 0 and url.contains("azione=tutte"):
			cadute -= 1
			return {"rete": false, "codice": 0, "dati": null}
		if rifiuta > 0 and corpo != null:
			rifiuta -= 1
			return {"rete": true, "codice": 403, "dati": {"ok": false}}
		if corpo != null and url.ends_with("chiedi.php") and not no_ia.is_empty():
			return no_ia.pop_front()
		if url.ends_with("sessione.php"):
			return {"rete": true, "codice": 200, "dati": {"ok": true, "csrf": "gettone", "utente": "prova"}}
		if url.contains("azione=tutte"):
			var d := dati.duplicate(true)
			d.account = account
			return {"rete": true, "codice": 200, "dati": d}
		if url.contains("azione=mio"):
			return {"rete": true, "codice": 200, "dati": {"ok": true, "preferite": ["frisa"], "salvate": [], "viste": [], "preparate": [], "cronologia": [], "scoperte": []}}
		if url.contains("chiedi.php"):
			return {"rete": true, "codice": 200, "dati": {"ok": true, "attiva": false} if corpo == null else {"ok": true, "testo": "Eccomi."}}
		return {"rete": true, "codice": 200, "dati": {"ok": true}}


var dati: Dictionary
var finta: ReteFinta
var _vera: RicettarioRete
var _salvate := {}
var _chiavi: Array = []


func before_all() -> void:
	dati = JSON.parse_string(FileAccess.get_file_as_string(DATI))
	_chiavi = CHIAVI + dati.ricette.map(func(r: Dictionary) -> String: return CucinaSalvata.PREFISSO + r.slug)
	for k: String in _chiavi:
		_salvate[k] = Memoria.leggi(k)


func after_all() -> void:
	for k: String in _chiavi:
		if _salvate[k] == null:
			Memoria.togli(k)
		else:
			Memoria.scrivi(k, _salvate[k])


func before_each() -> void:
	for k: String in _chiavi:
		Memoria.togli(k)
	finta = ReteFinta.new()
	finta.dati = dati
	_vera = Ricettario.http
	add_child_autofree(finta)
	Ricettario.http = finta
	Ricettario.rete = &"attesa"
	Ricettario.ricette = []
	Ricettario.mio = StatoPersonale.vuoto()
	Ricettario.filtri = Ricerca.filtri_vuoti()
	Ricettario.storia_chat = []
	Ricettario.ia_attiva = false
	Ricettario.timer.svuota()


func after_each() -> void:
	Ricettario.http = _vera
	Ricettario.timer.svuota()


func _con_ricette() -> Array:
	Ricettario.usa(dati.duplicate(true))
	return Ricettario.ricette


func _slug(lista: Array) -> Array:
	return lista.map(func(r: Dictionary) -> String: return r.slug)


func _filtra(campi: Dictionary) -> Array:
	var f := Ricerca.filtri_vuoti()
	f.merge(campi, true)
	return _slug(Ricerca.filtra(_con_ricette(), f))


func test_ordine_per_titolo_e_ricerca_per_slug() -> void:
	_con_ricette()
	assert_eq(Ricettario.ricette.size(), dati.ricette.size())
	var titoli: Array = Ricettario.ricette.map(func(r: Dictionary) -> String: return Ricerca.piano(r.titolo))
	var ordinati := titoli.duplicate()
	ordinati.sort()
	assert_eq(titoli, ordinati)
	assert_eq(Ricettario.ricetta("frisa").titolo, "Frisa salentina")
	assert_eq(Ricettario.ricetta("non-esiste"), {})


func test_ricerca_senza_accenti_e_per_ingrediente() -> void:
	assert_has(_filtra({"q": "CÈCI"}), "ciceri-e-tria")
	assert_has(_filtra({"q": "ceci"}), "zuppa-ceci-salentina")
	assert_has(_filtra({"q": "semola ceci"}), "ciceri-e-tria", "due parole, tutte e due presenti")
	assert_eq(_filtra({"q": "zzz"}), [])


func test_filtri() -> void:
	assert_has(_filtra({"stagione": "estate"}), "frisa")
	assert_does_not_have(_filtra({"stagione": "estate"}), "pittule")
	assert_has(_filtra({"festivita": "immacolata"}), "pittule")
	assert_eq(_filtra({"difficolta": "3"}), ["pasticciotto"])
	assert_has(_filtra({"tempo": "30"}), "frisa")
	assert_does_not_have(_filtra({"tempo": "30"}), "ciceri-e-tria")
	assert_has(_filtra({"tempo": "lungo"}), "ciceri-e-tria")
	for s: String in _filtra({"classificazione": "variante"}):
		assert_eq(Ricettario.ricetta(s).classificazione, "variante")
	for s: String in _filtra({"categoria": "legumi", "stagione": "inverno"}):
		assert_eq(Ricettario.ricetta(s).categoria, "legumi")


func test_porzioni() -> void:
	assert_eq(Formati.quantita(250.0, "g", 1.0), "250 g")
	assert_eq(Formati.quantita(250.0, "g", 1.5), "375 g")
	assert_eq(Formati.quantita(33.0, "g", 1.0), "33 g")
	assert_eq(Formati.quantita(1.0, "spicchio", 0.5), "½ spicchio")
	assert_eq(Formati.quantita(1.0, "", 1.5), "1½")
	assert_eq(Formati.quantita(2.0, "foglie", 1.0), "2 foglie")
	assert_eq(Formati.quantita(null, "", 2.0), "q.b.")
	assert_eq(Formati.quantita(1.0, "spicchio", 0.2), "¼ spicchio", "mai «0 spicchio»")
	assert_eq(Formati.quantita(1.0, "spicchio", 0.05), "¼ spicchio")
	assert_eq(Formati.quantita(1.0, "l", 0.25), "0,25 l")
	assert_eq(Formati.quantita(1.0, "kg", 1.5), "1,5 kg")


func test_tempi_scritti() -> void:
	assert_eq(Formati.tempo(45), "45 min")
	assert_eq(Formati.tempo(165), "2 h 45")
	assert_eq(Formati.secondi(90), "1 min 30 s")
	assert_eq(Formati.secondi(3600), "1 h")
	assert_eq(Formati.orologio(750.0), "12:30")
	assert_eq(Formati.orologio(7200.0), "2 h 00 min")
	var r: Dictionary = {}
	_con_ricette()
	r = Ricettario.ricetta("ciceri-e-tria")
	assert_eq(Formati.riassunto(r), "2 h 45 · Media · Tradizionale")


func test_ingredienti_del_passo() -> void:
	_con_ricette()
	var r := Ricettario.ricetta("pasticciotto")
	var nomi: Array = Ricerca.ingredienti_del_passo(r, r.passi[0].testo).map(func(k: int) -> String: return r.ingredienti[k].nome)
	for n: String in ["Farina", "Burro", "Zucchero", "Uova", "Limone"]:
		assert_has(nomi, n)
	assert_does_not_have(nomi, "Vaniglia")
	var olio := {"ingredienti": [{"nome": "Olio extravergine"}]}
	assert_eq(Ricerca.ingredienti_del_passo(olio, "Aggiungi le olive."), [], "olive non è olio")


func test_timer_pausa_e_ripresa() -> void:
	var t := TimerCucina.new(60.0)
	var ora := [1000.0]
	t.orologio = func() -> float: return ora[0]
	assert_eq(t.etichetta(), "Avvia")
	t.tocco()
	ora[0] += 20.0
	assert_almost_eq(t.resta(), 40.0, 0.01)
	t.tocco()  # pausa
	ora[0] += 100.0
	assert_almost_eq(t.resta(), 40.0, 0.01, "in pausa il tempo non passa")
	assert_false(t.scaduto())
	t.tocco()  # riprende
	ora[0] += 500.0  # la scheda è rimasta in secondo piano
	assert_true(t.scaduto())
	assert_false(t.scaduto(), "una volta sola")
	assert_eq(t.etichetta(), "Rifai")
	t.azzera()
	assert_eq(t.resta(), 60.0)


func test_ripresa_della_cucina() -> void:
	_con_ricette()
	assert_eq(CucinaSalvata.in_sospeso(Ricettario.ricette), {})
	CucinaSalvata.scrivi("frisa", {"cucina": true, "passo": 1, "serv": 6, "got": {"0": true}})
	var c := CucinaSalvata.in_sospeso(Ricettario.ricette)
	assert_eq(c.slug, "frisa")
	assert_eq(CucinaSalvata.passo(c.stato, c.ricetta), 1)
	assert_eq(int(CucinaSalvata.leggi("frisa").serv), 6)
	CucinaSalvata.scrivi("frisa", {"passo": 99})
	assert_eq(CucinaSalvata.passo(CucinaSalvata.leggi("frisa"), c.ricetta), c.ricetta.passi.size() - 1)
	var vecchia := CucinaSalvata.leggi("frisa")
	vecchia.t = CucinaSalvata.adesso_ms() - 3.0 * 86400000.0
	Memoria.scrivi("nn-cucina-frisa", vecchia)
	assert_eq(CucinaSalvata.leggi("frisa"), {}, "scade dopo due giorni")


func test_senza_spunte_e_senza_cucina_non_si_scrive() -> void:
	CucinaSalvata.scrivi("frisa", {"serv": 2, "got": {"0": false}})
	assert_null(Memoria.leggi("nn-cucina-frisa"))


func test_carica_e_copia_locale() -> void:
	await Ricettario.carica()
	assert_eq(Ricettario.rete, &"ok")
	assert_eq(Ricettario.ricette.size(), dati.ricette.size())
	var c: Dictionary = Memoria.leggi("ninetta-cache")
	assert_true(c.has("quando") and c.has("d"), "stesso formato del gioco di prima")
	finta.spenta = true
	Ricettario.ricette = []
	await Ricettario.carica()
	assert_eq(Ricettario.rete, &"cache")
	assert_eq(Ricettario.ricette.size(), dati.ricette.size())


func test_rete_assente_senza_copia() -> void:
	finta.spenta = true
	await Ricettario.carica()
	assert_eq(Ricettario.rete, &"errore")
	assert_eq(Ricettario.ricette, [])
	finta.spenta = false
	await Ricettario.riprova()
	assert_eq(Ricettario.rete, &"ok")


func test_senza_account_resta_sul_dispositivo() -> void:
	await Ricettario.carica()
	assert_false(Ricettario.account)
	await Ricettario.segna("frisa", "preferita", true)
	await Ricettario.scopri("territorio", "salento")
	await Ricettario.registra_preparata("frisa", 3)
	var locale: Dictionary = Memoria.leggi("ninetta-locale")
	assert_eq(locale.preferite, ["frisa"])
	assert_eq(locale.preparate, ["frisa"])
	assert_eq(int(locale.cronologia[0].porzioni), 3)
	assert_eq(locale.scoperte[0].chiave, "salento")
	assert_false(finta.richieste.any(func(x: Array) -> bool: return x[1] != null), "nessuna scrittura al server")


func test_con_account_scrive_sul_server_e_migra_una_volta() -> void:
	finta.account = true
	Memoria.scrivi("ninetta", {"done": {"frisa": true, "fave": true}})
	await Ricettario.carica()
	assert_true(Ricettario.account)
	assert_eq(Ricettario.mio.preferite, ["frisa"])
	await Ricettario.segna("pittule", "salvata", true)
	var azioni := finta.richieste.filter(func(x: Array) -> bool: return x[1] != null).map(func(x: Array) -> String: return x[0].get_slice("azione=", 1))
	assert_eq(azioni, ["importa_locale", "stato"])
	assert_true(Memoria.leggi("ninetta").migrata)
	assert_null(Memoria.leggi("ninetta-locale"), "con l'account non si scrive in locale")


func test_sola_lettura_dal_link_pubblico() -> void:
	var prima := Rete._pagina
	Rete._pagina = "http://esempio.invalid/p/abc/"
	finta.account = true
	await Ricettario.carica()
	assert_false(Ricettario.account)
	assert_false(Ricettario.redazione)
	assert_false(finta.richieste.any(func(x: Array) -> bool: return str(x[0]).contains("sessione.php") or str(x[0]).contains("chiedi.php")))
	await Ricettario.segna("frisa", "preferita", true)
	assert_false(finta.richieste.any(func(x: Array) -> bool: return x[1] != null))
	assert_eq(Memoria.leggi("ninetta-locale").preferite, ["frisa"])
	Rete._pagina = prima


func test_festa_e_stagione_al_mondo() -> void:
	await Ricettario.carica()
	assert_eq(Ricettario.stagione, &"inverno")
	assert_eq(Ambiente.stagione, &"inverno")


func test_la_nonna_senza_ia() -> void:
	_con_ricette()
	var e := await Ricettario.chiedi("Quali ingredienti servono per la frisa?")
	assert_false(e.ia)
	assert_string_contains(e.testo, "Per Frisa salentina servono")
	assert_eq(e.ricette, ["frisa"])
	e = await Ricettario.chiedi("quanto ci vuole per ciceri e tria")
	assert_string_contains(e.testo, "2 h 45")
	e = await Ricettario.chiedi("come si fa il risotto allo zafferano di Milano")
	assert_string_contains(e.testo, "non voglio inventare")
	e = await Ricettario.chiedi("ho delle fave secche")
	assert_string_contains(e.testo, "Nel ricettario trovo")


func test_ia_risponde_o_cade_sul_ricettario() -> void:
	_con_ricette()
	Ricettario.ia_attiva = true
	var e := await Ricettario.chiedi("ciao")
	assert_true(e.ia)
	assert_eq(e.testo, "Eccomi.")
	assert_eq(Ricettario.storia_chat.size(), 2)
	finta.spenta = true
	e = await Ricettario.chiedi("ciao")
	assert_false(e.ia)
	assert_string_starts_with(e.testo, Risposte.SENZA_RETE)


func test_proposta_senza_rete() -> void:
	_con_ricette()
	finta.spenta = true
	var p := await Ricettario.proponi("ho dei ceci")
	assert_true(p.trovate)
	assert_eq(p.ricette.size(), 3)
	p = await Ricettario.proponi("xyz")
	assert_false(p.trovate)
	assert_eq(p.ricette.size(), 3)


func test_proposta_senza_rete_capisce_veloce_dolce_stagione_e_festa() -> void:
	_con_ricette()
	finta.spenta = true
	var casi := {
		"qualcosa di veloce": func(r: Dictionary) -> bool: return Ricerca.veloce(r),
		"un dolce": func(r: Dictionary) -> bool: return r.categoria == "dolci",
		"per l'estate": func(r: Dictionary) -> bool: return (r.stagioni as Array).has("estate"),
		"di stagione": func(r: Dictionary) -> bool: return (r.stagioni as Array).has(String(Ricettario.stagione)),
		"per l'Immacolata": func(r: Dictionary) -> bool: return Ricerca.della_festa(r, "immacolata"),
		"per una festa": func(r: Dictionary) -> bool: return not (r.festivita as Array).is_empty(),
	}
	for domanda: String in casi:
		var p := await Ricettario.proponi(domanda)
		assert_true(p.trovate, domanda)
		assert_false(p.ricette.is_empty(), domanda)
		for s: String in p.ricette:
			assert_true(casi[domanda].call(Ricettario.ricetta(s)), "%s: %s" % [domanda, s])


## ricette finte per le proposte senza rete
func _piatti() -> Array:
	var fa := func(slug: String, categoria: String, ingredienti: Array, minuti: int, attesa: int = 0, stagioni: Array = [], luogo := "focolare") -> Dictionary:
		return {"slug": slug, "titolo": slug.capitalize(), "categoria": categoria, "tempo_preparazione": minuti, "tempo_attesa": attesa,
			"stagioni": stagioni, "festivita": [], "passi": [{"testo": "Cuoci.", "luogo": luogo}],
			"ingredienti": ingredienti.map(func(n: String) -> Dictionary: return {"nome": n})}
	return [fa.call("agnello", "secondi", ["Agnello", "Olio extravergine d'oliva"], 20, 0, [], "forno"),
		fa.call("frittata", "secondi", ["Uova", "Parmigiano"], 15),
		fa.call("fave", "legumi", ["Fave secche", "Olio extravergine d'oliva"], 25, 0, ["inverno"]),
		fa.call("ceci", "legumi", ["Ceci", "Olio extravergine d'oliva"], 25, 720, ["estate"]),
		fa.call("nocino", "bevande", ["Noci", "Alcol", "Zucchero"], 15, 57600)]


func test_senza_rete_chi_esclude_non_riceve_mai_quello_che_esclude() -> void:
	var piatti := _piatti()
	var casi := {
		"sono vegetariano": ["frittata", "fave", "ceci", "nocino"], "piatto vegano": ["fave", "ceci", "nocino"],
		"senza uova": ["agnello", "fave", "ceci", "nocino"], "senza carne né uova": ["fave", "ceci", "nocino"],
		"non mangio formaggio e carne": ["fave", "ceci", "nocino"], "senza forno": ["frittata", "fave", "ceci", "nocino"],
		"qualcosa di veloce": ["agnello", "frittata", "fave"], "veloce senza carne": ["frittata", "fave"],
	}
	for domanda: String in casi:
		var p := Ricerca.proponi(piatti, domanda, "primavera")
		assert_true(p.trovate, domanda)
		for slug: String in p.ricette:
			assert_has(casi[domanda], slug, domanda)
	assert_eq(Ricerca.proponi(piatti, "ho dei ceci", "inverno").ricette, ["ceci"])
	assert_eq(Ricerca.proponi(piatti, "legumi", "inverno").ricette, ["fave", "ceci"], "la stagione ordina e basta")
	var niente := Ricerca.proponi(piatti, "vegano con la carne", "inverno")
	assert_false(niente.trovate)
	assert_does_not_have(niente.ricette, "agnello", "nemmeno fra le più vicine")


func test_le_parole_dei_cibi_sono_quelle_del_server() -> void:
	var php := FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://").path_join("../apps/nonna-ninetta/lib/ricettario.php"))
	if not php.contains("const NN_CIBI"):
		pass_test("il server non ha ancora NN_CIBI")
		return
	var blocco := php.get_slice("const NN_CIBI = [", 1).get_slice("\n];", 0)
	var voci := RegEx.create_from_string("'(\\w+)'\\s*=>\\s*'((?:[^'\\\\]|\\\\.)*)',").search_all(blocco)
	assert_eq(voci.size(), Ricerca.CIBI.size())
	for v: RegExMatch in voci:
		assert_eq(str(Ricerca.CIBI.get(v.get_string(1), "")), v.get_string(2), v.get_string(1))


func test_al_429_si_dice_la_frase_del_server() -> void:
	_con_ricette()
	Ricettario.ia_attiva = true
	finta.no_ia = [{"rete": true, "codice": 429, "dati": {"ok": false, "errore": "Riprova domani."}},
		{"rete": true, "codice": 429, "dati": null}]
	var e := await Ricettario.chiedi("ciao")
	assert_false(e.ia)
	assert_string_starts_with(e.testo, "Riprova domani. Ciao!")
	e = await Ricettario.chiedi("ciao")
	assert_string_starts_with(e.testo, "Piano piano, mi gira la testa! ")
	assert_true(Ricettario.ia_attiva, "un limite non spegne l'IA")


func test_ia_con_gettone_scaduto_lo_rinnova_una_volta() -> void:
	_con_ricette()
	Ricettario.ia_attiva = true
	var scaduto := {"rete": true, "codice": 403, "dati": {"ok": false, "errore": "Sessione scaduta: ricarica la pagina."}}
	finta.no_ia = [scaduto]
	var e := await Ricettario.chiedi("ciao")
	assert_true(e.ia)
	assert_true(Ricettario.ia_attiva)
	var giro := func() -> Array: return finta.richieste.map(func(x: Array) -> String: return str(x[0]).get_file())
	assert_eq(giro.call(), ["chiedi.php", "sessione.php", "chiedi.php"])
	finta.richieste.clear()
	finta.no_ia = [scaduto, scaduto, scaduto]
	e = await Ricettario.chiedi("ciao")
	assert_false(e.ia)
	assert_false(Ricettario.ia_attiva, "due no di fila: basta")
	assert_eq(giro.call(), ["chiedi.php", "sessione.php", "chiedi.php"], "nessun giro infinito")


func test_credito_delle_foto_per_intero() -> void:
	var by := {"didascalia": "Marmellata.", "licenza": "CC BY 4.0", "attribuzione": "«Fichi (España).jpg» di Juan, CC BY 4.0, da Wikimedia Commons (https://commons.wikimedia.org/wiki/File:Fichi_(Espa%C3%B1a).jpg). Ridotta e convertita in WebP. Licenza: https://creativecommons.org/licenses/by/4.0/"}
	var d := ParteRicetta.dati_credito(by)
	assert_eq(d.testo, "«Fichi (España).jpg» di Juan, CC BY 4.0, da Wikimedia Commons. Ridotta e convertita in WebP.")
	assert_eq(d.collegamenti, [["La foto su Commons", "https://commons.wikimedia.org/wiki/File:Fichi_(Espa%C3%B1a).jpg"], ["Licenza CC BY 4.0", "https://creativecommons.org/licenses/by/4.0/"]])
	var zero := ParteRicetta.dati_credito({"licenza": "CC0 1.0", "attribuzione": "«A.jpg» di B, CC0 1.0, da Wikimedia Commons (https://commons.wikimedia.org/wiki/File:A.jpg)"})
	assert_eq(zero.collegamenti.size(), 2, "anche CC0 ha il collegamento alla licenza")
	var pd := ParteRicetta.dati_credito({"licenza": "Pubblico dominio", "attribuzione": "«T.jpg» di C, pubblico dominio, da Wikimedia Commons (https://commons.wikimedia.org/wiki/File:T.jpg)"})
	assert_string_contains(pd.testo, "pubblico dominio")
	assert_string_contains(ParteRicetta.dati_credito({"licenza": "CC BY 2.0", "attribuzione": "di D"}).testo, "Licenza: CC BY 2.0", "la licenza si scrive sempre")


func test_credito_di_una_illustrazione_in_una_riga() -> void:
	var d := ParteRicetta.dati_credito({"titolo": "Pittule", "didascalia": "Pittule", "licenza": "Illustrazione IA · FLUX.2 klein (licenza Apache 2.0)",
		"attribuzione": "Immagine generata con l'IA per Nonna Ninetta: non è una fotografia del piatto."})
	assert_eq(d.didascalia, "")
	assert_eq(d.testo, "Illustrazione", "nome del modello e licenza non servono a chi cucina")
	var altra := ParteRicetta.dati_credito({"licenza": "Illustrazione", "attribuzione": "disegno di Anna"})
	assert_eq(altra.testo, "Illustrazione · disegno di Anna")


func test_avviso_uova_crude_nella_scheda_e_nel_passo() -> void:
	var r := {"verifica": "Una sola fonte. La dose è scritta. I tuorli nella crema di ricotta sono crudi.", "passi": [
		{"testo": "Mescola farina e zucchero, poi aggiungi le uova."}, {"testo": "Cuoci in forno."},
		{"testo": "Passa la ricotta e mescolala con lo zucchero e i tuorli."}]}
	assert_eq(ParteRicetta.avviso_uova(r), "I tuorli nella crema di ricotta sono crudi.")
	assert_eq(ParteRicetta.passo_con_uova(r), 2)
	assert_eq(ParteRicetta.avviso_uova({"verifica": "Olio crudo in tavola."}), "")
	assert_eq(ParteRicetta.passo_con_uova({"verifica": "", "passi": []}), -1)
	# le uova sode non c'entrano: l'avviso va dove si fa la maionese, anche se il passo non nomina le uova
	var fredda := {"verifica": "I tuorli della maionese sono crudi.", "passi": [
		{"testo": "Taglia le uova sode a fette, con della verdura."}, {"testo": "Prepara la maionese con due rossi."}, {"testo": "Copri di prezzemolo."}]}
	assert_eq(ParteRicetta.passo_con_uova(fredda), 1)


func test_avviso_di_sicurezza_dai_consigli() -> void:
	var mandorle := {"consigli": "Usa solo mandorle dolci. Le mandorle amare liberano cianuro, soprattutto crude. Se la pasta è molle aggiungi zucchero."}
	assert_eq(ParteRicetta.avviso_sicurezza(mandorle), "Usa solo mandorle dolci. Le mandorle amare liberano cianuro, soprattutto crude.")
	assert_eq(ParteRicetta.avviso_sicurezza({"consigli": "L'olio a crudo si mette alla fine."}), "")
	assert_eq(ParteRicetta.avviso_sicurezza({"consigli": null}), "")


## Una cucina delle mani finta: si trova dal gruppo, senza nominare la classe del reparto cucina
class ManiFinte:
	extends Node
	var fatto := Callable()
	var lasciate := 0

	func si_puo(passo: Dictionary) -> bool:
		return str(passo.get("azione", "")) != ""

	func comincia(_passo: Dictionary, finito: Callable) -> void:
		fatto = finito

	func lascia() -> void:
		lasciate += 1
		var f := fatto
		fatto = Callable()
		if f.is_valid():
			f.call()


class ManiDiSeguito:
	extends ManiFinte
	var avanti := Callable()
	var passi_fatti: Array = []

	func comincia(passo: Dictionary, finito: Callable) -> void:
		passi_fatti.append(passo)
		fatto = finito

	func poi(a: Callable) -> void:
		avanti = a


func test_avanti_dal_gesto_apre_il_gesto_del_passo_dopo() -> void:
	_con_ricette()
	Ricettario.rete = &"ok"
	var mani := ManiDiSeguito.new()
	mani.add_to_group(&"cucina_mani")
	add_child_autofree(mani)
	var v: Vista = (load("res://ui/viste/cucina.tscn") as PackedScene).instantiate()
	add_child_autofree(v)
	v.mostra("ciceri-e-tria")
	v.vai_al_passo(0)
	await wait_process_frames(2)
	(v.get("_mani_tasto") as Button).pressed.emit()
	assert_false(mani.passi_fatti[0].has("di_seguito"), "il passo l'ha appena letto")
	# come fa la cucina delle mani col suo «Avanti»: lascia il gesto, poi chiama
	var f := mani.avanti
	mani.lascia()
	f.call()
	await wait_process_frames(2)
	assert_eq(mani.passi_fatti.size(), 2)
	assert_string_contains(str(mani.passi_fatti[1].get("di_seguito", "")), "Passo 2 di ")
	assert_eq((v.get("_mani_tasto") as Button).text, "Fai tu, nonna")


func test_lo_faccio_io_e_sveglia_del_timer() -> void:
	_con_ricette()
	Ricettario.rete = &"ok"
	var mani := ManiFinte.new()
	mani.add_to_group(&"cucina_mani")
	add_child_autofree(mani)
	var v: Vista = (load("res://ui/viste/cucina.tscn") as PackedScene).instantiate()
	add_child_autofree(v)
	var slug := ""
	for r: Dictionary in Ricettario.ricette:
		if not (r.passi as Array).is_empty() and str(r.passi[0].get("azione", "")) != "" and r.passi[0].get("timer") != null:
			slug = r.slug
			break
	if slug == "":
		slug = "ciceri-e-tria"
	v.mostra(slug)
	var tasto: Button = v.get("_mani_tasto")
	assert_not_null(tasto, "il tasto c'è quando il passo lo permette")
	tasto.pressed.emit()
	assert_eq(tasto.text, "Fai tu, nonna")
	tasto.pressed.emit()
	assert_eq(mani.lasciate, 1)
	assert_eq(tasto.text, "Lo faccio io")
	tasto.pressed.emit()
	v.call("avanti")
	assert_eq(mani.lasciate, 2, "cambiando passo si lascia")


func test_lo_faccio_io_compare_se_la_cucina_arriva_dopo() -> void:
	_con_ricette()
	Ricettario.rete = &"ok"
	CucinaSalvata.scrivi("frisa", {"cucina": true, "passo": 0})
	var v := _vista("cucina", "frisa")
	assert_null(v.get("_mani_tasto"), "senza la cucina delle mani il tasto non c'è")
	var mani := ManiFinte.new()
	mani.add_to_group(&"cucina_mani")
	add_child_autofree(mani)
	Eventi.tutto_pronto.emit()
	var tasto: Button = v.get("_mani_tasto")
	assert_not_null(tasto, "arrivata la cucina, il tasto c'è senza cambiare passo")
	assert_true(tasto.is_inside_tree(), "ed è nella riga dei tasti")


func test_archivio_con_150_ricette() -> void:
	var tante := dati.duplicate(true)
	var elenco: Array = []
	for i in 150:
		var r: Dictionary = (dati.ricette[i % dati.ricette.size()] as Dictionary).duplicate(true)
		r.slug = "%s-%d" % [r.slug, i]
		r.titolo = "%s %d" % [r.titolo, i]
		elenco.append(r)
	tante.ricette = elenco
	Ricettario.usa(tante)
	Ricettario.rete = &"ok"
	var scorre := ScrollContainer.new()
	scorre.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scorre.theme = load("res://ui/tema.tres")
	scorre.size = Vector2(390, 700)
	add_child_autofree(scorre)
	# la migliore di tre aperture: su una macchina piena di altre prove un solo colpo di orologio non dice niente
	var apri := INF
	var v: Vista
	for volta in 3:
		if v:
			scorre.remove_child(v)
			v.queue_free()
		v = (load("res://ui/viste/archivio.tscn") as PackedScene).instantiate()
		await get_tree().process_frame
		var prima := Time.get_ticks_usec()
		scorre.add_child(v)
		v.mostra("")
		for i in 3:
			await get_tree().process_frame
		apri = minf(apri, (Time.get_ticks_usec() - prima) / 1000.0)
	var t := 0
	var liste := v.find_children("*", "Control", true, false).filter(func(n: Node) -> bool: return n is ElencoRicette)
	var lista: ElencoRicette = liste[0]
	var peggio := 0.0
	var vive := 0
	for i in 60:
		t = Time.get_ticks_usec()
		scorre.scroll_vertical += 180
		await get_tree().process_frame
		peggio = maxf(peggio, (Time.get_ticks_usec() - t) / 1000.0)
		vive = maxi(vive, lista.carte_vive())
	gut.p("150 ricette: apertura %.0f ms, fotogramma peggiore scorrendo %.0f ms, carte vive al massimo %d" % [apri, peggio, vive])
	assert_lt(apri, 150.0, "l'archivio si apre in meno di 150 ms")
	assert_lt(vive, 30, "esistono solo le carte in vista")


func test_un_inciampo_solo_si_riprova_in_silenzio() -> void:
	Ricettario._mondo_visto = true
	Memoria.scrivi(Ricettario.CACHE, {"quando": 0, "d": dati})
	var avvisi: Array = []
	var ascolta := func(t: String) -> void: avvisi.append(t)
	Eventi.avviso.connect(ascolta)
	finta.cadute = 1
	await Ricettario.carica()
	assert_eq(Ricettario.rete, &"ok")
	assert_eq(avvisi, [])
	finta.cadute = 2
	await Ricettario.carica()
	assert_eq(Ricettario.rete, &"cache")
	assert_eq(avvisi.size(), 1, "dopo due fallimenti veri l'avviso c'è")
	Eventi.avviso.disconnect(ascolta)


func test_durante_il_caricamento_l_avviso_aspetta() -> void:
	Ricettario._mondo_visto = false
	Memoria.scrivi(Ricettario.CACHE, {"quando": 0, "d": dati})
	var avvisi: Array = []
	var ascolta := func(t: String) -> void: avvisi.append(t)
	Eventi.avviso.connect(ascolta)
	finta.spenta = true
	await Ricettario.carica()
	assert_eq(avvisi, [], "non sopra la schermata d'attesa")
	Eventi.mondo_pronto.emit()
	assert_eq(avvisi.size(), 1)
	Eventi.avviso.disconnect(ascolta)
	Ricettario._mondo_visto = true


## Il difetto del secondo giro: con la sfumatura attorno allo scorrimento i tasti «fermi» finivano dentro e sparivano
func test_i_tasti_fermi_stanno_fuori_dallo_scorrimento() -> void:
	var colonna := VBoxContainer.new()
	var zona := MarginContainer.new()
	var scorri := ScrollContainer.new()
	var vista := Vista.new()
	add_child_autofree(colonna)
	colonna.add_child(zona)
	zona.add_child(scorri)
	scorri.add_child(vista)
	var tasto := Button.new()
	ViaRicette.fissa(vista, tasto)
	assert_eq(tasto.get_parent(), colonna)


## Aprendo direttamente #ricetta/<slug> la vista scrive una scoperta appena arrivano le ricette: il quaderno di questo
## dispositivo (condiviso col gioco di prima) deve essere già stato letto, sennò si cancella
func test_la_prima_scoperta_non_cancella_il_quaderno() -> void:
	Memoria.scrivi("ninetta-locale", {"preferite": ["frisa"], "salvate": [], "preparate": ["pittule"], "cronologia": [], "scoperte": []})
	var subito := func() -> void: Ricettario.scopri("territorio", "salento")
	Ricettario.caricato.connect(subito, CONNECT_ONE_SHOT)
	await Ricettario.carica()
	var locale: Dictionary = Memoria.leggi("ninetta-locale")
	assert_eq(locale.preferite, ["frisa"])
	assert_eq(locale.preparate, ["pittule"])
	assert_eq(locale.scoperte.size(), 1)


## Rete caduta mentre si cucina: la ricetta preparata resta in coda e arriva al server quando torna
func test_con_account_senza_rete_si_mette_in_coda() -> void:
	finta.account = true
	await Ricettario.carica()
	finta.spenta = true
	await Ricettario.registra_preparata("frisa", 2)
	await Ricettario.segna("pittule", "preferita", true)
	assert_eq((Memoria.leggi("ninetta-coda") as Array).size(), 2)
	finta.spenta = false
	finta.richieste.clear()
	await Ricettario.carica()
	var azioni := finta.richieste.filter(func(x: Array) -> bool: return x[1] != null).map(func(x: Array) -> String: return x[0].get_slice("azione=", 1))
	assert_eq(azioni, ["preparata", "stato"])
	assert_eq(Memoria.leggi("ninetta-coda"), [])


## Accesso scaduto e rifatto in un'altra scheda: il gettone vecchio non basta più, se ne prende uno nuovo e si riprova
func test_gettone_scaduto_si_rinnova() -> void:
	finta.account = true
	await Ricettario.carica()
	finta.rifiuta = 1
	finta.richieste.clear()
	await Ricettario.segna("pittule", "preferita", true)
	var giro := finta.richieste.map(func(x: Array) -> String: return str(x[0]).get_file().get_slice("azione=", 1))
	assert_eq(giro, ["stato", "sessione.php", "stato"])
	assert_null(Memoria.leggi("ninetta-coda"))


func test_quantita_scritte_a_parole_e_accordate() -> void:
	assert_eq(Formati.quantita(null, "un pizzico", 2.0), "un pizzico", "ciò che dice la scheda non si perde")
	assert_eq(Formati.quantita(null, "q.b.", 1.0), "q.b.")
	assert_eq(Formati.quantita(null, "facoltativo, per il ", 1.0), "q.b.", "una frase tagliata a metà non si mostra")
	assert_eq(Formati.quantita(null, "1", 3.0), "3")
	assert_eq(Formati.quantita(null, "mezza", 2.0), "1")
	assert_eq(Formati.quantita(2.0, "spicchi", 0.5), "1 spicchio")
	assert_eq(Formati.quantita(1.0, "bicchiere", 2.0), "2 bicchieri")
	assert_eq(Formati.quantita(1.0, "uovo e 1 tuorlo", 2.0), "2 uova e 2 tuorli")
	assert_eq(Formati.quantita(0.25, "litro", 1.0), "¼ litro", "non diventa mezzo litro")
	assert_eq(Formati.quantita(2.0, "bicchieri", 1.0 / 3.0), "2/3 bicchiere")
	assert_eq(Formati.quantita(1.0, "", 4.0 / 3.0), "1 1/3")
	assert_eq(Formati.quantita(175.0, "g fuso", 1.5), "265 g fuso", "i grammi si arrotondano da grammi")
	assert_eq(Formati.quantita(1.0, "pezzo grosso come un", 1.0), "1 pezzo grosso")
	assert_eq(Formati.quantita(30.0, "g, più altri 30 g a ", 2.0), "60 g")
	assert_eq(Formati.porzioni(1, "persone"), "1 persona")
	assert_eq(Formati.porzioni(1, "pezzi"), "1 pezzo")
	assert_eq(Formati.porzioni(6, null), "6 persone")


func test_tempi_che_la_scheda_non_dice() -> void:
	var muta := {"slug": "muta", "titolo": "Muta", "tempo_preparazione": null, "tempo_cottura": null, "tempo_attesa": null}
	var lenta := {"slug": "lenta", "titolo": "Lenta", "tempo_attesa": 2880}
	assert_eq(Formati.tempi(muta), "")
	assert_eq(Formati.tempi(lenta), "2 giorni di attesa")
	assert_eq([Formati.tempo(960), Formati.tempo(2879), Formati.tempo(4320), Formati.tempo(34560), Formati.tempo(57600)],
		["16 h", "47 h 59", "3 giorni", "24 giorni", "40 giorni"])
	assert_false(Ricerca.veloce({"tempo_preparazione": 10, "tempo_attesa": 57600}), "col nocino non si fa in fretta")
	var f := Ricerca.filtri_vuoti()
	f.tempo = "30"
	assert_eq(Ricerca.filtra([muta, lenta], f), [], "senza tempo scritto non si promette mezz'ora")
	f.tempo = "lungo"
	assert_eq(Ricerca.filtra([muta, lenta], f).map(func(r: Dictionary) -> String: return r.slug), ["lenta"])


func test_prima_chi_ha_la_parola_nel_nome_e_il_singolare_trova() -> void:
	var ricette := [
		{"slug": "a", "titolo": "Agnello", "ingredienti": [{"nome": "Ceci"}]},
		{"slug": "b", "titolo": "Zuppa di ceci", "ingredienti": []},
	]
	var f := Ricerca.filtri_vuoti()
	f.q = "ceci"
	assert_eq(Ricerca.filtra(ricette, f).map(func(r: Dictionary) -> String: return r.slug), ["b", "a"])
	f.q = "cece"
	assert_eq(Ricerca.filtra(ricette, f).size(), 2)


func _vista(nome: String, slug: String) -> Vista:
	var v: Vista = (load("res://ui/viste/%s.tscn" % nome) as PackedScene).instantiate()
	add_child_autofree(v)
	v.mostra(slug)
	return v


func test_il_timer_continua_cambiando_passo_e_si_ritrova() -> void:
	_con_ricette()
	Ricettario.rete = &"ok"
	CucinaSalvata.scrivi("pasticciotto", {"cucina": true, "passo": 0})
	var v := _vista("cucina", "pasticciotto")
	(v.get("_tasto_timer") as Button).pressed.emit()
	assert_almost_eq(float(Sveglia.chiesta.ms), 3600000.0, 5000.0)
	v.call("avanti")
	assert_almost_eq(float(Sveglia.chiesta.ms), 3600000.0, 5000.0, "cambiando passo il timer corre ancora")
	var altri: Dictionary = v.get("_altri_tasti")
	assert_eq(altri.keys(), [0])
	assert_string_starts_with((altri[0][0] as Button).text, "Passo 1 · ")
	(altri[0][0] as Button).pressed.emit()
	await wait_process_frames(2)
	assert_eq(v.get("_passo"), 0, "il richiamo riporta al suo passo")
	assert_eq((v.get("_tasto_timer") as Button).text, "Pausa")
	# come dopo una ricarica: la memoria è la stessa, i timer in corso no
	Ricettario.timer.svuota()
	assert_eq(Ricettario.timer.di("pasticciotto"), [])
	Ricettario.timer.riprendi(Ricettario.ricette)
	var ripresi := Ricettario.timer.di("pasticciotto")
	assert_eq(ripresi.size(), 1)
	assert_eq(ripresi[0].t.stato, &"corre")
	assert_almost_eq(ripresi[0].t.resta(), 3600.0, 5.0)
	# anche in Casa si vede che sta correndo
	var casa := _vista("casa", "")
	var accesi: Array = casa.get("_in_corso")
	assert_eq(accesi.size(), 1)
	assert_string_contains((accesi[0][0] as Button).text, ", passo 1")
	assert_true(casa.is_processing(), "il tempo scorre anche lì")


func test_il_timer_suona_anche_fuori_dalla_cucina() -> void:
	_con_ricette()
	CucinaSalvata.scrivi("frisa", {"cucina": true, "passo": 0})
	var avvisi: Array = []
	var ascolta := func(t: String) -> void: avvisi.append(t)
	Eventi.avviso.connect(ascolta)
	var t := Ricettario.timer.timer("frisa", 0, 45.0)
	var ora := [1000.0]
	t.orologio = func() -> float: return ora[0]
	Ricettario.timer.tocco("frisa", 0, t)
	ora[0] += 50.0
	Ricettario.timer.controlla()
	Ricettario.timer.controlla()
	assert_eq(avvisi, ["Tempo! Frisa salentina, passo 1."], "una volta sola")
	assert_eq(t.stato, &"finito")
	Ricettario.timer.togli("frisa")
	assert_eq(Ricettario.timer.di("frisa"), [])
	Eventi.avviso.disconnect(ascolta)


func _bottoni(da: Node) -> Array:
	return da.find_children("*", "Button", true, false).map(func(b: Button) -> String: return b.text)


func test_dalla_scheda_si_riprende_dal_passo_giusto() -> void:
	_con_ricette()
	Ricettario.rete = &"ok"
	var colonna := VBoxContainer.new()  # come nel pannello: i tasti fermi stanno accanto a ciò che scorre
	var scorre := ScrollContainer.new()
	add_child_autofree(colonna)
	colonna.add_child(scorre)
	CucinaSalvata.scrivi("frisa", {"cucina": true, "passo": 2})
	var v: Vista = (load("res://ui/viste/ricetta.tscn") as PackedScene).instantiate()
	scorre.add_child(v)
	v.mostra("frisa")
	assert_has(_bottoni(colonna), "Riprendi dal passo 3")
	assert_has(_bottoni(colonna), "Da capo")
	assert_does_not_have(_bottoni(colonna), "Cuciniamola insieme")


func test_tutta_la_riga_dell_ingrediente_si_spunta() -> void:
	_con_ricette()
	Ricettario.rete = &"ok"
	var v := _vista("ricetta", "pasticciotto")
	v.size = Vector2(358, 2000)
	await wait_process_frames(3)
	var riga: RigaIngrediente = v.get("_quantita")[0]
	assert_eq(riga.quantita.text, "300 g")
	assert_true(riga.get_global_rect().encloses(riga.quantita.get_global_rect()), "la dose è dentro il tasto")
	assert_gte(riga.size.y, Pezzi.BERSAGLIO)
	riga.button_pressed = true
	assert_true(CucinaSalvata.leggi("pasticciotto").got["0"])


func _nomi_del_passo(slug: String, passo: int) -> Array:
	var r := Ricettario.ricetta(slug)
	return Ricerca.ingredienti_del_passo(r, r.passi[passo].testo).map(func(k: int) -> String:
		var i: Dictionary = r.ingredienti[k]
		var nota := str(i.get("nota") if i.get("nota") else "").get_slice(";", 0)
		return ("%s (%s)" % [i.nome, nota]) if nota != "" else str(i.nome))


func test_in_questo_passo_la_parte_giusta_del_dolce() -> void:
	_con_ricette()
	assert_eq(_nomi_del_passo("pasticciotto", 0),
		["Farina (frolla)", "Burro (frolla)", "Zucchero (frolla)", "Uova (frolla)", "Limone"])
	assert_eq(_nomi_del_passo("pasticciotto", 1),
		["Latte intero (crema)", "Panna fresca (crema)", "Uova (crema)", "Amido di mais (crema)", "Zucchero (crema)", "Vaniglia (crema)"])
	# senza niente che dica di quale parte, restano tutte e due
	var due := {"ingredienti": [{"nome": "Zucchero", "nota": "frolla"}, {"nome": "Zucchero", "nota": "crema"}]}
	assert_eq(Ricerca.ingredienti_del_passo(due, "Aggiungi lo zucchero."), [0, 1])
	assert_eq(Ricerca.ingredienti_del_passo(due, "Per la crema, sbatti lo zucchero."), [1])


func test_l_acqua_di_ammollo_non_prende_la_dose_dell_impasto() -> void:
	var r := {"ingredienti": [{"nome": "Ceci secchi"}, {"nome": "Acqua", "nota": "tiepida, per la pasta"}]}
	assert_eq(Ricerca.ingredienti_del_passo(r, "Metti i ceci in ammollo in acqua fredda per dodici ore."), [0])
	assert_eq(Ricerca.ingredienti_del_passo(r, "Scolali e mettili nella pignata con acqua nuova."), [])
	assert_eq(Ricerca.ingredienti_del_passo(r, "Lessa il resto della pasta in acqua salata."), [])
	assert_eq(Ricerca.ingredienti_del_passo(r, "Impasta semola, acqua tiepida e un pizzico di sale."), [1])
	assert_eq(Ricerca.ingredienti_del_passo(r, "Quanta acqua ci vuole?"), [1])


func test_senza_rete_la_scheda_d_errore_se_ne_va_da_sola() -> void:
	var cache: Variant = Memoria.leggi(Ricettario.CACHE)
	Memoria.togli(Ricettario.CACHE)
	var prima := Ricettario.ritenta_ogni
	Ricettario.ritenta_ogni = 0.05
	Ricettario.set("_in_attesa", false)  # i tentativi lasciati in coda dalle prove di prima
	finta.spenta = true
	await Ricettario.carica()
	assert_eq(Ricettario.rete, &"errore")
	finta.spenta = false
	await wait_seconds(0.4)
	assert_eq(Ricettario.rete, &"ok")
	assert_eq(Ricettario.ricette.size(), dati.ricette.size())
	Ricettario.ritenta_ogni = prima
	Memoria.scrivi(Ricettario.CACHE, cache) if cache != null else Memoria.togli(Ricettario.CACHE)


func test_le_porzioni_si_aumentano_anche_quando_sono_gia_quaranta() -> void:
	_con_ricette()
	Ricettario.rete = &"ok"
	var v := _vista("ricetta", "frisa")
	var scheda := Ricettario.ricetta("frisa")
	var di_prima: Variant = scheda.porzioni
	for giro: Array in [[4, 40], [40, 120]]:  # dose della scheda, massimo
		scheda.porzioni = giro[0]
		v.call("_cambia_porzioni", 1000)
		assert_eq(v.get("_porzioni"), giro[1])
		assert_true((v.get("_piu") as Button).disabled, "in cima «+» si spegne")
		assert_false((v.get("_meno") as Button).disabled)
	v.call("_cambia_porzioni", -1000)
	assert_true((v.get("_meno") as Button).disabled)
	assert_false((v.get("_piu") as Button).disabled)
	scheda.porzioni = di_prima


func test_l_indice_accende_la_sezione_che_si_legge() -> void:
	_con_ricette()
	Ricettario.rete = &"ok"
	var colonna := VBoxContainer.new()  # come nel pannello
	colonna.size = Vector2(360, 420)
	add_child_autofree(colonna)
	var scorre := ScrollContainer.new()
	scorre.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scorre.size_flags_vertical = Control.SIZE_EXPAND_FILL
	colonna.add_child(scorre)
	var v: Vista = (load("res://ui/viste/ricetta.tscn") as PackedScene).instantiate()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scorre.add_child(v)
	v.mostra("pasticciotto")
	await wait_process_frames(4)
	assert_eq(v.call("sezione_in_vista"), "", "in cima si legge la presentazione")
	for nome: String in ["ingredienti", "procedimento", "storia"]:
		v.call("vai_a_sezione", nome)
		await wait_seconds(0.35)  # lo scorrimento è animato
		assert_eq(v.call("sezione_in_vista"), nome)
		var accese: Array = (v.get("_indice_dentro") as Control).find_children("*", "Button", true, false).filter(
			func(b: Button) -> bool: return b.button_pressed).map(func(b: Button) -> String: return b.text.to_lower())
		assert_eq(accese, [nome])


func test_una_nota_di_piu_parole_non_e_una_parte_della_ricetta() -> void:
	var r := {"ingredienti": [{"nome": "Zucchero", "nota": "per il ripieno; a velo"}, {"nome": "Zucchero", "nota": "per impastare"},
		{"nome": "Albume", "nota": ""}, {"nome": "Uova", "nota": ""}]}
	var trovati := Ricerca.ingredienti_del_passo(r, "Monta i tuorli con lo zucchero")
	assert_true(0 in trovati and 1 in trovati, "«per» non è una parte: restano tutti e due gli zuccheri %s" % [trovati])
	assert_true(3 in trovati, "i tuorli sono le uova")
	assert_false(2 in trovati, "ma non l'albume")
