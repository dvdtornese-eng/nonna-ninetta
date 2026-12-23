class_name BarraPassi
extends Control
## La barra dei passi: un trattino per passo (pieni quelli fatti, più alto quello di adesso). Non si tocca.

const FATTO := Color("b5502e")
const ORA := Color("8f3a1e")
const DOPO := Color("e3d3ad")

var quanti := 1
var ora := 0


func _init(passo: int = 0, passi: int = 1) -> void:
	ora = passo
	quanti = maxi(1, passi)
	custom_minimum_size.y = 12
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	accessibility_name = "Passo %d di %d" % [ora + 1, quanti]
	resized.connect(queue_redraw)


func _draw() -> void:
	var vuoto := 4.0 if quanti <= 14 else 2.0
	var largo := (size.x - vuoto * (quanti - 1)) / quanti
	for i in quanti:
		var alto := 12.0 if i == ora else 7.0
		var colore := ORA if i == ora else (FATTO if i < ora else DOPO)
		Atlante.pieno(get_canvas_item(), Rect2(i * (largo + vuoto), (size.y - alto) / 2.0, largo, alto), 6.0, colore)
