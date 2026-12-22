extends Control
## La traccia del dito: finché non si comincia fa vedere il movimento, e lo ripete. Non si tocca.
## `scia` sono i punti già passati (l'ultimo è il dito); `anello` 0…1 è il cerchio di chi deve tenere premuto.

var scia := PackedVector2Array()
var anello := -1.0


func mostra(punti: PackedVector2Array, cerchio: float = -1.0) -> void:
	scia = punti
	anello = cerchio
	queue_redraw()


func _draw() -> void:
	if scia.is_empty():
		return
	for i in scia.size() - 1:
		var k := float(i + 1) / scia.size()
		draw_circle(scia[i], 4.0 + 9.0 * k, Color(1, 0.96, 0.88, 0.12 + 0.3 * k))
		draw_arc(scia[i], 4.0 + 9.0 * k, 0.0, TAU, 20, Color(0.16, 0.1, 0.06, 0.35 * k), 1.5, true)
	var c := scia[scia.size() - 1]
	draw_circle(c + Vector2(3, 6), 24.0, Color(0.1, 0.06, 0.03, 0.28))
	draw_circle(c, 20.0, Color(1, 0.96, 0.88, 0.6))
	draw_arc(c, 20.0, 0.0, TAU, 40, Color(0.16, 0.1, 0.06, 0.85), 2.5, true)
	if anello >= 0.0:
		draw_arc(c, 24.0 + 22.0 * anello, 0.0, TAU, 48, Color(1, 0.96, 0.88, 0.9 * (1.0 - anello)), 4.0, true)
