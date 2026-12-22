extends Control
## Quanto manca: un filo che si riempie di zafferano, senza numeri. Non è un cerchio, perché un cerchio in mezzo allo
## schermo si legge come un tasto spento; una barra sottile si legge come una strada che si compie.

const ALTA := 12.0

var quota := 0.0:
	set(v):
		if absf(v - quota) > 0.004 or (v >= 1.0 and quota < 1.0) or v == 0.0:
			quota = clampf(v, 0.0, 1.0)
			queue_redraw()

var _fondo := _stile(Color(0.13, 0.09, 0.06, 0.62), Color(1, 0.96, 0.88, 0.85))
var _pieno := _stile(Color("f4b23e"), Color(0, 0, 0, 0))


static func _stile(colore: Color, orlo: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = colore
	s.border_color = orlo
	s.set_border_width_all(1 if orlo.a > 0.0 else 0)
	s.set_corner_radius_all(int(ALTA))
	s.anti_aliasing = true
	return s


func _draw() -> void:
	var y := (size.y - ALTA) / 2.0
	draw_style_box(_fondo, Rect2(0, y, size.x, ALTA))
	if quota > 0.0:
		var lungo := maxf(ALTA - 4.0, (size.x - 4.0) * quota)
		draw_style_box(_pieno, Rect2(2, y + 2, lungo, ALTA - 4))
		draw_circle(Vector2(2 + lungo - (ALTA - 4.0) / 2.0, size.y / 2.0), ALTA * 0.62, Color("ffe3a3"))
	if quota >= 1.0:
		var c := Vector2(size.x - ALTA / 2.0, size.y / 2.0)
		draw_circle(c, 13.0, Color("5f8a26"))
		draw_polyline(PackedVector2Array([c + Vector2(-6, 0), c + Vector2(-1.5, 4.5), c + Vector2(6.5, -5)]), Color("fff6e4"), 3.0, true)
