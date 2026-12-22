class_name Scorri
extends ScrollContainer
## La lista che scorre col dito: segue il dito, continua per inerzia, non ruba i tocchi.
## Il dito che si muove più di SOGLIA in verticale annulla la pressione del tasto da cui era partito.

const SOGLIA := 9.0  ## punti
const ATTRITO := 3.8  ## quanto presto si ferma lo slancio
const MINIMA := 24.0  ## punti al secondo sotto cui si ferma

var _giu := false
var _preso := false
var _partenza := Vector2.ZERO
var _da := 0.0
var _passi: Array[Vector2] = []  ## (secondi, y) degli ultimi 100 ms
var _slancio := 0.0
var _posto := 0.0  ## scorrimento con i decimali


func _init() -> void:
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	follow_focus = true
	set_process(false)


func _input(evento: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	var bottone := evento as InputEventMouseButton
	if bottone and bottone.button_index == MOUSE_BUTTON_LEFT:
		if bottone.pressed:
			var dito := Preferenze.tocco or bottone.device == InputEvent.DEVICE_ID_EMULATION
			if not dito or not get_global_rect().has_point(bottone.position) or get_tree().has_group(&"sopra_tutto"):
				return
			_giu = true
			_preso = false
			_partenza = bottone.position
			_da = scroll_vertical
			_passi = [Vector2(_ora(), bottone.position.y)]
			# un tocco su una lista in corsa la ferma e basta
			if absf(_slancio) > 120.0:
				_preso = true
				get_viewport().set_input_as_handled()
			_ferma()
		elif _giu:
			_giu = false
			if _preso:
				_lancia(bottone.position.y)
		return
	if _giu and evento is InputEventMouseMotion:
		var p: Vector2 = evento.position
		var d := p - _partenza
		if not _preso and absf(d.y) > SOGLIA and absf(d.y) > absf(d.x):
			_preso = true
			propagate_notification(NOTIFICATION_SCROLL_BEGIN)
		if _preso:
			scroll_vertical = int(_da - d.y)
			var t := _ora()
			_passi.append(Vector2(t, p.y))
			while _passi.size() > 2 and t - _passi[0].x > 0.1:
				_passi.pop_front()
			get_viewport().set_input_as_handled()
	elif _preso and evento is InputEventScreenDrag:
		get_viewport().set_input_as_handled()


func _ora() -> float:
	return Time.get_ticks_usec() / 1000000.0


func _lancia(y: float) -> void:
	var dt := maxf(0.016, _ora() - _passi[0].x)
	_slancio = (_passi[0].y - y) / dt
	_posto = scroll_vertical
	set_process(absf(_slancio) > MINIMA and not Preferenze.calmo())


func _ferma() -> void:
	_slancio = 0.0
	set_process(false)


func _process(delta: float) -> void:
	_posto += _slancio * delta
	_slancio *= exp(-ATTRITO * delta)
	var prima := scroll_vertical
	scroll_vertical = int(_posto)
	var fermo := scroll_vertical == prima and absf(_posto - prima) > 2.0  # arrivati in fondo
	if absf(_slancio) < MINIMA or fermo:
		_ferma()
