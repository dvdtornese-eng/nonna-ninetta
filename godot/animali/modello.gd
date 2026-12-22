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


static var _snelle := {}


## Galline, gallo e pulcini sono piccoli a schermo: la loro maglia si alleggerisce una volta sola (stessi vertici,
## meno triangoli) fino al massimo dato
static func snellisci(n: Node3D, chiave: String, massimo: int) -> Node3D:
	var m: MeshInstance3D = n.find_children("*", "MeshInstance3D", true, false)[0]
	if not _snelle.has(chiave):
		_snelle[chiave] = _con_meno_triangoli(m.mesh, massimo)
	m.mesh = _snelle[chiave]
	return n


static func _con_meno_triangoli(mesh: Mesh, massimo: int) -> ArrayMesh:
	var nuova := ArrayMesh.new()
	for s in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(s)
		var mat := mesh.surface_get_material(s)
		var im := ImporterMesh.new()
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, mat)
		im.generate_lods(60.0, 25.0, [])
		# il primo livello sotto il massimo (o il più rado che c'è)
		for l in im.get_surface_lod_count(0):
			if (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3 <= massimo:
				break
			a[Mesh.ARRAY_INDEX] = im.get_surface_lod_indices(0, l)
		nuova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		nuova.surface_set_material(s, mat)
	return nuova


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
		var colore: Color = (m.mesh.surface_get_material(s) as BaseMaterial3D).albedo_color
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


static var _galline := {}


## La gallina ha un colore solo e niente tessitura: piumaggio, cresta, becco, bargigli e zampe si colorano nei
## vertici, secondo l'osso che li muove (riposo del modello); il piumaggio sfuma più chiaro sul petto
static func gallina(manto: Color, coda: Color) -> Node3D:
	var n := scena("gallina")
	var m: MeshInstance3D = n.find_children("*", "MeshInstance3D", true, false)[0]
	var chiave := manto.to_html() + coda.to_html()
	if not _galline.has(chiave):
		_galline[chiave] = _colora_gallina(m, manto, coda)
	m.mesh = _galline[chiave]
	return n


static func _colora_gallina(m: MeshInstance3D, manto: Color, coda: Color) -> ArrayMesh:
	var parti := {}
	var rosso := Color(0.76, 0.2, 0.16)
	var giallo := Color(0.8, 0.6, 0.22)
	for gruppo: Array in [[["Bone_047", "Bone_048", "Bone_053", "Bone_052", "Bone_051", "Bone_050", "Bone_049"], rosso],
			[["Bone_056", "Bone_055", "Bone_054"], giallo],
			[["Bone_008", "Bone_007", "Bone_006", "piede_R", "Bone_013", "Bone_012", "Bone_011", "piede_L"], giallo],
			[["coda", "Bone_004", "Bone_003", "Bone_002"], coda]]:
		for o: String in gruppo[0]:
			parti[o] = gruppo[1]
	for k in range(23, 47):
		parti["Bone_%03d" % k] = giallo
	var skin := m.skin
	var colori: Array[Color] = []
	for i in skin.get_bind_count():
		colori.append(parti.get(String(skin.get_bind_name(i)), manto))
	var a := m.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ossa: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var pesi: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var quanti := ossa.size() / v.size()
	var C := PackedColorArray()
	C.resize(v.size())
	for i in v.size():
		var meglio := 0
		for j in quanti:
			if pesi[i * quanti + j] > pesi[i * quanti + meglio]:
				meglio = j
		var c: Color = colori[ossa[i * quanti + meglio]]
		# la cresta e il becco stanno davanti e in alto: il resto della testa resta piumato
		if c == rosso and v[i].y < 0.42 and v[i].z < 0.17:
			c = manto
		if absf(absf(v[i].x) - 0.022) < 0.011 and absf(v[i].y - 0.415) < 0.012 and absf(v[i].z - 0.17) < 0.014:
			c = Color(0.09, 0.07, 0.05)
		C[i] = c
	a[Mesh.ARRAY_COLOR] = C
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	mesh.surface_set_material(0, load("res://materiali/gallina/pelo.tres"))
	return mesh
