extends Control
## La pianta della masseria vista dall'alto (nord in su, il mare in basso), fuori o dentro casa. Un tasto per luogo,
## messo dov'è davvero: toccandolo la nonna ci va. Il segno fico è la nonna, dov'è adesso.
## Edifici, muretti, scogli, piante e mobili vengono da mappa_dati.gd (ricavati dai modelli, vedi mappa_cuoci.gd);
## le postazioni da nonna/luoghi.gd; le stanze da casa/stanze.gd.

const Dati := preload("res://ui/viste/mappa_dati.gd")
const Postazioni := preload("res://nonna/luoghi.gd")
const Stanze := preload("res://casa/stanze.gd")

const CENTRO_FUORI := Vector2(3.0, 10.5)  ## metri (x, z) al centro del disegno
const LARGA := 38.0  ## metri che devono stare in larghezza
const ALTA := 54.0  ## …e in altezza
const PIENA := 1.3  ## dentro, la profondità è un poco allargata perché i tasti ci stiano
const FASCIA := 50.0  ## punti sopra e sotto le stanze per i tasti
const FUOCO := Vector2(0.09, -2.25)  ## il focolare e la bocca del forno, nelle coordinate degli interni
const FORNO := Vector2(-2.29, -1.2)
## da che parte del suo punto va il tasto; «su» e «giu» dentro casa sono le due fasce fuori dai muri
const VERSO := {&"pozzo": "giu", &"orto": "su", &"uliveto": "sx", &"belvedere": "dx",
	&"cantina": "giu", &"forno": "sx", &"focolare": "su", &"sala": "su", &"dispensa": "giu", &"tavola": "dx"}

const TERRA := Color("e3c795")
const COTTO := Color("e9cfa6")
const CALCE := Color("fffaf0")
const PIETRA := Color("9b8159")
const INCHIOSTRO := Color("2a2016")
const FICO := Color("b02f5a")
const MARE := Color("8ec3d1")
const VITE := Color("7d9445")
const ORTO := Color("4f8a3a")
const ULIVO := Color("7f9073")
const ALBERO := Color("47662f")
const LEGNO := Color("8a5a34")
const SENTIERO := Color("f4e4bd")

var dentro := false
var _tasti := {}  ## luogo → Button
var _segno := Control.new()  ## la nonna, disegnata sopra i tasti
var _nonna := Vector2.INF  ## dov'è, in metri; INF se è nell'altra pianta o non c'è


func _init(di_dentro := false) -> void:
	dentro = di_dentro
	mouse_filter = Control.MOUSE_FILTER_PASS
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clip_contents = true
	custom_minimum_size.y = 260.0
	_segno.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_segno.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_segno.draw.connect(_disegna_nonna)


## I tasti dei luoghi di questa pianta, fra quelli dove la nonna sa andare
func metti(luoghi: Array[StringName], premuto: Callable) -> void:
	for chiave in luoghi:
		if not Postazioni.stazioni().has(chiave) or bool(Postazioni.stazioni()[chiave].dentro) != dentro:
			continue
		var b := Pezzi.bottone(Luoghi.nome(chiave), func() -> void: premuto.call(chiave), &"Chip")
		b.toggle_mode = true
		b.accessibility_name = "Manda la nonna %s" % Luoghi.DOVE.get(chiave, "lì")
		add_child(b)
		b.minimum_size_changed.connect(_posa)
		_tasti[chiave] = b
	add_child(_segno)
	_posa()


func tasti() -> Dictionary:
	return _tasti


## Dove sta adesso la nonna: (x, z), il luogo dove va o sta
func aggiorna(dove: Vector2, luogo: StringName) -> void:
	_nonna = dove
	for chiave: StringName in _tasti:
		(_tasti[chiave] as Button).set_pressed_no_signal(chiave == Luoghi.tasto_di(luogo))
	_segno.queue_redraw()


func _notification(che: int) -> void:
	if che == NOTIFICATION_RESIZED:
		var h: float
		if dentro:
			h = 5.6 * _scala().y + 2.0 * FASCIA + 8.0
		else:
			# col telefono girato il pannello è basso: la pianta si fa più piccola, per vederne di più
			var basso := is_inside_tree() and get_viewport_rect().size.y < Misure.CORTO
			h = 300.0 if basso else clampf(size.x * 1.1, 320.0, 420.0)
		h = roundf(h)
		if not is_equal_approx(custom_minimum_size.y, h):
			custom_minimum_size.y = h
		_posa()
		queue_redraw()
		_segno.queue_redraw()


## punti per metro, lungo x e lungo z
func _scala() -> Vector2:
	if dentro:
		var s := maxf(4.0, (size.x - 12.0) / 18.6)
		return Vector2(s, s * PIENA)
	var k := maxf(1.0, minf(size.x / LARGA, size.y / ALTA))
	return Vector2(k, k)


## Dove cade un punto del mondo (x, z) nel disegno
func punto(x: float, z: float) -> Vector2:
	var centro := Vector2(0.4, 0.0) if dentro else CENTRO_FUORI
	return size / 2.0 + (Vector2(x, z) - centro) * _scala()


func _metri(chiave: StringName) -> Vector2:
	var p: Vector3 = Postazioni.nodi()[chiave].p
	return Vector2(p.x, p.z)


## Ogni tasto dalla sua parte; se ne copre un altro si sposta di poco, su, giù o di lato
func _posa() -> void:
	if size.x < 10.0 or size.y < 10.0:
		return
	var presi: Array[Rect2] = []
	for chiave: StringName in _tasti:
		var b: Button = _tasti[chiave]
		var m := b.get_combined_minimum_size()
		var q := _metri(chiave)
		var p := punto(q.x, q.y)
		var dove := p - m / 2.0
		match str(VERSO.get(chiave, "su")):
			"su":
				dove.y = 3.0 if dentro else p.y - m.y - 9.0
			"giu":
				dove.y = size.y - m.y - 3.0 if dentro else p.y + 9.0
			"sx":
				dove.x = p.x - m.x - 9.0
			"dx":
				dove.x = p.x + 9.0
		var limite := Vector2(maxf(3.0, size.x - m.x - 3.0), maxf(3.0, size.y - m.y - 3.0))
		var r := Rect2(dove.clamp(Vector2(3, 3), limite), m)
		for passo: Vector2 in [Vector2.ZERO, Vector2(0, 1), Vector2(0, -1), Vector2(1, 0), Vector2(-1, 0), Vector2(0, 2), Vector2(0, -2), Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1), Vector2(2, 0), Vector2(-2, 0)]:
			var prova := Rect2((r.position + passo * Vector2(m.x * 0.55, m.y + 3.0)).clamp(Vector2(3, 3), limite), m)
			if not presi.any(func(o: Rect2) -> bool: return o.grow(1.0).intersects(prova)):
				r = prova
				break
		presi.append(r)
		b.position = r.position.round()
		b.size = m
	queue_redraw()


func _draw() -> void:
	var fondo := StyleBoxFlat.new()
	fondo.bg_color = Color("d9bf8e") if dentro else TERRA
	fondo.set_corner_radius_all(18)
	draw_style_box(fondo, Rect2(Vector2.ZERO, size))
	if size.x < 10.0:
		return
	if dentro:
		_disegna_casa()
	else:
		_disegna_masseria()
	# il filo dal tasto al suo punto
	for chiave: StringName in _tasti:
		var b: Button = _tasti[chiave]
		var q := _metri(chiave)
		var p := punto(q.x, q.y)
		draw_line(p, b.position + b.size / 2.0, Color(INCHIOSTRO, 0.55), 1.5, true)
		draw_circle(p, 4.5, CALCE, true, -1.0, true)
		draw_circle(p, 2.8, INCHIOSTRO, true, -1.0, true)


func _sagoma(piatta: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(0, piatta.size(), 2):
		out.append(punto(piatta[i], piatta[i + 1]))
	return out


func _pieno(piatta: Array, colore: Color, filo: Color) -> void:
	var p := _sagoma(piatta)
	# un contorno che si incrocia non si può riempire: resta il filo
	if not Geometry2D.triangulate_polygon(p).is_empty():
		draw_colored_polygon(p, colore)
	p.append(p[0])
	draw_polyline(p, filo, 1.0, true)


func _macchie(piatta: Array, raggio: float, colore: Color) -> void:
	for i in range(0, piatta.size(), 2):
		draw_circle(punto(piatta[i], piatta[i + 1]), raggio, colore, true, -1.0, true)


func _scritta(testo: String, x: float, z: float, colore := INCHIOSTRO, misura := 16) -> void:
	var font := get_theme_font(&"font", &"Mano")
	var w := font.get_string_size(testo, HORIZONTAL_ALIGNMENT_LEFT, -1, misura).x
	draw_string(font, punto(x, z) + Vector2(-w / 2.0, misura * 0.35), testo, HORIZONTAL_ALIGNMENT_LEFT, -1, misura, colore)


func _disegna_masseria() -> void:
	var k := _scala().x
	# il mare a sud, sotto gli scogli
	var riva := punto(0.0, 36.0).y
	if riva < size.y:
		draw_rect(Rect2(0, riva, size.x, size.y - riva), MARE)
	# i sentieri che la nonna percorre
	var nodi := Postazioni.nodi()
	var visti := {}
	for arco: Array in Postazioni.ARCHI:
		var a: Vector3 = nodi[StringName(arco[0])].p
		var b: Vector3 = nodi[StringName(arco[1])].p
		if not bool(nodi[StringName(arco[0])].dentro) and not visti.has(str(arco)):
			visti[str(arco)] = true
			draw_line(punto(a.x, a.z), punto(b.x, b.z), SENTIERO, maxf(3.0, k * 1.1), true)
	_macchie(Dati.ORTO, maxf(1.2, k * 0.28), ORTO)
	_macchie(Dati.VITI, maxf(1.2, k * 0.36), VITE)
	for muro: Array in Dati.MURI:
		_pieno(muro, PIETRA, PIETRA)  # sono a pezzi accostati: un filo scuro mostrerebbe le giunte
	for scoglio: Array in Dati.SCOGLI:
		_pieno(scoglio, Color("a8977c"), Color(INCHIOSTRO, 0.3))
	_macchie(Dati.ALBERI, maxf(2.5, k * 1.1), ALBERO)
	for i in range(0, Dati.ULIVI.size(), 2):
		var c := punto(Dati.ULIVI[i], Dati.ULIVI[i + 1])
		draw_circle(c + Vector2(1.5, 2), k * 1.5, Color(INCHIOSTRO, 0.14), true, -1.0, true)
		draw_circle(c, k * 1.5, ULIVO, true, -1.0, true)
	for casa: Array in Dati.EDIFICI:
		_pieno(casa, CALCE, Color(INCHIOSTRO, 0.55))
	# il pozzo e la porta di casa
	draw_circle(punto(0, 0), maxf(4.0, k * 1.2), PIETRA, true, -1.0, true)
	draw_circle(punto(0, 0), maxf(2.0, k * 0.55), Color("3f6b78"), true, -1.0, true)
	var porta: Vector3 = nodi[&"porta_fuori"].p
	draw_rect(Rect2(punto(porta.x - 0.8, porta.z - 1.9), Vector2(1.6, 0.9) * k), LEGNO)
	_scritta("la casa", 14.0, -12.0)
	_scritta("vigna", -9.5, 14.0, Color("3f4d1f"))
	var mare := get_theme_font(&"font", &"Mano")
	draw_string(mare, Vector2(punto(15.0, 0).x, minf(punto(0, 37.5).y, size.y - 7.0)), "il mare", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("15475c"))
	draw_string(get_theme_font(&"font", &"Sopra"), Vector2(size.x - 34, 20), "N ↑", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, INCHIOSTRO)


func _disegna_casa() -> void:
	var fondo := Stanze.PROFONDITA
	for stanza: StringName in Stanze.ORDINE:
		var m: Dictionary = Stanze.MISURE[stanza]
		var da := punto(m.x0, -fondo)
		var area := Rect2(da, punto(m.x1, fondo) - da)
		draw_rect(area, COTTO)
		draw_rect(area.grow(2.5), CALCE, false, 5.0)
	# gli archi fra le stanze, aperti, e la porta sull'aia
	for x: float in Stanze.MURI_X:
		draw_line(punto(x, -1.1), punto(x, 1.1), COTTO, punto(0.36, 0).x - punto(0, 0).x + 6.0)
	draw_line(punto(-1.05, fondo), punto(1.05, fondo), LEGNO, 6.0)
	for x: float in [-2.2, -6.3, 6.7]:  # le finestre a sud
		draw_line(punto(x - 0.55, fondo), punto(x + 0.55, fondo), MARE, 4.0)
	for mobile: Array in Dati.ARREDI:
		var da := punto(mobile[0], mobile[1])
		draw_rect(Rect2(da, punto(mobile[2], mobile[3]) - da), Color(LEGNO, 0.8))
	var s := _scala().x
	var fuoco := punto(FUOCO.x, FUOCO.y)
	draw_circle(fuoco, maxf(3.0, s * 0.45), Color("c2451f"), true, -1.0, true)
	draw_circle(fuoco, maxf(1.5, s * 0.22), Color("ffc14d"), true, -1.0, true)
	draw_circle(punto(FORNO.x, FORNO.y), maxf(3.0, s * 0.4), Color("5a3420"), true, -1.0, true)
	_scritta("cucina", 2.3, -0.9)  # cantina e sala hanno il loro tasto


## Il segno della nonna: tondo fico bordato di calce, col nome
func _disegna_nonna() -> void:
	if _nonna == Vector2.INF or size.x < 10.0:
		return
	var p := punto(_nonna.x, _nonna.y).clamp(Vector2(11, 11), size - Vector2(11, 11))
	_segno.draw_circle(p, 12.0, Color(FICO, 0.28), true, -1.0, true)
	_segno.draw_circle(p, 8.5, CALCE, true, -1.0, true)
	_segno.draw_circle(p, 6.5, FICO, true, -1.0, true)
	# lo chignon: si riconosce anche senza colore
	_segno.draw_circle(p + Vector2(0, -2.0), 2.4, CALCE, true, -1.0, true)
