class_name FotoRete
extends Control
## La foto di un piatto presa dal sito, con gli angoli tondi e il ritaglio che riempie.
## Finché non arriva (o se non c'è) si vede il piatto disegnato con i colori della ricetta.
## Si scarica solo quando è in vista; le foto già viste restano in memoria.

const MASSIME := 40  ## foto tenute in memoria
static var _tenute: Dictionary = {}

var indirizzo := ""
var colori: Array = []
var raggio_alto := 16.0
var raggio_basso := 0.0
var _foto: Texture2D
var _chiesta := false
var _punti := PackedVector2Array()  ## la maglia del piatto disegnato
var _tinte := PackedColorArray()
var _facce := PackedInt32Array()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


func imposta(url: String, colori_piatto: Array) -> void:
	indirizzo = url
	colori = colori_piatto
	_foto = _tenute.get(url)
	_chiesta = _foto != null or url == ""
	queue_redraw()


func ha_foto() -> bool:
	return _foto != null


func _ready() -> void:
	resized.connect(queue_redraw)


func _scarica() -> void:
	_chiesta = true
	var http := HTTPRequest.new()
	http.use_threads = false
	http.timeout = 20.0
	add_child(http)
	var cookie := Avvio.parametro("cookie")  # solo nelle prove native: sul web lo manda il browser
	if http.request(indirizzo, PackedStringArray(["Cookie: " + cookie]) if cookie != "" else PackedStringArray()) != OK:
		http.queue_free()
		return
	var r: Array = await http.request_completed
	http.queue_free()
	if r[0] != HTTPRequest.RESULT_SUCCESS or r[1] != 200:
		return
	var img := immagine(r[3])
	if img == null:
		return
	if img.get_width() > 640:
		img.resize(640, int(640.0 * img.get_height() / img.get_width()), Image.INTERPOLATE_LANCZOS)
	img.generate_mipmaps()
	_foto = ImageTexture.create_from_image(img)
	if _tenute.size() >= MASSIME:
		_tenute.erase(_tenute.keys()[0])
	_tenute[indirizzo] = _foto
	queue_redraw()


## Riconosce il formato dai primi byte
static func immagine(dati: PackedByteArray) -> Image:
	if dati.size() < 12:
		return null
	var img := Image.new()
	var errore := ERR_FILE_UNRECOGNIZED
	if dati[0] == 0x89 and dati[1] == 0x50:
		errore = img.load_png_from_buffer(dati)
	elif dati[0] == 0xff and dati[1] == 0xd8:
		errore = img.load_jpg_from_buffer(dati)
	elif dati.slice(0, 4).get_string_from_ascii() == "RIFF" and dati.slice(8, 12).get_string_from_ascii() == "WEBP":
		errore = img.load_webp_from_buffer(dati)
	return img if errore == OK else null


## Il contorno del rettangolo con gli angoli tondi
func _contorno() -> PackedVector2Array:
	var p := PackedVector2Array()
	var angoli := [[Vector2(size.x, 0), raggio_alto, -90.0], [size, raggio_basso, 0.0], [Vector2(0, size.y), raggio_basso, 90.0], [Vector2.ZERO, raggio_alto, 180.0]]
	for a: Array in angoli:
		var r: float = a[1]
		var angolo: Vector2 = a[0]
		if r <= 0.0:
			p.append(angolo)
			continue
		var centro := Vector2(angolo.x + (r if angolo.x == 0.0 else -r), angolo.y + (r if angolo.y == 0.0 else -r))
		for i in 7:
			var t := deg_to_rad(a[2] + 90.0 * i / 6.0)
			p.append(centro + Vector2(cos(t), sin(t)) * r)
	return p


func _draw() -> void:
	if size.x < 4.0 or size.y < 4.0:
		return
	if not _chiesta and is_visible_in_tree():
		# _draw parte solo per ciò che è in scena: è il momento di chiedere la foto
		_scarica.call_deferred()
	var bordo := _contorno()
	if _foto:
		var m := _foto.get_size()
		var k := maxf(size.x / m.x, size.y / m.y)
		var origine := (size - m * k) / 2.0
		var uv := PackedVector2Array()
		for v in bordo:
			uv.append((v - origine) / (m * k))
		draw_polygon(bordo, PackedColorArray([Color.WHITE]), uv, _foto)
		return
	_piatto(bordo)


func _colore(i: int, altrimenti: String) -> Color:
	return Color.from_string(str(colori[i]), Color(altrimenti)) if i < colori.size() else Color(altrimenti)


func _piatto(bordo: PackedVector2Array) -> void:
	# tovaglia: blu di maiolica, più chiara in alto
	var tinte := PackedColorArray()
	for v in bordo:
		tinte.append(Color("3d83a8").lerp(Color("245a78"), v.y / size.y))
	draw_polygon(bordo, tinte)
	var c := size / 2.0 + Vector2(0, size.y * 0.02)
	var r := minf(size.x * 0.4, size.y * 0.62)
	var schiaccia := Vector2(1.0, minf(0.62, size.y * 0.42 / r))
	_ovale(c + Vector2(0, r * 0.07), r * 1.04, schiaccia, Color(0, 0.05, 0.1, 0.25))
	_ovale(c, r, schiaccia, Color("f7f1e2"))
	for i in 18:
		var t := TAU * i / 18.0
		_ovale(c + Vector2(cos(t), sin(t)) * r * 0.87 * schiaccia, r * 0.028, Vector2.ONE, Color("2f6f96"), 10)
	_ovale(c, r * 0.74, schiaccia, Color("e9e0ca"))
	_ovale(c, r * 0.68, schiaccia, _colore(0, "#d9a05b"))
	for i in 14:
		var g := i * 2.4
		var d := r * (0.1 + (i % 4) * 0.14)
		var p := c + Vector2(cos(g) * d, sin(g) * d) * schiaccia
		var colore := _colore(1 + i % 2, "#c8402f" if i % 2 == 0 else "#4f7a3a")
		_ovale(p + Vector2(0, 1.5), r * (0.055 + (i % 3) * 0.02), Vector2.ONE, Color(0, 0, 0, 0.18), 14)
		_ovale(p, r * (0.055 + (i % 3) * 0.02), Vector2.ONE, colore, 14)
	# tutto il piatto in un disegno solo: erano 50 a scheda, e in un archivio pieno pesavano più della masseria
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _facce, _punti, _tinte)
	_punti.clear()
	_tinte.clear()
	_facce.clear()


## Un ovale pieno col bordo sfumato di un punto, aggiunto alla maglia del piatto
func _ovale(centro: Vector2, raggio: float, schiaccia: Vector2, colore: Color, lati: int = 40) -> void:
	var primo := _punti.size()
	var fuori := Color(colore, 0.0)
	_punti.append(centro)
	_tinte.append(colore)
	for i in lati:
		var t := TAU * i / lati
		var verso := Vector2(cos(t), sin(t))
		_punti.append(centro + verso * raggio * schiaccia)
		_punti.append(centro + verso * raggio * schiaccia + verso)
		_tinte.append(colore)
		_tinte.append(fuori)
		var a := primo + 1 + i * 2
		var b := primo + 1 + ((i + 1) % lati) * 2
		_facce.append_array([primo, a, b, a, a + 1, b, b, a + 1, b + 1])
