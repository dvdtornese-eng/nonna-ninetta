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


func _draw() -> void:
	if scia.is_empty():
		return
	var punta := scia[scia.size() - 1]
	match segno(percorso):
		&"linea":
			var capi := _capi(percorso)
			_tratti(PackedVector2Array([capi[0], capi[1]]))
			_freccia(capi[1], (capi[1] - capi[0]).normalized())
			if not sola_andata:
				_freccia(capi[0], (capi[0] - capi[1]).normalized())
		&"giro":
			_tratti(percorso)
			for quota: float in [0.3, 0.75]:
				var i := clampi(int(percorso.size() * quota), 1, percorso.size() - 1)
				if percorso[i] != percorso[i - 1]:
					_freccia(percorso[i], (percorso[i] - percorso[i - 1]).normalized())
		_:
			for k in 2:
				var q := fposmod(_fase + k * 0.5, 1.0)
				draw_arc(punta, 14.0 + 30.0 * q, 0.0, TAU, 40, Color(SCURO, 0.5 * (1.0 - q)), 6.0, true)
				draw_arc(punta, 14.0 + 30.0 * q, 0.0, TAU, 40, Color(CHIARO, 1.0 - q), 3.0, true)
	for i in scia.size() - 1:
		var k := float(i + 1) / scia.size()
		draw_circle(scia[i], 3.0 + 6.0 * k, Color(CHIARO, 0.15 + 0.35 * k))
	if cerchio >= 0.0:  # il cerchio che si chiude: «resta giù»
		draw_arc(punta, 24.0, 0.0, TAU, 48, Color(SCURO, 0.55), 8.0, true)
		draw_arc(punta, 24.0, -PI / 2.0, -PI / 2.0 + TAU * cerchio, 48, Color("f4b23e"), 5.0, true)
	if granelli:
		for k in 14:
			var q := fposmod(_fase * 2.0 + k * 0.173, 1.0)
			var g := punta + Vector2(sin(k * 4.7) * (6.0 + 16.0 * q), 6.0 + 46.0 * q)
			draw_circle(g, 3.6, Color(SCURO, 0.6 * (1.0 - q)))
			draw_circle(g, 2.4, Color(CHIARO, 1.0 - q * 0.6))
	_mano(punta)


func _tratti(strada: PackedVector2Array) -> void:
	var resto := 0.0
	for i in strada.size() - 1:
		var lungo := strada[i].distance_to(strada[i + 1])
		var d := resto
		while d < lungo:
			var p := strada[i].lerp(strada[i + 1], d / lungo)
			draw_circle(p, 4.6, SCURO)
			draw_circle(p, 3.0, CHIARO)
			d += 15.0
		resto = d - lungo


func _freccia(punta: Vector2, verso: Vector2) -> void:
	var lato := verso.orthogonal()
	var p := punta + verso * 8.0
	var forma := PackedVector2Array([p + verso * 12.0, p - verso * 6.0 + lato * 13.0, p - verso * 6.0 - lato * 13.0])
	draw_colored_polygon(forma, CHIARO)
	forma.append(forma[0])
	draw_polyline(forma, SCURO, 2.5, true)


func _capsula(a: Vector2, b: Vector2, r: float, colore: Color) -> void:
	draw_line(a, b, colore, r * 2.0, true)
	draw_circle(a, r, colore)
	draw_circle(b, r, colore)


## La mano con l'indice teso: la punta del dito sta in `p`, la mano viene dal basso a destra
func _mano(p: Vector2) -> void:
	var pezzi := [
		[Vector2(2, 3), Vector2(13, 28), 7.5],  # indice
		[Vector2(18, 34), Vector2(24, 48), 14.0],  # palmo
		[Vector2(21, 24), Vector2(24, 34), 6.5],  # medio piegato
		[Vector2(30, 27), Vector2(31, 36), 6.0],  # anulare piegato
		[Vector2(1, 33), Vector2(14, 44), 6.5],  # pollice
		[Vector2(24, 48), Vector2(31, 64), 12.0],  # polso
	]
	draw_circle(p, 13.0, Color(CHIARO, 0.45))
	for c: Array in pezzi:
		_capsula(p + c[0] + Vector2(3, 6), p + c[1] + Vector2(3, 6), c[2] + 2.0, Color(0.1, 0.06, 0.03, 0.22))
	for c: Array in pezzi:
		_capsula(p + c[0], p + c[1], c[2] + 2.5, SCURO)
	for c: Array in pezzi:
		_capsula(p + c[0], p + c[1], c[2], PELLE)
	draw_circle(p + Vector2(3, 5), 3.2, Color("fbe4cf"))  # l'unghia
