extends RefCounted
## Attrezzi sulle maglie del verde: unire tante piante in una maglia sola (una chiamata di disegno), fare il modello
## leggero degli ulivi (meno foglie ma più grandi, legno semplificato) e costruire i pezzi che il modello non ha.


## Le trasformazioni di un MultiMesh, lette dal buffer (vale anche senza scheda grafica)
static func trasformazioni(mm: MultiMesh) -> Array[Transform3D]:
	var fuori: Array[Transform3D] = []
	var b := mm.buffer
	var passo := 16 if mm.use_custom_data else 12
	for i in mm.instance_count:
		var k := i * passo
		fuori.append(Transform3D(
			Basis(Vector3(b[k], b[k + 4], b[k + 8]), Vector3(b[k + 1], b[k + 5], b[k + 9]), Vector3(b[k + 2], b[k + 6], b[k + 10])),
			Vector3(b[k + 3], b[k + 7], b[k + 11])))
	return fuori


## Unisce pezzi [Mesh, Array[Transform3D]] in una maglia nel mondo. UV2 = (altezza sul piede della pianta, fase/40)
static func unisci(pezzi: Array, materiale: Material, morbide := false) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var t := PackedFloat32Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var col := PackedColorArray()
	var idx := PackedInt32Array()
	for pezzo: Array in pezzi:
		var a: Array = (pezzo[0] as Mesh).surface_get_arrays(0)
		var pv: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var pn: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var pi: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var puv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV] if a[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
		var pc: PackedColorArray = a[Mesh.ARRAY_COLOR] if a[Mesh.ARRAY_COLOR] != null else PackedColorArray()
		var pt: PackedFloat32Array = a[Mesh.ARRAY_TANGENT] if a[Mesh.ARRAY_TANGENT] != null else PackedFloat32Array()
		var cuore := Vector3.ZERO # centro della chioma, per le normali morbide
		for p in pv:
			cuore += p / pv.size()
		for x: Transform3D in pezzo[1]:
			var base := v.size()
			var giro := x.basis.orthonormalized()
			var fase := fposmod(x.origin.x * 0.37 + x.origin.z * 0.23, 40.0) / 40.0
			for i in pv.size():
				var p := x * pv[i]
				v.append(p)
				var nn := giro * pn[i]
				if morbide: # tutta la chioma prende luce come un volume solo: chiara al sole, in ombra dall'altra parte
					nn = nn * 0.35 + (p - x * cuore).normalized() + Vector3.UP * 0.25
					nn.y = maxf(nn.y, 0.15) # anche sotto la chioma un poco di cielo
					nn = nn.normalized()
				n.append(nn)
				uv.append(puv[i] if i < puv.size() else Vector2.ZERO)
				uv2.append(Vector2(p.y - x.origin.y, fase))
				col.append(pc[i] if i < pc.size() else Color.WHITE)
				var tg := giro * Vector3(pt[i * 4], pt[i * 4 + 1], pt[i * 4 + 2]) if pt.size() > 0 else Vector3.RIGHT
				t.append_array(PackedFloat32Array([tg.x, tg.y, tg.z, pt[i * 4 + 3] if pt.size() > 0 else 1.0]))
			for i in pi:
				idx.append(base + i)
	var fuori := ArrayMesh.new()
	if v.is_empty():
		return fuori
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TANGENT] = t
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_COLOR] = col
	arr[Mesh.ARRAY_INDEX] = idx
	fuori.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	fuori.surface_set_material(0, materiale)
	return fuori


## Tiene una carta di foglie ogni `passo` e la ingrandisce attorno al suo centro (le carte sono 4 vertici di seguito);
## `stringi` < 1 avvicina le carte al centro della chioma
static func sfoltisci(mesh: Mesh, passo: int, ingrandisci: float, stringi := 1.0) -> ArrayMesh:
	var a: Array = mesh.surface_get_arrays(0)
	var pv: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var scelti := PackedInt32Array()
	var idx := PackedInt32Array()
	@warning_ignore("integer_division")
	for carta in pv.size() / 4:
		if carta % passo != 0:
			continue
		var base := scelti.size()
		for k in 4:
			scelti.append(carta * 4 + k)
		for k: int in [0, 1, 2, 0, 3, 1]:
			idx.append(base + k)
	var fuori := _estrai(a, scelti)
	var nv: PackedVector3Array = fuori[Mesh.ARRAY_VERTEX]
	var cuore := Vector3.ZERO
	for p in nv:
		cuore += p / nv.size()
	for c in range(0, nv.size(), 4):
		var centro := (nv[c] + nv[c + 1] + nv[c + 2] + nv[c + 3]) * 0.25
		var nuovo := cuore + (centro - cuore) * stringi
		for k in 4:
			nv[c + k] = nuovo + (nv[c + k] - centro) * ingrandisci
	fuori[Mesh.ARRAY_VERTEX] = nv
	fuori[Mesh.ARRAY_INDEX] = idx
	return _maglia(fuori, mesh.surface_get_material(0))


## Semplifica per celle: i vertici nella stessa cella di `cella` metri diventano uno, i triangoli schiacciati spariscono
static func semplifica(mesh: Mesh, cella: float) -> ArrayMesh:
	var a: Array = mesh.surface_get_arrays(0)
	var pv: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var pi: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var celle := {}
	var scelti := PackedInt32Array()
	var mappa := PackedInt32Array()
	mappa.resize(pv.size())
	for i in pv.size():
		var c := Vector3i((pv[i] / cella).floor())
		if not celle.has(c):
			celle[c] = scelti.size()
			scelti.append(i)
		mappa[i] = celle[c]
	var idx := PackedInt32Array()
	for k in range(0, pi.size(), 3):
		var x := mappa[pi[k]]
		var y := mappa[pi[k + 1]]
		var z := mappa[pi[k + 2]]
		if x != y and y != z and x != z:
			idx.append_array(PackedInt32Array([x, y, z]))
	var fuori := _estrai(a, scelti)
	fuori[Mesh.ARRAY_INDEX] = idx
	return _maglia(fuori, mesh.surface_get_material(0))


static func _estrai(a: Array, scelti: PackedInt32Array) -> Array:
	var fuori := []
	fuori.resize(Mesh.ARRAY_MAX)
	for canale: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_COLOR]:
		if a[canale] == null:
			continue
		var da: Variant = a[canale]
		var nuovo: Variant = da.duplicate()
		nuovo.resize(scelti.size())
		for i in scelti.size():
			nuovo[i] = da[scelti[i]]
		fuori[canale] = nuovo
	if a[Mesh.ARRAY_TANGENT] != null:
		var t: PackedFloat32Array = a[Mesh.ARRAY_TANGENT]
		var nt := PackedFloat32Array()
		nt.resize(scelti.size() * 4)
		for i in scelti.size():
			for k in 4:
				nt[i * 4 + k] = t[scelti[i] * 4 + k]
		fuori[Mesh.ARRAY_TANGENT] = nt
	return fuori


static func _maglia(arr: Array, materiale: Material) -> ArrayMesh:
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	m.surface_set_material(0, materiale)
	return m


## Un cartello 1×1 con il piede nell'origine (erba e papaveri)
static func cartello(materiale: Material) -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-0.5, 0, 0), Vector3(0.5, 0, 0), Vector3(0.5, 1, 0), Vector3(-0.5, 1, 0)])
	arr[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK])
	arr[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)])
	arr[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 2, 1, 0, 3, 2])
	return _maglia(arr, materiale)


## Un ciuffo di `quanti` fili d'erba, alto circa 1: ogni filo un quadrilatero rastremato più la punta (3 triangoli),
## piegato a modo suo. UV = (altezza lungo il filo, numero a caso del filo). `forma` 0: alti e sottili, 1: bassi e fitti.
static func fili(materiale: Material, seme: int, quanti: int, forma: int) -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = seme
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for i in quanti:
		var a := r.randf() * TAU
		var fuori := Vector3(cos(a), 0, sin(a))
		# a cespo: piedi raccolti e fili che si inarcano, sennò paiono stecchi piantati uno per uno
		var piede := fuori * r.randf() * (0.4 if forma == 0 else 0.6)
		var alto := r.randf_range(0.55, 1.25) if forma == 0 else r.randf_range(0.35, 0.85)
		var piega := r.randf_range(0.2, 0.85)
		var verso := (fuori + Vector3(r.randf_range(-0.7, 0.7), 0, r.randf_range(-0.7, 0.7))).normalized()
		var lato := Vector3(-verso.z, 0, verso.x) * r.randf_range(0.016, 0.027) * (1.0 if forma == 0 else 1.4)
		var mezzo := piede + Vector3(0, alto * 0.62, 0) + verso * alto * piega * 0.35
		var punta := piede + Vector3(0, alto * (1.0 - piega * 0.35), 0) + verso * alto * piega
		var base := v.size()
		var caso := r.randf()
		for q: Array in [[piede - lato, 0.0], [piede + lato, 0.0], [mezzo + lato * 0.65, 0.6], [mezzo - lato * 0.65, 0.6], [punta, 1.0]]:
			v.append(q[0])
			n.append(verso)
			uv.append(Vector2(q[1], caso))
		for k: int in [0, 2, 1, 0, 3, 2, 3, 4, 2]:
			idx.append(base + k)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = idx
	return _maglia(arr, materiale)


## MultiMesh con tutte le trasformazioni scritte in un colpo (con un dato per istanza se `dati` non è vuoto)
static func ripeti(mesh: Mesh, dove: Array[Transform3D], dati := PackedColorArray()) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = not dati.is_empty()
	mm.mesh = mesh
	mm.instance_count = dove.size()
	var passo := 16 if mm.use_custom_data else 12
	var b := PackedFloat32Array()
	b.resize(dove.size() * passo)
	for i in dove.size():
		scrivi(b, i * passo, dove[i])
		if mm.use_custom_data:
			var c := dati[i]
			b[i * passo + 12] = c.r
			b[i * passo + 13] = c.g
			b[i * passo + 14] = c.b
			b[i * passo + 15] = c.a
	if not dove.is_empty():
		mm.buffer = b
	return mm


static func scrivi(b: PackedFloat32Array, k: int, x: Transform3D) -> void:
	b[k] = x.basis.x.x
	b[k + 1] = x.basis.y.x
	b[k + 2] = x.basis.z.x
	b[k + 3] = x.origin.x
	b[k + 4] = x.basis.x.y
	b[k + 5] = x.basis.y.y
	b[k + 6] = x.basis.z.y
	b[k + 7] = x.origin.y
	b[k + 8] = x.basis.x.z
	b[k + 9] = x.basis.y.z
	b[k + 10] = x.basis.z.z
	b[k + 11] = x.origin.z


## Toglie le carte di foglie rimaste sole: meno di `minimo` altre carte entro `raggio` metri
static func raduna(mesh: Mesh, raggio: float, minimo: int) -> ArrayMesh:
	var a: Array = mesh.surface_get_arrays(0)
	var pv: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var centri := PackedVector3Array()
	@warning_ignore("integer_division")
	for c in pv.size() / 4:
		centri.append((pv[c * 4] + pv[c * 4 + 1] + pv[c * 4 + 2] + pv[c * 4 + 3]) * 0.25)
	var scelti := PackedInt32Array()
	var idx := PackedInt32Array()
	for c in centri.size():
		var vicine := -1
		for altro in centri:
			if centri[c].distance_squared_to(altro) < raggio * raggio:
				vicine += 1
		if vicine < minimo:
			continue
		var base := scelti.size()
		for k in 4:
			scelti.append(c * 4 + k)
		for k: int in [0, 1, 2, 0, 3, 1]:
			idx.append(base + k)
	var fuori := _estrai(a, scelti)
	fuori[Mesh.ARRAY_INDEX] = idx
	return _maglia(fuori, mesh.surface_get_material(0))
