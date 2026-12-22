extends GestoMani
## Formare: le orecchiette col pollice. Si preme un pezzetto e si trascina: la pasta si incava e si arriccia.

const PEZZI := 12
const CORSA := 0.1  ## metri di trascinamento per finire un pezzo

var _mm: MultiMesh  ## tutti i pezzetti in un disegno: (incavo, verso x, verso z, seme) per ognuno
var _fatti := PackedFloat32Array()
var _sotto := -1
var _pollice: MeshInstance3D


func prepara() -> void:
	istruzione = "Premi un pezzetto e trascinalo col pollice"
	raggio = 0.215
	alto = 0.15
	piano = 0.015
	elevazione = 62.0
	spianatoia(0.56, 0.42)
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
		_mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, randf_range(-0.3, 0.3)), posto(i)))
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


func posto(i: int) -> Vector3:
	return Vector3((i % 4 - 1.5) * 0.088, 0.0, (i / 4 - 1) * 0.09)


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
		momento(&"farina", posto(_sotto), 1200)
		vibra(25)
		_sotto = -1
		if somma > PEZZI - 0.05:
			fatto = 1.0


func rilascia() -> void:
	super()
	if _sotto >= 0:
		_segna(_sotto, Vector2.ZERO)
	_sotto = -1


func _segna(i: int, verso: Vector2) -> void:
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


func _process(_delta: float) -> void:
	_pollice.visible = premuto
	_pollice.position = Vector3(dito.x, 0.035, dito.z)
