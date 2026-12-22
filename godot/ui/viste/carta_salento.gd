class_name CartaSalento
extends Control
## Lo schema del Salento: costa disegnata a mano (approssimata) e un segnaposto per ogni luogo delle ricette.

signal scelto(chiave: String)

const OVEST := 17.12
const EST := 18.62
const NORD := 40.74
const SUD := 39.72
## la costa, da Taranto in giù fino a Leuca e su fino a oltre Brindisi (lon, lat): uno schema, non una carta
const COSTA: Array[Vector2] = [
	Vector2(17.16, 40.50), Vector2(17.24, 40.45), Vector2(17.31, 40.38), Vector2(17.43, 40.33), Vector2(17.57, 40.30), Vector2(17.70, 40.30),
	Vector2(17.78, 40.28), Vector2(17.89, 40.25), Vector2(17.90, 40.19), Vector2(17.98, 40.11), Vector2(17.975, 40.05), Vector2(17.99, 39.99),
	Vector2(18.07, 39.93), Vector2(18.16, 39.87), Vector2(18.27, 39.83), Vector2(18.36, 39.79), Vector2(18.39, 39.83), Vector2(18.40, 39.92),
	Vector2(18.43, 40.00), Vector2(18.47, 40.07), Vector2(18.52, 40.11), Vector2(18.49, 40.16), Vector2(18.44, 40.26), Vector2(18.35, 40.36),
	Vector2(18.28, 40.42), Vector2(18.18, 40.49), Vector2(18.07, 40.55), Vector2(17.97, 40.64), Vector2(17.83, 40.69), Vector2(17.66, 40.74)]

var _punti: Array = []  ## {chiave, nome, lat, lon, quante}
var _tasti: Array[Button] = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clip_contents = true


func metti(punti: Array) -> void:
	_punti = punti
	for p: Dictionary in punti:
		var chiave: String = p.chiave
		var b := Pezzi.bottone("%s · %d" % [p.nome, p.quante], func() -> void: scelto.emit(chiave), &"Chip", &"luoghi")
		b.accessibility_name = "%s: %d %s" % [p.nome, p.quante, "ricetta" if p.quante == 1 else "ricette"]
		add_child(b)
		_tasti.append(b)
	_posa()


func _notification(che: int) -> void:
	if che == NOTIFICATION_RESIZED:
		var h := roundf(clampf(size.x * 0.76, 210.0, 420.0))
		if not is_equal_approx(custom_minimum_size.y, h):
			custom_minimum_size.y = h
		_posa()
		queue_redraw()


## Dove cade un punto (lon, lat) nel riquadro, senza deformare (1° di longitudine qui è 0,766 di latitudine)
func punto(lon: float, lat: float) -> Vector2:
	var k := minf(size.x / ((EST - OVEST) * 0.766), size.y / (NORD - SUD))
	var disegno := Vector2((EST - OVEST) * 0.766, NORD - SUD) * k
	return (size - disegno) / 2.0 + Vector2((lon - OVEST) * 0.766, NORD - lat) * k


func _posa() -> void:
	if size.x < 10.0:
		return
	var presi: Array[Rect2] = []
	for i in _tasti.size():
		var b := _tasti[i]
		var m := b.get_combined_minimum_size()
		var p := punto(_punti[i].lon, _punti[i].lat)
		# il tasto di fianco al suo punto, verso il mare aperto a sinistra o a destra; se copre un altro, scende o sale
		var x := p.x - m.x - 10.0 if p.x > size.x * 0.45 else p.x + 10.0
		var r := Rect2(Vector2(clampf(x, 4.0, maxf(4.0, size.x - m.x - 4.0)), clampf(p.y - m.y / 2.0, 4.0, maxf(4.0, size.y - m.y - 4.0))), m)
		for tentativo in 6:
			if not presi.any(func(o: Rect2) -> bool: return o.grow(1).intersects(r)):
				break
			var passo := (m.y + 3.0) * (1 + tentativo / 2) * (1.0 if tentativo % 2 == 0 else -1.0)
			r.position.y = clampf(p.y - m.y / 2.0 + passo, 4.0, maxf(4.0, size.y - m.y - 4.0))
		presi.append(r)
		b.position = r.position.round()
		b.size = m
	queue_redraw()


func _draw() -> void:
	var fondo := StyleBoxFlat.new()
	fondo.bg_color = Color("a9d0d9")
	fondo.set_corner_radius_all(18)
	draw_style_box(fondo, Rect2(Vector2.ZERO, size))
	if size.x < 10.0:
		return
	var terra := PackedVector2Array()
	for c in COSTA:
		terra.append(punto(c.x, c.y))
	# verso nord-ovest la terra continua fuori dal disegno
	terra.append(Vector2(punto(17.55, 0).x, -20))
	terra.append(Vector2(-20, -20))
	terra.append(Vector2(-20, punto(0, 40.55).y))
	# onde al largo, poi l'ombra della costa, la terra e la riva
	for i in range(3, 0, -1):
		var giro := terra.duplicate()
		giro.append(terra[0])
		draw_polyline(giro, Color(1, 1, 1, 0.14), i * 9.0, true)
	draw_colored_polygon(terra, Color("eeddaa"))
	var riva := terra.duplicate()
	riva.append(terra[0])
	draw_polyline(riva, Color("8f7040"), 1.6, true)
	# ulivi, fermi e sempre uguali
	var seme := RandomNumberGenerator.new()
	seme.seed = 7
	var messi := 0
	for tentativo in 500:
		var v := Vector2(seme.randf_range(0, size.x), seme.randf_range(0, size.y))
		if messi < 60 and Geometry2D.is_point_in_polygon(v, terra) and Geometry2D.is_point_in_polygon(v + Vector2(9, 9), terra):
			messi += 1
			draw_circle(v + Vector2(1, 2), 3.2, Color(0.35, 0.25, 0.1, 0.18))
			draw_circle(v, 3.2, Color("8b9a63"), true, -1.0, true)
	# il filo dal tasto al suo punto, quando il tasto ha dovuto scostarsi
	for i in _tasti.size():
		draw_line(punto(_punti[i].lon, _punti[i].lat), _tasti[i].position + _tasti[i].size / 2.0, Color("2a2016", 0.55), 1.5, true)
	for p: Dictionary in _punti:
		var c := punto(p.lon, p.lat)
		draw_circle(c, 7.5, Color("fffaec"), true, -1.0, true)
		draw_circle(c, 5.0, Color("b02f5a"), true, -1.0, true)
	var font := get_theme_font(&"font", &"Mano")
	draw_string(font, punto(17.14, 39.98) + Vector2(4, 0), "Mar Ionio", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("1d5a73"))
	draw_string(font, punto(18.28, 40.62), "Adriatico", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("1d5a73"))
	draw_string(get_theme_font(&"font", &"Sopra"), Vector2(12, size.y - 12), "N ↑", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("1d5a73"))
