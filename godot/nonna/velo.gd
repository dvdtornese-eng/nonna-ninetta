extends CanvasLayer
## Il buio della porta di casa: copre il mondo (non l'interfaccia) mentre si passa dentro o fuori.

const TINTA := Color("120d08")

var _telo := ColorRect.new()
var _meta := 0.0
var _durata := 0.34


func _init() -> void:
	layer = -1  # sotto l'interfaccia, sopra il mondo
	_telo.color = TINTA
	_telo.modulate.a = 0.0
	_telo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_telo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_telo)
	_telo.visible = false


func buio(si: bool, subito := false) -> void:
	_meta = 1.0 if si else 0.0
	if subito:
		_telo.modulate.a = _meta
		_telo.visible = _meta > 0.0


func quanto() -> float:
	return _telo.modulate.a


func _process(dt: float) -> void:
	_telo.modulate.a = move_toward(_telo.modulate.a, _meta, dt / _durata)
	_telo.visible = _telo.modulate.a > 0.001
