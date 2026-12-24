extends RefCounted
## Il lato di ponente della cucina: la forma di pecorino sulla credenza e la pila di pietra sotto la finestra.

const F := preload("res://casa/forme.gd")
const C := preload("res://casa/cose.gd")


## La forma di pecorino sul tagliere tondo della credenza: la crosta paglierina coi segni del canestro, lo spicchio
## tagliato accanto con la pasta e gli occhi, e il coltello
static func formaggio(o: F, dove: Vector3) -> void:
	o.tornio(C.profilo([[0, 0], [0.215, 0], [0.225, 0.01], [0.218, 0.022], [0, 0.022]]), Transform3D(Basis.IDENTITY, dove + Vector3(0.012, 0, 0.04)),
		F.LEGNO, Color(0.95, 0.82, 0.6), 22)
	var su := dove + Vector3(0, 0.022, 0)
	o.appoggia(su.y, 0.04)
	_fetta(o, Transform3D(Basis.IDENTITY, su + Vector3(0, 0, -0.035)), 0.138, 1.45 + 0.5, 1.45 - 0.5 + TAU)  # lo spacco verso chi guarda
	# lo spicchio, staccato e girato
	_fetta(o, Transform3D(Basis(Vector3.UP, -0.75), su + Vector3(0.11, 0.0, 0.11)), 0.12, -0.33, 0.33)
	o.appoggia(-1000.0)
	var lama := Transform3D(Basis(Vector3(0.35, 0, -0.94).normalized(), Vector3(-0.94, 0, -0.35).normalized(), Vector3.UP), su + Vector3(-0.03, 0.001, 0.215))
	o.lastra(lama, PackedVector2Array([Vector2(0, -0.012), Vector2(0.1, -0.014), Vector2(0.14, 0.004), Vector2(0.0, 0.012)]), 0.004, F.LISCIO, Color(0.72, 0.73, 0.74))
	o.lastra(lama, PackedVector2Array([Vector2(-0.085, -0.013), Vector2(0.0, -0.013), Vector2(0.0, 0.013), Vector2(-0.085, 0.013)]), 0.012, F.LEGNO, C.LEGNO_SCURO)


## Una fetta di forma fra gli angoli `da` e `a` (x = cos, z = sin), alta 10 cm, coi due tagli
static func _fetta(o: F, t: Transform3D, r: float, da: float, a: float) -> void:
	var alto := 0.1
	var n := maxi(int((a - da) / TAU * 48.0), 9) + 1
	var profilo := PackedVector2Array([Vector2(0, 0.9), Vector2(0.008, 0.965), Vector2(0.022, 1.0), Vector2(0.036, 1.018), Vector2(0.05, 1.024),
		Vector2(0.064, 1.018), Vector2(0.078, 1.0), Vector2(0.092, 0.965), Vector2(alto, 0.9)])
	var quote := PackedFloat32Array()
	for p in profilo:
		quote.append(p.x)
	var crosta := Color(0.95, 0.87, 0.62)
	o.rivoluzione(t, quote, F.angoli(n, da, a),
		func(y: float, g: float) -> float: return r * F.curva(y, profilo) * (1.0 + 0.006 * sin(g * 36.0) * sin(y * 260.0)),
		func(y: float, g: float) -> Color:
			var trama := sin(g * 36.0) * sin(y * 260.0)
			return crosta.darkened(0.05 * maxf(-trama, 0.0) + 0.16 * smoothstep(0.55, 0.95, -sin(y * PI * 58.0)) + 0.14 * RifattiCasa.caso(roundf(g * 7.0), roundf(y * 50.0)) + 0.16 * (1.0 - smoothstep(0.0, 0.03, y))),
		F.LISCIO)
	# la faccia di sopra, coi giri del canestro
	var n2 := maxi(n / 3, 7)
	for k in 6:
		var r0 := r * 0.9 * (1.0 - k / 6.0)
		var r1 := r * 0.9 * (1.0 - (k + 1) / 6.0)
		var tono := crosta.lightened(0.14 if k % 2 == 1 else 0.02).darkened(0.1 if k == 0 else 0.0)
		for j in n2 - 1:
			var g0 := lerpf(da, a, float(j) / (n2 - 1))
			var g1 := lerpf(da, a, float(j + 1) / (n2 - 1))
			var h0 := alto + 0.003 * sin(k * PI / 2.0)
			var h1 := alto + 0.003 * sin((k + 1) * PI / 2.0)
			o.quadro(t * Vector3(cos(g0) * r0, h0, sin(g0) * r0), t * Vector3(cos(g1) * r0, h0, sin(g1) * r0),
				t * Vector3(cos(g1) * r1, h1, sin(g1) * r1), t * Vector3(cos(g0) * r1, h1, sin(g0) * r1), F.LISCIO, tono)
	# i due tagli: la pasta quasi bianca con gli occhi, orlata di crosta
	var pasta := Color(0.98, 0.95, 0.8)
	for capo: Array in [[da, -1.0], [a, 1.0]]:
		var g: float = capo[0]
		var verso: float = capo[1]
		var fuori := Vector3(cos(g), 0, sin(g))
		var p := func(q: float, y: float) -> Vector3: return t * (fuori * q + Vector3(0, y, 0))
		var tratti: Array = [[0.0, r * 0.92, 0.007, alto - 0.007, pasta], [r * 0.92, r, 0.007, alto - 0.007, crosta.darkened(0.12)],
			[0.0, r * 0.93, 0.0, 0.007, crosta.darkened(0.12)], [0.0, r * 0.93, alto - 0.007, alto, crosta]]
		for q: Array in tratti:
			var v: Array = [p.call(q[0], q[2]), p.call(q[1], q[2]), p.call(q[1], q[3]), p.call(q[0], q[3])]
			if verso < 0.0:
				o.quadro(v[0], v[1], v[2], v[3], F.LISCIO, q[4])
			else:
				o.quadro(v[1], v[0], v[3], v[2], F.LISCIO, q[4])
		var normale := t.basis * Vector3(-sin(g), 0, cos(g)) * verso
		for k in 7:
			var occhio: Vector3 = p.call(r * (0.14 + 0.7 * RifattiCasa.caso(k, g)), 0.018 + 0.064 * RifattiCasa.caso(g, k, 2.0))
			var lato := normale.cross(Vector3.UP).normalized()
			o.disco(Transform3D(Basis(lato, normale, lato.cross(normale)), occhio + normale * 0.0012), 0.003 + 0.0035 * RifattiCasa.caso(k, 3.0),
				F.LISCIO, pasta.darkened(0.24), 7)


## La pila di pietra leccese sotto la finestra: due spalle di conci e la tendina in mezzo, la vasca scolpita, l'orlo
## di lastre, l'acqua col suo scarico, le riggiole al muro, il rubinetto d'ottone, lo straccio e il sapone
static func lavello(o: F, l: F) -> void:
	var pietra := Color(0.95, 0.89, 0.73)
	var x0 := -2.72
	var x1 := -1.68
	var y := 0.862
	_spalle(o, pietra)
	_tendina(o, l)
	_vasca(o, pietra)
	var k := 0
	for lastra: Array in [[Vector3(-2.2, y, 2.31), Vector3(x1 - x0, 0.05, 0.11)], [Vector3(-2.2, y, 2.765), Vector3(x1 - x0, 0.046, 0.07)],
			[Vector3(x0 + 0.06, y, 2.55), Vector3(0.12, 0.046, 0.37)], [Vector3(x1 - 0.06, y, 2.55), Vector3(0.12, 0.046, 0.37)]]:
		o.smussata(lastra[0], lastra[1], F.LISCIO, concio(pietra.lightened(0.06), k + 40), Basis.IDENTITY, 0.012, 1)
		k += 1
	# il toro arrotondato davanti
	o.tubo(PackedVector3Array([Vector3(x0, y - 0.006, 2.255), Vector3(x1, y - 0.006, 2.255)]), PackedFloat32Array([0.022]), F.LISCIO, pietra.lightened(0.04), 10)
	l.quadro(Vector3(-2.6, 0.832, 2.72), Vector3(-1.8, 0.832, 2.72), Vector3(-1.8, 0.832, 2.36), Vector3(-2.6, 0.832, 2.36), F.LISCIO, Color(0.2, 0.27, 0.26))
	o.disco(C.a(-2.2, 0.834, 2.52), 0.032, F.LISCIO, Color(0.1, 0.09, 0.08), 14)
	_anello(o, Vector3(-2.2, 0.836, 2.52), 0.036, 0.005, Color(0.5, 0.38, 0.18))
	for q in 8:
		for f in 2:
			var x := x0 + 0.02 + 0.125 * q
			var yb := 0.888 + 0.115 * f
			o.quadro(Vector3(x + 0.121, yb, 2.788), Vector3(x, yb, 2.788), Vector3(x, yb + 0.111, 2.788), Vector3(x + 0.121, yb + 0.111, 2.788),
				F.MAIOLICA if f == 1 else F.LISCIO, Color(0.95, 0.93, 0.86).darkened(0.05 * ((q + f) % 3)))
	o.scatola(Vector3(-2.2, 1.124, 2.785), Vector3(x1 - x0, 0.018, 0.03), F.LEGNO, C.LEGNO_SCURO)
	var ottone := Color(0.82, 0.62, 0.26)
	l.tubo(PackedVector3Array([Vector3(-2.2, 1.03, 2.79), Vector3(-2.2, 1.04, 2.66), Vector3(-2.2, 1.03, 2.6), Vector3(-2.2, 0.985, 2.585)]),
		PackedFloat32Array([0.018, 0.017, 0.015, 0.013]), F.LISCIO, ottone, 9)
	l.tubo(PackedVector3Array([Vector3(-2.2, 1.05, 2.7), Vector3(-2.2, 1.1, 2.7)]), PackedFloat32Array([0.008]), F.LISCIO, ottone, 6)
	l.tubo(PackedVector3Array([Vector3(-2.245, 1.102, 2.7), Vector3(-2.155, 1.102, 2.7)]), PackedFloat32Array([0.01]), F.LISCIO, ottone, 7)
	l.palla(Vector3(-2.2, 1.03, 2.782), Vector3(0.032, 0.032, 0.01), F.LISCIO, ottone.darkened(0.1), 10, 4)
	# lo straccio a righe, buttato sull'orlo
	var tela := Color(0.86, 0.8, 0.68)
	for tratto: Array in [[2.36, 2.29, 0.89, 0.891], [2.29, 2.232, 0.891, 0.868], [2.232, 2.224, 0.868, 0.62]]:
		for q in 5:
			var xa := -2.55 + 0.045 * q
			var za: float = tratto[0]
			var zb: float = tratto[1]
			var onda := 0.006 * sin(q * 1.9)
			var tinta := Color(0.62, 0.2, 0.14) if q == 1 or q == 3 else tela
			o.quadro(Vector3(xa, tratto[3], zb - onda * 0.5), Vector3(xa + 0.045, tratto[3], zb + onda * 0.5), Vector3(xa + 0.045, tratto[2], za),
				Vector3(xa, tratto[2], za), F.JUTA, tinta)
	l.palla(Vector3(-1.8, 0.9, 2.33), Vector3(0.055, 0.022, 0.036), F.LISCIO, Color(0.72, 0.74, 0.45), 10, 4)


## La tinta di un concio di pietra: ogni pezzo la sua, a chiazze, più scura negli smussi e al piede
static func concio(base: Color, seme: int) -> Callable:
	var tono := base.darkened(0.08 * RifattiCasa.caso(seme, 1.0)).lerp(Color(0.86, 0.82, 0.72), 0.4 * RifattiCasa.caso(seme, 2.0))
	return func(q: Vector3, faccia: int) -> Color:
		var macchia := RifattiCasa.caso(roundf(q.x * 2.0), roundf(q.y * 2.0), seme + faccia)
		var c := tono.darkened(0.11 * macchia).lightened(0.07 * RifattiCasa.caso(seme, q.x, q.y))
		return c.darkened(0.2) if faccia % 2 == 1 else c


## Le due spalle di conci a corsi, col letto di malta dietro i giunti
static func _spalle(o: F, pietra: Color) -> void:
	var k := 0
	o.appoggia(0.0, 0.22)
	for x: float in [-2.585, -1.815]:
		o.scatola(Vector3(x, 0.35, 2.55), Vector3(0.21, 0.7, 0.47), F.LISCIO, Color(0.74, 0.68, 0.55))
		var quota := 0.0
		for alto: float in [0.19, 0.16, 0.18, 0.15]:
			var largo := 0.235 + 0.012 * RifattiCasa.caso(k, 5.0)
			o.smussata(Vector3(x, quota + alto * 0.5, 2.54), Vector3(largo, alto - 0.008, 0.51), F.LISCIO, concio(pietra, k), Basis(Vector3.UP, PI), 0.014, 2, false)
			quota += alto + 0.004
			k += 1
	o.appoggia(-1000.0)
	_pori(o, Vector3(-2.585, 0.35, 2.2835), 0.2, 0.66, pietra, 1)
	_pori(o, Vector3(-1.815, 0.35, 2.2835), 0.2, 0.66, pietra, 2)


## I pori e le conchigliette della pietra leccese, sulla faccia che guarda la stanza
static func _pori(o: F, centro: Vector3, largo: float, alto: float, pietra: Color, seme: int) -> void:
	for k in 12:
		var p := centro + Vector3((RifattiCasa.caso(k, seme) - 0.5) * largo, (RifattiCasa.caso(seme, k, 3.0) - 0.5) * alto, 0.0)
		var r := 0.002 + 0.005 * RifattiCasa.caso(k, seme, 5.0)
		o.disco(Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), p), r, F.LISCIO, pietra.darkened(0.14 + 0.16 * RifattiCasa.caso(k, 7.0)), 5)


## La vasca: un blocco scolpito con la cornice in rilievo e il rosone a rombo nel mezzo
static func _vasca(o: F, pietra: Color) -> void:
	o.smussata(Vector3(-2.2, 0.765, 2.54), Vector3(1.01, 0.145, 0.5), F.LISCIO, concio(pietra.lightened(0.04), 30), Basis.IDENTITY, 0.018, 2)
	for q: Array in [[Vector3(-2.2, 0.815, 2.284), Vector3(0.93, 0.018, 0.014)], [Vector3(-2.2, 0.716, 2.284), Vector3(0.93, 0.018, 0.014)],
			[Vector3(-2.66, 0.765, 2.284), Vector3(0.018, 0.1, 0.014)], [Vector3(-1.74, 0.765, 2.284), Vector3(0.018, 0.1, 0.014)]]:
		o.smussata(q[0], q[1], F.LISCIO, concio(pietra.lightened(0.12), 31), Basis(Vector3.UP, PI), 0.005, 1, false)
	_pori(o, Vector3(-2.2, 0.765, 2.2885), 0.84, 0.07, pietra, 3)
	var t := Transform3D(Basis(Vector3.UP, PI), Vector3(-2.2, 0.765, 2.29))
	o.lastra(t, PackedVector2Array([Vector2(-0.09, 0), Vector2(0, -0.038), Vector2(0.09, 0), Vector2(0, 0.038)]), 0.012, F.LISCIO, pietra.lightened(0.1))
	o.lastra(t, PackedVector2Array([Vector2(-0.035, 0), Vector2(0, -0.016), Vector2(0.035, 0), Vector2(0, 0.016)]), 0.02, F.LISCIO, pietra.darkened(0.18))
	for sg: float in [-1.0, 1.0]:
		o.palla(Vector3(-2.2 + sg * 0.22, 0.765, 2.288), Vector3(0.028, 0.028, 0.012), F.LISCIO, pietra.darkened(0.08), 8, 3)


## La tendina di tela fra le due spalle: pieghe morbide, righine rosse e una balza blu in fondo, appesa a un filo di ferro
static func _tendina(o: F, _l: F) -> void:
	var xa := -2.475
	var xb := -1.925
	o.quadro(Vector3(xb, 0.0, 2.7), Vector3(xa, 0.0, 2.7), Vector3(xa, 0.69, 2.7), Vector3(xb, 0.69, 2.7), F.LISCIO, Color(0.09, 0.065, 0.05))
	var piega := func(u: float) -> float: return sin(u * TAU * 4.0 + 0.9 * sin(u * 7.0))
	o.telo(32, 5,
		func(u: float, v: float) -> Vector3:
			var giu := 1.0 - v
			var onda: float = piega.call(u)
			return Vector3(lerpf(xa, xb, u) + 0.01 * giu * sin(u * 19.0), 0.05 + v * 0.61 + 0.012 * onda * giu * giu,
				2.34 + onda * lerpf(0.008, 0.028, sqrt(giu))),
		func(u: float, v: float) -> Color:
			var riga := int(u * 40.0) % 8
			var c := Color(0.95, 0.9, 0.77)
			if riga == 3:
				c = Color(0.72, 0.24, 0.15)
			if v < 0.2 and v > 0.05:
				c = Color(0.28, 0.4, 0.55) if v < 0.15 else Color(0.72, 0.24, 0.15)
			var onda: float = piega.call(u)
			return c.darkened(0.24 * smoothstep(-0.3, 1.0, onda) + 0.18 * smoothstep(0.82, 1.0, v)),
		F.JUTA, Vector3(0, 0, -1))
	o.tubo(PackedVector3Array([Vector3(xa - 0.01, 0.668, 2.33), Vector3(xb + 0.01, 0.668, 2.33)]), PackedFloat32Array([0.007]), F.LISCIO, C.FERRO, 6)


static func _anello(o: F, centro: Vector3, r: float, spesso: float, colore: Color) -> void:
	var p := PackedVector3Array()
	for k in 17:
		p.append(centro + Vector3(cos(TAU * k / 16.0) * r, 0, sin(TAU * k / 16.0) * r))
	o.tubo(p, PackedFloat32Array([spesso]), F.LISCIO, colore, 5)
