class_name Sfumatura
extends Control
## In fondo alla lista: il colore del foglio che svanisce, così nessuna riga finisce tagliata a metà.

const ALTA := 34.0
const CARTA := Color("f6ecd3")  ## come il fondo del pannello (ui/genera_tema.gd)


func _init() -> void:
	custom_minimum_size.y = ALTA
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func _draw() -> void:
	var su := Color(CARTA, 0.0)
	var mezzo := Color(CARTA, 0.75)
	var a := size.y * 0.55
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(size.x, 0), Vector2(size.x, a), Vector2(0, a)]), PackedColorArray([su, su, mezzo, mezzo]))
	draw_polygon(PackedVector2Array([Vector2(0, a), Vector2(size.x, a), Vector2(size.x, size.y), Vector2(0, size.y)]), PackedColorArray([mezzo, mezzo, CARTA, CARTA]))
