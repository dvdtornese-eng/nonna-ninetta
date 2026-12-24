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
	# la pala è di legno asciutto: una copia del materiale senza il lucido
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


static func maglia() -> ArrayMesh:
	var o: F = F.new()
	var legno := Color(0.98, 0.74, 0.48)
	var dietro := Vector3(0, 0, -0.012)
	var orlo := PackedVector3Array()  # il contorno, da sinistra in basso: per la cerchiatura
	var alto: Array[Vector3] = []  # il bordo di sopra, una tavoletta per volta
	for i in STECCHE + 1:
		var x := -MEZZO + 2.0 * MEZZO * i / STECCHE
		alto.append(Vector3(x, DRITTO + sqrt(maxf(0.0, MEZZO * MEZZO - x * x)), 0.0))
	for i in STECCHE:
		var a := alto[i]
		var b := alto[i + 1]
		var piede_a := Vector3(a.x, 0.0, 0.0)
		var piede_b := Vector3(b.x, 0.0, 0.0)
		var zona := Rect2(float(i) / STECCHE, 0.0, 1.0 / STECCHE, 1.0)
		var tono := legno.darkened(0.14 * float((i / 3) % 2))  # tre assi accostate, di due toni
		o.quadro(piede_a, piede_b, b, a, F.LEGNO, tono, zona)
		o.quadro(piede_b + dietro, piede_a + dietro, a + dietro, b + dietro, F.LEGNO, tono.darkened(0.15), zona)
		o.quadro(a, b, b + dietro, a + dietro, F.LEGNO, legno.darkened(0.3))
	orlo.append(Vector3(-MEZZO, 0.0, 0.0))
	orlo.append(Vector3(MEZZO, 0.0, 0.0))
	for i in range(STECCHE, -1, -1):
		orlo.append(alto[i])
	for z: float in [0.003, -0.015]:
		var cerchio := PackedVector3Array()
		for p in orlo:
			cerchio.append(Vector3(p.x * 0.93, 0.012 + p.y * 0.93, z))
		cerchio.append(cerchio[0])
		o.tubo(cerchio, PackedFloat32Array([0.011]), F.LISCIO, Color(0.36, 0.3, 0.26), 5)
		var fuori := signf(z + 0.006)
		var ottone := Color(0.76, 0.56, 0.22)
		for x: float in [-0.065, 0.065]:
			o.tubo(PackedVector3Array([Vector3(x, 0.185, z), Vector3(x, 0.185, z + 0.028 * fuori)]), PackedFloat32Array([0.008]), F.LISCIO, ottone, 6)
		o.tubo(PackedVector3Array([Vector3(-0.085, 0.185, z + 0.03 * fuori), Vector3(0.085, 0.185, z + 0.03 * fuori)]),
			PackedFloat32Array([0.011]), F.LISCIO, ottone, 7)
		for p: Vector2 in [Vector2(-0.12, 0.05), Vector2(0.12, 0.05), Vector2(-0.12, 0.22), Vector2(0.12, 0.22), Vector2(0.0, 0.29)]:
			o.palla(Vector3(p.x, p.y, z), Vector3(0.012, 0.012, 0.007), F.LISCIO, Color(0.42, 0.34, 0.28), 6, 4)
	return o.maglia()

