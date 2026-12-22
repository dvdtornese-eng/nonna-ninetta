extends GestoMani
## Mescolare: il mestolo segue il cerchio del dito nel tegame di coccio; il sugo fa l'onda e la scia e si addensa.

const R := 0.14
const GIRI := 6.0

var _liquido: ShaderMaterial
var _mestolo := Node3D.new()
var _manico_perno := Node3D.new()
var _vapore: CPUParticles3D
var _bolle: CPUParticles3D
var _angolo := 0.0
var _gira := 0.0  ## angolo percorso dal sugo
var _veloce := 0.0
var _resto := 0.0


## La sagoma del tegame di coccio di raggio `r`
static func tegame(r: float) -> Array:
	return [Vector2(0.001, -0.01), Vector2(r * 0.82, -0.008), Vector2(r * 0.99, 0.015), Vector2(r * 1.1, 0.075), Vector2(r * 1.14, 0.1),
		Vector2(r * 1.1, 0.108), Vector2(r * 1.035, 0.102), Vector2(r, 0.072), Vector2(r * 0.9, 0.022), Vector2(r * 0.7, 0.012), Vector2(0.001, 0.012)]


## I due colori del sugo, dalle parole del passo
static func colori(g: GestoMani) -> Array:
	var colori := [Color("c4501f"), Color("8e2a12")]
	if g.ha_parola(["latte", "crema", "besciamella", "zucchero"]):
		colori = [Color("f0e2bd"), Color("d9b46a")]
	elif g.ha_parola(["fave", "legum", "ceci", "cicerchie", "purè", "purea"]):
		colori = [Color("d8bd6a"), Color("b9953c")]
	elif g.ha_parola(["verdur", "cicori", "rape", "minestra", "brodo"]):
		colori = [Color("9c9a3e"), Color("5d6a23")]
	elif g.ha_parola(["mosto", "vincotto", "vino", "miele"]):
		colori = [Color("7a2418"), Color("35100d")]
	return colori


func prepara() -> void:
	istruzione = "Gira il mestolo nel tegame, in tondo"
	raggio = 0.22
	alto = 0.17
	piano = 0.075
	centro = Vector3(0, 0.05, 0)
	elevazione = 58.0
	Forme.ombra(self, 0.46, 0.46, Vector3(0, -0.012, 0), 0.6)
	Forme.pezzo(self, Forme.tornio(tegame(R), 48), Forme.coccio())
	for lato: float in [-1.0, 1.0]:
		var ansa := TorusMesh.new()
		ansa.inner_radius = 0.022
		ansa.outer_radius = 0.037
		ansa.rings = 20
		ansa.ring_segments = 8
		Forme.pezzo(self, ansa, Forme.coccio(), Vector3(lato * R * 1.16, 0.085, 0))
	_liquido = ShaderMaterial.new()
	_liquido.shader = load("res://cucina/liquido.gdshader")
	_liquido.set_shader_parameter(&"raggio", R * 1.02)
	var tinte := colori(self)
	_liquido.set_shader_parameter(&"chiaro", tinte[0])
	_liquido.set_shader_parameter(&"denso", tinte[1])
	var disco := PlaneMesh.new()
	disco.size = Vector2.ONE * R * 2.04
	disco.subdivide_width = 40
	disco.subdivide_depth = 40
	Forme.pezzo(self, disco, _liquido, Vector3(0, 0.062, 0)).name = "Sugo"
	add_child(_mestolo)
	var paletta := Forme.pezzo(_mestolo, Forme.tornio(Forme.sagoma_palla(0.032, 0.012, 10), 20), Forme.legno(false), Vector3(0, 0.063, 0))
	paletta.scale = Vector3(1.0, 1.0, 1.25)
	var manico := CylinderMesh.new()
	manico.top_radius = 0.011
	manico.bottom_radius = 0.008
	manico.height = 0.27
	manico.radial_segments = 12
	_mestolo.add_child(_manico_perno)
	var m := Forme.pezzo(_manico_perno, manico, Forme.legno(), Vector3(0, 0.175, 0.07))
	m.rotation.x = deg_to_rad(32.0)
	# il manico esce di lato, verso la mano destra, così si vede tutto
	_manico_perno.rotation.y = deg_to_rad(65.0)
	_mestolo.position = Vector3(0, 0, 0.06)
	_vapore = Forme.nuvola(self, 18, 2.2, 0.085, Color(1, 0.97, 0.92, 0.2), Vector3(0, 0.02, 0), 0.07, 16.0, true)
	_vapore.emission_sphere_radius = R * 0.6
	_vapore.position = Vector3(0, 0.1, -0.02)
	_vapore.emitting = not calmo
	_bolle = Forme.nuvola(self, 14, 0.7, 0.014, Color(1.0, 0.85, 0.6, 0.55), Vector3.ZERO, 0.004, 5.0)
	_bolle.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_bolle.emission_ring_axis = Vector3.UP
	_bolle.emission_ring_radius = R * 0.88
	_bolle.emission_ring_inner_radius = R * 0.3
	_bolle.emission_ring_height = 0.001
	_bolle.position = Vector3(0, 0.067, 0)
	_bolle.emitting = not calmo


func premi(p: Vector3) -> void:
	super(p)
	_angolo = atan2(p.z, p.x)


func muovi(p: Vector3) -> void:
	super(p)
	if not premuto or Vector2(p.x, p.z).length() < 0.012:
		return
	var a := atan2(p.z, p.x)
	var d := wrapf(a - _angolo, -PI, PI)
	_angolo = a
	_gira += d
	_veloce = clampf(_veloce + d * 1.6, -6.0, 6.0)
	_resto += absf(d)
	avanza(absf(d) / (TAU * GIRI))
	if _resto > PI * 1.3:
		_resto = 0.0
		momento(&"mescola", p + Vector3(0, 0.03, 0), 400)
		vibra(8)


func guida(t: float) -> Vector3:
	return Vector3(cos(t * 3.6) * 0.075, piano, sin(t * 3.6) * 0.075)


func _process(delta: float) -> void:
	var meta := Vector3(dito.x, 0, dito.z).limit_length(R * 0.7) if premuto else _mestolo.position
	_mestolo.position = _mestolo.position.lerp(meta, 1.0 - exp(-delta * 16.0))
	_veloce = lerpf(_veloce, 0.0, 1.0 - exp(-delta * 1.8))
	continuo(&"mestolo", clampf(absf(_veloce) / 2.0, 0.0, 1.0) if premuto else 0.0)
	_liquido.set_shader_parameter(&"mestolo", Vector2(_mestolo.position.x, _mestolo.position.z))
	_liquido.set_shader_parameter(&"gira", _gira)
	_liquido.set_shader_parameter(&"mosso", clampf(absf(_veloce) / 3.0, 0.0, 1.0))
	_liquido.set_shader_parameter(&"verso", signf(_veloce))
	_liquido.set_shader_parameter(&"addensato", fatto)
	# addensandosi il sugo cala un poco e fuma meno
	(get_node("Sugo") as Node3D).position.y = 0.062 - 0.012 * fatto


func _exit_tree() -> void:
	continuo(&"mestolo", 0.0)
