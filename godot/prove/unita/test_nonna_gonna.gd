extends GutTest
## La gonna e il grembiule non si spaccano in due: il rig di Meshy li divideva a metà fra le gambe, e quando lei si
## chinava o si accovacciava le due metà andavano per conto loro (il grembiule a lembi, lo strato sotto a chiazze).

var nonna: Nonna
var punti := PackedVector3Array()
var sinistra := PackedFloat32Array()  # quota della gamba sinistra sul peso delle due gambe
var gambe := PackedFloat32Array()     # peso delle due gambe insieme


func before_all() -> void:
	Gioco.in_cucina = false
	nonna = (load("res://nonna/nonna.tscn") as PackedScene).instantiate()
	add_child(nonna)
	nonna.set_process(false)
	var pelle: MeshInstance3D = null
	for m: MeshInstance3D in nonna.scheletro().find_children("*", "MeshInstance3D", true, false):
		if m.skin != null and (pelle == null or m.mesh.get_faces().size() > pelle.mesh.get_faces().size()):
			pelle = m
	var sk := nonna.scheletro()
	var lato: Array[int] = []  # per ogni osso della pelle: 1 gamba sinistra, -1 destra, 0 altro
	for i in pelle.skin.get_bind_count():
		var nome := String(pelle.skin.get_bind_name(i))
		if nome.is_empty():
			nome = sk.get_bone_name(pelle.skin.get_bind_bone(i))
		lato.append(1 if nome.ends_with("LeftUpLeg") or nome.ends_with("LeftLeg") else
			(-1 if nome.ends_with("RightUpLeg") or nome.ends_with("RightLeg") else 0))
	var a := pelle.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ossa: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var pesi: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var per := ossa.size() / v.size()
	for i in v.size():
		var p: Vector3 = v[i]
		if p.y < 0.45 or p.y > 0.8 or absf(p.x) > 0.34:  # la gonna, dal ginocchio a metà coscia
			continue
		var s := 0.0
		var d := 0.0
		for j in per:
			var l := lato[ossa[i * per + j]]
			if l > 0:
				s += pesi[i * per + j]
			elif l < 0:
				d += pesi[i * per + j]
		if s + d > 0.3:
			punti.append(p)
			sinistra.append(s / (s + d))
			gambe.append(s + d)


func after_all() -> void:
	nonna.free()


func test_al_centro_segue_tutte_e_due_le_gambe() -> void:
	var quanti := 0
	var peggio := 0.0
	for i in punti.size():
		if absf(punti[i].x) < 0.05:  # cinque centimetri dal centro: ancora nessuna gamba comanda da sola
			quanti += 1
			peggio = maxf(peggio, absf(sinistra[i] - 0.5))
	assert_gt(quanti, 30, "i vertici al centro della gonna")
	gut.p("al centro, la gamba che comanda arriva al %.0f%%" % (50.0 + peggio * 100.0))
	assert_lt(peggio, 0.3, "al centro della gonna le due gambe contano tutte e due")


func test_fra_punti_vicini_non_ci_sono_scalini() -> void:
	assert_gt(punti.size(), 500, "i vertici della gonna")
	var peggio := 0.0
	for i in range(0, punti.size(), 3):
		for k in punti.size():
			if punti[i].distance_squared_to(punti[k]) < 0.0004:  # due centimetri: anche fra grembiule e vestito sotto
				peggio = maxf(peggio, absf(sinistra[i] - sinistra[k]))
	gut.p("scalino più grande fra punti a meno di 2 cm: %.2f" % peggio)
	assert_lt(peggio, 0.18, "il peso passa da una gamba all'altra senza scalini")
