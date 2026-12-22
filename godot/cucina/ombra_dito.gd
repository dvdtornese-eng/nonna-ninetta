extends Control
## L'ombra di un dito che, la prima volta, fa vedere il movimento. Non si tocca e sparisce da sola.


func _draw() -> void:
	var c := size / 2.0
	draw_circle(c + Vector2(3, 6), 24.0, Color(0.1, 0.06, 0.03, 0.28))
	draw_circle(c, 20.0, Color(1, 0.96, 0.88, 0.42))
	draw_arc(c, 20.0, 0.0, TAU, 40, Color(0.16, 0.1, 0.06, 0.75), 2.5, true)
