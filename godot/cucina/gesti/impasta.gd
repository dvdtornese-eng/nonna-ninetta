extends GestoMani
## Impastare: la palla cede sotto il dito, si piega nel verso del movimento, torna su, e da ruvida si fa liscia.

const RAGGIO := 0.105

var _mat: ShaderMaterial
var _palla: MeshInstance3D
var _farina: CPUParticles3D
var _premi := 0.0  ## quanto è schiacciata adesso
var _verso := Vector2.ZERO
var _spinta := Vector2.ZERO
var _lavoro := 0.0  ## metri di dito sulla pasta


func prepara() -> void:
	istruzione = "Premi la pasta e spingila col dito"
	raggio = 0.21
	alto = 0.15
	piano = 0.08
	Forme.ombra(self, 0.6, 0.46, Vector3(0, -0.034, 0), 0.6)
	Forme.pezzo(self, Forme.lastra(0.46, 0.34, 0.03, 0.035), Forme.legno(), Vector3(0, -0.015, 0))
	# il velo di farina sulla spianatoia, poi l'ombra della pasta
	var velo := Forme.ombra(self, 0.38, 0.3, Vector3(0, 0.001, 0), 0.65)
	(velo.material_override as StandardMaterial3D).albedo_texture.gradient.colors = PackedColorArray([Color(1, 0.96, 0.88, 0.75), Color(1, 0.96, 0.88, 0.45), Color(1, 0.96, 0.88, 0)])
	Forme.ombra(self, 0.29, 0.24, Vector3(0, 0.002, 0), 0.5)
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://cucina/pasta.gdshader")
	_mat.set_shader_parameter(&"raggio", RAGGIO)
	var s := SphereMesh.new()
	s.radius = RAGGIO
	s.height = RAGGIO * 2.0
	s.radial_segments = 72
	s.rings = 48
	_palla = Forme.pezzo(self, s, _mat)
	_palla.custom_aabb = AABB(Vector3(-0.3, -0.05, -0.3), Vector3(0.6, 0.3, 0.6))
	_farina = Forme.nuvola(self, 24, 0.7, 0.008, Color(1, 0.98, 0.93), Vector3(0, -0.6, 0), 0.22, 80.0)
	_farina.one_shot = true
	_farina.explosiveness = 0.9


func premi(p: Vector3) -> void:
	super(p)
	if Vector2(p.x, p.z).length() < RAGGIO * 1.5:
		_sbuffo(p)


func muovi(p: Vector3) -> void:
	var d := Vector2(p.x - dito.x, p.z - dito.z)
	super(p)
	if not premuto or Vector2(p.x, p.z).length() > RAGGIO * 1.6:
		return
	_spinta = (_spinta + d * 14.0).limit_length(1.0)
	_lavoro += d.length()
	avanza(d.length() / 2.0)
	if _lavoro > 0.22:
		_lavoro = 0.0
		_sbuffo(p)


func _sbuffo(p: Vector3) -> void:
	_farina.position = Vector3(p.x, 0.03, p.z)
	if not calmo:
		_farina.restart()
	suono(&"impasto", 300)
	momento(&"farina", p, 900)
	vibra(12)


func guida(t: float) -> Vector3:
	return Vector3(sin(t * 2.3) * 0.02, piano, -0.02 + sin(t * 5.0) * 0.07)


func _process(delta: float) -> void:
	var k := 1.0 - exp(-delta * (14.0 if premuto else 7.0))
	var sopra := premuto and Vector2(dito.x, dito.z).length() < RAGGIO * 1.5
	_premi = lerpf(_premi, 1.0 if sopra else 0.0, k)
	_verso = _verso.lerp(Vector2(dito.x, dito.z) if sopra else _verso, k)
	_spinta = _spinta.lerp(Vector2.ZERO, 1.0 - exp(-delta * 3.5))
	_mat.set_shader_parameter(&"premi", _premi)
	_mat.set_shader_parameter(&"dito", _verso)
	_mat.set_shader_parameter(&"spinta", _spinta)
	_mat.set_shader_parameter(&"liscio", fatto)
