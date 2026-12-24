extends GestoMani
## Formare la pasta: si preme un pezzetto e si trascina. Le parole del passo dicono quale pasta:
## orecchiette col pollice (si incavano e si arricciano), sagne 'ncannulate (il nastro si attorciglia),
## gnocchi sulla forchetta (si rigano).

const CORSA := 0.1  ## metri di trascinamento per finire un pezzo

var tipo: StringName = &"orecchietta"
var PEZZI := 12
var _nodi: Array[MeshInstance3D] = []  ## sagne e gnocchi: un pezzo ciascuno, la maglia cambia lavorandolo
var _a_che_punto := PackedInt32Array()
var _forchetta: Node3D

var _mm: MultiMesh  ## tutti i pezzetti in un disegno: (incavo, verso x, verso z, seme) per ognuno
var _fatti := PackedFloat32Array()
var _sotto := -1
var _pollice: MeshInstance3D


func prepara() -> void:
	istruzione = "Premi e trascina col pollice"
	raggio = 0.215
	alto = 0.15
	piano = 0.015
	elevazione = 62.0
	spianatoia(0.56, 0.42)
	tipo = cibo([&"orecchietta", &"sagne", &"gnocchi"], &"orecchietta")
	if ha_parola(["nastri", "attorcigl"]):
		tipo = &"sagne"
	elif ha_parola(["gnocch", "forchetta", "bastoncini"]):
		tipo = &"gnocchi"
	elif ha_parola(["orecchiett"]):
		tipo = &"orecchietta"
	if tipo != &"orecchietta":
		_prepara_pezzi()
		return
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_custom_data = true
	_mm.mesh = _cuscino()
	_mm.instance_count = PEZZI
	var ombre := MultiMesh.new()
	ombre.transform_format = MultiMesh.TRANSFORM_3D
	var una := Forme.ombra(self, 0.082, 0.082, Vector3.ZERO, 0.5)
	ombre.mesh = una.mesh
	ombre.instance_count = PEZZI
	for i in PEZZI:
		ombre.set_instance_transform(i, Transform3D(Basis.IDENTITY, posto(i) + Vector3(0, 0.001, 0)))
		# tagliati a mano dal cordone: nessuno ha la misura del vicino
		var base := Basis(Vector3.UP, 0.55 * Cibo.caso(i, 15)).scaled_local(Cibo.misura(i))
		_mm.set_instance_transform(i, Transform3D(base, posto(i)))
		_mm.set_instance_custom_data(i, Color(0, 0, 0, i * 3.7))
	var strato := MultiMeshInstance3D.new()
	strato.multimesh = ombre
	strato.material_override = una.material_override
	add_child(strato)
	una.queue_free()
	var m := ShaderMaterial.new()
	m.shader = load("res://cucina/orecchietta.gdshader")
	var tutti := MultiMeshInstance3D.new()
	tutti.multimesh = _mm
	tutti.material_override = m
	tutti.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tutti.custom_aabb = AABB(Vector3(-0.2, 0, -0.12), Vector3(0.4, 0.05, 0.3))
	add_child(tutti)
	_fatti.resize(PEZZI)
	var pol := Forme.ombra(self, 0.05, 0.065, Vector3(0, 0.04, 0), 0.4)
	pol.visible = false
	_pollice = pol
	_infarina()


## Dove sta il pezzo `i`: in file, ma posati a mano
func posto(i: int) -> Vector3:
	var a_mano := Vector3(Cibo.caso(i, 16), 0.0, Cibo.caso(i, 17))
	match tipo:
		&"sagne":
			return Vector3((i % 2 - 0.5) * 0.15, 0.0, (i / 2 - 1) * 0.082) + a_mano * 0.006
		&"gnocchi":
			return Vector3((i % 4 - 1.5) * 0.092, 0.0, (i / 4 - 0.5) * 0.13 - 0.02) + a_mano * 0.011
	return Vector3((i % 4 - 1.5) * 0.088, 0.0, (i / 4 - 1) * 0.09) + a_mano * 0.01


## La semola sparsa sulla spianatoia: granelli di ogni misura, in un disegno solo
func _infarina() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var grano := SphereMesh.new()
	grano.radius = 0.5
	grano.height = 1.0
	grano.radial_segments = 5
	grano.rings = 2
	mm.mesh = grano
	mm.instance_count = 260
	for i in mm.instance_count:
		var dove := Vector3(Cibo.caso(i, 18) * 0.23, 0.0006, Cibo.caso(i, 19) * 0.165)
		var largo := 0.0018 + 0.004 * pow(absf(Cibo.caso(i, 20)), 3.0)
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3(largo, largo * 0.35, largo)), dove))
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = Forme.materiale(Color("f3e7c8"), 0.95)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb = AABB(Vector3(-0.25, 0, -0.18), Vector3(0.5, 0.02, 0.36))
	add_child(n)


func _prepara_pezzi() -> void:
	PEZZI = 6 if tipo == &"sagne" else 8
	_fatti.resize(PEZZI)
	_a_che_punto.resize(PEZZI)
	if tipo == &"sagne":
		istruzione = "Passa il dito: attorciglia i nastri"
	else:
		istruzione = "Trascina gli gnocchi sulla forchetta"
		_fai_forchetta()
	for i in PEZZI:
		Forme.ombra(self, 0.14 if tipo == &"sagne" else 0.065, 0.045 if tipo == &"sagne" else 0.055, posto(i) + Vector3(0, 0.001, 0), 0.5)
		var m := Forme.pezzo(self, _maglia_pezzo(0.0, i), Cibo.materiale(0.75), posto(i) + Vector3(0, 0.0 if tipo == &"sagne" else 0.012, 0))
		m.rotation.y = sin(i * 7.7) * 0.18 if tipo == &"sagne" else PI / 2.0 + Cibo.caso(i, 15) * 0.55
		m.scale = Cibo.misura(i, 0.8) * (1.12 if tipo == &"sagne" else 1.55)
		_nodi.append(m)
	var pol := Forme.ombra(self, 0.05, 0.065, Vector3(0, 0.04, 0), 0.4)
	pol.visible = false
	_pollice = pol
	_infarina()


func _maglia_pezzo(k: float, i: int) -> ArrayMesh:
	return Cibo.sagna(k * 3.0, i + 1) if tipo == &"sagne" else Cibo.gnocco(k, i + 1)


## Quattro rebbi e il manico, sotto lo gnocco da rigare
func _fai_forchetta() -> void:
	_forchetta = Node3D.new()
	add_child(_forchetta)
	var acciaio := Forme.acciaio()
	for k in 4:
		Forme.pezzo(_forchetta, Forme.lastra(0.0075, 0.078, 0.004, 0.0032, 0.0008), acciaio, Vector3((k - 1.5) * 0.015, 0.003, 0))
	Forme.pezzo(_forchetta, Forme.lastra(0.055, 0.018, 0.004, 0.006, 0.0008), acciaio, Vector3(0, 0.003, 0.045))
	Forme.pezzo(_forchetta, Forme.lastra(0.015, 0.075, 0.005, 0.006, 0.0012), acciaio, Vector3(0, 0.004, 0.09))


## Un disco spesso: sopra e sotto, con abbastanza anelli per incavarsi bene
func _cuscino() -> ArrayMesh:
	var s: Array = []
	for i in 9:
		s.append(Vector2(maxf(0.0005, 0.031 * sin(PI / 2.0 * i / 8.0)), 0.0))
	s.append(Vector2(0.031, 0.009))
	for i in range(7, -1, -1):
		s.append(Vector2(maxf(0.0005, 0.031 * sin(PI / 2.0 * i / 8.0)), 0.018))
	return Forme.tornio(s, 28)


func premi(p: Vector3) -> void:
	super(p)
	_sotto = _vicino(p)


func _vicino(p: Vector3) -> int:
	var meglio := -1
	var d := 0.055
	for i in PEZZI:
		var q := Vector2(p.x - posto(i).x, p.z - posto(i).z).length()
		if q < d and _fatti[i] < 1.0:
			d = q
			meglio = i
	return meglio


func muovi(p: Vector3) -> void:
	var passo_dito := Vector2(p.x - dito.x, p.z - dito.z).length()
	super(p)
	if not premuto:
		return
	if _sotto < 0:
		_sotto = _vicino(p)
		return
	_fatti[_sotto] = minf(1.0, _fatti[_sotto] + passo_dito / CORSA)
	_segna(_sotto, Vector2(p.x - posto(_sotto).x, p.z - posto(_sotto).z).limit_length(0.04))
	var somma := 0.0
	for f in _fatti:
		somma += f
	fatto = somma / PEZZI
	if _fatti[_sotto] >= 1.0:
		_segna(_sotto, Vector2.ZERO)
		suono(&"orecchietta", 100)
		vibra(25)
		pezzo_fatto(posto(_sotto))
		sbuffo(&"farina", posto(_sotto), Color(1, 0.97, 0.9))
		_sotto = -1
		if somma > PEZZI - 0.05:
			fatto = 1.0


func rilascia() -> void:
	super()
	if _sotto >= 0:
		_segna(_sotto, Vector2.ZERO)
	_sotto = -1


func _segna(i: int, verso: Vector2) -> void:
	if tipo != &"orecchietta":
		# la maglia si rifà solo quando cambia abbastanza da vedersi
		var passo_k := int(_fatti[i] * 10.0)
		if passo_k != _a_che_punto[i]:
			_a_che_punto[i] = passo_k
			_nodi[i].mesh = _maglia_pezzo(passo_k / 10.0, i)
		return
	_mm.set_instance_custom_data(i, Color(_fatti[i], verso.x, verso.y, i * 3.7))


## Dalla tastiera il pollice passa su un pezzetto alla volta
func guida(t: float) -> Vector3:
	for i in PEZZI:
		if _fatti[i] < 1.0:
			if _sotto != i:
				_sotto = i
				dito = posto(i)
			return posto(i) + Vector3(0, piano, sin(t * 9.0) * 0.022)
	return Vector3.ZERO


## Il primo pezzetto ancora da fare
func _primo() -> int:
	for i in PEZZI:
		if _fatti[i] < 1.0:
			return i
	return -1


func accenno(t: float) -> Vector3:
	return posto(maxi(0, _primo())) + Vector3(0, piano, fmod(t, 0.75) * 0.08 - 0.03)


## La destra lavora dove sta il dito; la sinistra tiene l'altro capo del nastro, o il manico della forchetta
func _mani_al_lavoro(delta: float) -> void:
	var i := _sotto if _sotto >= 0 else _primo()
	var destra := Vector3(0.14, 0.07, 0.14)
	var rollio := -10.0
	if i >= 0 and tipo == &"sagne":
		# i due capi fra le dita: la destra rigira il polso mentre il nastro si attorciglia
		var p := posto(i)
		destra = p + Vector3(0.062, 0.022, 0.0)
		rollio += 34.0 * sin(_fatti[i] * PI * 5.0)
		if premuto:
			destra.z += clampf(dito.z - p.z, -0.03, 0.03) * 0.5
		porta_mano(-1, &"pizzico", &"pizzico", p + Vector3(-0.062, 0.022, 0.0), ManiNonna.base_mano(-1, 64.0, 9.0, -10.0), delta, 16.0)
	elif premuto:
		destra = Vector3(dito.x, 0.042, dito.z)
	if i < 0:
		destra = Vector3(0.2, 0.06, 0.18)
		if tipo == &"sagne":
			porta_mano(-1, &"pizzico", &"pizzico", Vector3(-0.2, 0.06, 0.18), ManiNonna.base_mano(-1, 64.0, 9.0, -10.0), delta, 8.0)
	porta_mano(1, &"pizzico", &"pizzico", destra, ManiNonna.base_mano(1, 58.0, 12.0, rollio), delta, 18.0)
	if _forchetta:
		if _forchetta.visible:
			impugna(-1, _forchetta.position + Vector3(0, 0.008, 0.112), Vector3(0, 0, -1), Vector3(0.85, -0.3, -0.4), delta, 20.0)
		elif _mani.has(-1):
			porta_mano(-1, &"presa", &"presa", Vector3(-0.24, 0.07, 0.24), ManiNonna.base_mano(-1, 40.0, 20.0, 10.0), delta, 8.0)


func _process(_delta: float) -> void:
	_pollice.visible = premuto
	_pollice.position = Vector3(dito.x, 0.035, dito.z)
	if _forchetta:
		var i := _sotto if _sotto >= 0 else _primo()
		_forchetta.visible = i >= 0
		if i >= 0:
			_forchetta.position = _forchetta.position.lerp(posto(i), 1.0 - exp(-_delta * 14.0))
	_mani_al_lavoro(_delta)
