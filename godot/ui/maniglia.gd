class_name Maniglia
extends Control
## La lineetta in cima al foglio: si tocca, si trascina (lo fa il pannello) e con le frecce cambia altezza.

signal tocco()
signal su()
signal giu()
signal estremo(alto: bool)  ## Home e Fine: tutto aperto o chiuso

var linea_y := 33.0  ## dove si disegna la lineetta, dentro il riquadro da toccare


func _init() -> void:
	custom_minimum_size = Vector2(120, 44)
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_force_pass_scroll_events = false
	mouse_default_cursor_shape = Control.CURSOR_DRAG


func _gui_input(evento: InputEvent) -> void:
	if evento.is_action_pressed(&"ui_accept"):
		tocco.emit()
		accept_event()
	elif evento.is_action_pressed(&"ui_up"):
		su.emit()
		accept_event()
	elif evento.is_action_pressed(&"ui_down"):
		giu.emit()
		accept_event()
	elif evento.is_action_pressed(&"ui_home") or evento.is_action_pressed(&"ui_end"):
		estremo.emit(evento.is_action_pressed(&"ui_home"))
		accept_event()


func _notification(che: int) -> void:
	if che == NOTIFICATION_FOCUS_ENTER or che == NOTIFICATION_FOCUS_EXIT:
		queue_redraw()


func _draw() -> void:
	var c := Vector2(size.x / 2.0, linea_y)
	var s := StyleBoxFlat.new()
	s.bg_color = Color("c3a366")
	s.set_corner_radius_all(3)
	draw_style_box(s, Rect2(c - Vector2(22, 2.5), Vector2(44, 5)))
	if has_focus(true):  # l'anello è di chi usa la tastiera, non di chi ha appena toccato
		var f := StyleBoxFlat.new()
		f.draw_center = false
		f.border_color = Color("b02f5a")
		f.set_border_width_all(2)
		f.set_corner_radius_all(9)
		draw_style_box(f, Rect2(c - Vector2(30, 9), Vector2(60, 18)))
