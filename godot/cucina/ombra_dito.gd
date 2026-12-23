extends Control
## La mano che fa vedere il gesto, senza bisogno di leggere: la strada tratteggiata con la punta di freccia (andare,
## avanti e indietro, in tondo), o le onde di «premi qui»; il dito la percorre finché non si comincia. Non si tocca.
## `scia` sono i punti già passati (l'ultimo è la punta del dito); `percorso` tutta la strada.

const CHIARO := Color("fff6e4")
const SCURO := Color(0.16, 0.1, 0.06, 0.9)
const PELLE := Color("f2c9a0")
const FERMO_PT := 16.0  ## una strada più corta di così è «premi qui»

var scia := PackedVector2Array()
var percorso := PackedVector2Array()
var cerchio := -1.0  ## 0…1: quanto si sta tenendo premuto
var sola_andata := false  ## da qui a lì (freccia sola), non avanti e indietro
var granelli := false  ## si sparge: dal dito cadono i granelli
var _fase := 0.0


func mostra(punti: PackedVector2Array, giro: float = -1.0, strada: PackedVector2Array = PackedVector2Array(), andata: bool = false, sparge: bool = false) -> void:
	if punti.is_empty() and scia.is_empty():
		return
	scia = punti
	cerchio = giro
	percorso = strada
	sola_andata = andata
	granelli = sparge
	_fase = fposmod(Time.get_ticks_msec() / 900.0, 1.0)
	queue_redraw()


## Che segno serve per questa strada: &"premi", &"linea" (due capi), &"giro"
static func segno(strada: PackedVector2Array) -> StringName:
	if strada.size() < 2:
		return &"premi"
	var capi := _capi(strada)
	var a: Vector2 = capi[0]
	var b: Vector2 = capi[1]
	if a.distance_to(b) < FERMO_PT:
		return &"premi"
	var scarto := 0.0
	for p in strada:
		scarto = maxf(scarto, p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)))
	return &"linea" if scarto < a.distance_to(b) * 0.2 else &"giro"


## I due punti più lontani fra loro, nell'ordine in cui si percorrono
static func _capi(strada: PackedVector2Array) -> Array:
	var a := strada[0]
	var b := strada[0]
	for i in strada.size():
		for j in range(i + 1, strada.size()):
			if strada[i].distance_squared_to(strada[j]) > a.distance_squared_to(b):
				a = strada[i]
				b = strada[j]
	return [a, b]


## Triangoli messi insieme: tutta una parte della mano in un disegno solo (cerchio per cerchio erano cento chiamate,
## sopra il tetto del telefono). Ogni pezzo ha un filo sfumato di un punto attorno, così l'orlo resta morbido.
class Forma:
	var punti := PackedVector2Array()
	var tinte := PackedColorArray()
	var indici := PackedInt32Array()

	func convesso(contorno: PackedVector2Array, colore: Color) -> void:
		var n := contorno.size()
		var primo := punti.size()
		var mezzo := Vector2.ZERO
		for p in contorno:
			mezzo += p / n
		for p in contorno:
			punti.append(p)
			punti.append(p + (p - mezzo).normalized())
			tinte.append(colore)
			tinte.append(Color(colore, 0.0))
		for i in n:
			var a := primo + i * 2
			var b := primo + (i + 1) % n * 2
			indici.append_array([a, a + 1, b + 1, a, b + 1, b])
			if i > 0 and i < n - 1:
				indici.append_array([primo, a, b])

	func disco(p: Vector2, r: float, colore: Color) -> void:
		var lati := clampi(int(r) + 8, 10, 24)
		var c := PackedVector2Array()
		for i in lati:
			c.append(p + Vector2.from_angle(TAU * i / lati) * r)
		convesso(c, colore)

	func capsula(a: Vector2, b: Vector2, r: float, colore: Color) -> void:
		var verso := (b - a).angle()
		var c := PackedVector2Array()
		for i in 9:
			c.append(b + Vector2.from_angle(verso - PI / 2.0 + PI * i / 8.0) * r)
		for i in 9:
			c.append(a + Vector2.from_angle(verso + PI / 2.0 + PI * i / 8.0) * r)
		convesso(c, colore)

	## un arco largo `largo` da `da` per `quanto` radianti (tutto il giro se non si dice)
	func anello(mezzo: Vector2, r: float, largo: float, colore: Color, da: float = 0.0, quanto: float = TAU) -> void:
		var passi := maxi(2, int(40.0 * absf(quanto) / TAU))
		var primo := punti.size()
		for i in passi + 1:
			var d := Vector2.from_angle(da + quanto * i / passi)
			for q: Array in [[-largo / 2.0 - 1.0, 0.0], [-largo / 2.0, colore.a], [largo / 2.0, colore.a], [largo / 2.0 + 1.0, 0.0]]:
				punti.append(mezzo + d * (r + q[0]))
				tinte.append(Color(colore, q[1]))
		for i in passi:
			var a := primo + i * 4
			for k in 3:
				indici.append_array([a + k, a + k + 1, a + k + 5, a + k, a + k + 5, a + k + 4])

	func disegna(su: RID) -> void:
		if not indici.is_empty():
			RenderingServer.canvas_item_add_triangle_array(su, indici, punti, tinte)


static var _la_mano: Forma  ## la mano col dito in (0, 0): si costruisce una volta sola
var _la_strada: Forma  ## la strada tratteggiata con le frecce: si rifà solo quando la strada cambia
var _strada_di: Array = []


func _draw() -> void:
	if scia.is_empty():
		return
	var punta := scia[scia.size() - 1]
	var che := segno(percorso)
	var mosso := Forma.new()  # ciò che cambia a ogni fotogramma
	if che == &"premi":
		for k in 2:
			var q := fposmod(_fase + k * 0.5, 1.0)
			mosso.anello(punta, 14.0 + 30.0 * q, 6.0, Color(SCURO, 0.5 * (1.0 - q)))
			mosso.anello(punta, 14.0 + 30.0 * q, 3.0, Color(CHIARO, 1.0 - q))
	else:
		if _strada_di != [percorso, sola_andata]:
			_strada_di = [percorso, sola_andata]
			_la_strada = _fai_strada(che)
		_la_strada.disegna(get_canvas_item())
	for i in scia.size() - 1:
		var k := float(i + 1) / scia.size()
		mosso.disco(scia[i], 3.0 + 6.0 * k, Color(CHIARO, 0.15 + 0.35 * k))
	if cerchio >= 0.0:  # il cerchio che si chiude: «resta giù»
		mosso.anello(punta, 24.0, 8.0, Color(SCURO, 0.55))
		mosso.anello(punta, 24.0, 5.0, Color("f4b23e"), -PI / 2.0, TAU * cerchio)
	if granelli:
		for k in 14:
			var q := fposmod(_fase * 2.0 + k * 0.173, 1.0)
			var g := punta + Vector2(sin(k * 4.7) * (6.0 + 16.0 * q), 6.0 + 46.0 * q)
			mosso.disco(g, 3.6, Color(SCURO, 0.6 * (1.0 - q)))
			mosso.disco(g, 2.4, Color(CHIARO, 1.0 - q * 0.6))
	mosso.disco(punta, 13.0, Color(CHIARO, 0.45))
	mosso.disegna(get_canvas_item())
	if _la_mano == null:
		_la_mano = _fai_mano()
	draw_set_transform(punta)
	_la_mano.disegna(get_canvas_item())
	draw_set_transform(Vector2.ZERO)


func _fai_strada(che: StringName) -> Forma:
	var f := Forma.new()
	if che == &"linea":
		var capi := _capi(percorso)
		_tratti(f, PackedVector2Array([capi[0], capi[1]]))
		_freccia(f, capi[1], (capi[1] - capi[0]).normalized())
		if not sola_andata:
			_freccia(f, capi[0], (capi[0] - capi[1]).normalized())
	else:
		_tratti(f, percorso)
		for quota: float in [0.3, 0.75]:
			var i := clampi(int(percorso.size() * quota), 1, percorso.size() - 1)
			if percorso[i] != percorso[i - 1]:
				_freccia(f, percorso[i], (percorso[i] - percorso[i - 1]).normalized())
	return f


func _tratti(f: Forma, strada: PackedVector2Array) -> void:
	var resto := 0.0
	for i in strada.size() - 1:
		var lungo := strada[i].distance_to(strada[i + 1])
		var d := resto
		while d < lungo:
			var p := strada[i].lerp(strada[i + 1], d / lungo)
			f.disco(p, 4.6, SCURO)
			f.disco(p, 3.0, CHIARO)
			d += 15.0
		resto = d - lungo


func _freccia(f: Forma, punta: Vector2, verso: Vector2) -> void:
	var lato := verso.orthogonal()
	var p := punta + verso * 8.0
	f.convesso(PackedVector2Array([p + verso * 15.5, p - verso * 8.0 + lato * 16.0, p - verso * 8.0 - lato * 16.0]), SCURO)
	f.convesso(PackedVector2Array([p + verso * 11.0, p - verso * 5.5 + lato * 11.5, p - verso * 5.5 - lato * 11.5]), CHIARO)


## La mano con l'indice teso: la punta del dito sta in (0, 0), la mano viene dal basso a destra
static func _fai_mano() -> Forma:
	var pezzi := [
		[Vector2(2, 3), Vector2(13, 28), 7.5],  # indice
		[Vector2(18, 34), Vector2(24, 48), 14.0],  # palmo
		[Vector2(21, 24), Vector2(24, 34), 6.5],  # medio piegato
		[Vector2(30, 27), Vector2(31, 36), 6.0],  # anulare piegato
		[Vector2(1, 33), Vector2(14, 44), 6.5],  # pollice
		[Vector2(24, 48), Vector2(31, 64), 12.0],  # polso
	]
	var f := Forma.new()
	for c: Array in pezzi:
		f.capsula(c[0] + Vector2(3, 6), c[1] + Vector2(3, 6), c[2] + 2.0, Color(0.1, 0.06, 0.03, 0.22))
	for c: Array in pezzi:
		f.capsula(c[0], c[1], c[2] + 2.5, SCURO)
	for c: Array in pezzi:
		f.capsula(c[0], c[1], c[2], PELLE)
	f.disco(Vector2(3, 5), 3.2, Color("fbe4cf"))  # l'unghia
	return f
