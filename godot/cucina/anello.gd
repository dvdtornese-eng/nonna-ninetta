extends Control
## Il cerchio sottile che dice quanto manca: niente numeri.

var quota := 0.0:
	set(v):
		if absf(v - quota) > 0.004 or (v >= 1.0 and quota < 1.0):
			quota = v
			queue_redraw()


func _draw() -> void:
	var c := size / 2.0
	var r := size.x / 2.0 - 4.0
	draw_circle(c, r + 3.0, Color(0.13, 0.09, 0.06, 0.45))
	draw_arc(c, r, 0.0, TAU, 48, Color(1, 0.97, 0.9, 0.25), 3.0, true)
	if quota > 0.0:
		draw_arc(c, r, -PI / 2.0, -PI / 2.0 + TAU * quota, 48, Color("f0b552"), 4.0, true)
	if quota >= 1.0:
		draw_polyline(PackedVector2Array([c + Vector2(-8, 0), c + Vector2(-2, 6), c + Vector2(9, -7)]), Color("f0b552"), 4.0, true)
