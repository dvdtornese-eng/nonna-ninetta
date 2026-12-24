extends RefCounted
## Le olive del ramo che la nonna raccoglie. Il ramo (`og_ramo`), i mazzetti che stacca (`og_oliva_1…4`) e il
## mucchio nella cesta arrivano col modello di lei come palline viola tutte uguali, ammucchiate sotto il ramo e
## staccate: parevano grappoli d'uva. Qui si rifanno le maglie (i nodi e le loro mosse restano quelli): olive ovali,
## una per una, verdi, invaiate e nere, ognuna col suo picciolo attaccato al legno e due foglie accanto.

const C := preload("res://mondo/verde/costruttore.gd")
const TINTE := [Color(0.54, 0.58, 0.22), Color(0.2, 0.17, 0.16), Color(0.48, 0.3, 0.22), Color(0.24, 0.18, 0.19), Color(0.58, 0.54, 0.24)]
const GAMBO := Color(0.36, 0.37, 0.19)
const FOGLIA := Color(0.31, 0.39, 0.21)
const ARGENTO := Color(0.53, 0.59, 0.47)


## false se il modello della nonna non è (ancora) in scena
static func sistema(radice: Node) -> bool:
	var ramo := radice.find_child("og_ramo", true, false) as MeshInstance3D
	if ramo == null or ramo.mesh == null or ramo.mesh.get_surface_count() < 3:
		return false
	var r := RandomNumberGenerator.new()
	r.seed = 9
	var materiale := _materiale()
	var legno: PackedVector3Array = ramo.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	# prima i mazzetti che stacca, che hanno il loro posto: un picciolo arriva fino al legno più vicino
	for i in 4:
		var n := radice.find_child("og_oliva_%d" % (i + 1), true, false) as MeshInstance3D
		if n:
			n.mesh = _mazzetto(_vicino(legno, n.position - ramo.position) - (n.position - ramo.position), r, materiale)
	ramo.mesh = _ramo(ramo.mesh as ArrayMesh, legno, r, materiale)
	var mucchio := radice.find_child("og_cesta_olive", true, false) as MeshInstance3D
	if mucchio and mucchio.mesh:
		mucchio.mesh = _mucchio(mucchio.mesh, r, materiale)
	return true


static func _materiale() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.resource_name = "olive"
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.38
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


static func _vicino(punti: PackedVector3Array, a: Vector3) -> Vector3:
	var meglio := punti[0]
	for p in punti:
		if p.distance_squared_to(a) < meglio.distance_squared_to(a):
			meglio = p
	return meglio


## Legno e foglie del modello come sono; al posto delle palline, olive sparse lungo i rametti
static func _ramo(vecchia: ArrayMesh, legno: PackedVector3Array, r: RandomNumberGenerator, materiale: Material) -> ArrayMesh:
	var fuori := ArrayMesh.new()
	for s in 2:
		fuori.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, vecchia.surface_get_arrays(s))
		fuori.surface_set_material(s, vecchia.surface_get_material(s))
	# la presa è il punto dove il ramo è disegnato arrivare alla mano: lì niente olive, o le attraversano le dita
	var presa := Vector3(-0.105, 0.1, -0.59)
	var scelti := PackedVector3Array()
	while scelti.size() < 9:
		var scelto := Vector3.ZERO
		var lontano := -1.0
		for p in legno:
			if p.z > -0.2 or p.distance_to(presa) < 0.085:
				continue
			var d := 1e9
			for q in scelti:
				d = minf(d, p.distance_squared_to(q))
			if d > lontano:
				lontano = d
				scelto = p
		if lontano < 0.0016:
			break
		scelti.append(scelto)
	var st := C.new()
	for i in scelti.size():
		var p := scelti[i]
		var giro := r.randf() * TAU
		var oliva := p + Vector3(cos(giro) * 0.012, -r.randf_range(0.022, 0.032), sin(giro) * 0.012)
		_appesa(st, p, oliva, TINTE[i % TINTE.size()], r)
		for k in 2:
			var a := giro + PI * (0.5 + k) + r.randf_range(-0.6, 0.6)
			_foglia(st, p, Vector3(cos(a), r.randf_range(-0.2, 0.6), sin(a)), r.randf_range(0.05, 0.07), FOGLIA if k == 0 else ARGENTO)
	_superficie(fuori, st, materiale)
	return fuori


## Due olive, due o tre foglie e il rametto che le tiene: `ramo` è il punto del legno a cui sta attaccato
static func _mazzetto(ramo: Vector3, r: RandomNumberGenerator, materiale: Material) -> ArrayMesh:
	var st := C.new()
	var nodo := Vector3(0.0, 0.012, 0.0)
	ramo = ramo.limit_length(0.11)
	st.tubo(PackedVector3Array([ramo, nodo.lerp(ramo, 0.5) + Vector3(0, 0.006, 0), nodo]), 0.0028, 0.0018, 3, GAMBO)
	_appesa(st, nodo, Vector3(-0.011, -0.01, 0.003), TINTE[r.randi_range(1, 2)], r)
	_appesa(st, nodo, Vector3(0.012, -0.02, -0.005), TINTE[0 if r.randf() < 0.6 else 1], r)
	for k in 3:
		var a := k * TAU / 3.0 + r.randf_range(-0.5, 0.5)
		_foglia(st, nodo.lerp(ramo, k * 0.25), Vector3(cos(a), r.randf_range(0.1, 0.7), sin(a)), 0.055, ARGENTO if k == 1 else FOGLIA)
	var fuori := ArrayMesh.new()
	_superficie(fuori, st, materiale)
	return fuori


## Le olive nella cesta, dove stavano le palline (36 vertici l'una), coricate ognuna a modo suo
static func _mucchio(vecchia: Mesh, r: RandomNumberGenerator, materiale: Material) -> Mesh:
	var v: PackedVector3Array = vecchia.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	if v.size() % 36 != 0:
		return vecchia
	var st := C.new()
	for i in range(0, v.size(), 36):
		var mezzo := Vector3.ZERO
		for k in 36:
			mezzo += v[i + k] / 36.0
		var asse := Vector3(r.randf_range(-1, 1), r.randf_range(-0.35, 0.35), r.randf_range(-1, 1)).normalized()
		_oliva(st, mezzo, asse, TINTE[r.randi_range(0, TINTE.size() - 1)], 6, 4)
	var fuori := ArrayMesh.new()
	_superficie(fuori, st, materiale)
	return fuori


static func _superficie(maglia: ArrayMesh, st: C, materiale: Material) -> void:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = st.v
	a[Mesh.ARRAY_NORMAL] = st.n
	a[Mesh.ARRAY_COLOR] = st.col
	a[Mesh.ARRAY_INDEX] = st.idx
	maglia.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	maglia.surface_set_material(maglia.get_surface_count() - 1, materiale)


## Un'oliva col suo picciolo che scende da `da`
static func _appesa(st: C, da: Vector3, centro: Vector3, tinta: Color, r: RandomNumberGenerator) -> void:
	var asse := (da - centro).normalized().lerp(Vector3.UP, 0.4).normalized()
	asse = (asse + Vector3(r.randf_range(-0.25, 0.25), 0, r.randf_range(-0.25, 0.25))).normalized()
	st.tubo(PackedVector3Array([da, centro + asse * 0.012]), 0.0017, 0.0014, 3, GAMBO)
	_oliva(st, centro, asse, tinta, 8, 6)


## Ovale lunga 2,6 cm e larga 1,7, lungo `asse`
static func _oliva(st: C, centro: Vector3, asse: Vector3, tinta: Color, spicchi: int, fette: int) -> void:
	var u := asse.cross(Vector3.RIGHT if absf(asse.x) < 0.9 else Vector3.BACK).normalized()
	var w := asse.cross(u)
	var base := st.v.size()
	for j in fette + 1:
		var f := PI * j / fette
		for i in spicchi + 1:
			var a := TAU * i / spicchi
			var lato := (u * cos(a) + w * sin(a)) * sin(f)
			st.vertice(centro + lato * 0.0086 - asse * cos(f) * 0.013, lato / 0.0086 - asse * cos(f) / 0.013, Vector2.ZERO, tinta)
	for j in fette:
		for i in spicchi:
			var q := base + j * (spicchi + 1) + i
			var s := q + spicchi + 1
			st.triangolo(q, s + 1, q + 1)
			st.triangolo(q, s, s + 1)


## Una foglia d'olivo vera, stretta e a punta, dal picciolo in `da`
static func _foglia(st: C, da: Vector3, verso: Vector3, lungo: float, tinta: Color) -> void:
	var asse := verso.normalized()
	var lato := asse.cross(Vector3.UP).normalized()
	var sopra := lato.cross(asse).normalized()
	var base := st.v.size()
	for e: Array in [[0.0, 0.0], [0.4, 1.0], [0.4, -1.0], [0.75, 0.75], [0.75, -0.75], [1.0, 0.0]]:
		var p: Vector3 = da + asse * lungo * e[0] + lato * lungo * 0.12 * e[1] + sopra * lungo * 0.1 * sin(PI * float(e[0]))
		st.vertice(p, sopra + Vector3.UP * 0.4, Vector2.ZERO, tinta)
	for k: int in [0, 2, 1, 2, 3, 1, 2, 4, 3, 4, 5, 3]: # fronte in su, sennò la luce le gira
		st.idx.append(base + k)
