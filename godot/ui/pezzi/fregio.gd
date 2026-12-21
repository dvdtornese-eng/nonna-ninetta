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
	draw_line(Vector2(0, y), Vector2(mx - 9, y), FILO, 1.0, true)
	draw_line(Vector2(mx + 9, y), Vector2(size.x, y), FILO, 1.0, true) if mx + 9 < size.x else null
	draw_colored_polygon(PackedVector2Array([Vector2(mx - 4.5, y), Vector2(mx, y - 4.5), Vector2(mx + 4.5, y), Vector2(mx, y + 4.5)]), ROMBO)
	draw_circle(Vector2(mx, y), 1.3, Color("fff1d0"))
