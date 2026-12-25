extends GestoMani
## Mescolare: il mestolo segue il cerchio del dito nel tegame di coccio; il sugo fa l'onda e la scia e si addensa.

const R := 0.14
const GIRI := 6.0
## parole → colore fresco, colore addensato (vale la prima riga che combacia)
const COLORI := [
	["(passata|pomodor|pelati|sugo)", "c4501f", "8e2a12"],
	["(scalda latte|latte e panna)", "fbf7ea", "f6ecd2"],  # è ancora latte: la crema viene dopo
	["(latte|crema si|besciamella|zucchero|tuorl|amido)", "f8e496", "eebc45"],
	["(fav[ae]\\b|purè|purea|legum)", "d8bd6a", "b9953c"],
	["(cec[ei]\\b|cicerchi)", "b7873d", "8f6426"],
	["(polpa|maionese|melanzan)", "c3b184", "a0875a"],
	["(conigl|agnello|carne\\b)", "9a5a2a", "6a3416"],
	["(soffri|appassire|rosola|scalda.*olio|litri d'olio)", "d9a62c", "b47c14"],
	["(verdur|cicori|rape\\b|minestra|brodo)", "9c9a3e", "5d6a23"],
	["(mosto|vincotto|vino\\b|miele)", "7a2418", "35100d"],
]
## quanti pezzi di ogni cibo stanno nel tegame
const ROSOLATA := Color(0.88, 0.6, 0.38)  ## per cui si moltiplica la carne cruda quando è ben rosolata
const NEL_TEGAME := {&"ceci": 72, &"fave": 18, &"cipolla": 18, &"aglio": 4, &"peperone": 11, &"carciofo": 9, &"carne": 6,
	&"patata": 9, &"pomodoro": 7, &"tria": 16, &"alloro": 3, &"sedano": 4, &"basilico": 5, &"cicoria": 6,
	&"pesce": 5, &"triglia": 4, &"baccala": 6, &"polpo": 8, &"seppia": 10, &"gambero": 8, &"cozza": 10}

var _liquido: ShaderMaterial
var _mestolo := Node3D.new()
var _manico_perno := Node3D.new()
var _vapore: CPUParticles3D
var _bolle: CPUParticles3D
var _tinta := Color.WHITE  ## il colore del sugo, per gli schizzi dietro il mestolo
var _angolo := 0.0
var _gira := 0.0  ## angolo percorso dal sugo
var _veloce := 0.0
var _resto := 0.0
var _mucchi: Array[MultiMeshInstance3D] = []
var _posa: Array = []  ## per ogni mucchio: [raggio, angolo] di ogni pezzo
var _si_disfa := false  ## «riduci in crema»: i pezzi si sciolgono girando
var _rosola: MultiMesh  ## la carne che prende colore mescolando, o null


## La sagoma del tegame di coccio di raggio `r`
static func tegame(r: float) -> Array:
	return [Vector2(0.001, -0.01), Vector2(r * 0.82, -0.008), Vector2(r * 0.99, 0.015), Vector2(r * 1.1, 0.075), Vector2(r * 1.14, 0.1),
		Vector2(r * 1.1, 0.108), Vector2(r * 1.035, 0.102), Vector2(r, 0.072), Vector2(r * 0.9, 0.022), Vector2(r * 0.7, 0.012), Vector2(0.001, 0.012)]


## I due colori del sugo: [fresco, addensato]. Parla il passo; se tace, la ricetta.
static func colori(g: GestoMani) -> Array:
	for testo: String in [g.testo_passo(), g.ricetta_nome + " " + g.ingredienti]:
		for c: Array in COLORI:
			if Cibo.dice(testo, c[0]):
				return [Color(str(c[1])), Color(str(c[2]))]
	return [Color("c8973f"), Color("95601f")]


## I pezzi che si vedono nel tegame: quelli che il passo nomina (se non ne nomina, quelli della ricetta)
static func pezzi(g: GestoMani) -> Array[StringName]:
	var testo := g.testo_passo()
	var trovati := Cibo.quali(testo, NEL_TEGAME.keys())
	if trovati.is_empty() and not Cibo.dice(testo, "(latte|crema si|polpa|maionese|litri|brodo)"):
		trovati = Cibo.quali(g.ricetta_nome, NEL_TEGAME.keys())
	if Cibo.dice(testo, "passata"):
		trovati.erase(&"pomodoro")
	if Cibo.dice(testo, "togli l'alloro"):
		trovati.erase(&"alloro")
	if Cibo.dice(testo, "toglilo"):
		trovati.erase(&"aglio")
	return trovati.slice(0, 4)


func prepara() -> void:
	istruzione = "Gira il mestolo in tondo"
	raggio = 0.24
	alto = 0.17
	piano = 0.075
	centro = Vector3(0, 0.05, 0)
	elevazione = 58.0
	Forme.ombra(self, 0.46, 0.46, Vector3(0, -0.012, 0), 0.6)
	# in tavola si lavora in una ciotola chiara, senza manici, vapore e bolle: le uova montate non stanno sul fuoco
	var a_freddo := str(passo.get("luogo", "")) == "tavola"
	Forme.pezzo(self, Forme.tornio(tegame(R), 48), Forme.materiale(Color("ede3cf"), 0.25) if a_freddo else Forme.coccio()).name = "Tegame"
	for lato: float in ([] if a_freddo else [-1.0, 1.0]):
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
	# creme, puree e besciamelle non sono brodi: coprenti, lisce, con le volute lasciate dal mestolo
	var cremoso := Cibo.dice(testo_passo(), "(crema si|in crema|addens|besciamella|purè|purea)")
	_liquido.set_shader_parameter(&"vellutato", 1.0 if cremoso else 0.0)
	_liquido.set_shader_parameter(&"scurisce", 0.0 if tinte[0].get_luminance() > 0.93 else 1.0)
	var disco := PlaneMesh.new()
	disco.size = Vector2.ONE * R * 2.04
	disco.subdivide_width = 56 if cremoso else 40
	disco.subdivide_depth = 56 if cremoso else 40
	Forme.pezzo(self, disco, _liquido, Vector3(0, 0.062, 0)).name = "Sugo"
	add_child(_mestolo)
	# mestolo di legno: una paletta ovale piena e un poco bombata, lunga nel verso del manico e sopra il pelo del sugo
	# (con l'orlo chiaro e il centro scuro, da sopra pareva una ciambella)
	var conca := [Vector2(0.001, -0.012), Vector2(0.024, -0.009), Vector2(0.036, 0.002), Vector2(0.03, 0.008), Vector2(0.018, 0.0105), Vector2(0.001, 0.0115)]
	var legno := Forme.legno().duplicate() as StandardMaterial3D
	legno.vertex_color_use_as_albedo = true
	legno.cull_mode = BaseMaterial3D.CULL_DISABLED
	var paletta := Forme.pezzo(_mestolo, Forme.tornio(conca, 24, func(i: int, _a: float) -> Color: return Color.WHITE.darkened(0.06 if i == 2 else 0.0)), legno, Vector3(0, 0.069, 0))
	paletta.scale = Vector3(0.78, 1.0, 1.6)
	paletta.rotation = Vector3(deg_to_rad(6.0), deg_to_rad(65.0), 0)
	var manico := CylinderMesh.new()
	manico.top_radius = 0.011
	manico.bottom_radius = 0.008
	manico.height = 0.23
	manico.radial_segments = 12
	_mestolo.add_child(_manico_perno)
	var m := Forme.pezzo(_manico_perno, manico, Forme.legno(), Vector3(0, 0.158, 0.06))
	m.rotation.x = deg_to_rad(32.0)
	# il manico esce di lato, verso la mano destra, così si vede tutto
	_manico_perno.rotation.y = deg_to_rad(65.0)
	_mestolo.position = Vector3(0, 0, 0.06)
	_mani_al_lavoro(1.0)
	_metti_pezzi()
	_vapore = Forme.nuvola(self, 9, 1.8, 0.042, Color(1, 0.97, 0.92, 0.09), Vector3(0, 0.02, 0), 0.07, 16.0, true)
	_vapore.emission_sphere_radius = R * 0.6
	_vapore.position = Vector3(0, 0.1, -0.02)
	_vapore.emitting = not calmo and not a_freddo
	_bolle = Forme.nuvola(self, 4 if cremoso else 14, 0.7, 0.014, Color(1.0, 0.85, 0.6, 0.35 if cremoso else 0.55), Vector3.ZERO, 0.004, 5.0)
	_bolle.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_bolle.emission_ring_axis = Vector3.UP
	_bolle.emission_ring_radius = R * 0.88
	_bolle.emission_ring_inner_radius = R * 0.3
	_bolle.emission_ring_height = 0.001
	_bolle.position = Vector3(0, 0.067, 0)
	_bolle.emitting = not calmo and not a_freddo
	# bolle con l'orlo chiaro: si leggono come bolle e non come macchie
	var orlo := ((_bolle.mesh as QuadMesh).material as StandardMaterial3D).albedo_texture as GradientTexture2D
	orlo.gradient.offsets = PackedFloat32Array([0.0, 0.55, 0.82, 1.0])
	orlo.gradient.colors = PackedColorArray([Color(1, 1, 1, 0.12), Color(1, 1, 1, 0.3), Color.WHITE, Color(1, 1, 1, 0)])
	_tinta = tinte[0]


func _metti_pezzi() -> void:
	_si_disfa = Cibo.dice(testo_passo(), "(crema|frulla|riduci|disf|schiaccia)")
	var quali := pezzi(self)
	var i := 0
	for nome in quali:
		var quanti := int(NEL_TEGAME[nome] / (1.0 if quali.size() == 1 else 1.5))
		# la carne entra cruda solo se il passo la mette a rosolare: allora si colora mescolando
		var cruda: bool = nome == &"carne" and Cibo.dice(testo_passo(), "(soffri|rosol)")
		var n := Cibo.mucchio(self, &"carne_cotta" if nome == &"carne" and not cruda else nome, maxi(3, quanti))
		if cruda:
			_rosola = n.multimesh
		var posa: Array = []
		for k in n.multimesh.instance_count:
			i += 1
			# due passi diversi per distanza e angolo, sennò i pezzi si mettevano in cerchi
			posa.append([R * 0.88 * sqrt(fmod(i * 0.7548777, 1.0) * 0.94 + 0.03), i * 2.39996])
		_mucchi.append(n)
		_posa.append(posa)
	_galleggia()


## I pezzi girano col sugo, si scansano dal mestolo e, se deve venire una crema, si disfano
func _galleggia() -> void:
	var y := 0.0642 - 0.012 * fatto
	var disfatti := 1.0 - (0.8 * fatto if _si_disfa else 0.0)
	var m := Vector2(_mestolo.position.x, _mestolo.position.z)
	for n in _mucchi.size():
		var grandezza := disfatti * (1.25 if _mucchi[n].multimesh.mesh == Cibo.maglia(&"ceci") else 1.0)
		var mm := _mucchi[n].multimesh
		for k in mm.instance_count:
			var r: float = _posa[n][k][0]
			var a: float = _posa[n][k][1] + _gira * (1.0 - r / R * 0.18)
			var p := Vector2(cos(a), sin(a)) * r
			var via := p - m
			if via.length() < 0.042:
				p = m + (via.normalized() if via.length() > 0.001 else Vector2.RIGHT) * 0.042
			p = p.limit_length(R * 0.9)
			var base := Basis(Vector3.UP, -a + k * 1.7) * Basis(Vector3.RIGHT, sin(k * 5.3 + _gira * 0.7) * 0.35)
			mm.set_instance_transform(k, Transform3D(base.scaled(Vector3.ONE * grandezza), Vector3(p.x, y + 0.0025 * sin(k * 3.1 + _gira), p.y)))
	if _rosola:
		for k in _rosola.instance_count:
			_rosola.set_instance_color(k, Cibo.tinta(k) * Color.WHITE.lerp(ROSOLATA, fatto))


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
		sbuffo(&"gocce", Vector3(_mestolo.position.x, 0.07, _mestolo.position.z), _tinta.lightened(0.25))
		momento(&"mescola", p + Vector3(0, 0.03, 0), 400)
		vibra(8)


## La destra gira il mestolo, la sinistra tiene fermo il tegame per l'ansa
func _mani_al_lavoro(delta: float) -> void:
	impugna(1, _mestolo.position + _manico_perno.basis * Vector3(0, 0.232, 0.106), _manico_perno.basis * Vector3(0, 0.848, 0.53),
		Vector3(-1.0, -0.3, -0.3), delta, 24.0)
	impugna(-1, Vector3(-R * 1.16 - 0.03, 0.09, 0.008), Vector3(0, 0, -1), Vector3(0.7, -0.25, -0.68), delta)


func guida(t: float) -> Vector3:
	return Vector3(cos(t * 3.6) * 0.075, piano, sin(t * 3.6) * 0.075)


func _process(delta: float) -> void:
	var meta := Vector3(dito.x, 0, dito.z).limit_length(R * 0.7) if premuto else _mestolo.position
	_mestolo.position = _mestolo.position.lerp(meta, 1.0 - exp(-delta * 16.0))
	_mani_al_lavoro(delta)
	_veloce = lerpf(_veloce, 0.0, 1.0 - exp(-delta * 1.8))
	continuo(&"mestolo", clampf(absf(_veloce) / 2.0, 0.0, 1.0) if premuto else 0.0)
	_galleggia()
	_liquido.set_shader_parameter(&"mestolo", Vector2(_mestolo.position.x, _mestolo.position.z))
	_liquido.set_shader_parameter(&"gira", _gira)
	_liquido.set_shader_parameter(&"mosso", clampf(absf(_veloce) / 3.0, 0.0, 1.0))
	_liquido.set_shader_parameter(&"verso", signf(_veloce))
	_liquido.set_shader_parameter(&"addensato", fatto)
	# mescolando il fondo si smuove: più vapore e più bolle
	_vapore.speed_scale = 1.0 + clampf(absf(_veloce) / 3.0, 0.0, 1.0) * 0.8
	_bolle.speed_scale = 1.0 + clampf(absf(_veloce) / 2.0, 0.0, 1.0) * 1.6
	# addensandosi il sugo cala un poco e fuma meno
	(get_node("Sugo") as Node3D).position.y = 0.062 - 0.012 * fatto


func _exit_tree() -> void:
	continuo(&"mestolo", 0.0)
