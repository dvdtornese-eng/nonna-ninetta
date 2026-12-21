class_name Modelli
extends RefCounted
## Carica i modelli degli animali e li rimette in sesto: il cane del gioco di prima ha sei materiali (sei disegni) e
## i cuscinetti delle zampe legati a ossa di servizio che non si muovono (fili tesi fino a terra): qui diventa una
## maglia sola con i colori nei vertici e i pesi rimessi sugli stinchi.

static var _cane: ArrayMesh


static func scena(nome: String) -> Node3D:
	var percorso := "res://animali/modelli/%s.glb" % nome
	if not ResourceLoader.exists(percorso):
		percorso = "res://modelli/%s.glb" % nome
	return (load(percorso) as PackedScene).instantiate() as Node3D


static func cane() -> Node3D:
	var n := scena("cane")
	var vecchia: MeshInstance3D = n.find_children("*", "MeshInstance3D", true, false)[0]
	if _cane == null:
		_cane = _fondi_cane(vecchia)
	vecchia.mesh = _cane
	return n


static func _fondi_cane(m: MeshInstance3D) -> ArrayMesh:
	var skin := m.skin
	var nomi := PackedStringArray()
	for i in skin.get_bind_count():
		nomi.append(skin.get_bind_name(i))
	var zampe := {"ant_L": nomi.find("FrontLowerLeg.L"), "ant_R": nomi.find("FrontLowerLeg.R"), "post_L": nomi.find("BackLowerLeg.L"), "post_R": nomi.find("BackLowerLeg.R")}
	var servizio := nomi.find("IKBackLeg.L")
	var V := PackedVector3Array()
	var N := PackedVector3Array()
	var C := PackedColorArray()
	var B := PackedInt32Array()
	var P := PackedFloat32Array()
	var I := PackedInt32Array()
	for s in m.mesh.get_surface_count():
		var a := m.mesh.surface_get_arrays(s)
		var colore: Color = (m.mesh.surface_get_material(s) as BaseMaterial3D).albedo_color.srgb_to_linear()
		var base := V.size()
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var ossa: PackedInt32Array = a[Mesh.ARRAY_BONES]
		var pesi: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		for k in v.size():
			C.append(colore)
			# la maglia è già con la y in su: x = lato, z > 0 = zampa davanti
			var lato := "L" if v[k].x > 0.0 else "R"
			var zampa: int = zampe[("ant_" if v[k].z > 0.0 else "post_") + lato]
			for j in 4:
				var o := ossa[k * 4 + j]
				B.append(zampa if o >= servizio else o)
				P.append(pesi[k * 4 + j])
		V.append_array(v)
		N.append_array(a[Mesh.ARRAY_NORMAL])
		for k: int in a[Mesh.ARRAY_INDEX]:
			I.append(base + k)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = V
	arr[Mesh.ARRAY_NORMAL] = N
	arr[Mesh.ARRAY_COLOR] = C
	arr[Mesh.ARRAY_BONES] = B
	arr[Mesh.ARRAY_WEIGHTS] = P
	arr[Mesh.ARRAY_INDEX] = I
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mesh.surface_set_material(0, load("res://materiali/cane/pelo.tres"))
	return mesh
