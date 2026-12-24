extends RefCounted
## La porta di casa: due battenti di tavole smussate, verniciati di verde mare e consumati (scrostature fino al legno,
## il piede sbiadito e sporco), traverse e saette, bandelle di ferro battuto coi chiodi sui cardini, saliscendi,
## pomello d'ottone e bocchetta della chiave. Stanno aperti verso il muro, 30° oltre la squadra.

const F := preload("res://casa/forme.gd")
const C := preload("res://casa/cose.gd")

const VERDE := Color(0.5, 0.74, 0.7)  # chiaro: in casa la luce è poca e i colori pieni diventano neri
const SBIADITO := Color(0.8, 0.86, 0.76)
const LEGNO := Color(0.82, 0.68, 0.48)
const FERRO := Color(0.36, 0.29, 0.25)
const CHIODO := Color(0.62, 0.52, 0.4)
const LARGA := 0.14  ## di un'asse
const GROSSA := 0.042


static func battenti(o: F, l: F) -> void:
	for lato: float in [-1.0, 1.0]:
		var cardine := Vector3(0.8 * lato, 0.0, 2.8)
		var lungo := Vector3(0.5 * lato, 0.0, -0.866)  # dal cardine al bordo libero
		var vista := Vector3.UP.cross(lungo).normalized() * lato  # la faccia che guarda la stanza
		if vista.dot(Vector3(-lato, 0, 0)) < 0.0:
			vista = -vista
		_battente(o, l, cardine, lungo, vista, int(lato) + 3)


## la tinta di un pezzo verniciato: ogni asse la sua, sbiadita e poi sporca verso terra, scura negli smussi
static func _vernice(seme: int, base: Color, piede: bool) -> Callable:
	var tono := base.darkened(0.12 * RifattiCasa.caso(seme, 7.0)).lightened(0.06 * RifattiCasa.caso(seme, 9.0))
	return func(q: Vector3, faccia: int) -> Color:
		var c := tono
		if piede:
			var y := (q.y + 1.0) * 1.07  # metri da terra, all'incirca
			var onda := RifattiCasa.caso(roundf(y * 14.0), seme, roundf(q.x))
			c = c.lerp(SBIADITO, (1.0 - smoothstep(0.15, 1.0, y + 0.25 * onda)) * 0.65)
			c = c.darkened(0.3 * (1.0 - smoothstep(0.02, 0.22, y)) + 0.07 * onda)
		return c.darkened(0.42) if faccia == 1 or faccia == 7 or faccia == 3 or faccia == 5 else c


static func _battente(o: F, l: F, cardine: Vector3, lungo: Vector3, vista: Vector3, seme: int) -> void:
	var su := Vector3.UP
	# x lungo il battente, z verso chi guarda (può essere una terna rovesciata: le facce sono doppie)
	var giro := Basis(lungo, su, vista)
	var p := func(u: float, y: float, fuori: float) -> Vector3: return cardine + lungo * u + su * y + vista * fuori
	var caso := RandomNumberGenerator.new()
	caso.seed = seme * 13
	for k in 5:
		var alta := 2.13 + caso.randf_range(-0.007, 0.007)
		o.smussata(p.call(0.005 + LARGA * (k + 0.5), 0.015 + alta * 0.5, 0.0), Vector3(LARGA - 0.003, alta, GROSSA), F.LEGNO,
			_vernice(seme * 10 + k, VERDE, true), giro, 0.01, 4, false)
	# le tre traverse e le due saette a Z, sopra le tavole
	var fuori := GROSSA * 0.5 + 0.012
	for y: float in [0.27, 1.08, 1.93]:
		o.smussata(p.call(0.355, y, fuori), Vector3(0.115, 0.685, 0.026), F.LEGNO, _vernice(seme + int(y * 10), VERDE.darkened(0.07), false),
			Basis(su, lungo, vista), 0.008, 2, false)
	for tratto: Array in [[0.33, 1.02], [1.14, 1.87]]:
		var da: Vector3 = p.call(0.09, tratto[0], fuori - 0.004)
		var a: Vector3 = p.call(0.62, tratto[1], fuori - 0.004)
		var d := (a - da).normalized()
		o.smussata((da + a) * 0.5, Vector3(0.09, da.distance_to(a), 0.02), F.LEGNO, _vernice(seme + int(tratto[0] * 7), VERDE.darkened(0.04), false),
			Basis(d.cross(vista).normalized(), d, vista), 0.007, 2, false)
	# l'altra faccia: solo le traverse
	for y: float in [0.27, 1.93]:
		o.scatola(p.call(0.355, y, -fuori), Vector3(0.68, 0.11, 0.022), F.LEGNO, VERDE.darkened(0.25), giro)
	_scrostature(o, p, lungo, vista, caso)
	_ferramenta(o, l, p, lungo, vista, seme)


## la vernice saltata fino al legno grigio-miele: schegge lungo la vena, fitte in basso e attorno alla maniglia
static func _scrostature(o: F, p: Callable, lungo: Vector3, vista: Vector3, caso: RandomNumberGenerator) -> void:
	for k in 44:
		var asse := caso.randi_range(0, 4)
		var u := 0.005 + LARGA * asse + (0.014 if caso.randf() < 0.5 else LARGA - 0.018) + caso.randf_range(-0.004, 0.004)
		var y := pow(caso.randf(), 2.2) * 1.9 + 0.035
		if k < 14:
			u = caso.randf_range(0.53, 0.68)
			y = caso.randf_range(0.86, 1.22)
		var grande := caso.randf_range(0.5, 1.0) * (1.5 if y < 0.35 else 1.0)
		var w := 0.01 * grande
		var h := 0.05 * grande * caso.randf_range(0.6, 1.4)
		var t := Transform3D(Basis(lungo, Vector3.UP, vista), p.call(u, y, GROSSA * 0.5 + 0.0004))
		var contorno := PackedVector2Array([Vector2(-w * caso.randf_range(0.4, 1.0), -h * 0.3), Vector2(w * 0.1, -h * caso.randf_range(0.6, 1.0)),
			Vector2(w, -h * 0.1), Vector2(w * caso.randf_range(0.2, 0.8), h * 0.45), Vector2(-w * 0.2, h), Vector2(-w, h * 0.2)])
		o.lastra(t, contorno, 0.0006, F.LEGNO, LEGNO.darkened(caso.randf() * 0.25).lerp(SBIADITO, caso.randf() * 0.25))


static func _ferramenta(o: F, l: F, p: Callable, lungo: Vector3, vista: Vector3, seme: int) -> void:
	var fuori := GROSSA * 0.5 + 0.025
	var base := Basis(lungo, Vector3.UP, vista)
	for y: float in [0.27, 1.93]:
		var t := Transform3D(base, p.call(0.0, y, fuori))
		# la bandella che si assottiglia e finisce a lancia
		o.lastra(t, PackedVector2Array([Vector2(0.0, -0.033), Vector2(0.45, -0.017), Vector2(0.45, 0.017), Vector2(0.0, 0.033)]), 0.007, F.LISCIO, FERRO)
		o.lastra(t, PackedVector2Array([Vector2(0.43, 0.0), Vector2(0.49, -0.042), Vector2(0.575, 0.0), Vector2(0.49, 0.042)]), 0.0072, F.LISCIO, FERRO)
		for u: float in [0.045, 0.17, 0.3, 0.49]:
			l.palla(p.call(u, y, fuori + 0.008), Vector3.ONE * 0.011, F.LISCIO, CHIODO, 5, 2)
		# l'occhio sul cardine
		o.tubo(PackedVector3Array([p.call(-0.004, y - 0.055, 0.02), p.call(-0.004, y + 0.055, 0.02)]), PackedFloat32Array([0.019]), F.LISCIO, FERRO, 9)
		l.palla(p.call(-0.004, y + 0.064, 0.02), Vector3(0.013, 0.015, 0.013), F.LISCIO, CHIODO, 5, 3)
	for y: float in [1.08]:
		for u: float in [0.05, 0.25, 0.45, 0.65]:
			l.palla(p.call(u, y, fuori + 0.001), Vector3(0.012, 0.012, 0.008), F.LISCIO, CHIODO, 5, 2)
	_pomello(o, l, p, lungo, vista)
	if seme > 3:
		# il saliscendi: la leva di ferro sul perno e il nasello sul bordo
		o.lastra(Transform3D(base, p.call(0.47, 1.16, fuori - 0.008)), PackedVector2Array([Vector2(0, -0.013), Vector2(0.23, -0.009),
			Vector2(0.23, 0.009), Vector2(0, 0.013)]), 0.012, F.LISCIO, FERRO.lightened(0.08))
		l.palla(p.call(0.485, 1.16, fuori + 0.006), Vector3.ONE * 0.014, F.LISCIO, CHIODO, 6, 3)
		o.scatola(p.call(0.66, 1.16, fuori + 0.008), Vector3(0.018, 0.05, 0.016), F.LISCIO, FERRO, base)
	else:
		# la bocchetta della chiave
		var b := Transform3D(base, p.call(0.6, 1.16, GROSSA * 0.5))
		o.lastra(b, PackedVector2Array([Vector2(-0.022, -0.035), Vector2(0.022, -0.035), Vector2(0.028, 0.01), Vector2(0, 0.045), Vector2(-0.028, 0.01)]),
			0.006, F.LISCIO, CHIODO)
		o.lastra(b, PackedVector2Array([Vector2(-0.004, -0.02), Vector2(0.004, -0.02), Vector2(0.007, 0.004), Vector2(0, 0.012), Vector2(-0.007, 0.004)]),
			0.0065, F.LISCIO, Color(0.08, 0.06, 0.05))


## Il pomello d'ottone sul suo rosone: sporge quattro dita, chiaro e col lucido in alto (i dischi piatti di ferro,
## in ombra, parevano due buchi nella porta)
static func _pomello(o: F, l: F, p: Callable, lungo: Vector3, vista: Vector3) -> void:
	var ottone := Color(0.9, 0.77, 0.46)
	var faccia := GROSSA * 0.5
	var rosa := PackedVector2Array()
	for k in 10:
		var a := TAU * k / 10.0
		rosa.append(Vector2(cos(a), sin(a)) * 0.036)
	o.lastra(Transform3D(Basis(lungo, Vector3.UP, vista), p.call(0.6, 1.3, faccia)), rosa, 0.008, F.LISCIO, ottone.darkened(0.3))
	# il gambo stretto e la testa bombata, lungo l'asse che esce dalla porta
	var asse := Basis(lungo, vista, lungo.cross(vista))
	o.tornio(C.profilo([[0.015, 0.006], [0.011, 0.024], [0.027, 0.033], [0.029, 0.045], [0.019, 0.057], [0.0, 0.061]]),
		Transform3D(asse, p.call(0.6, 1.3, faccia)), F.LISCIO, ottone, 10)
	l.palla(p.call(0.593, 1.312, faccia + 0.056), Vector3.ONE * 0.008, F.LISCIO, Color(1.0, 0.95, 0.76), 6, 3)
