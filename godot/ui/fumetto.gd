class_name Fumetto
extends VBoxContainer
## Il fumetto della nonna: sopra la testa, a pagine n/N, con le lettere che compaiono, «Avanti» e «Fammi pensare».
## La nonna decide le pagine (Eventi.battuta); qui si disegnano. Non esce dallo schermo e non va sotto il pannello.

const LETTERE := 36.0  ## al secondo, come nel gioco di prima
const SILENZIO := 7.0  ## secondi dopo cui sparisce se la nonna non parla
const LARGO_MASSIMO := 340.0

var _carta: PanelContainer
var _nome: Label
var _pagina: Label
var _testo: Label
var _avanti: Button
var _coda: Coda

var _lettere := 0.0
var _scrive := false
var _pensa := false
var _muto := 0.0  ## da quanto non parla
var _limiti := Rect2(0, 0, 390, 400)
var _dentro := false  ## sta dentro il foglio a schermo pieno
var _punti := 0.0


func _init() -> void:
	add_theme_constant_override(&"separation", -1)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_carta = PanelContainer.new()
	_carta.theme_type_variation = &"Fumetto"
	_carta.mouse_filter = Control.MOUSE_FILTER_PASS
	_carta.gui_input.connect(_tocco)
	add_child(_carta)
	var c := VBoxContainer.new()
	c.add_theme_constant_override(&"separation", 0)
	_carta.add_child(c)
	_nome = Pezzi.testo("Nonna Ninetta", &"Sopra")
	c.add_child(_nome)
	_testo = Pezzi.testo("", &"Mano")
	_testo.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING  # le righe non si muovono mentre scrive
	c.add_child(_testo)
	var piede := HBoxContainer.new()
	c.add_child(piede)
	_pagina = Pezzi.testo("", &"Piccolo")
	_pagina.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	piede.add_child(_pagina)
	_avanti = Pezzi.bottone("Avanti", avanti, &"Link", &"avanti")
	_avanti.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_avanti.accessibility_name = "Avanti: la nonna continua a parlare"
	piede.add_child(_avanti)
	_coda = Coda.new()
	add_child(_coda)
	visible = false
	set_process(false)


func _ready() -> void:
	Eventi.battuta.connect(_battuta)
	Eventi.pensa.connect(_pensiero)
	Eventi.discorso_finito.connect(func() -> void: _muto = 0.0)


func attivo() -> bool:
	return visible


func testo_intero() -> String:
	return _testo.text


func _battuta(testo: String, indice: int, totale: int) -> void:
	_pensa = false
	_testo.text = testo
	_pagina.text = "%d/%d" % [indice + 1, totale] if totale > 1 else ""
	_lettere = testo.length() if Preferenze.calmo() else 0.0
	_scrive = not Preferenze.calmo()
	_testo.visible_characters = -1 if Preferenze.calmo() else 0
	_avanti.visible = true
	_mostra()
	Ponte.annuncia(testo)  # al lettore di schermo la frase intera, non le lettere


func _pensiero(testo: String) -> void:
	_pensa = true
	_scrive = false
	_testo.text = testo
	_testo.visible_characters = -1
	_pagina.text = ""
	_avanti.visible = false
	_mostra()
	Ponte.annuncia(testo)


func _mostra() -> void:
	_muto = 0.0
	var era := visible
	visible = true
	set_process(true)
	_misura()
	if not era:
		_posa(1.0)
		modulate.a = 1.0
		if not Preferenze.calmo():
			modulate.a = 0.0
			create_tween().tween_property(self, ^"modulate:a", 1.0, 0.16)


func nascondi() -> void:
	visible = false
	set_process(false)


## «Avanti»: prima finisce la riga, poi la nonna passa alla pagina dopo
func avanti() -> void:
	if _pensa:
		return
	var scriveva := _scrive
	if scriveva:
		_scrive = false
		_testo.visible_characters = -1
	if Gioco.nonna:
		Gioco.nonna.salta_battuta()
	if not scriveva and (Gioco.nonna == null or not Gioco.nonna.sta_parlando()) and not _scrive and not _pensa:
		nascondi()


func _tocco(evento: InputEvent) -> void:
	if evento is InputEventMouseButton and evento.button_index == MOUSE_BUTTON_LEFT and not evento.pressed:
		avanti()


## Lo spazio dove può stare sulla scena
func limiti(rettangolo: Rect2) -> void:
	_limiti = rettangolo
	if visible and not _dentro:
		_misura()


## A foglio pieno il fumetto entra nel pannello
func metti_dentro(si: bool, posto: Control, scena: Control) -> void:
	if si == _dentro:
		return
	_dentro = si
	reparent(posto if si else scena, false)
	_coda.visible = not si
	_nome.visible = not si  # nel foglio lo spazio è prezioso: parla già da sola
	if not si:
		size_flags_horizontal = Control.SIZE_FILL
	if visible:
		_misura()


func _misura() -> void:
	if _dentro:
		_carta.custom_minimum_size.x = 0
		return
	var w := clampf(_limiti.size.x, 160.0, LARGO_MASSIMO)
	# stretto attorno alle frasi corte
	var f := _testo.get_theme_font(&"font")
	var una := f.get_string_size(_testo.text, HORIZONTAL_ALIGNMENT_LEFT, -1, _testo.get_theme_font_size(&"font_size")).x + 34.0
	w = clampf(ceilf(una), 200.0, w) if _limiti.size.x >= 200.0 else w
	_carta.custom_minimum_size.x = w
	custom_minimum_size.x = w
	size = Vector2(w, 0)


func _posa(peso: float) -> void:
	if _dentro:
		return
	var h := get_combined_minimum_size().y
	var w := maxf(size.x, custom_minimum_size.x)
	size = Vector2(w, h)
	var testa := Gioco.camera.punto_fumetto() if Gioco.camera and Gioco.camera.is_inside_tree() else Vector2.INF
	var vista := testa.is_finite() and testa.x > _limiti.position.x and testa.x < _limiti.end.x and testa.y > _limiti.position.y + h * 0.5 and testa.y < _limiti.end.y
	var meta := posizione(_limiti, Vector2(w, h), testa if vista else Vector2.INF)
	# segue la testa con morbidezza; i salti grandi vanno subito
	if peso < 1.0 and position.distance_to(meta) < 160.0 and not Preferenze.calmo():
		meta = position.lerp(meta, peso)
	position = meta
	_coda.visible = vista and meta.y + h <= testa.y
	_coda.punta = clampf(testa.x - meta.x, 24.0, w - 24.0) if vista else w / 2.0
	_coda.queue_redraw()


## Sopra la testa se si vede, altrimenti in basso; sempre dentro i limiti
static func posizione(limiti_scena: Rect2, misura: Vector2, testa: Vector2) -> Vector2:
	var x := limiti_scena.get_center().x - misura.x / 2.0
	var y := limiti_scena.end.y - misura.y
	if testa.is_finite():
		x = testa.x - misura.x / 2.0
		y = testa.y - misura.y - 4.0
	x = clampf(x, limiti_scena.position.x, maxf(limiti_scena.position.x, limiti_scena.end.x - misura.x))
	y = clampf(y, limiti_scena.position.y, maxf(limiti_scena.position.y, limiti_scena.end.y - misura.y))
	return Vector2(x, y).round()


func _process(delta: float) -> void:
	if _scrive:
		_lettere += delta * LETTERE
		_testo.visible_characters = int(_lettere)
		if _lettere >= _testo.text.length():
			_scrive = false
			_testo.visible_characters = -1
	elif _pensa:
		_punti += delta
		_testo.visible_characters = -1
		_nome.text = "Nonna Ninetta " + ".".repeat(1 + int(_punti * 3.0) % 3)
	else:
		_nome.text = "Nonna Ninetta"
		var parla := Gioco.nonna != null and Gioco.nonna.sta_parlando()
		_muto = 0.0 if parla or _avanti.has_focus() else _muto + delta
		if _muto > SILENZIO and not _dentro:
			nascondi()
			return
	_posa(minf(1.0, delta * 14.0))


## La punta verso la testa
class Coda extends Control:
	var punta := 60.0

	func _init() -> void:
		custom_minimum_size = Vector2(0, 11)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var p := PackedVector2Array([Vector2(punta - 11, 0), Vector2(punta, 11), Vector2(punta + 11, 0)])
		draw_colored_polygon(p, Color("fffaec"))
		draw_polyline(p, Color("e0cc9a"), 1.0, true)
