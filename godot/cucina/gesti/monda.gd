extends GestoMani
## Mondare e raccogliere: si prende quello che il passo nomina (baccello, foglia, pomodorino, carciofo, peperone…)
## e lo si porta nella ciotola. I baccelli si aprono e cadono i chicchi.

## che cosa → [quanti, raggio di presa, istruzione]
const COSE := {
	&"baccello": [12, 0.075, "Prendi un baccello e portalo sulla ciotola"],
	&"foglia": [12, 0.075, "Stacca una foglia e portala nella ciotola"],
	&"pomodoro": [12, 0.06, "Raccogli i pomodorini: portali nella ciotola"],
	&"carciofo": [6, 0.085, "Porta i carciofi nella ciotola, uno alla volta"],
	&"peperone": [6, 0.085, "Porta i peperoni nella ciotola, uno alla volta"],
	&"odori": [10, 0.075, "Raccogli sedano e alloro nella ciotola"],
}
const CIOTOLA := Vector3(0.105, 0.0, -0.035)

var PEZZI := 12
var cosa: StringName = &"foglia"
var _mm: MultiMesh
var _altre: MultiMesh  ## la seconda cosa da raccogliere insieme (l'alloro col sedano)
var _chicchi: MultiMesh
var _baccelli := false
var _stato := PackedInt32Array()  ## 0 sul tavolo, 1 fatto
var _in_mano := -1
var _fatti := 0
var _posti := PackedVector3Array()  ## dove sta ogni pezzo sul tavolo (non si rilegge dalla maglia)


func prepara() -> void:
	cosa = _che_cosa()
	_baccelli = cosa == &"baccello"
	PEZZI = COSE[cosa][0]
	istruzione = COSE[cosa][2]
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
	_stato.resize(PEZZI)
	var mat := Cibo.materiale(0.7 if cosa in [&"baccello", &"foglia", &"odori"] else 0.34)
	match cosa:
		&"baccello":
			_mm = _fai_strato(_baccello(), PEZZI, mat)
		&"foglia":
			var quale: StringName = &"basilico" if ha_parola(["basilico"]) else &"cicoria"
			_mm = _fai_strato(Cibo.maglia(quale), PEZZI, mat)
		&"pomodoro":
			_mm = _fai_strato(Cibo.maglia(&"pomodoro"), PEZZI, mat)
		&"carciofo":
			_mm = _fai_strato(Cibo.carciofo_intero(), PEZZI, mat)
		&"peperone":
			_mm = _fai_strato(Cibo.peperone_intero(), PEZZI, mat)
		&"odori":
			_mm = _fai_strato(Cibo.maglia(&"sedano"), PEZZI, mat)
			_altre = _fai_strato(Cibo.maglia(&"alloro"), PEZZI, mat)
	for i in PEZZI:
		var t := _sul_tavolo(i)
		_posti.append(t.origin)
		_mm.set_instance_transform(i, t)
		# sedano e alloro si alternano: di ognuno si vede solo la sua metà
		if _altre:
			var alloro := i % 2 == 1
			_altre.set_instance_transform(i, t if alloro else Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.0001), t.origin))
			if alloro:
				_mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.0001), t.origin))
	_chicchi = MultiMesh.new()
	_chicchi.transform_format = MultiMesh.TRANSFORM_3D
	_chicchi.mesh = Forme.tornio(Forme.sagoma_palla(0.012, 0.008, 6), 12)
	_chicchi.instance_count = PEZZI * 3
	_chicchi.visible_instance_count = 0
	_strato(_chicchi, Forme.materiale(Color("b9cf6a"), 0.5))


func _che_cosa() -> StringName:
	if ha_parola(["fave", "fava", "pisell", "baccell", "sgran", "sgusc", "fagiol"]):
		return &"baccello"
	var q := cibo([&"pomodoro", &"carciofo", &"peperone", &"cicoria", &"sedano", &"alloro", &"basilico"])
	if q in [&"pomodoro", &"carciofo", &"peperone"]:
		return q
	return &"odori" if q in [&"sedano", &"alloro"] else &"foglia"


func _fai_strato(maglia: Mesh, quanti: int, mat: Material) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = maglia
	mm.instance_count = quanti
	for i in quanti:
		mm.set_instance_color(i, Color.WHITE)
	_strato(mm, mat)
	return mm


## Sposta il pezzo (e la sua seconda cosa, se è di quella metà)
func _muovi_pezzo(i: int, t: Transform3D) -> void:
	if _altre and i % 2 == 1:
		_altre.set_instance_transform(i, t)
	else:
		_mm.set_instance_transform(i, t)


func _trasforma(i: int) -> Transform3D:
	return _altre.get_instance_transform(i) if _altre and i % 2 == 1 else _mm.get_instance_transform(i)


func _strato(mm: MultiMesh, mat: Material) -> void:
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb = AABB(Vector3(-0.3, 0, -0.2), Vector3(0.6, 0.2, 0.4))
	add_child(n)


## Due file sulla sinistra, un po' di sbieco come vengono dal cesto
func _sul_tavolo(i: int) -> Transform3D:
	var giro := sin(i * 12.7) * 0.5
	if PEZZI <= 6:
		# carciofi e peperoni sono grossi: due colonne, coricati
		var qui := Vector3(-0.19 + (i % 2) * 0.09, 0.024, -0.11 + (i / 2) * 0.105)
		return Transform3D(Basis(Vector3.UP, giro * 2.0) * Basis(Vector3.RIGHT, -1.0), qui)
	if cosa == &"pomodoro":
		return Transform3D(Basis(Vector3.UP, giro * 5.0), Vector3(-0.19 + (i % 4) * 0.052, 0.0155, -0.075 + (i / 4) * 0.06 + 0.008 * sin(i * 3.0)))
	var dove := Vector3(-0.19 + (i % 4) * 0.055, 0.006 + 0.001 * i, -0.09 + (i / 4) * 0.09)
	return Transform3D(Basis(Vector3.UP, giro), dove)


## Il baccello di fava: verde, tre rigonfi
func _baccello() -> ArrayMesh:
	var sagoma: Array = []
	for i in 21:
		var t := i / 20.0
		# tre rigonfi, uno per chicco
		var r := 0.013 * sqrt(maxf(0.0, sin(PI * t))) * (1.0 + 0.22 * absf(sin(t * PI * 3.0)))
		sagoma.append(Vector2(maxf(0.0005, r), (t - 0.5) * 0.11))
	var tinta := func(i: int, a: float) -> Color:
		return Color("5f8a26").lerp(Color("93b843"), clampf(0.5 - sin(a) * 0.5 + 0.15 * sin(i * 2.0), 0.0, 1.0))
	var st := SurfaceTool.new()
	st.append_from(Forme.tornio(sagoma, 12, tinta), 0, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO))
	return st.commit()


func _vicino(p: Vector3) -> int:
	var meglio := -1
	var d: float = COSE[cosa][1]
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
	var t := _trasforma(_in_mano)
	t.origin = Vector3(p.x, 0.07, p.z)
	_muovi_pezzo(_in_mano, t)
	if Vector2(p.x - CIOTOLA.x, p.z - CIOTOLA.z).length() < 0.085:
		_metti(_in_mano)


func _metti(i: int) -> void:
	_stato[i] = 1
	_in_mano = -1
	var a := _fatti * 2.4
	var r := (0.042 if PEZZI <= 6 else 0.052) * sqrt((_fatti + 0.5) / PEZZI)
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
		_mm.set_instance_color(i, Color(0.85, 0.8, 0.6))
	else:
		var scala := 0.62 if cosa in [&"foglia", &"odori"] else 0.92
		var giro := Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.35 * sin(a * 3.0))
		_muovi_pezzo(i, Transform3D(giro.scaled(Vector3.ONE * scala), dentro))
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
		_muovi_pezzo(_in_mano, _sul_tavolo(_in_mano))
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
		var t := _trasforma(_in_mano)
		t.origin.y = 0.07 + sin(Time.get_ticks_msec() * 0.012) * 0.004
		_muovi_pezzo(_in_mano, t)


func accenno(t: float) -> Vector3:
	return _sul_tavolo(maxi(0, _stato.find(0))).origin.lerp(CIOTOLA, fmod(t, 0.75) / 0.75)
