class_name ChiusinoCasa
extends RefCounted
## Lo sportello del forno che la nonna apre è un pezzo del suo modello (og_chiusino, materiale «lamiera»): una lastra
## grigio scuro liscia che, sulla bocca o posata a terra, pareva una lapide. La casa gli dà l'aspetto di uno sportello:
## tavole di legno chiaro cerchiate di ferro, borchie e maniglia d'ottone, con la stessa luce della casa. Stesse misure e
## stessa origine (in basso al centro), così le clip lo muovono come prima. Se il modello ne porta uno rifatto (altro
## materiale), resta quello.
## Lo stesso per la pala appoggiata al forno (og_pala): era un esagono piatto color carne su un bastoncino.

const F := preload("res://casa/forme.gd")
const MEZZO := 0.185  ## m, mezza larghezza
const DRITTO := 0.175  ## m, altezza dei fianchi: sopra c'è l'arco
const STECCHE := 12  ## in quante strisce è tagliato il legno per seguire l'arco


static func vesti(materiale: Material) -> void:
	if Gioco.nonna == null or not is_instance_valid(Gioco.nonna):
		return
	for n: Node in Gioco.nonna.find_children("og_chiusino", "MeshInstance3D", true, false):
		var m := n as MeshInstance3D
		var suo := m.mesh.surface_get_material(0)
		if suo == null or suo.resource_name != "lamiera":
			continue
		m.mesh = maglia()
		m.material_override = materiale
	# pala e impasto sono opachi (legno asciutto, semola): una copia del materiale senza il lucido
	var legno := materiale.duplicate() as ShaderMaterial
	if legno != null:
		legno.set_shader_parameter("ruvido", 0.85)
		legno.set_shader_parameter("speculare", 0.2)
		legno.set_shader_parameter("riflesso", 0.0)
	for n: Node in Gioco.nonna.find_children("og_pala", "MeshInstance3D", true, false):
		var m := n as MeshInstance3D
		var suo := m.mesh.surface_get_material(0)
		if suo == null or suo.resource_name != "pala":
			continue
		m.mesh = pala()
		m.material_override = legno if legno != null else materiale
		# appoggiata al ripiano, non dentro: il manico gli passava attraverso, 3 cm più in fuori (-Z è verso la stanza)
		m.position -= m.transform.basis.z.normalized() * 0.03
	# e l'impasto sulla spianatoia, che era mezzo uovo liscio
	for n: Node in Gioco.nonna.find_children("og_pasta", "MeshInstance3D", true, false):
		var m := n as MeshInstance3D
		var suo := m.mesh.surface_get_material(0)
		if suo == null or suo.resource_name != "pasta":
			continue
		m.mesh = impasto()
		m.material_override = legno if legno != null else materiale


## L'impasto di semola, nelle misure di quello del modello (raggio 9,5 cm, alto 10,5): una palla lavorata a mano,
## seduta e bozzuta, con le pieghe e un velo di farina in cima
static func impasto() -> ArrayMesh:
	var o: F = F.new()
	var quote := PackedFloat32Array([0.0, 0.006, 0.018, 0.032, 0.048, 0.064, 0.078, 0.09, 0.099, 0.105])
	o.rivoluzione(Transform3D.IDENTITY, quote, F.angoli(28),
		func(q: float, a: float) -> float:
			var r := 0.091 * sqrt(maxf(0.0, 1.0 - pow(maxf(0.0, q - 0.018) / 0.087, 2.0)))
			if q < 0.018:
				r = lerpf(0.077, 0.091, sqrt(q / 0.018))
			return r * (1.0 + 0.06 * sin(a * 2.0 + q * 55.0) + 0.035 * sin(a * 5.0 - q * 130.0 + 1.3)),
		func(q: float, a: float) -> Color:
			var piega := smoothstep(0.8, 1.0, sin(a * 2.0 + q * 75.0 + 0.8))
			var c := Color(1.0, 0.93, 0.72).darkened(0.11 * piega + 0.04 * RifattiCasa.caso(a * 9.0, q * 400.0))
			var farina := smoothstep(0.045, 0.095, q) * smoothstep(0.4, 0.8, RifattiCasa.caso(a * 4.0, q * 160.0, 7.0))
			return c.lerp(Color(1.0, 0.99, 0.95), farina * 0.9),
		F.LISCIO)
	return o.maglia()


## La pala del forno, nelle misure di quella del modello (pala in basso, manico in su, alta 1,04 m): tre tavolette
## di faggio con gli angoli tondi, l'orlo sottile e abbrustolito, un velo di farina e il manico tornito col pomo
static func pala() -> ArrayMesh:
	var o: F = F.new()
	# mezza sagoma: (distanza dal mezzo, quota del bordo di sotto, quota del bordo di sopra)
	var sagoma: Array[Vector3] = [Vector3(0.0, 0.0, 0.305), Vector3(0.018, 0.0, 0.3), Vector3(0.037, 0.0, 0.268), Vector3(0.062, 0.0, 0.254),
		Vector3(0.09, 0.002, 0.236), Vector3(0.106, 0.014, 0.214), Vector3(0.112, 0.042, 0.184)]
	var bordi: Array[Vector3] = []
	for i in range(sagoma.size() - 1, 0, -1):
		bordi.append(Vector3(-sagoma[i].x, sagoma[i].y, sagoma[i].z))
	bordi.append_array(sagoma)
	var righe := 5
	var punto := func(c: int, j: int, faccia: float) -> Vector3:
		var b := bordi[c]
		var y := lerpf(b.y, b.z, float(j) / righe)
		return Vector3(b.x, y, faccia * lerpf(0.0018, 0.0085, smoothstep(0.0, 0.17, y)))
	# chiare: al forno c'è poca luce, e calda. La punta è abbrustolita, in mezzo resta un velo di farina
	var tinta := func(c: int, j: int) -> Color:
		var y := lerpf(bordi[c].y, bordi[c].z, (j + 0.5) / righe)
		var x := (bordi[c].x + bordi[c + 1].x) * 0.5
		var tavola := 0 if x < -0.037 else (1 if x < 0.037 else 2)
		var col: Color = [Color(0.86, 0.71, 0.48), Color(0.93, 0.8, 0.57), Color(0.82, 0.67, 0.45)][tavola]
		col = col.darkened(0.04 * RifattiCasa.caso(c, 3.0)).lerp(Color(0.38, 0.24, 0.12), 0.7 * (1.0 - smoothstep(0.015, 0.075, y)))
		return col.lerp(Color(0.97, 0.94, 0.85), 0.35 * (1.0 - smoothstep(0.0, 0.07, absf(y - 0.13))) * (1.0 - absf(x) * 7.0))
	for c in bordi.size() - 1:
		for j in righe:
			var col: Color = tinta.call(c, j)
			o.quadro(punto.call(c, j, 1.0), punto.call(c + 1, j, 1.0), punto.call(c + 1, j + 1, 1.0), punto.call(c, j + 1, 1.0), F.LEGNO, col)
			o.quadro(punto.call(c + 1, j, -1.0), punto.call(c, j, -1.0), punto.call(c, j + 1, -1.0), punto.call(c + 1, j + 1, -1.0), F.LEGNO, col)
		# lo spessore, sotto e sopra
		o.quadro(punto.call(c, 0, -1.0), punto.call(c + 1, 0, -1.0), punto.call(c + 1, 0, 1.0), punto.call(c, 0, 1.0), F.LISCIO, Color(0.34, 0.22, 0.11))
		o.quadro(punto.call(c, righe, 1.0), punto.call(c + 1, righe, 1.0), punto.call(c + 1, righe, -1.0), punto.call(c, righe, -1.0), F.LISCIO, Color(0.72, 0.55, 0.34))
	for c: int in [0, bordi.size() - 1]:
		for j in righe:
			var a: Vector3 = punto.call(c, j, -1.0 if c == 0 else 1.0)
			var b: Vector3 = punto.call(c, j, 1.0 if c == 0 else -1.0)
			var d: Vector3 = punto.call(c, j + 1, -1.0 if c == 0 else 1.0)
			var e: Vector3 = punto.call(c, j + 1, 1.0 if c == 0 else -1.0)
			o.quadro(a, b, e, d, F.LISCIO, Color(0.72, 0.55, 0.34))
	# le due fughe fra le tavolette
	for x: float in [-0.037, 0.037]:
		for faccia: float in [1.0, -1.0]:
			o.quadro(Vector3(x - 0.0016 * faccia, 0.012, faccia * 0.0034), Vector3(x + 0.0016 * faccia, 0.012, faccia * 0.0034),
				Vector3(x + 0.0016 * faccia, 0.24, faccia * 0.0093), Vector3(x - 0.0016 * faccia, 0.24, faccia * 0.0093), F.LISCIO, Color(0.55, 0.4, 0.22))
	# il manico: il collo che si ingrossa sulla pala, l'asta liscia, l'impugnatura scurita dalle mani e il pomo
	var faggio := Color(0.82, 0.66, 0.43)
	o.tubo(PackedVector3Array([Vector3(0, 0.2, 0), Vector3(0, 0.3, 0), Vector3(0, 0.38, 0), Vector3(0, 0.82, 0)]),
		PackedFloat32Array([0.012, 0.018, 0.0135, 0.0135]), F.LEGNO, faggio, 8)
	o.tubo(PackedVector3Array([Vector3(0, 0.82, 0), Vector3(0, 1.005, 0)]), PackedFloat32Array([0.0145, 0.0145]), F.LEGNO, faggio.darkened(0.2), 8)
	o.palla(Vector3(0, 1.016, 0), Vector3(0.021, 0.024, 0.021), F.LEGNO, faggio.darkened(0.12), 8, 5)
	return o.maglia()


## Lo sportello: cinque tavole smussate con le fessure fra l'una e l'altra (si vede lo spessore), due bandelle di ferro
## coi chiodi, la cerchiatura, il legno annerito in basso dal calore e il battente ad anello
static func maglia() -> ArrayMesh:
	var o: F = F.new()
	var legno := Color(0.95, 0.72, 0.47)
	var ferro := Color(0.34, 0.29, 0.26)
	var arco := func(x: float) -> float: return DRITTO + sqrt(maxf(0.0, MEZZO * MEZZO - x * x))
	const ASSI := 5
	const SMUSSO := 0.007
	const FESSURA := 0.0035
	for k in ASSI:
		var x0 := -MEZZO + 2.0 * MEZZO * k / ASSI + FESSURA * 0.5
		var x1 := -MEZZO + 2.0 * MEZZO * (k + 1) / ASSI - FESSURA * 0.5
		var tono := legno.darkened([0.16, 0.02, 0.2, 0.08, 0.13][k])
		var nero := tono.darkened(0.45)
		var z := 0.008 + 0.0015 * (k % 2)  # non tutte a filo
		for f: float in [1.0, -1.0]:
			var p := func(x: float, y: float, dz: float) -> Vector3: return Vector3(x, y, dz * f)
			var quad := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, zona := Rect2(0, 0, 1, 1)) -> void:
				if f > 0.0:
					o.quadro(a, b, c, d, F.LEGNO, col, zona)
				else:
					o.quadro(b, a, d, c, F.LEGNO, col, zona)
			# la faccia in tre strisce (l'arco), poi i due smussi lunghi che prendono la luce ciascuno a modo suo
			for i in 3:
				var a := lerpf(x0 + SMUSSO, x1 - SMUSSO, i / 3.0)
				var b := lerpf(x0 + SMUSSO, x1 - SMUSSO, (i + 1) / 3.0)
				var zona := Rect2((k + i / 3.0) / ASSI, 0.0, 1.0 / (3 * ASSI), 1.0)
				quad.call(p.call(a, 0.075, z), p.call(b, 0.075, z), p.call(b, arco.call(b) - SMUSSO, z), p.call(a, arco.call(a) - SMUSSO, z), tono, zona)
				quad.call(p.call(a, SMUSSO, z), p.call(b, SMUSSO, z), p.call(b, 0.075, z), p.call(a, 0.075, z), tono.darkened(0.3), zona)
				quad.call(p.call(a, arco.call(a) - SMUSSO, z), p.call(b, arco.call(b) - SMUSSO, z), p.call(b, arco.call(b), 0.0),
					p.call(a, arco.call(a), 0.0), tono.lightened(0.1))
				quad.call(p.call(a, 0.0, 0.0), p.call(b, 0.0, 0.0), p.call(b, SMUSSO, z), p.call(a, SMUSSO, z), nero)
			quad.call(p.call(x0, SMUSSO, 0.0), p.call(x0 + SMUSSO, SMUSSO, z), p.call(x0 + SMUSSO, arco.call(x0 + SMUSSO) - SMUSSO, z),
				p.call(x0, arco.call(x0), 0.0), tono.lightened(0.14))
			quad.call(p.call(x1 - SMUSSO, SMUSSO, z), p.call(x1, SMUSSO, 0.0), p.call(x1, arco.call(x1), 0.0),
				p.call(x1 - SMUSSO, arco.call(x1 - SMUSSO) - SMUSSO, z), nero)
	var orlo := PackedVector3Array([Vector3(-MEZZO, 0.0, 0.0), Vector3(MEZZO, 0.0, 0.0)])
	for i in range(STECCHE, -1, -1):
		var x := -MEZZO + 2.0 * MEZZO * i / STECCHE
		orlo.append(Vector3(x, arco.call(x), 0.0))
	orlo.append(orlo[0])
	o.tubo(orlo, PackedFloat32Array([0.012]), F.LISCIO, ferro, 6)
	for f: float in [1.0, -1.0]:
		for y: float in [0.068, 0.232]:
			var largo := 0.352 if y < DRITTO else 0.31
			o.smussata(Vector3(0.0, y, 0.011 * f), Vector3(0.034, largo, 0.008), F.LISCIO,
				func(q: Vector3, faccia: int) -> Color: return ferro.lightened(0.22) if faccia == 7 or faccia == 1 else ferro.darkened(0.2 * absf(q.y)),
				Basis(Vector3.BACK, PI / 2.0), 0.004, 1)
			for x: float in [-0.145, -0.074, 0.0, 0.074, 0.145]:
				if absf(x) < 0.15:
					o.palla(Vector3(x, y, 0.016 * f), Vector3(0.0085, 0.0085, 0.006), F.LISCIO, Color(0.6, 0.5, 0.38), 6, 3)
		# il battente: la rosetta d'ottone e l'anello che pende
		var ottone := Color(0.8, 0.6, 0.24)
		o.palla(Vector3(0.0, 0.178, 0.012 * f), Vector3(0.022, 0.022, 0.008), F.LISCIO, ottone.darkened(0.15), 10, 4)
		var anello := PackedVector3Array()
		for i in 15:
			var a := TAU * i / 14.0
			anello.append(Vector3(sin(a) * 0.033, 0.147 + cos(a) * 0.033, (0.02 + 0.004 * (1.0 - cos(a))) * f))
		o.tubo(anello, PackedFloat32Array([0.0065]), F.LISCIO, ottone, 6)
	return o.maglia()
