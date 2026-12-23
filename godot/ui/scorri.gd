class_name Scorri
extends ScrollContainer
## La lista che scorre col dito: segue il dito, continua per inerzia, non ruba i tocchi.
## Il dito che si muove più di SOGLIA in verticale annulla la pressione del tasto da cui era partito.

const SOGLIA := 9.0  ## punti
const ATTRITO := 3.8  ## quanto presto si ferma lo slancio
const MINIMA := 24.0  ## punti al secondo sotto cui si ferma

var orizzontale := false  ## la riga che scorre di lato (i luoghi nella Casa)
var margine_sotto := 0.0  ## punti in fondo coperti dalla sfumatura: il comando col fuoco non resta lì sotto

var _giu := false
var _preso := false
var _partenza := Vector2.ZERO
var _da := 0.0
var _passi: Array[Vector2] = []  ## (secondi, y) degli ultimi 100 ms
var _slancio := 0.0
var _posto := 0.0  ## scorrimento con i decimali


func _init() -> void:
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	# il fuoco si segue da sé (`porta_in_vista`): quello del motore lascia il comando sotto la sfumatura, e con una riga
	# che scorre di lato dentro la lista scrive errori in console
	follow_focus = false
	# il posto della barretta c'è anche quando non si vede: sennò comparendo stringe il contenuto, che stretto si accorcia
	# (le foto seguono la larghezza), la barretta sparisce, si riallarga… senza fine nello stesso fotogramma, finché la
	# coda dei messaggi è piena e il gioco muore
	vertical_scroll_mode = ScrollContainer.SCROLL_MODE_RESERVE
	set_process(false)


func _ready() -> void:
	get_viewport().gui_focus_changed.connect(_segui_fuoco)
	if orizzontale:
		horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
		vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED


func _input(evento: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	var bottone := evento as InputEventMouseButton
	if bottone and bottone.button_index == MOUSE_BUTTON_LEFT:
		if bottone.pressed:
			# la riga di lato si trascina anche col mouse: la rotella dentro una lista è della lista
			var dito := orizzontale or Preferenze.tocco or bottone.device == InputEvent.DEVICE_ID_EMULATION
			if not dito or not get_global_rect().has_point(bottone.position) or get_tree().has_group(&"sopra_tutto"):
				return
			_giu = true
			_preso = false
			_partenza = bottone.position
			_da = _scorso()
			_passi = [Vector2(_ora(), _lungo(bottone.position))]
			# un tocco su una lista in corsa la ferma e basta
			if absf(_slancio) > 120.0:
				_preso = true
				get_viewport().set_input_as_handled()
			_ferma()
		elif _giu:
			_giu = false
			if _preso:
				_lancia(_lungo(bottone.position))
		return
	if _giu and evento is InputEventMouseMotion:
		var p: Vector2 = evento.position
		var d := p - _partenza
		if not _preso and absf(_lungo(d)) > SOGLIA and absf(_lungo(d)) > absf(d.x + d.y - _lungo(d)):
			_preso = true
			propagate_notification(NOTIFICATION_SCROLL_BEGIN)
		if _preso:
			_scorri_a(int(_da - _lungo(d)))
			var t := _ora()
			_passi.append(Vector2(t, _lungo(p)))
			while _passi.size() > 2 and t - _passi[0].x > 0.1:
				_passi.pop_front()
			get_viewport().set_input_as_handled()
	elif _preso and evento is InputEventScreenDrag:
		get_viewport().set_input_as_handled()


## La rotella (o due dita) su una riga di lato muove la lista che la contiene, non la riga: sennò col puntatore lì sopra
## il menu non scende. Di lato: trackpad, Maiusc + rotella o trascinando. Se la lista non ha da scorrere, resta alla riga
func _gui_input(evento: InputEvent) -> void:
	var b := evento as InputEventMouseButton
	if not orizzontale or not b or not b.pressed or b.shift_pressed or not b.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		return
	var sopra := get_parent()
	while sopra and not sopra is ScrollContainer:
		sopra = sopra.get_parent()
	if not sopra:
		return
	var barretta: VScrollBar = sopra.get_v_scroll_bar()
	if barretta.max_value <= barretta.page:
		return
	var verso := -1.0 if b.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0
	barretta.value += verso * barretta.page / 8.0 * (b.factor if b.factor > 0.0 else 1.0)  # il passo del motore
	accept_event()


func _segui_fuoco(c: Control) -> void:
	if is_ancestor_of(c):
		porta_in_vista.call_deferred(c)  # dopo che le misure si sono assestate


## Scorre quanto basta a far vedere il comando della tastiera (o il campo in cui si scrive). Il fuoco preso col dito
## o col mouse non muove nulla: la lista si sposterebbe sotto il dito
func porta_in_vista(c: Control) -> void:
	if not is_instance_valid(c) or not is_ancestor_of(c):
		return
	var si_scrive := (c is LineEdit or c is TextEdit) and c.has_focus()  # toccato col dito va in vista lo stesso
	if not c.has_focus(true) and not si_scrive:
		return
	var area := get_global_rect()
	var r := c.get_global_rect()
	if orizzontale:
		var oltre := maxf(r.end.x - area.end.x, 0.0) if r.position.x >= area.position.x else r.position.x - area.position.x
		scroll_horizontal += int(signf(oltre) * ceilf(absf(oltre)))
		return
	var sotto := r.end.y - (area.end.y - margine_sotto)
	if r.position.y < area.position.y:
		scroll_vertical -= int(ceilf(area.position.y - r.position.y))
	elif sotto > 0.0:
		scroll_vertical += int(ceilf(minf(sotto, r.position.y - area.position.y)))  # mai oltre la sua cima


## La coordinata che conta: la y, o la x se la riga scorre di lato
func _lungo(p: Vector2) -> float:
	return p.x if orizzontale else p.y


func _scorso() -> int:
	return scroll_horizontal if orizzontale else scroll_vertical


func _scorri_a(px: int) -> void:
	if orizzontale:
		scroll_horizontal = px
	else:
		scroll_vertical = px


func _ora() -> float:
	return Time.get_ticks_usec() / 1000000.0


func _lancia(y: float) -> void:
	var dt := maxf(0.016, _ora() - _passi[0].x)
	_slancio = (_passi[0].y - y) / dt
	_posto = _scorso()
	set_process(absf(_slancio) > MINIMA and not Preferenze.calmo())


func _ferma() -> void:
	_slancio = 0.0
	set_process(false)


func _process(delta: float) -> void:
	_posto += _slancio * delta
	_slancio *= exp(-ATTRITO * delta)
	var prima := _scorso()
	_scorri_a(int(_posto))
	var fermo := _scorso() == prima and absf(_posto - prima) > 2.0  # arrivati in fondo
	if absf(_slancio) < MINIMA or fermo:
		_ferma()
