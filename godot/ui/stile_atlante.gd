@tool
class_name StileAtlante
extends StyleBox
## Il riquadro del tema (fondo tondo, orlo, ombra), disegnato a rettangoli dell'atlante invece che a poligoni:
## di fila, riquadri e icone stanno in una chiamata di disegno sola. Stessi nomi e stessa resa di StyleBoxFlat.

@export var fondo := Color.WHITE
@export var raggio := 8.0
@export var orlo := Color.TRANSPARENT
@export var spessore := 0.0
@export var ombra := 0.0  ## di quanto l'ombra sporge dal riquadro
@export var ombra_giu := 0.0
@export var colore_ombra := Color(0.0, 0.0, 0.0, 0.2)


func _draw(ci: RID, r: Rect2) -> void:
	# l'immagine dell'atlante si guarda quasi sempre ristretta: servono le mipmap anche fuori dall'interfaccia
	RenderingServer.canvas_item_set_default_texture_filter(ci, RenderingServer.CANVAS_ITEM_TEXTURE_FILTER_LINEAR_WITH_MIPMAPS)
	if ombra > 0.0 and colore_ombra.a > 0.0:
		Atlante.ombra(ci, Rect2(r.position + Vector2(0.0, ombra_giu), r.size), raggio, ombra, colore_ombra)
	if fondo.a > 0.0:
		var dentro := r.grow(-spessore) if spessore > 0.0 and orlo.a > 0.0 else r
		Atlante.pieno(ci, dentro, maxf(0.0, raggio - (r.size.x - dentro.size.x) / 2.0), fondo)
	if spessore > 0.0 and orlo.a > 0.0:
		Atlante.orlo(ci, r, raggio, spessore, orlo)
