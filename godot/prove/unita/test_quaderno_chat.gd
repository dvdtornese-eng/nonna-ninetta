extends GutTest
## La nonna senza IA sulle domande di chi cucina (dati veri di prove/dati/), il quaderno, la proposta e la chat.

const DATI := "res://prove/dati/ricettario.json"

var ricette: Array


func before_all() -> void:
	ricette = JSON.parse_string(FileAccess.get_file_as_string(DATI)).ricette


func _r(slug: String) -> Dictionary:
	return ricette.filter(func(r: Dictionary) -> bool: return r.slug == slug)[0]


## La risposta a una domanda; `aperta` è lo slug sullo schermo, `passo` quello che si sta cucinando
func _chiedi(domanda: String, aperta: String = "", passo: int = -1) -> Dictionary:
	return Risposte.rispondi(domanda, ricette, _r(aperta) if aperta != "" else {}, passo)


func _dice(domanda: String, attesi: Array, aperta: String = "", passo: int = -1) -> void:
	var testo := str(_chiedi(domanda, aperta, passo).testo)
	for a: String in attesi:
		assert_string_contains(testo.to_lower(), a.to_lower(), "«%s» → %s" % [domanda, testo])


func test_ingredienti_e_dosi() -> void:
	_dice("Quali ingredienti servono per la frisa?", ["frise 2", "pomodorini 300 g", "3 cucchiai", "facoltativo"])
	_dice("quanta farina ci vuole per i pasticciotti?", ["farina 300 g", "10 pezzi"])
	_dice("quanto zucchero nel pasticciotto?", ["100 g (frolla)", "100 g (crema)"])
	_dice("quanto olio ci vuole per friggere le pittule", ["2 l"])
	_dice("quanti pomodorini per 6 persone?", ["pomodorini 900 g", "6 persone"], "frisa")
	_dice("dosi per quattro persone", ["frise 4", "pomodorini 600 g"], "frisa")
	_dice("quanta farina per 6 persone", ["conta in pezzi", "500 g"], "pittule")
	_dice("che dose di uova per 20 pezzi", ["ogni 10 pezzi"], "pasticciotto")
	_dice("ci va l'aglio?", ["sì", "aglio 1 spicchio"], "ciceri-e-tria")
	_dice("ci va il burro?", ["non è fra gli ingredienti"], "frisa")
	_dice("per quante persone è?", ["per 2 persone"], "frisa")
	_dice("che olio si usa per friggere?", ["olio di semi per friggere 2 l"], "pittule")
	_dice("a che serve il bicarbonato?", ["non spiega", "a bagno"], "zuppa-ceci-salentina")
	assert_false(str(_chiedi("quanto sale ci metto?", "frisa").testo).contains(".."))


func test_tempi_forno_e_lavorazioni() -> void:
	_dice("quanto ci vuole per ciceri e tria", ["Ciceri e tria", "di cottura"])
	_dice("quanto devono stare in ammollo le fave?", ["dodici ore"], "fave-e-cicorie")
	_dice("quanto cuociono i ceci?", ["circa due ore"], "ciceri-e-tria")
	_dice("quanto deve lievitare?", ["raddoppia"], "pittule")
	_dice("quanto deve lievitare?", ["non parla di lievitazione"], "frisa")
	_dice("a che temperatura il forno?", ["220"], "pasticciotto")
	_dice("serve il forno?", ["il forno non c'è"], "frisa")
	_dice("che pentola mi serve?", ["pentola capiente"], "ciceri-e-tria")


func test_passi_mentre_si_cucina() -> void:
	_dice("che faccio adesso?", ["passo 2 di 5", "scolare"], "frisa", 1)
	_dice("e poi?", ["passo 3 di 5"], "frisa", 1)
	_dice("e dopo cosa faccio?", ["ultimo passo"], "frisa", 4)
	_dice("come si comincia?", ["passo 1 di 5"], "frisa")
	_dice("passo 4", ["passo 4 di 5"], "frisa")
	_dice("che ore sono?", ["non voglio inventare"], "frisa", 1)


func test_non_inventa_mai() -> void:
	_dice("come si fa il risotto allo zafferano di Milano", ["non c'è"])
	_dice("come si fa la lasagna?", ["non c'è"], "frisa")
	_dice("ricetta del tiramisù", ["non c'è"], "frisa")
	_dice("zuppa di pesce", ["Nel ricettario trovo"])
	assert_eq(_chiedi("si mangia calda o fredda?", "frisa").ricette, ["frisa"])
	_dice("si mangia calda o fredda?", ["non dice come va servita"], "frisa")
	_dice("contiene glutine?", ["non sono scritti", "farina"], "pittule")
	_dice("quante calorie ha?", ["non ci sono"], "frisa")
	_dice("che vino ci abbino?", ["non dice niente"], "frisa")
	_dice("posso congelarla?", ["non dice niente"], "frisa")
	_dice("posso usare il lievito secco al posto di quello fresco?", ["non dice niente"], "pittule")
	_dice("posso sostituire il burro?", ["strutto"], "pasticciotto")
	_dice("posso fare senza olive?", ["facoltativi"], "frisa")
	_dice("quando è nata la marmellata di fichi", ["non voglio inventare"])
	_dice("è di stagione il coniglio?", ["non lega"], "coniglio-alla-genovese")


func test_scheda_storia_fonti_consigli() -> void:
	_dice("qual è la storia del pasticciotto", ["Galatina"])
	_dice("come si mangiano le pittule?", ["servile calde"])
	_dice("mi insegni a impastare?", ["impasta a mano"], "pittule")
	_dice("un consiglio?", ["trenta secondi"], "frisa")
	_dice("quante fonti hai?", ["nel mio quaderno"], "frisa")
	for domanda: String in ["quante fonti hai?", "chi lo dice?", "è verificata?"]:
		var t := str(_chiedi(domanda, "frisa").testo).to_lower()
		assert_false(t.contains("font") or t.contains("redazion") or t.contains("verific"), t)
	_dice("come si chiama in dialetto?", ["frisedda"], "frisa")
	_dice("ci sono varianti?", ["Pettole di Santa Cecilia"], "pittule")
	_dice("parlami delle pittule", ["Pittule."])
	_dice("come si fa la frisa?", ["si fa in 5 passi", "Cuciniamola insieme"])
	_dice("la frisa si può mangiare cruda?", ["non ci sono avvertenze"])
	_dice("è difficile?", ["difficoltà facile", "5 passi"], "frisa")
	_dice("a che temperatura cuoce l'agnello con patate al forno", ["220"])


func test_cosa_cucino() -> void:
	var e := _chiedi("che dolce mi consigli?", "frisa")
	assert_eq(e.ricette, ["pasticciotto"], str(e.testo))
	e = _chiedi("ho dei ceci")
	assert_true((e.ricette as Array).has("ciceri-e-tria"), str(e.testo))
	e = _chiedi("cosa cucino di veloce?")
	assert_eq(e.ricette, ["frisa"], str(e.testo))
	e = _chiedi("cosa preparo per natale")
	assert_true((e.ricette as Array).has("pittule"), str(e.testo))
	_dice("ho dei ricci di mare", ["non trovo niente"])
	_dice("qualcosa di veloce con la carne", ["non ho niente così"])
	e = _chiedi("cosa mangio in estate?")
	for slug: String in e.ricette:
		assert_true((_r(slug).stagioni as Array).has("estate"), slug)


func test_chiacchiere_senza_fatti() -> void:
	assert_eq(str(_chiedi("Ciao nonna, come stai?").testo), Risposte.SALUTO)
	_dice("ciao, quanto ci vuole per la frisa?", ["Frisa salentina"])
	assert_eq(str(_chiedi("grazie mille").testo), Risposte.PREGO)
	assert_eq(str(_chiedi("sei una persona vera?").testo), Risposte.CHI_SONO)
	assert_eq(str(_chiedi("cosa sai fare?").testo), Risposte.AIUTO)
	assert_eq(str(_chiedi("???").testo), Risposte.NON_VERIFICATO)


## Ogni domanda comune su ogni ricetta ha una risposta non vuota e senza segni di campi mancanti
func test_tutte_le_ricette_reggono_le_domande_comuni() -> void:
	const DOMANDE := ["ingredienti", "quanto ci vuole", "serve il forno", "un consiglio", "storia", "fonti", "quante persone", "è difficile", "come si fa", "allergeni", "di dove è", "quando si fa", "che attrezzi servono", "quanto deve riposare", "quanto cuoce", "posso congelare"]
	for r: Dictionary in ricette:
		for d: String in DOMANDE:
			var testo := str(Risposte.rispondi(d, ricette, r, -1).testo)
			assert_true(testo.length() > 5 and not testo.contains("<null>") and not testo.contains(": ."), "%s / %s → %s" % [r.slug, d, testo])


# --- le viste e la chat

## Una rete finta: le ricette ci sono già, chiedi.php non si chiama (IA spenta)
func _con_ricette() -> void:
	Ricettario.usa(JSON.parse_string(FileAccess.get_file_as_string(DATI)))
	Ricettario.rete = &"ok"
	Ricettario.ia_attiva = false


func _vista(nome: String) -> Vista:
	var v: Vista = (load("res://ui/viste/%s.tscn" % nome) as PackedScene).instantiate()
	v.size = Vector2(360, 700)
	add_child_autofree(v)
	v.mostra("")
	return v


func _testi(n: Node) -> String:
	var t := PackedStringArray()
	for c: Node in n.find_children("*", "Control", true, false):
		if c is Label or c is Button:
			t.append(str(c.get("text")))
	return "\n".join(t)


func test_quaderno_senza_schede_non_dice_che_e_vuoto() -> void:
	Ricettario.ricette = []
	Ricettario.rete = &"errore"
	Ricettario.mio = StatoPersonale.vuoto()
	Ricettario.mio.preferite = ["frisa", "pittule"]
	var t := _testi(_vista("quaderno"))
	assert_string_contains(t, "2 ricette segnate: tornano appena arriva il ricettario.")
	assert_false(t.contains("per ritrovarla qui"))
	Ricettario.mio = StatoPersonale.vuoto()
	Ricettario.rete = &"attesa"


func test_quaderno_con_ricetta_tolta_dal_ricettario() -> void:
	_con_ricette()
	Ricettario.mio = StatoPersonale.vuoto()
	Ricettario.mio.cronologia = [{"slug": "frisa", "titolo": "Frisa salentina", "porzioni": 4, "quando": "2026-12-20 12:00:00"},
		{"slug": "tolta", "titolo": "Ricetta tolta", "porzioni": 2, "quando": "2026-11-02 19:00:00"}]
	Ricettario.mio.scoperte = [{"tipo": "territorio", "chiave": "santa-maria"}]
	var v := _vista("quaderno")
	var bottoni := v.find_children("*", "Button", true, false).map(func(b: Button) -> String: return b.text)
	assert_has(bottoni, "Frisa salentina")
	assert_does_not_have(bottoni, "Ricetta tolta")
	assert_string_contains(_testi(v), "20/12/2026 · per 4 persone")
	assert_string_contains(_testi(v), "Santa Maria")
	Ricettario.mio = StatoPersonale.vuoto()


func test_la_proposta_resta_tornando_indietro() -> void:
	_con_ricette()
	var finta := Ricettario.http
	var muta := RicettarioMuta.new()
	add_child_autofree(muta)
	Ricettario.http = muta
	var v := _vista("proponi")
	v._campo.text = "ho dei ceci"
	await v.proponi()
	assert_string_contains(_testi(v), "Con quello che mi dici")
	var dopo := _vista("proponi")
	assert_eq(dopo._campo.text, "ho dei ceci")
	assert_string_contains(_testi(dopo), "Con quello che mi dici")
	assert_eq(muta.chiamate, 1, "tornando non si richiede al server")
	Ricettario.http = finta
	dopo.get_script()._ultima = {}


## Il server non risponde: conta le richieste
class RicettarioMuta:
	extends RicettarioRete
	var chiamate := 0

	func richiesta(_url: String, _corpo: Variant = null, _intestazioni: PackedStringArray = [], _attesa: float = 20.0) -> Dictionary:
		chiamate += 1
		await (Engine.get_main_loop() as SceneTree).process_frame
		return {"rete": false, "codice": 0, "dati": null}


func _chat() -> VBoxContainer:
	var c: VBoxContainer = (load("res://ui/chat/chat.tscn") as PackedScene).instantiate()
	c.size = Vector2(360, 100)
	add_child_autofree(c)
	return c


func test_chat_campo_vuoto_tastiera_e_doppio_invio() -> void:
	_con_ricette()
	var finta := Ricettario.http
	var muta := RicettarioMuta.new()  # l'IA c'è ma la risposta tarda, poi la rete cade
	add_child_autofree(muta)
	Ricettario.http = muta
	Ricettario.ia_attiva = true
	var c := _chat()
	c.apri_campo()
	assert_true(c._campo.is_editing(), "«Chiedi alla nonna» apre la tastiera")
	c._campo.text = "   "
	c.chiedi()
	assert_eq(c._messaggi.get_child_count(), 0, "niente domande vuote")
	c._campo.text = "quanto ci vuole per la frisa?"
	c.chiedi()
	c._campo.text = "e le pittule?"
	c.chiedi()  # mentre la prima è ancora in corso
	assert_eq(c._campo.text, "e le pittule?", "la seconda resta nel campo")
	await wait_physics_frames(5)
	assert_eq(c._messaggi.get_child_count(), 2, "una domanda e una risposta")
	assert_false(c._manda.disabled)
	assert_eq(muta.chiamate, 1)
	assert_string_contains(_testi(c), "Dal ricettario")
	assert_string_contains(_testi(c), Risposte.SENZA_RETE)
	Ricettario.http = finta
	Ricettario.ia_attiva = false


func test_chat_risposta_lunga_si_legge_dall_inizio() -> void:
	_con_ricette()
	var c := _chat()
	for q: String in ["ingredienti della zuppa di ceci alla salentina", "che ingredienti servono per l'agnello con patate al forno e che storia ha"]:
		c._campo.text = q
		await c.chiedi()
	c._mostra_storico(true)
	await wait_physics_frames(6)
	var domande: Array = c._messaggi.get_children().filter(func(n: Node) -> bool: return n is Label)
	var ultima: Label = domande[-1]
	assert_almost_eq(float(c._scorre.scroll_vertical), minf(ultima.position.y, c._messaggi.size.y - c._scorre.size.y), 2.0)


func test_chat_scelta_una_ricetta_lo_storico_si_chiude() -> void:
	_con_ricette()
	var c := _chat()
	c._campo.text = "che ricette hai con i ceci?"
	await c.chiedi()
	assert_false(c._riquadro.visible, "la risposta la dice la nonna: lo storico non si apre da sé")
	assert_true(c._proposte.visible, "le ricette nominate si aprono da un tasto")
	c._mostra_storico(true)
	assert_false(c._proposte.visible, "con lo storico aperto non si ripetono")
	var tasto: Button = null
	for b: Button in c._messaggi.find_children("*", "Button", true, false):
		tasto = b
		break
	assert_not_null(tasto, "la risposta propone una ricetta")
	tasto.pressed.emit()
	assert_false(c._riquadro.visible, "aperta la ricetta, lo storico non la copre")


## La scheda della conversazione non resta sopra le altre viste, e finché c'è il fumetto non ripete la stessa frase
func test_chat_cambiando_pagina_si_chiude() -> void:
	_con_ricette()
	var c := _chat()
	c._campo.text = "che ricette hai con i ceci?"
	await c.chiedi()
	Eventi.vista_cambiata.emit(&"quaderno", "")
	assert_false(c._proposte.visible, "le proposte di prima se ne vanno")
	c._mostra_storico(true)
	assert_true(get_tree().has_group(c.FUMETTO_ASPETTA), "con lo storico aperto il fumetto aspetta")
	Eventi.vista_cambiata.emit(&"casa", "")
	assert_false(c._riquadro.visible)
	assert_false(get_tree().has_group(c.FUMETTO_ASPETTA), "e poi torna a parlare")
	c._mostra_storico(true)
	c.visible = false
	assert_false(c._riquadro.visible, "abbassato il foglio, lo storico non resta aperto")


## Telefono girato e tastiera che stringe la pagina: il campo non deve mai uscire dallo schermo
func test_chat_il_campo_resta_sullo_schermo() -> void:
	_con_ricette()
	var movimento := str(Preferenze.scelte.movimento)
	Preferenze.scelte.movimento = "ridotto"
	var prima: Variant = Gioco.interfaccia
	for misura: Vector2i in [Vector2i(844, 390), Vector2i(390, 460), Vector2i(320, 568), Vector2i(390, 844)]:
		Memoria.togli(Pannello.CHIAVE_STATO)
		var finestra := SubViewport.new()
		finestra.size = misura
		add_child_autofree(finestra)
		var ui: Control = (load("res://ui/interfaccia.tscn") as PackedScene).instantiate()
		finestra.add_child(ui)
		ui.apri(&"ricetta", "frisa")
		var corto := Misure.corto(Vector2(misura))
		if not corto:
			ui.pannello.metti_stato(&"pieno", true, false)
		await wait_physics_frames(3)
		var chat: VBoxContainer = ui.pannello.chat
		if corto:
			ui.pannello._apri_chat()
			await wait_physics_frames(2)
		chat._campo.text = "che ingredienti servono e quanto ci vuole in tutto per ciceri e tria?"
		chat.chiedi()
		await wait_physics_frames(6)
		if corto:
			assert_false(chat.is_visible_in_tree(), "girato il telefono la chat si richiude e si legge il fumetto")
			ui.pannello._apri_chat()
			await wait_physics_frames(3)
			assert_false(chat._riquadro.visible, "girato non c'è posto per lo storico")
			assert_false(chat._apri_storico.visible)
		else:
			assert_false(chat._riquadro.visible, "%s: lo storico non si apre da sé" % misura)
			chat._mostra_storico(true)
			await wait_physics_frames(4)
			assert_true(chat._riquadro.visible, "%s: lo storico si vede a richiesta" % misura)
			assert_gt(chat._scorre.size.y, 40.0, "%s" % misura)
		var campo: Rect2 = chat._campo.get_global_rect()
		assert_true(Rect2(Vector2.ZERO, misura).grow(0.5).encloses(campo), "%s: campo %s" % [misura, campo])
		ui.queue_free()
		await wait_physics_frames(2)
	Gioco.interfaccia = prima
	Preferenze.scelte.movimento = movimento
	Memoria.togli(Pannello.CHIAVE_STATO)
