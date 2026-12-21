class_name Interruttore
extends Button
## Acceso o spento, con la pallina che scivola. 56×44 da toccare, il disegno è alto 30.

const SPENTO := Color("8f7040")
const ACCESO := Color("56653a")
const PALLINA := Color("fffaec")

var _k := 0.0  ## 0 spento, 1 acceso: la posizione disegnata della pallina
var _tween: Tween


func _init() -> void:
	toggle_mode = true
	theme_type_variation = &"Interruttore"
	custom_minimum_size = Vector2(56, 44)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_PASS
	toggled.connect(_muovi)


func _ready() -> void:
	_k = 1.0 if button_pressed else 0.0


## Cambia senza segnalare (quando lo decide qualcun altro)
func metti(si: bool) -> void:
	set_pressed_no_signal(si)
	_muovi(si)


func _muovi(si: bool) -> void:
	if _tween:
		_tween.kill()
	var fine := 1.0 if si else 0.0
	if Preferenze.calmo() or not is_inside_tree():
		_k = fine
		queue_redraw()
		return
	_tween = create_tween()
	_tween.tween_method(func(v: float) -> void:
		_k = v
		queue_redraw(), _k, fine, 0.16).set_trans(Tween.TRANS_SINE)


func _draw() -> void:
	var w := 52.0
	var h := 30.0
	var o := Vector2((size.x - w) / 2.0, (size.y - h) / 2.0)
	var s := StyleBoxFlat.new()
	s.bg_color = SPENTO.lerp(ACCESO, _k)
	s.set_corner_radius_all(15)
	s.shadow_color = Color(0, 0, 0, 0.0)
	draw_style_box(s, Rect2(o, Vector2(w, h)))
	var c := o + Vector2(15.0 + _k * 22.0, 15.0)
	draw_circle(c + Vector2(0, 1.5), 12.0, Color(0, 0, 0, 0.22), true, -1.0, true)
	draw_circle(c, 12.0, PALLINA, true, -1.0, true)
	if _k > 0.5:
		draw_polyline(PackedVector2Array([c + Vector2(-5, 0), c + Vector2(-1.5, 3.5), c + Vector2(5, -3.5)]), ACCESO, 2.2, true)
