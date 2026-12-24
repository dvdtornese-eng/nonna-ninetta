class_name FotoRete
extends Control

signal arrivata()  ## la foto è scaricata e si vede: allora si scrive anche di chi è

## La foto di un piatto presa dal sito, con gli angoli tondi e il ritaglio che riempie.
## Finché viaggia c'è un fondo color sabbia; se non c'è o non arriva si vede il piatto disegnato (disegno_piatto.gd),
## che costa caro: disegnarlo per ogni foto in arrivo fermava il gioco a ogni pagina di ricette.
## Si scarica solo quando è in vista; le foto già viste restano in memoria.

const MASSIME := 40  ## foto tenute in memoria
const FONDO := Color("e9dcb9")
static var _tenute: Dictionary = {}

var indirizzo := ""
var colori: Array = []
var ricetta: Dictionary = {}  ## serve a scegliere che cosa disegnare
var raggio_alto := 16.0
var raggio_basso := 0.0
var _foto: Texture2D
var _chiesta := false
var _manca := false  ## non c'è o non è arrivata: si disegna il piatto


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


func imposta(url: String, r: Dictionary) -> void:
	indirizzo = url
	ricetta = r
	colori = r.get("colori", [])
	_foto = _tenute.get(url)
	_chiesta = _foto != null or url == ""
	_manca = url == ""
	queue_redraw()


func ha_foto() -> bool:
	return _foto != null


func _ready() -> void:
	resized.connect(queue_redraw)


func _scarica() -> void:
	if not is_inside_tree():
		return  # la carta se n'è andata prima del giro dopo: la foto si chiederà se torna in vista
	_chiesta = true
	var http := HTTPRequest.new()
	http.use_threads = false
	http.timeout = 20.0
	add_child(http)
	var cookie := Avvio.parametro("cookie")  # solo nelle prove native: sul web lo manda il browser
	if http.request(indirizzo, PackedStringArray(["Cookie: " + cookie]) if cookie != "" else PackedStringArray()) != OK:
		http.queue_free()
		_disegna_piatto()
		return
	var r: Array = await http.request_completed
	http.queue_free()
	var img := immagine(r[3]) if r[0] == HTTPRequest.RESULT_SUCCESS and r[1] == 200 else null
	if img == null:
		_disegna_piatto()
		return
	if img.get_width() > 640:
		img.resize(640, int(640.0 * img.get_height() / img.get_width()), Image.INTERPOLATE_LANCZOS)
	img.generate_mipmaps()
	_foto = ImageTexture.create_from_image(img)
	if _tenute.size() >= MASSIME:
		_tenute.erase(_tenute.keys()[0])
	_tenute[indirizzo] = _foto
	queue_redraw()
	arrivata.emit()


## Il segno che la foto sta arrivando: sul riquadro grande lo dice a parole, sulle miniature tre puntini
func _in_arrivo() -> void:
	var colore := Color("7a6440")
	if size.x >= 200.0:
		draw_string(get_theme_default_font(), Vector2(0, size.y / 2.0 + 5.0), "Carico la foto…", HORIZONTAL_ALIGNMENT_CENTER, size.x, 16, colore)
		return
	for i: int in [-1, 0, 1]:
		draw_circle(size / 2.0 + Vector2(i * 11.0, 0), 3.0, colore)


func _disegna_piatto() -> void:
	_manca = true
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
	if not _manca:
		draw_colored_polygon(bordo, FONDO)
		_in_arrivo()
		return
	var d := DisegnoPiatto.new()
	d.componi(size, bordo, ricetta, colori)
	# tutto il piatto in un disegno solo: erano 50 a scheda, e in un archivio pieno pesavano più della masseria
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), d.facce, d.punti, d.tinte)
