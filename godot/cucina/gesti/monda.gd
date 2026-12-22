extends GestoMani
## Mondare: si prende un baccello (o una foglia) e lo si porta nella ciotola. I baccelli si aprono e cadono i chicchi.

const PEZZI := 12
const CIOTOLA := Vector3(0.105, 0.0, -0.035)

var _mm: MultiMesh
var _chicchi: MultiMesh
var _baccelli := false
var _stato := PackedInt32Array()  ## 0 sul tavolo, 1 fatto
var _in_mano := -1
var _fatti := 0
var _posti := PackedVector3Array()  ## dove sta ogni pezzo sul tavolo (non si rilegge dalla maglia)


func prepara() -> void:
	_baccelli = ha_parola(["fave", "fava", "pisell", "baccell", "sgran", "sgusc", "fagiol"])
	istruzione = "Prendi un baccello e portalo sulla ciotola" if _baccelli else "Stacca una foglia e portala nella ciotola"
	raggio = 0.245
	alto = 0.17
	piano = 0.03
	elevazione = 62.0
	spianatoia(0.56, 0.4)
	Forme.ombra(self, 0.26, 0.26, CIOTOLA + Vector3(0, 0.001, 0), 0.55)
	Forme.pezzo(self, Forme.tornio([Vector2(0.001, 0.004), Vector2(0.055, 0.004), Vector2(0.09, 0.045), Vector2(0.095, 0.055), Vector2(0.083, 0.052), Vector2(0.05, 0.015), Vector2(0.001, 0.014)], 40), Forme.smalto(), CIOTOLA)
	var orlo := TorusMesh.new()
	orlo.inner_radius = 0.084
	orlo.outer_radius = 0.096
	orlo.rings = 40
	orlo.ring_segments = 6
	Forme.pezzo(self, orlo, Forme.materiale(Color("2f5d8c"), 0.25), CIOTOLA + Vector3(0, 0.055, 0))
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.mesh = _baccello() if _baccelli else _foglia()
	_mm.instance_count = PEZZI
	var verde := Forme.materiale(Color.WHITE, 0.7)
	verde.vertex_color_use_as_albedo = true
	verde.cull_mode = BaseMaterial3D.CULL_DISABLED
	_stato.resize(PEZZI)
	for i in PEZZI:
		_mm.set_instance_transform(i, _sul_tavolo(i))
		_posti.append(_sul_tavolo(i).origin)
		_mm.set_instance_color(i, Color("6f9a32").darkened(0.06 * (i % 4)) if _baccelli else Color("4c7a28").lightened(0.06 * (i % 4)))
	_strato(_mm, verde)
	_chicchi = MultiMesh.new()
	_chicchi.transform_format = MultiMesh.TRANSFORM_3D
	_chicchi.mesh = Forme.tornio(Forme.sagoma_palla(0.012, 0.008, 6), 12)
	_chicchi.instance_count = PEZZI * 3
	_chicchi.visible_instance_count = 0
	_strato(_chicchi, Forme.materiale(Color("b9cf6a"), 0.5))


func _strato(mm: MultiMesh, mat: Material) -> void:
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb = AABB(Vector3(-0.3, 0, -0.2), Vector3(0.6, 0.2, 0.4))
	add_child(n)


## Due file sulla sinistra, un po' di sbieco come vengono dal cesto
func _sul_tavolo(i: int) -> Transform3D:
	var dove := Vector3(-0.19 + (i % 4) * 0.055, 0.012 + 0.001 * i, -0.09 + (i / 4) * 0.09)
	return Transform3D(Basis(Vector3.UP, sin(i * 12.7) * 0.5), dove)


func _baccello() -> ArrayMesh:
	var sagoma: Array = []
	for i in 21:
		var t := i / 20.0
		# tre rigonfi, uno per chicco
		var r := 0.013 * sqrt(maxf(0.0, sin(PI * t))) * (1.0 + 0.22 * absf(sin(t * PI * 3.0)))
		sagoma.append(Vector2(maxf(0.0005, r), (t - 0.5) * 0.11))
	var st := SurfaceTool.new()
	st.append_from(Forme.tornio(sagoma, 12), 0, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO))
	return st.commit()


## Una foglia lunga, un po' a barchetta, col bordo frastagliato
func _foglia() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var punto := func(i: int, lato: float) -> Vector3:
		var t := i / 12.0
		var largo := 0.027 * sin(PI * pow(t, 0.8)) * (1.0 + 0.2 * sin(i * 2.6)) + 0.002
		return Vector3(lato * largo, absf(lato) * largo * 0.45, (t - 0.5) * 0.12)
	for i in 12:
		for lato: float in [-1.0, 1.0]:
			for v: Vector3 in [punto.call(i, 0.0), punto.call(i, lato), punto.call(i + 1, 0.0), punto.call(i + 1, 0.0), punto.call(i, lato), punto.call(i + 1, lato)]:
				st.add_vertex(v)
	st.generate_normals()
	return st.commit()


func _vicino(p: Vector3) -> int:
	var meglio := -1
	var d := 0.075
	for i in PEZZI:
		var o := _posti[i]
		var q := Vector2(p.x - o.x, p.z - o.z).length()
		if _stato[i] == 0 and q < d:
			d = q
			meglio = i
	return meglio


func premi(p: Vector3) -> void:
	super(p)
	_in_mano = _vicino(p)


func muovi(p: Vector3) -> void:
	super(p)
	if not premuto:
		return
	if _in_mano < 0:
		_in_mano = _vicino(p)
		return
	var t := _mm.get_instance_transform(_in_mano)
	t.origin = Vector3(p.x, 0.07, p.z)
	_mm.set_instance_transform(_in_mano, t)
	if Vector2(p.x - CIOTOLA.x, p.z - CIOTOLA.z).length() < 0.085:
		_metti(_in_mano)


func _metti(i: int) -> void:
	_stato[i] = 1
	_in_mano = -1
	var a := _fatti * 2.4
	var r := 0.052 * sqrt((_fatti + 0.5) / PEZZI)
	var dentro := CIOTOLA + Vector3(cos(a) * r, 0.022 + 0.0022 * _fatti, sin(a) * r)
	if _baccelli:
		for k in 3:
			var b := a + k * 2.1
			_chicchi.set_instance_transform(_fatti * 3 + k, Transform3D(Basis(Vector3.UP, b), dentro + Vector3(cos(b), 0, sin(b)) * 0.016))
		_chicchi.visible_instance_count = _fatti * 3 + 3
		_schiocco()
		# la buccia vuota va nel mucchio degli scarti
		var scarto := Vector3(0.1 + (_fatti % 3) * 0.035, 0.008 + 0.002 * _fatti, 0.12)
		_mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, 1.2 + sin(a) * 0.5).scaled(Vector3(0.6, 0.45, 0.8)), scarto))
		_mm.set_instance_color(i, Color("7d8a3a"))
	else:
		_mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, a).scaled(Vector3.ONE * 0.75), dentro))
	_fatti += 1
	fatto = float(_fatti) / PEZZI
	suono(&"posa", 150)
	vibra(18)


## Il baccello che si apre: suono nostro (cucina/suoni/genera.py)
func _schiocco() -> void:
	var p := AudioStreamPlayer.new()
	p.bus = &"Effetti"
	p.stream = load("res://cucina/suoni/baccello_%d.ogg" % (1 + _fatti % 2))
	p.pitch_scale = randf_range(0.94, 1.06)
	p.finished.connect(p.queue_free)
	add_child(p)
	p.play()


## Lasciato per strada: torna al suo posto
func rilascia() -> void:
	super()
	if _in_mano >= 0:
		_mm.set_instance_transform(_in_mano, _sul_tavolo(_in_mano))
	_in_mano = -1


func guida(t: float) -> Vector3:
	for i in PEZZI:
		if _stato[i] == 0:
			if _in_mano != i:
				_in_mano = i
			return CIOTOLA + Vector3(0, piano, 0) if fmod(t, 0.5) > 0.25 else _sul_tavolo(i).origin
	return CIOTOLA


## Il pezzo in mano dondola un poco
func _process(_delta: float) -> void:
	if _in_mano >= 0 and premuto and not calmo:
		var t := _mm.get_instance_transform(_in_mano)
		t.origin.y = 0.07 + sin(Time.get_ticks_msec() * 0.012) * 0.004
		_mm.set_instance_transform(_in_mano, t)


func accenno(t: float) -> Vector3:
	return _sul_tavolo(maxi(0, _stato.find(0))).origin.lerp(CIOTOLA, fmod(t, 0.75) / 0.75)
