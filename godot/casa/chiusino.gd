class_name ChiusinoCasa
extends RefCounted
## Lo sportello del forno che la nonna apre è un pezzo del suo modello (og_chiusino, materiale «lamiera»): una lastra
## grigio scuro liscia che, sulla bocca o posata a terra, pareva una lapide. La casa gli dà l'aspetto di uno sportello:
## tavole di legno chiaro cerchiate di ferro, borchie e maniglia d'ottone, con la stessa luce della casa. Stesse misure e
## stessa origine (in basso al centro), così le clip lo muovono come prima. Se il modello ne porta uno rifatto (altro
## materiale), resta quello.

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

