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
	Atlante.sfuma(get_canvas_item(), Rect2(Vector2.ZERO, size), CARTA, 0.55, 0.75)
