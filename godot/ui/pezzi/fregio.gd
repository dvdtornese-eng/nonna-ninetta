class_name Fregio
extends Control
## Un filo sottile con un rombo di maiolica in mezzo: separa senza chiudere in un riquadro.

const FILO := Color("cdb377")
const ROMBO := Color("a8492a")


func _init() -> void:
	custom_minimum_size = Vector2(24, 12)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var y := floorf(size.y / 2.0) + 0.5
	var mx := size.x - 8.0 if size.x < 200.0 else size.x / 2.0
	var ci := get_canvas_item()
	Atlante.rettangolo(ci, Rect2(0, y - 0.5, maxf(0.0, mx - 9), 1), FILO)
	if mx + 9 < size.x:
		Atlante.rettangolo(ci, Rect2(mx + 9, y - 0.5, size.x - mx - 9, 1), FILO)
	draw_set_transform(Vector2(mx, y), PI / 4.0)  # il rombo è un quadratino girato
	Atlante.rettangolo(ci, Rect2(-3.2, -3.2, 6.4, 6.4), ROMBO)
	draw_set_transform(Vector2.ZERO)
	Atlante.cerchio(ci, Vector2(mx, y), 1.3, Color("fff1d0"))
