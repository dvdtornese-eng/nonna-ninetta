extends RefCounted
## Il lato di ponente della cucina: la forma di pecorino sulla credenza e la pila di pietra sotto la finestra.

const F := preload("res://casa/forme.gd")
const C := preload("res://casa/cose.gd")


## La forma di pecorino nel canestro sulla credenza: la crosta rigata, uno spicchio tagliato e messo accanto
static func formaggio(o: F, dove: Vector3) -> void:
	o.appoggia(dove.y, 0.04)
	_fetta(o, Transform3D(Basis.IDENTITY, dove), 0.168, 0.52 + 0.4, 0.52 - 0.4 + TAU)
	# lo spicchio, staccato e girato
	_fetta(o, Transform3D(Basis(Vector3.UP, -0.9), dove + Vector3(0.085, 0.0, 0.245)), 0.15, -0.34, 0.34)
	o.appoggia(-1000.0)


## Una fetta di forma fra gli angoli `da` e `a` (x = cos, z = sin), alta 13 cm, coi due tagli
static func _fetta(o: F, t: Transform3D, r: float, da: float, a: float) -> void:
	var alto := 0.13
	var n := maxi(int((a - da) / TAU * 84.0), 9) + 1
	var profilo := PackedVector2Array([Vector2(0, 0.93), Vector2(0.008, 0.975), Vector2(0.02, 1.0), Vector2(0.04, 1.015), Vector2(0.046, 0.985),
		Vector2(0.052, 1.02), Vector2(0.078, 1.02), Vector2(0.084, 0.985), Vector2(0.09, 1.015), Vector2(0.11, 1.0), Vector2(0.122, 0.975), Vector2(alto, 0.93)])
	var quote := PackedFloat32Array()
	for p in profilo:
		quote.append(p.x)
	var crosta := Color(0.93, 0.76, 0.43)
	o.rivoluzione(t, quote, F.angoli(n, da, a),
		func(y: float, g: float) -> float: return r * F.curva(y, profilo) * (1.0 + 0.012 * absf(sin(g * 18.0)) * float(y > 0.015 and y < 0.115)),
		func(y: float, g: float) -> Color: return crosta.darkened(0.16 * (1.0 - absf(sin(g * 18.0))) + 0.1 * RifattiCasa.caso(g * 13.0, y * 90.0)),
		F.LISCIO)
	# la faccia di sopra, coi giri del canestro
	var giri := PackedFloat32Array()
	for k in 9:
		giri.append(k / 8.0)
	var n2 := maxi(n / 2, 7)
	for k in 8:
		var r0 := r * 0.93 * (1.0 - giri[k])
		var r1 := r * 0.93 * (1.0 - giri[k + 1])
		var tono := crosta.lightened(0.1 if k % 3 == 1 else 0.05).darkened(0.05 if k % 3 == 2 else 0.0)
		for j in n2 - 1:
			var g0 := lerpf(da, a, float(j) / (n2 - 1))
			var g1 := lerpf(da, a, float(j + 1) / (n2 - 1))
			var h0 := alto + 0.004 * sin(k * PI / 3.0)
			var h1 := alto + 0.004 * sin((k + 1) * PI / 3.0)
			o.quadro(t * Vector3(cos(g0) * r0, h0, sin(g0) * r0), t * Vector3(cos(g1) * r0, h0, sin(g1) * r0),
				t * Vector3(cos(g1) * r1, h1, sin(g1) * r1), t * Vector3(cos(g0) * r1, h1, sin(g0) * r1), F.LISCIO, tono)
	# i due tagli: la pasta paglierina con gli occhi, orlata di crosta
	var pasta := Color(0.97, 0.89, 0.63)
	for capo: Array in [[da, -1.0], [a, 1.0]]:
		var g: float = capo[0]
		var verso: float = capo[1]
		var fuori := Vector3(cos(g), 0, sin(g))
		var p := func(q: float, y: float) -> Vector3: return t * (fuori * q + Vector3(0, y, 0))
		var tratti: Array = [[0.0, r * 0.93, 0.008, alto - 0.008, pasta], [r * 0.93, r, 0.008, alto - 0.008, crosta.darkened(0.08)],
			[0.0, r * 0.95, 0.0, 0.008, crosta], [0.0, r * 0.95, alto - 0.008, alto, crosta]]
		for q: Array in tratti:
			var v: Array = [p.call(q[0], q[2]), p.call(q[1], q[2]), p.call(q[1], q[3]), p.call(q[0], q[3])]
			if verso < 0.0:
				o.quadro(v[0], v[1], v[2], v[3], F.LISCIO, q[4])
			else:
				o.quadro(v[1], v[0], v[3], v[2], F.LISCIO, q[4])
		var normale := t.basis * Vector3(-sin(g), 0, cos(g)) * verso
		for k in 6:
			var occhio: Vector3 = p.call(r * (0.14 + 0.72 * RifattiCasa.caso(k, g)), 0.02 + 0.09 * RifattiCasa.caso(g, k, 2.0))
			var su := normale
			var lato := su.cross(Vector3.UP).normalized()
			o.disco(Transform3D(Basis(lato, su, lato.cross(su)), occhio + normale * 0.0012), 0.0045 + 0.004 * RifattiCasa.caso(k, 3.0), F.LISCIO, pasta.darkened(0.22), 9)


## La pila di pietra sotto la finestra: l'orlo di lastre, l'acqua col suo scarico, le riggiole al muro, il rubinetto
## d'ottone, lo straccio buttato sull'orlo e il sapone
static func lavello(o: F, l: F) -> void:
	var pietra := Color(0.83, 0.81, 0.76)
	var x0 := -2.72
	var x1 := -1.68
	var y := 0.862
	for lastra: Array in [[Vector3(-2.2, y, 2.315), Vector3(x1 - x0, 0.046, 0.1)], [Vector3(-2.2, y, 2.765), Vector3(x1 - x0, 0.046, 0.07)],
			[Vector3(x0 + 0.06, y, 2.55), Vector3(0.12, 0.046, 0.37)], [Vector3(x1 - 0.06, y, 2.55), Vector3(0.12, 0.046, 0.37)]]:
		o.scatola(lastra[0], lastra[1], F.LISCIO, pietra)
	# il toro arrotondato davanti
	o.tubo(PackedVector3Array([Vector3(x0, y, 2.265), Vector3(x1, y, 2.265)]), PackedFloat32Array([0.023]), F.LISCIO, pietra.darkened(0.06), 10)
	l.quadro(Vector3(-2.6, 0.705, 2.72), Vector3(-1.8, 0.705, 2.72), Vector3(-1.8, 0.705, 2.36), Vector3(-2.6, 0.705, 2.36), F.LISCIO, Color(0.2, 0.27, 0.26))
	o.disco(C.a(-2.2, 0.707, 2.52), 0.032, F.LISCIO, Color(0.1, 0.09, 0.08), 14)
	_anello(o, Vector3(-2.2, 0.709, 2.52), 0.036, 0.005, Color(0.5, 0.38, 0.18))
	for k in 8:
		for f in 2:
			var x := x0 + 0.02 + 0.125 * k
			var yb := 0.888 + 0.115 * f
			o.quadro(Vector3(x + 0.121, yb, 2.788), Vector3(x, yb, 2.788), Vector3(x, yb + 0.111, 2.788), Vector3(x + 0.121, yb + 0.111, 2.788),
				F.MAIOLICA if f == 1 else F.LISCIO, Color(0.95, 0.93, 0.86).darkened(0.05 * ((k + f) % 3)))
	o.scatola(Vector3(-2.2, 1.124, 2.785), Vector3(x1 - x0, 0.018, 0.03), F.LEGNO, C.LEGNO_SCURO)
	var ottone := Color(0.82, 0.62, 0.26)
	l.tubo(PackedVector3Array([Vector3(-2.2, 1.03, 2.79), Vector3(-2.2, 1.04, 2.66), Vector3(-2.2, 1.03, 2.6), Vector3(-2.2, 0.985, 2.585)]),
		PackedFloat32Array([0.018, 0.017, 0.015, 0.013]), F.LISCIO, ottone, 9)
	l.tubo(PackedVector3Array([Vector3(-2.2, 1.05, 2.7), Vector3(-2.2, 1.1, 2.7)]), PackedFloat32Array([0.008]), F.LISCIO, ottone, 6)
	l.tubo(PackedVector3Array([Vector3(-2.245, 1.102, 2.7), Vector3(-2.155, 1.102, 2.7)]), PackedFloat32Array([0.01]), F.LISCIO, ottone, 7)
	l.palla(Vector3(-2.2, 1.03, 2.782), Vector3(0.032, 0.032, 0.01), F.LISCIO, ottone.darkened(0.1), 10, 4)
	# lo straccio a righe
	var tela := Color(0.86, 0.8, 0.68)
	for tratto: Array in [[2.36, 2.3, 0.889, 0.889], [2.3, 2.245, 0.889, 0.87], [2.245, 2.236, 0.87, 0.62]]:
		for k in 5:
			var xa := -2.55 + 0.045 * k
			var za: float = tratto[0]
			var zb: float = tratto[1]
			var onda := 0.006 * sin(k * 1.9)
			var tinta := Color(0.62, 0.2, 0.14) if k == 1 or k == 3 else tela
			o.quadro(Vector3(xa, tratto[3], zb - onda * 0.5), Vector3(xa + 0.045, tratto[3], zb + onda * 0.5), Vector3(xa + 0.045, tratto[2], za),
				Vector3(xa, tratto[2], za), F.JUTA, tinta)
	l.palla(Vector3(-1.8, 0.9, 2.33), Vector3(0.055, 0.022, 0.036), F.LISCIO, Color(0.72, 0.74, 0.45), 14, 6)


static func _anello(o: F, centro: Vector3, r: float, spesso: float, colore: Color) -> void:
	var p := PackedVector3Array()
	for k in 17:
		p.append(centro + Vector3(cos(TAU * k / 16.0) * r, 0, sin(TAU * k / 16.0) * r))
	o.tubo(p, PackedFloat32Array([spesso]), F.LISCIO, colore, 5)
