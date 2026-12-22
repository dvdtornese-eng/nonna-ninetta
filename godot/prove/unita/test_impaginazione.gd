extends GutTest
## Niente esce dallo schermo e niente è tagliato: tutte le viste, a tutte le misure, col testo normale e «molto grande».
## Il guasto che qui si chiude: un tasto in una riga fissa, o una parola che non va a capo, allarga il pannello oltre
## lo schermo e si porta dietro tutto il resto (schede, «Chiedi», il passo).

const MISURE: Array[Vector2i] = [Vector2i(320, 568), Vector2i(390, 844), Vector2i(844, 390), Vector2i(820, 1180), Vector2i(1280, 800)]
const DATI := "res://prove/dati/ricettario.json"
const RICETTE_LUNGHE := ["pasticciotto", "gnocchi-salentina"]  ## sette passi con «Lo faccio io» in fondo; il nome più lungo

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


func _apri_a(misura: Vector2i) -> void:
	Memoria.togli(Pannello.CHIAVE_STATO)
	Memoria.togli(Pannello.CHIAVE_LARGHEZZA)
	_finestra = SubViewport.new()
	_finestra.size = misura
	_finestra.gui_embed_subwindows = true
	add_child(_finestra)
	_ui = (load("res://ui/interfaccia.tscn") as PackedScene).instantiate()
	_finestra.add_child(_ui)
	await wait_process_frames(2)
	_ui.barra.casa.visible = true  # nel sito c'è anche «Torna a tornil»: la riga più affollata
	_ui.barra.aggiorna()
	await wait_process_frames(2)


func _chiudi() -> void:
	_finestra.queue_free()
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
