class_name Bordo
extends Control
## Il bordo sinistro della colonna: si trascina per allargarla (44 punti da toccare), o con le frecce.

signal trascinato(x: float)
signal spinto(delta: float)
signal lasciato()

var valore := 400.0
var _preso := false
var _sopra := false


func _init() -> void:
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_force_pass_scroll_events = false
	mouse_default_cursor_shape = Control.CURSOR_HSIZE
	accessibility_name = "Larghezza del pannello: trascina, o usa le frecce, Home e Fine"
	mouse_entered.connect(func() -> void:
		_sopra = true
		queue_redraw())
	mouse_exited.connect(func() -> void:
		_sopra = false
		queue_redraw())


func _gui_input(evento: InputEvent) -> void:
	if evento is InputEventMouseButton and evento.button_index == MOUSE_BUTTON_LEFT:
		_preso = evento.pressed
		if not _preso:
			lasciato.emit()
		queue_redraw()
		accept_event()
	elif evento is InputEventMouseMotion and _preso:
		trascinato.emit(evento.global_position.x)
		accept_event()
	elif evento.is_action_pressed(&"ui_left", true):
		spinto.emit(24.0)
		accept_event()
	elif evento.is_action_pressed(&"ui_right", true):
		spinto.emit(-24.0)
		accept_event()
	elif evento.is_action_pressed(&"ui_home"):
		spinto.emit(-10000.0)  # la più stretta
		accept_event()
	elif evento.is_action_pressed(&"ui_end"):
		spinto.emit(10000.0)  # la più larga
		accept_event()


func _notification(che: int) -> void:
	if che == NOTIFICATION_FOCUS_ENTER or che == NOTIFICATION_FOCUS_EXIT:
		queue_redraw()


func _draw() -> void:
	var s := StyleBoxFlat.new()
	var tastiera := has_focus(true)  # dopo un trascinamento col dito o col mouse niente anello
	s.bg_color = Color("a8854a") if _sopra or _preso or tastiera else Color(0.66, 0.52, 0.29, 0.6)
	s.set_corner_radius_all(3)
	var r := Rect2(32, size.y / 2.0 - 22, 4, 44)
	draw_style_box(s, r)
	if tastiera:
		var f := StyleBoxFlat.new()
		f.draw_center = false
		f.border_color = Color("b02f5a")
		f.set_border_width_all(2)
		f.set_corner_radius_all(6)
		draw_style_box(f, r.grow(4))
