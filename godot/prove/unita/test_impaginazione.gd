extends GutTest
## Niente esce dallo schermo e niente è tagliato: tutte le viste, a tutte le misure, col testo normale e «molto grande».
## Il guasto che qui si chiude: un tasto in una riga fissa, o una parola che non va a capo, allarga il pannello oltre
## lo schermo e si porta dietro tutto il resto (schede, «Chiedi», il passo).

const MISURE: Array[Vector2i] = [Vector2i(320, 568), Vector2i(390, 844), Vector2i(844, 390), Vector2i(820, 1180), Vector2i(1280, 800)]
const DATI := "res://prove/dati/ricettario.json"
const RICETTE_LUNGHE := ["pasticciotto", "gnocchi-salentina"]  ## sette passi con «Lo faccio io» in fondo; il nome più lungo

var _cornice: SubViewportContainer
var _finestra: SubViewport
var _ui: Control
var _scelte: Dictionary
var _prima_nonna: Nonna
var _nonna: Nonna
var _mani: Node
var _account := false
var _redazione := false


## La nonna senza corpo: sa solo dove può andare
class NonnaFinta extends Nonna:
	func luoghi() -> Array[StringName]:
		return [&"tavola", &"focolare", &"forno", &"dispensa", &"sala", &"cantina", &"pozzo", &"orto", &"uliveto", &"belvedere"]

	func vai_a(_dove: StringName, _che_cosa: StringName = &"") -> void:
		pass

	func rifai() -> void:
		pass

	func di(_testo: String, _opzioni: Dictionary = {}) -> void:
		pass

	func pensa(_testo: String = "Fammi pensare") -> void:
		pass

	func vai_stato(_nuovo: StringName, _perche: String = "") -> bool:
		return true

	func saluto_arrivo(_contesto: Dictionary) -> void:
		pass

	func attivita() -> bool:
		return true

	func sta_parlando() -> bool:
		return false

	func salta_battuta() -> void:
		pass

	func mano_destra() -> Vector3:
		return Vector3.ZERO


## Le mani sono del reparto cucina: qui basta che dicano di sì, per avere il terzo tasto in fondo al passo
class ManiFinte extends Node:
	func _init() -> void:
		add_to_group(&"cucina_mani")

	func si_puo(_passo: Dictionary) -> bool:
		return true

	func comincia(_passo: Dictionary, _finito: Callable) -> void:
		pass

	func lascia() -> void:
		pass


func before_all() -> void:
	_scelte = Preferenze.scelte.duplicate()
	Preferenze.scelte.movimento = "ridotto"
	_redazione = Ricettario.redazione
	_account = Ricettario.account
	Ricettario.rete = &"ok"
	Ricettario.usa(JSON.parse_string(FileAccess.get_file_as_string(DATI)))
	Ricettario.redazione = true  # i tasti in più di chi cura le ricette
	_prima_nonna = Gioco.nonna
	_nonna = NonnaFinta.new()
	Gioco.nonna = _nonna


func after_all() -> void:
	Preferenze.scelte.clear()
	Preferenze.scelte.merge(_scelte)
	Ricettario.usa({})
	Ricettario.rete = &"attesa"
	Ricettario.redazione = _redazione
	Ricettario.account = _account
	Gioco.nonna = _prima_nonna
	_nonna.free()
	for r: String in RICETTE_LUNGHE:
		Memoria.togli("nn-cucina-" + r)
	for k: String in [Pannello.CHIAVE_STATO, Pannello.CHIAVE_LARGHEZZA]:
		Memoria.togli(k)


func before_each() -> void:
	_mani = ManiFinte.new()
	add_child_autofree(_mani)


func after_each() -> void:
	Misure.tastiera_finta = -1.0
	_con_la_tacca("")
	if is_instance_valid(_cornice):
		_cornice.queue_free()


func _apri_a(misura: Vector2i) -> void:
	Memoria.togli(Pannello.CHIAVE_STATO)
	Memoria.togli(Pannello.CHIAVE_LARGHEZZA)
	_finestra = SubViewport.new()
	_finestra.size = misura
	_finestra.gui_embed_subwindows = true
	_cornice = SubViewportContainer.new()  # il piatto a fine ricetta chiede dove sta sullo schermo
	add_child(_cornice)
	_cornice.add_child(_finestra)
	_ui = (load("res://ui/interfaccia.tscn") as PackedScene).instantiate()
	_finestra.add_child(_ui)
	await wait_process_frames(2)
	_ui.barra.casa.visible = true  # nel sito c'è anche «Torna a tornil»: la riga più affollata
	_ui.barra.aggiorna()
	await wait_process_frames(2)


func _chiudi() -> void:
	_cornice.queue_free()
	await wait_process_frames(2)


func _tutti(n: Node, l: Array[Control]) -> Array[Control]:
	for f in n.get_children(true):
		if f is Control and not f.is_queued_for_deletion():
			l.append(f)
		_tutti(f, l)
	return l


func _scorrimento_di(c: Control) -> ScrollContainer:
	var p := c.get_parent()
	while p:
		if p is ScrollContainer:
			return p
		p = p.get_parent()
	return null


func _nome(c: Control) -> String:
	var t := str(c.get("text")) if c.get("text") != null else ""
	var chi := c.get_class() if c.get_script() == null else str((c.get_script() as Script).resource_path.get_file())
	return "%s «%s» %s" % [chi, t.left(30).replace("\n", " "), c.get_global_rect()]


## La parola più lunga di un testo che va a capo: se non ci sta, il motore la spezza a metà
func _parola(c: Control, testo: String) -> float:
	var font := c.get_theme_font(&"font")
	var corpo := c.get_theme_font_size(&"font_size")
	var massimo := 0.0
	for p in testo.replace("\n", " ").split(" ", false):
		massimo = maxf(massimo, font.get_string_size(p, HORIZONTAL_ALIGNMENT_LEFT, -1, corpo).x)
	return massimo


func _tagliato(c: Control) -> bool:
	if c is Label and c.text != "":
		var l := c as Label
		if l.autowrap_mode == TextServer.AUTOWRAP_OFF:
			var w := l.get_theme_font(&"font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size(&"font_size")).x
			return l.size.x < w - 1.0 and l.text_overrun_behavior == TextServer.OVERRUN_NO_TRIMMING
		if l.max_lines_visible >= 0:
			return l.get_line_count() > l.max_lines_visible
		return l.get_visible_line_count() < l.get_line_count() or l.size.x < _parola(l, l.text) - 1.0
	if c is Button and c.text != "":
		var b := c as Button
		if b.text_overrun_behavior != TextServer.OVERRUN_NO_TRIMMING:
			return false  # i puntini voluti (il brano sul tasto dei suoni, le quattro schede)
		if b.autowrap_mode != TextServer.AUTOWRAP_OFF:
			return b.size.x < _parola(b, b.text) - 1.0
		var serve := b.get_theme_font(&"font").get_multiline_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, b.get_theme_font_size(&"font_size")).x
		return b.size.x < serve - 0.5
	return false


## Tutto ciò che si vede adesso: dentro lo schermo (o raggiungibile scorrendo) e con le parole intere
func _guai(dove: String) -> Array[String]:
	var guai: Array[String] = []
	var schermo := Rect2(Vector2.ZERO, _finestra.size).grow(0.5)
	var p: Pannello = _ui.pannello
	if p.visible:
		var r := p.get_global_rect()
		var voluta := float(_finestra.size.x)
		if p.largo():
			voluta = clampf(p.larghezza, 320.0, maxf(320.0, minf(960.0, _finestra.size.x * 0.65)))
		if r.size.x > voluta + 0.5 or not schermo.encloses(r):
			guai.append("%s: pannello %s (largo al più %d)" % [dove, r, voluta])
		var dentro := p.scorri.get_child_count() > 0 and p.scorri.is_visible_in_tree()
		if dentro and (p.scorri.get_child(0) as Control).get_combined_minimum_size().x > p.scorri.size.x + 0.5:
			guai.append("%s: la vista chiede più larghezza di quella che c'è" % dove)
		if p.scorri.is_visible_in_tree() and p.scorri.size.y < 60.0:
			guai.append("%s: la lista è schiacciata a %d punti" % [dove, p.scorri.size.y])
	for c in _tutti(_ui, []):
		if not c.is_visible_in_tree() or c is ScrollBar or not c.get_global_rect().has_area():
			continue
		var r := c.get_global_rect()
		var scorri := _scorrimento_di(c)
		var fuori := false
		if scorri and scorri.horizontal_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED and scorri != p.scorri:
			pass  # la riga che scorre di lato si raggiunge col dito
		elif scorri:
			var s := scorri.get_global_rect()
			fuori = r.position.x < s.position.x - 0.5 or r.end.x > s.end.x + 0.5
		else:
			fuori = not schermo.encloses(r)
		if fuori:
			guai.append("%s: fuori %s" % [dove, _nome(c)])
		if _tagliato(c):
			guai.append("%s: tagliato %s" % [dove, _nome(c)])
	return guai


## Ogni voce: [nome, che cosa aprire]
func _pagine() -> Array:
	var l: Array = []
	for v: StringName in [&"casa", &"archivio", &"quaderno", &"proponi", &"mappa", &"impostazioni"]:
		l.append([String(v), func() -> void: _ui.apri(v)])
	for slug: String in RICETTE_LUNGHE:
		l.append(["ricetta " + slug, func() -> void: _ui.apri(&"ricetta", slug)])
		var passi: int = (Ricettario.ricetta(slug).passi as Array).size()
		for n in passi:
			l.append(["cucina %s passo %d" % [slug, n + 1], _cucina.bind(slug, n)])
		l.append(["fine " + slug, func() -> void: _ui.apri(&"fine", slug)])
	return l


func _cucina(slug: String, passo: int) -> void:
	if _ui.vista() != &"cucina" or _ui.slug() != slug:
		Memoria.togli("nn-cucina-" + slug)
		_ui.apri(&"cucina", slug)
	_ui.nodo_vista().vai_al_passo(passo)


## La domanda alla nonna con la risposta aperta nello storico
func _rispondi() -> bool:
	var chat: Control = _ui.pannello.chat
	if chat == null or not chat.is_visible_in_tree():
		return false
	chat.call("_messaggio", Pezzi.testo("Tu: come si fa la frisa con i pomodori e le altre verdure dell'orto?", &"Muto"))
	chat.call("_risposta", {"testo": "Nel ricettario trovo: Frisa salentina. Bagna le friselle quel tanto che basta, poi pomodori, olio, sale e origano.", "ia": true, "ricette": ["frisa", "gnocchi-salentina"]})
	if not Misure.corto(_finestra.size):
		chat.call("_mostra_storico", true)
	return true


func _giro(misura: Vector2i, grandezza: String) -> void:
	Preferenze.scelte.testo = grandezza
	await _apri_a(misura)
	var guai: Array[String] = []
	var stati: Array[StringName] = [&"ridotto", &"pieno"]
	if _ui.pannello.largo():
		stati = [&"ridotto"]
	for pagina: Array in _pagine():
		(pagina[1] as Callable).call()
		for stato in stati:
			_ui.pannello.metti_stato(stato, true)
			await wait_process_frames(4)
			guai.append_array(_guai("%s (%s)" % [pagina[0], stato]))
	if _ui.pannello.largo():  # la colonna stretta al minimo
		_ui.pannello.imposta_larghezza(320.0, true)
		for pagina: Array in _pagine():
			(pagina[1] as Callable).call()
			await wait_process_frames(4)
			guai.append_array(_guai("%s (colonna 320)" % pagina[0]))
	# la risposta della nonna aperta, e con quella i pezzi che stanno sopra tutto
	_ui.apri(&"impostazioni")
	_ui.pannello.metti_stato(&"pieno", true)
	if _ui.pannello.largo() and misura.y < Misure.CORTO:
		_ui.pannello.call("_apri_chat")
	await wait_process_frames(4)
	if _rispondi():
		await wait_process_frames(6)
		guai.append_array(_guai("risposta aperta"))
		_ui.pannello.chat.call("_mostra_storico", false)
		await wait_process_frames(4)
		guai.append_array(_guai("risposta chiusa"))
	for stato in stati:
		_ui.apri(&"casa")
		_ui.pannello.metti_stato(stato, true)
		Eventi.battuta.emit("Buonasera! Si cena tardi qui, abbiamo tutto il tempo di fare le cose per bene, senza fretta.", 1, 3)
		await wait_process_frames(6)
		guai.append_array(_guai("fumetto (%s)" % stato))
	_ui.barra.luoghi.pressed.emit()
	await wait_process_frames(4)
	guai.append_array(_guai("menu dei luoghi"))
	_ui.chiudi_sopra()
	await wait_process_frames(2)
	_ui.comandi()
	await wait_process_frames(6)
	guai.append_array(_guai("come si gioca"))
	_ui.chiudi_sopra()
	await wait_process_frames(2)
	var c := Pezzi.conferma("Vuoi cancellare questa nota del quaderno? Non si può riprendere.", "Cancella la nota", func() -> void: pass, "Tienila")
	await wait_process_frames(4)
	guai.append_array(_guai("conferma"))
	c.chiudi()
	for g in guai:  # l'elenco intero: nel messaggio di GUT sarebbe troncato
		print("GUAIO %s %s | %s" % [misura, grandezza, g])
	assert_eq(guai.size(), 0, "%s testo %s: vedi le righe GUAIO" % [misura, grandezza])
	await _chiudi()


func test_320x568_normale() -> void:
	await _giro(MISURE[0], "normale")


func test_320x568_molto_grande() -> void:
	await _giro(MISURE[0], "molto")


func test_390x844_normale() -> void:
	await _giro(MISURE[1], "normale")


func test_390x844_molto_grande() -> void:
	await _giro(MISURE[1], "molto")


func test_844x390_normale() -> void:
	await _giro(MISURE[2], "normale")


func test_844x390_molto_grande() -> void:
	await _giro(MISURE[2], "molto")


func test_820x1180_normale() -> void:
	await _giro(MISURE[3], "normale")


func test_820x1180_molto_grande() -> void:
	await _giro(MISURE[3], "molto")


func test_1280x800_normale() -> void:
	await _giro(MISURE[4], "normale")


func test_1280x800_molto_grande() -> void:
	await _giro(MISURE[4], "molto")


# --- un difetto, una prova

func _tasto(codice: Key) -> void:
	for giu: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = codice
		e.physical_keycode = codice
		e.pressed = giu
		_finestra.push_input(e, true)


func _clic(p: Vector2, fino_a: Vector2 = Vector2.INF) -> void:
	var giu := InputEventMouseButton.new()
	giu.button_index = MOUSE_BUTTON_LEFT
	giu.pressed = true
	giu.position = p
	giu.global_position = p
	_finestra.push_input(giu, true)
	await wait_process_frames(1)
	if fino_a != Vector2.INF:
		var m := InputEventMouseMotion.new()
		m.position = fino_a
		m.global_position = fino_a
		m.button_mask = MOUSE_BUTTON_MASK_LEFT
		_finestra.push_input(m, true)
		await wait_process_frames(1)
	var su := InputEventMouseButton.new()
	su.button_index = MOUSE_BUTTON_LEFT
	su.position = p if fino_a == Vector2.INF else fino_a
	su.global_position = su.position
	_finestra.push_input(su, true)
	await wait_process_frames(2)


func _tasto_di(nome: String) -> Button:
	for c in _tutti(_ui, []):
		if c is Button and c.is_visible_in_tree() and (str(c.text) == nome or c.accessibility_name == nome):
			return c
	return null


func _con_la_tacca(valore: String) -> void:
	Avvio.parametro("tacca")  # legge la riga di comando, se non l'ha già fatto
	if valore == "":
		Avvio._letti.erase("tacca")
	else:
		Avvio._letti["tacca"] = valore


## La radice: nemmeno una vista con dentro qualcosa di rigido e larghissimo porta il pannello fuori dallo schermo
func test_una_riga_troppo_larga_non_allarga_il_pannello() -> void:
	Preferenze.scelte.testo = "normale"
	for m: Vector2i in [Vector2i(320, 568), Vector2i(844, 390)]:
		await _apri_a(m)
		var prima: Rect2 = _ui.pannello.get_global_rect()
		var rigida := Control.new()
		rigida.custom_minimum_size = Vector2(900, 20)
		_ui.nodo_vista().add_child(rigida)
		await wait_process_frames(4)
		assert_eq(_ui.pannello.get_global_rect().size.x, prima.size.x, "%s: il pannello resta largo com'era" % m)
		assert_eq(_ui.pannello.get_global_rect().position.x, prima.position.x)
		await _chiudi()


## IP-I1: la grandezza del testo cambiata col fumetto dentro il pannello
func test_cambiare_grandezza_col_fumetto_nel_pannello() -> void:
	Preferenze.scelte.testo = "normale"
	await _apri_a(Vector2i(390, 844))
	_ui.pannello.metti_stato(&"pieno", true)
	_ui.apri(&"impostazioni")
	Eventi.battuta.emit("Nel ricettario trovo: Frisa salentina.", 1, 1)
	await wait_process_frames(6)
	assert_eq(_ui.fumetto.get_parent(), _ui.pannello.posto_fumetto, "il fumetto è nel pannello")
	Preferenze.scelte.testo = "molto"
	_ui.disponi()
	await wait_process_frames(8)
	assert_lte(_ui.pannello.size.x, 390.0, "il pannello non si allarga")
	# IPAD-14: tornando a «Normale» i nomi dei brani tornano su una riga
	_ui.nodo_vista().ridisegna()
	await wait_process_frames(6)
	Preferenze.scelte.testo = "normale"
	_ui.disponi()
	_ui.nodo_vista().ridisegna()
	await wait_process_frames(6)
	_tasto_di("Scegli il brano").pressed.emit()  # l'elenco dei brani di solito è chiuso
	await wait_process_frames(3)
	assert_lt(_tasto_di("Segue l'ora").size.y, 50.0, "i tasti dei brani non restano stretti su più righe")
	assert_lt(_tasto_di("Tarantella con zampogna (1917)").size.y, 50.0)
	_tasto_di("Scegli il brano").pressed.emit()  # richiuso: lo stato resta per le prove dopo


## IM-I7, IP-I5, IM-I8, IP-I8: con la tacca di lato e la barra di casa, niente di ciò che galleggia ci finisce sotto
func test_la_tacca_e_la_barra_di_casa() -> void:
	Preferenze.scelte.testo = "normale"
	_con_la_tacca("0,21,47,47")
	await _apri_a(Vector2i(844, 390))
	var sano := Rect2(47, 0, 844 - 94, 390 - 21).grow(0.5)
	for stato: StringName in [&"ridotto", &"linea"]:
		_ui.pannello.metti_stato(stato, true)
		Eventi.battuta.emit("Buonasera! Si cena tardi qui, abbiamo tutto il tempo.", 1, 2)
		await wait_process_frames(6)
		assert_true(sano.encloses(_ui.fumetto.get_global_rect()), "fumetto %s: %s" % [stato, _ui.fumetto.get_global_rect()])
	var invito := InvitoVoce.new()
	_ui._scena.add_child(invito)
	_ui._invito = invito
	_ui._posa_invito()
	await wait_process_frames(4)
	_ui._posa_invito()
	assert_true(sano.encloses(invito.get_global_rect()), "invito alla voce: %s" % invito.get_global_rect())
	invito.queue_free()
	_ui.barra.luoghi.pressed.emit()
	await wait_process_frames(4)
	var menu: MenuLuoghi = get_tree().get_first_node_in_group(&"sopra_tutto")
	assert_true(sano.encloses(menu._carta.get_global_rect()), "menu dei luoghi: %s" % menu._carta.get_global_rect())
	menu.chiudi()
	_con_la_tacca("")


## IM-I12: sul telefono piccolo, col testo grande, il fumetto non scende sul pannello e sulla lineetta
func test_il_fumetto_non_scende_sul_pannello() -> void:
	var lungo := "Il caffè leccese si fa col ghiaccio e il latte di mandorla, mi raccomando, piano piano."
	for grande: String in ["normale", "molto"]:
		Preferenze.scelte.testo = grande
		await _apri_a(Vector2i(320, 568))
		Eventi.battuta.emit(lungo, 1, 3)
		_ui.fumetto.segna_ia(true)
		await wait_process_frames(20)
		assert_lte(_ui.fumetto.get_global_rect().end.y, _ui.pannello.position.y, "%s: %s" % [grande, _ui.fumetto.get_global_rect()])
		await _chiudi()
	Preferenze.scelte.testo = "normale"


## IP-I12: la lineetta sporge poco sulla scena, sennò toccando la nonna si apre il pannello
func test_la_lineetta_sporge_poco() -> void:
	await _apri_a(Vector2i(390, 844))
	var p: Pannello = _ui.pannello
	assert_gte(p.maniglia.position.y, p.position.y - 12.5)
	assert_gte(p.maniglia.size.y, 44.0)


## BR-09: col viso grande sullo schermo (camera vicina) il fumetto gli gira intorno lo stesso
func test_il_fumetto_non_copre_il_viso_da_vicino() -> void:
	var limiti := Rect2(8, 60, 800, 600)
	var testa := Vector2(400, 250)
	var faccia := Fumetto.viso(testa, 256.0, 220.0)
	assert_gt(faccia.size.x, 150.0, "il viso vicino è grande")
	for misura: Vector2 in [Vector2(240, 100), Vector2(300, 220)]:
		var r := Rect2(Fumetto.posizione(limiti, misura, testa, Rect2(), [], 256.0, 220.0), misura)
		assert_false(r.intersects(faccia), "%s copre %s" % [r, faccia])


## BR-01: aperta la tastiera del telefono, il campo in cui si scrive resta sopra di lei
func test_la_tastiera_non_copre_i_campi() -> void:
	Preferenze.scelte.testo = "normale"
	for caso: Array in [[Vector2i(390, 844), 336.0], [Vector2i(844, 390), 200.0], [Vector2i(1180, 820), 360.0]]:
		var m: Vector2i = caso[0]
		var alta: float = caso[1]
		await _apri_a(m)
		_ui.pannello.metti_stato(&"pieno", true)
		# la ricerca nel ricettario, in mezzo alla pagina
		_ui.apri(&"archivio")
		await wait_process_frames(4)
		var campi: Array[Node] = _ui.nodo_vista().find_children("*", "LineEdit", true, false)
		var campo: LineEdit = campi[0]
		Misure.tastiera_finta = alta
		campo.grab_focus()
		await wait_process_frames(8)
		assert_lte(campo.get_global_rect().end.y, m.y - alta + 0.5, "%s: la ricerca %s" % [m, campo.get_global_rect()])
		campo.release_focus()
		Misure.tastiera_finta = 0.0
		await wait_process_frames(6)
		assert_gt(_ui.pannello.position.y + _ui.pannello.size.y, m.y - 40.0, "%s: richiusa la tastiera il pannello torna giù" % m)
		# «Chiedi alla nonna», in fondo al pannello
		if m.y < 500:
			_ui.pannello._apri_chat()
			await wait_process_frames(4)
		Misure.tastiera_finta = alta
		_ui.pannello.chat.apri_campo()
		await wait_process_frames(8)
		var domanda: LineEdit = _ui.pannello.chat._campo
		assert_true(domanda.is_visible_in_tree(), "%s: il campo resta in vista" % m)
		assert_lte(domanda.get_global_rect().end.y, m.y - alta + 0.5, "%s: «Chiedi alla nonna» %s" % [m, domanda.get_global_rect()])
		assert_gte(domanda.get_global_rect().position.y, 0.0)
		Misure.tastiera_finta = -1.0
		await _chiudi()


## G01: ritoccare la scheda già aperta non la spegne
func test_la_scheda_aperta_resta_accesa() -> void:
	await _apri_a(Vector2i(390, 844))
	_ui.apri(&"archivio")
	await wait_process_frames(3)
	var scheda: Button = _ui.pannello.scheda(&"archivio")
	await _clic(scheda.get_global_rect().get_center())
	assert_true(scheda.button_pressed)


## IPAD-15, IP-I11, G04: cambiando pagina la conversazione si richiude
func test_la_conversazione_si_chiude_cambiando_pagina() -> void:
	await _apri_a(Vector2i(1280, 800))
	assert_true(_rispondi(), "c'è la chat")
	await wait_process_frames(4)
	assert_true(_ui.pannello.chat._riquadro.visible)
	_ui.apri(&"impostazioni")
	await wait_process_frames(3)
	assert_false(_ui.pannello.chat._riquadro.visible)


## MAC-14, G05: con la tastiera il comando scelto non resta sotto la sfumatura in fondo alla lista
func test_il_fuoco_non_resta_sotto_la_sfumatura() -> void:
	Preferenze.scelte.testo = "normale"
	await _apri_a(Vector2i(1280, 800))
	_ui.apri(&"impostazioni")
	await wait_process_frames(4)
	var scorri: Scorri = _ui.pannello.scorri
	var cursori: Array[Node] = _ui.nodo_vista().find_children("*", "HSlider", true, false)
	for c: Control in cursori:
		c.grab_focus()
		await wait_process_frames(3)
		var fondo := scorri.get_global_rect().end.y - scorri.margine_sotto
		assert_lte(c.get_global_rect().end.y, fondo + 1.0, "%s sotto la sfumatura" % c.accessibility_name)


## MAC-01: cambiando passo da tastiera il fuoco resta in cucina
func test_in_cucina_il_fuoco_resta_dopo_il_cambio_di_passo() -> void:
	Preferenze.scelte.testo = "normale"
	await _apri_a(Vector2i(1280, 800))
	_cucina("gnocchi-salentina", 0)
	await wait_process_frames(4)
	_tasto_di("Avanti").grab_focus()
	for attesi: String in ["Avanti", "Avanti", "Servi in tavola"]:
		_tasto(KEY_ENTER)
		await wait_process_frames(4)
		var f := _finestra.gui_get_focus_owner()
		assert_not_null(f, "il fuoco c'è ancora")
		assert_eq(str(f.get("text")), attesi)


## MAC-02: il cursore scelto da tastiera si ridisegna con il suo anello (il motore non lo fa da sé)
func test_il_cursore_ha_il_disegno_del_fuoco() -> void:
	await _apri_a(Vector2i(1280, 800))
	_ui.apri(&"impostazioni")
	await wait_process_frames(4)
	var cursori: Array = _ui.pannello.find_children("*", "HSlider", true, false)
	assert_gt(cursori.size(), 0, "nelle impostazioni ci sono i cursori")
	for c: HSlider in cursori:
		assert_gt(c.draw.get_connections().size(), 0, "%s: nessuno disegna l'anello" % c.accessibility_name)
		assert_false(c.get_theme_stylebox(&"focus") is StyleBoxEmpty)


## MAC-03: nel menu dei luoghi anche le frecce restano dentro
func test_le_frecce_restano_nel_menu_dei_luoghi() -> void:
	await _apri_a(Vector2i(1280, 800))
	_ui.barra.luoghi.pressed.emit()
	await wait_process_frames(4)
	var menu: MenuLuoghi = get_tree().get_first_node_in_group(&"sopra_tutto")
	for codice: Key in [KEY_DOWN, KEY_RIGHT, KEY_RIGHT, KEY_UP, KEY_LEFT, KEY_TAB, KEY_TAB]:
		for i in 7:
			_tasto(codice)
			await wait_process_frames(1)
			var f := _finestra.gui_get_focus_owner()
			assert_true(f != null and menu.is_ancestor_of(f), "col tasto %s si è usciti dal menu" % OS.get_keycode_string(codice))
	menu.chiudi()


## MAC-13: dal campo di ricerca un Esc esce, il secondo chiude il pannello
func test_esc_dal_campo_di_ricerca() -> void:
	await _apri_a(Vector2i(1280, 800))
	_ui.apri(&"archivio")
	await wait_process_frames(4)
	var campo: LineEdit = _ui.nodo_vista().find_children("*", "LineEdit", true, false)[0]
	await _clic(campo.get_global_rect().get_center())
	assert_eq(_finestra.gui_get_focus_owner(), campo as Control)
	_tasto(KEY_ESCAPE)
	await wait_process_frames(2)
	assert_null(_finestra.gui_get_focus_owner(), "il primo esce dal campo")
	_tasto(KEY_ESCAPE)
	await wait_process_frames(2)
	assert_eq(_ui.pannello.stato, &"linea", "il secondo chiude il pannello")


## IM-I5, MAC-16, IPAD-17, IP-I9: il bordo non ruba i tasti, e dopo il trascinamento non resta l'anello
func test_il_bordo_e_la_lineetta() -> void:
	await _apri_a(Vector2i(1280, 800))
	var bordo: Bordo = _ui.pannello.bordo
	_ui.apri(&"casa")
	await wait_process_frames(4)
	for c in _tutti(_ui.pannello, []):
		if (c is BaseButton or c is LineEdit) and c.is_visible_in_tree():
			assert_false(bordo.get_global_rect().grow(-0.5).intersects(c.get_global_rect()), "il bordo copre %s" % _nome(c))
	var centro := bordo.get_global_rect().get_center()
	await _clic(centro, centro + Vector2(-40, 0))
	assert_false(bordo.has_focus(true), "niente anello dopo il mouse")
	await _chiudi()
	await _apri_a(Vector2i(390, 844))
	await _clic(_ui.pannello.maniglia.get_global_rect().get_center())
	assert_false(_ui.pannello.maniglia.has_focus(true), "niente anello sulla lineetta dopo il tocco")


## IP-I4: girato il telefono nel ricettario si arriva alle schede
func test_girato_nel_ricettario_si_vede_una_scheda() -> void:
	Preferenze.scelte.testo = "normale"
	await _apri_a(Vector2i(844, 390))
	_ui.apri(&"archivio")
	await wait_process_frames(6)
	var scorri: Scorri = _ui.pannello.scorri
	var carte: Array = _tutti(_ui.nodo_vista(), []).filter(func(c: Control) -> bool:
		return c is PanelContainer and c.theme_type_variation == &"Carta" and c.is_visible_in_tree() and c.size.y > 0)
	assert_gt(scorri.size.y, 220.0, "la lista prende quasi tutto il pannello")
	assert_gt(carte.size(), 0)
	if not carte.is_empty():
		assert_lt((carte[0] as Control).get_global_rect().position.y, scorri.get_global_rect().end.y - 40.0, "la prima scheda si vede")


## Collaudo iphone2 P7: con la tacca e la barra di casa restano 300 punti di pannello. Si vedono il nome della prima
## scheda, e nella ricetta il suo nome invece del solo disegno
func test_girato_con_la_tacca_si_leggono_i_nomi() -> void:
	Preferenze.scelte.testo = "normale"
	_con_la_tacca("0,21,47,47")
	await _apri_a(Vector2i(844, 390))
	_ui.apri(&"archivio")
	await wait_process_frames(6)
	var scorri: Scorri = _ui.pannello.scorri
	var fondo := scorri.get_global_rect().end.y
	var carte: Array = _tutti(_ui.nodo_vista(), []).filter(func(c: Control) -> bool:
		return c is PanelContainer and c.theme_type_variation == &"Carta" and c.is_visible_in_tree() and c.size.y > 0)
	assert_gt(carte.size(), 0)
	if not carte.is_empty():
		var scritte: Array = _tutti(carte[0], []).filter(func(c: Control) -> bool: return c is Label and c.is_visible_in_tree() and c.text != "")
		assert_lt((scritte[0] as Control).get_global_rect().end.y, fondo, "il nome della prima scheda: «%s»" % scritte[0].text)
	_ui.apri(&"ricetta", "pasticciotto")
	await wait_process_frames(6)
	assert_false((_ui.pannello.scheda(&"casa").get_parent() as Control).is_visible_in_tree(), "le schede lasciano il posto")
	var nome: Label = _ui.pannello.testata.titolo
	assert_eq(nome.text, str(Ricettario.ricetta("pasticciotto").titolo), "il nome sta nella testata")
	assert_true(nome.is_visible_in_tree(), "il nome della ricetta si vede subito")
	_ui.apri(&"casa")
	await wait_process_frames(4)
	assert_true((_ui.pannello.scheda(&"casa").get_parent() as Control).is_visible_in_tree(), "tornati, le schede ci sono")
	_con_la_tacca("")


## MAC-05, IP-I6, BR-02: la nonna che arriva dopo la pagina
func test_la_nonna_arriva_dopo() -> void:
	var nonna := Gioco.nonna
	Gioco.nonna = null
	await _apri_a(Vector2i(390, 844))
	assert_null(_tasto_di("Belvedere"), "senza nonna non c'è dove mandarla")
	Gioco.nonna = nonna
	Eventi.mondo_pronto.emit()
	await wait_process_frames(6)
	assert_not_null(_tasto_di("Belvedere"), "arrivata la nonna la Casa dice dove va")
	_cucina("gnocchi-salentina", 2)
	await wait_process_frames(4)
	var passi: Array[int] = []
	var senti := func(_s: String, i: int, _p: Dictionary) -> void: passi.append(i)
	Eventi.passo_ricetta.connect(senti)
	Eventi.mondo_pronto.emit()
	await wait_process_frames(4)
	Eventi.passo_ricetta.disconnect(senti)
	assert_eq(passi, [2] as Array[int], "in cucina le si ridice il passo")


## BR-08: tolto il velo della pagina prima della masseria, le ricette si vedono subito
func test_l_ingresso_lascia_leggere_se_si_toglie_il_velo() -> void:
	await _apri_a(Vector2i(390, 844))
	var velati: Array[CanvasItem] = [_ui.pannello]
	var i := Ingresso.new(velati)
	i.velo_tolto = func() -> bool: return true
	_ui.add_child(i)
	await wait_seconds(Ingresso.SFUMA + 0.3)
	assert_false(is_instance_valid(i))
	assert_eq(_ui.pannello.modulate.a, 1.0)


func test_il_campo_toccato_col_dito_va_in_vista() -> void:
	var s := Scorri.new()
	s.size = Vector2(200, 100)
	add_child_autofree(s)
	var colonna := VBoxContainer.new()
	colonna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.add_child(colonna)
	var sopra := Control.new()
	sopra.custom_minimum_size.y = 300
	colonna.add_child(sopra)
	var campo := LineEdit.new()
	colonna.add_child(campo)
	await wait_process_frames(3)
	campo.grab_focus(true)  # come col dito: fuoco senza anello
	s.porta_in_vista(campo)
	assert_gt(s.scroll_vertical, 0, "si vede dove si scrive")


## A 390×664 (iPhone con le barre di Safari) il foglio si alzava e si abbassava senza fine in fondo a una ricetta e il
## gioco crollava: l'altezza deve essere la stessa con e senza la sfumatura
func test_il_foglio_resta_fermo_in_fondo_alla_ricetta() -> void:
	for misura: Vector2i in [Vector2i(390, 664), Vector2i(360, 640), Vector2i(320, 568)]:
		await _apri_a(misura)
		_ui.apri(&"ricetta", "pasticciotto")
		_ui.pannello.metti_stato(&"ridotto", true)
		await wait_process_frames(4)
		var s: ScrollContainer = _ui.pannello.scorri
		for dove: int in [900, 1500]:
			s.scroll_vertical = dove
			await wait_process_frames(2)
		var alto: float = _ui.pannello.size.y
		s.scroll_vertical = 99999
		await wait_process_frames(3)
		assert_gt(s.scroll_vertical, 1500, "la ricetta scorre fino in fondo %s" % misura)
		assert_almost_eq(_ui.pannello.size.y as float, alto, 0.5, "il foglio non si muove %s" % misura)
		await _chiudi()
