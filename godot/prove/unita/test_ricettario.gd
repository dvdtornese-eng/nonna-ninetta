extends GutTest
## Il ricettario su dati veri (14 schede salvate dall'API dell'anteprima, senza dati personali):
## filtri, ricerca, porzioni, timer, ripresa della cucina, rete assente, sola lettura, risposte senza IA.

const DATI := "res://prove/dati/ricettario.json"
const CHIAVI := ["ninetta-cache", "ninetta-locale", "ninetta", "nn-cucina-pasticciotto", "nn-cucina-frisa"]


## Una rete finta: risponde dai dati salvati, o non risponde affatto
class ReteFinta:
	extends RicettarioRete
	var spenta := false
	var account := false
	var richieste: Array = []
	var dati: Dictionary = {}

	func richiesta(url: String, corpo: Variant = null, _intestazioni: PackedStringArray = [], _attesa: float = 20.0) -> Dictionary:
		richieste.append([url, corpo])
		await (Engine.get_main_loop() as SceneTree).process_frame
		if spenta:
			return {"rete": false, "codice": 0, "dati": null}
		if url.ends_with("sessione.php"):
			return {"rete": true, "codice": 200, "dati": {"ok": true, "csrf": "gettone"}}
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


func before_all() -> void:
	dati = JSON.parse_string(FileAccess.get_file_as_string(DATI))
	for k: String in CHIAVI:
		_salvate[k] = Memoria.leggi(k)


func after_all() -> void:
	for k: String in CHIAVI:
		if _salvate[k] == null:
			Memoria.togli(k)
		else:
			Memoria.scrivi(k, _salvate[k])


func before_each() -> void:
	for k: String in CHIAVI:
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


func after_each() -> void:
	Ricettario.http = _vera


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


func test_foto_scelta_e_immagine() -> void:
	_con_ricette()
	var vera := {"id": 1.0, "tipo": "foto", "licenza": "CC0"}
	var finta_foto := {"id": 2.0, "tipo": "foto", "licenza": "Illustrazione fatta con l'IA"}
	assert_eq(FotoRicette.scelta({"media": [finta_foto, vera], "immagine_id": 2.0}).id, 1.0)
	assert_eq(FotoRicette.scelta({"media": [finta_foto]}).id, 2.0)
	assert_eq(FotoRicette.scelta({"media": []}), {})
	assert_null(FotoRicette.texture("non è un'immagine".to_utf8_buffer()))
	var img := Image.create(1200, 800, false, Image.FORMAT_RGB8)
	var t := FotoRicette.texture(img.save_png_to_buffer())
	assert_eq(t.get_width(), FotoRicette.LARGHEZZA_MAX)
