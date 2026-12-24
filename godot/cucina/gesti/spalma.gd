extends GestoMani
## Spalmare, ungere, spennellare, fare gli strati: i passi che non si impiattano («ungi la teglia», «distendi la
## conserva», «un primo strato di maccheroni»). Il dito passa e lascia il colore di quello che il passo nomina.

const R := 0.14  ## raggio di quello che si copre
const IN_FILA := 6  ## le costolette
const PASSO_GRIGLIA := 0.021
const DITO := 0.036  ## quanto è largo il segno della spatola
const PIENO := 0.85  ## quanta parte va coperta perché basti
## parole → colore e lucentezza (ruvidezza) di quello che si spalma; vince la prima riga che combacia
const COSA := [
	["(maccheron|sugo)", "a8361a", 0.3],
	["maionese", "f0e0a0", 0.3],
	["(nutella|cioccolat)", "45220f", 0.18],
	["(conserva|marmellat)", "9e1f2a", 0.12],
	["(crema|mascarpone)", "f2cf66", 0.3],
	["(rosso d'uovo|tuorl|uovo)", "f2a41c", 0.14],
	["(burro|lardo|ungi|olio)", "f6e7a8", 0.1],
]

var che_base: StringName = &"teglia"  ## teglia, frolla, torta, stampo, pane, carne
var _celle: Array[Vector2] = []
var _fatte := PackedByteArray()
var _coperte := 0
var _macchie: MultiMesh
var _pezzi: MultiMeshInstance3D  ## savoiardi o maccheroni, che compaiono man mano
var _posti: Array[Transform3D] = []
var _coperchio: MeshInstance3D  ## la sfoglia che riveste la teglia, alla fine
var _spatola := Node3D.new()
var _dove := Vector3(0.04, 0.0, 0.05)
var _quota := 0.014  ## dove sta il colore
var _caso := RandomNumberGenerator.new()


static func base(testo: String, nome: String = "") -> StringName:
	if Cibo.dice(testo, "(fette di pane|pane arrostito)"):
		return &"pane"
	if Cibo.dice(testo, "costolett") or (Cibo.dice(nome, "costolett") and Cibo.dice(testo, "dorat")):
		return &"carne"
	if Cibo.dice(testo, "(stampo|forma scannellata)"):
		return &"stampo"
	if Cibo.dice(testo, "(teglia|piatto di rame)"):
		return &"teglia"
	if Cibo.dice(testo, "(ciambella|torta|srotola|pan di spagna|a strati)"):
		return &"torta"
	if Cibo.dice(testo, "vassoio"):
		return &"vassoio"
	return &"frolla"


func prepara() -> void:
	var testo := testo_passo()
	che_base = base(testo, ricetta_nome)
	var colore := Color("f2cf66")
	var ruvido := 0.3
	for c: Array in COSA:
		if Cibo.dice(testo, c[0]):
			colore = Color(str(c[1]))
			ruvido = c[2]
			break
	istruzione = "Passa il dito e ungi" if Cibo.dice(testo, "^ungi") else ("Passa il dito e fai lo strato" if Cibo.dice(testo, "(strato|riempi)") else "Passa il dito e spalma")
	raggio = 0.21
	alto = 0.17
	piano = 0.03
	elevazione = 58.0
	Forme.ombra(self, 0.44, 0.44, Vector3(0, -0.012, 0), 0.6)
	_fai_base()
	_caso.seed = 11
	var meta := int(R / PASSO_GRIGLIA)
	for i in range(-meta, meta + 1):
		for j in range(-meta, meta + 1):
			var p := Vector2(i + 0.5 * (j % 2), j) * PASSO_GRIGLIA
			if p.length() <= R * 0.86:
				_celle.append(p)
	_fatte.resize(_celle.size())
	var goccia := SphereMesh.new()
	goccia.radius = PASSO_GRIGLIA * 1.2
	goccia.height = 0.0075
	goccia.radial_segments = 14
	goccia.rings = 5
	_macchie = MultiMesh.new()
	_macchie.transform_format = MultiMesh.TRANSFORM_3D
	_macchie.use_colors = true
	_macchie.mesh = goccia
	_macchie.instance_count = _celle.size()
	var m := Forme.materiale(Color.WHITE, ruvido)
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	for i in _celle.size():
		_macchie.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.001), Vector3(0, -0.02, 0)))
		_macchie.set_instance_color(i, colore.darkened(_caso.randf_range(0.0, 0.07)))
	var velo := MultiMeshInstance3D.new()
	velo.multimesh = _macchie
	velo.material_override = m
	velo.custom_aabb = AABB(Vector3(-R, 0, -R), Vector3(R * 2.0, 0.1, R * 2.0))
	add_child(velo)
	if Cibo.dice(testo, "savoiard"):
		_fai_pezzi(Forme.lastra(0.024, 0.074, 0.013, 0.011, 0.004), 9, [Color("b83248"), Color("f0d79a")])
	elif Cibo.dice(testo, "maccheron"):
		var tubo := CylinderMesh.new()
		tubo.top_radius = 0.0075
		tubo.bottom_radius = 0.0075
		tubo.height = 0.036
		tubo.radial_segments = 10
		tubo.rings = 1
		_fai_pezzi(tubo, 34, [Color("eccb74"), Color("e6bc5c")])
	if che_base == &"teglia" and Cibo.dice(testo, "(sfoglia|rivest|pasta matta)"):
		_coperchio = Forme.pezzo(self, Forme.tornio([Vector2(0.001, 0.0), Vector2(R * 0.98, 0.0), Vector2(R * 1.03, 0.022), Vector2(R * 0.99, 0.024), Vector2(R * 0.9, 0.006), Vector2(0.001, 0.007)], 44), Forme.materiale(Color("ecd59a"), 0.85), Vector3(0, 0.014, 0))
		_coperchio.visible = false
	add_child(_spatola)
	Forme.pezzo(_spatola, Forme.lastra(0.044, 0.07, 0.008, 0.02), Forme.legno(), Vector3(0, 0.006, 0.02)).rotation.x = deg_to_rad(-16.0)
	Forme.pezzo(_spatola, Forme.lastra(0.018, 0.15, 0.014, 0.007, 0.004), Forme.legno(), Vector3(0, 0.043, 0.118)).rotation.x = deg_to_rad(-22.0)
	_spatola.position = _dove + Vector3(0, _quota, 0)


## Quello che si copre: teglia di ferro (con o senza sfoglia), stampo alto, torta, fette di pane, costolette
func _fai_base() -> void:
	var rame := Cibo.dice(testo_passo(), "rame")
	var ferro := Forme.materiale(Color("b46a3c") if rame else Color("5f5a55"), 0.35, 0.6)
	var frolla := Forme.materiale(Color("e3b968"), 0.8)
	match che_base:
		&"teglia":
			Forme.pezzo(self, Forme.tornio([Vector2(0.001, -0.008), Vector2(R * 1.0, -0.008), Vector2(R * 1.14, 0.028), Vector2(R * 1.09, 0.03), Vector2(R * 0.99, 0.006), Vector2(0.001, 0.008)], 48), ferro)
		&"stampo":
			Forme.pezzo(self, Forme.tornio([Vector2(0.001, -0.008), Vector2(R * 0.92, -0.008), Vector2(R * 1.12, 0.06), Vector2(R * 1.06, 0.062), Vector2(R * 0.93, 0.008), Vector2(0.001, 0.008)], 24), Forme.materiale(Color("9a958c"), 0.3, 0.7))
		&"frolla":
			Forme.pezzo(self, Forme.tornio([Vector2(0.001, -0.008), Vector2(R * 1.04, -0.008), Vector2(R * 1.1, 0.02), Vector2(R * 1.02, 0.024), Vector2(R * 0.96, 0.008), Vector2(0.001, 0.009)], 40), frolla)
		&"vassoio":
			Forme.pezzo(self, Forme.tornio([Vector2(0.001, -0.008), Vector2(R * 1.1, -0.006), Vector2(R * 1.32, 0.012), Vector2(R * 1.26, 0.013), Vector2(R * 1.06, 0.004), Vector2(0.001, 0.008)], 48), Forme.smalto())
		&"torta":
			Forme.pezzo(self, Forme.tornio([Vector2(0.001, -0.008), Vector2(R * 1.2, -0.006), Vector2(R * 1.3, 0.006), Vector2(R * 1.2, 0.004), Vector2(0.001, -0.001)], 44), Forme.smalto())
			Forme.pezzo(self, Forme.tornio([Vector2(0.001, -0.001), Vector2(R * 0.98, 0.0), Vector2(R * 1.02, 0.006), Vector2(R * 0.98, 0.012), Vector2(0.001, 0.012)], 44), Forme.materiale(Color("e9b451"), 0.85))
		&"pane":
			Forme.pezzo(self, Forme.lastra(0.34, 0.26, 0.012, 0.05), Forme.smalto(), Vector3(0, -0.006, 0))
			for k in 3:
				var fetta := Forme.pezzo(self, Cibo.maglia(&"pane"), Cibo.materiale(0.8), Vector3((k - 1) * 0.082, 0.006, (k % 2) * 0.02 - 0.01))
				fetta.scale = Vector3(0.62, 0.8, 1.55)
		_:  # le costolette in fila nella teglia
			Forme.pezzo(self, Forme.lastra(0.33, 0.27, 0.01, 0.05), ferro, Vector3(0, -0.006, 0))
			for k in IN_FILA:
				var c := Forme.pezzo(self, Cibo.maglia(&"carne"), Cibo.veste(&"carne"), Vector3((k % 3 - 1) * 0.086, 0.004, (k / 3 - 0.5) * 0.11))
				c.scale = Vector3(1.5, 0.6, 1.5)
				c.rotation.y = k * 1.3
			_quota = 0.018  # il velo resta fra i pezzi e ne lascia vedere la cima


func _fai_pezzi(maglia: Mesh, quanti: int, tinte: Array) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = maglia
	mm.instance_count = quanti
	var m := Forme.materiale(Color.WHITE, 0.6)
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	for i in quanti:
		var r := R * 0.78 * sqrt((i + 0.5) / quanti)
		var a := i * 2.39996
		var giro := Basis(Vector3.UP, a * 1.7)
		if maglia is CylinderMesh:
			giro = giro * Basis(Vector3.RIGHT, PI / 2.0)
		elif quanti <= 9:  # i savoiardi in due file ordinate
			r = 0.0
		var dove := Vector3(cos(a) * r, _quota + 0.012, sin(a) * r)
		if quanti <= 9:
			dove = Vector3((i % 5 - 2) * 0.042 + (0.021 if i >= 5 else 0.0), _quota + 0.01, -0.045 if i < 5 else 0.045)
			giro = Basis(Vector3.UP, 0.04 * ((i % 3) - 1))
		_posti.append(Transform3D(giro, dove))
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.001), Vector3(0, -0.02, 0)))
		mm.set_instance_color(i, tinte[i % tinte.size()])
	_pezzi = MultiMeshInstance3D.new()
	_pezzi.multimesh = mm
	_pezzi.material_override = m
	_pezzi.custom_aabb = AABB(Vector3(-R, 0, -R), Vector3(R * 2.0, 0.1, R * 2.0))
	add_child(_pezzi)


func muovi(p: Vector3) -> void:
	var da := dito
	super(p)
	if not premuto:
		return
	# il colpo di spatola copre tutta la strada fatta dal dito, non solo dove arriva
	var passi := maxi(1, ceili(da.distance_to(p) / (DITO * 0.5)))
	for s in passi:
		_copri(da.lerp(p, (s + 1.0) / passi))


func _copri(p: Vector3) -> void:
	var qui := Vector2(p.x, p.z)
	if qui.length() > R + DITO:
		return
	var nuove := 0
	for i in _celle.size():
		if _fatte[i] == 0 and _celle[i].distance_to(qui) <= DITO:
			_fatte[i] = 1
			nuove += 1
			_stendi(i)
	if nuove == 0:
		return
	_coperte += nuove
	fatto = maxf(fatto, minf(1.0, _coperte / (_celle.size() * PIENO)))
	suono(&"mescola", 420)
	if _pezzi:
		var mm := _pezzi.multimesh
		for i in int(fatto * mm.instance_count):
			mm.set_instance_transform(i, _posti[i])
	if fatto >= 1.0:  # quel poco che manca si chiude da sé: a lavoro fatto non restano buchi
		for i in _celle.size():
			_stendi(i)
		vibra(25)
		if _coperchio:
			_coperchio.visible = true


func _stendi(i: int) -> void:
	_fatte[i] = 1
	var giro := Basis(Vector3.UP, i * 2.39996).scaled_local(Vector3(1.0 + 0.3 * fmod(i * 0.618, 1.0), 0.9 + 0.2 * fmod(i * 0.414, 1.0), 1.0))
	_macchie.set_instance_transform(i, Transform3D(giro, Vector3(_celle[i].x, _quota + 0.0003 * (i % 3), _celle[i].y)))


## Il dito finto gira a spirale dall'orlo al centro e ritorno: così copre tutto
func guida(t: float) -> Vector3:
	var r := R * (0.12 + 0.76 * absf(fmod(t * 0.23, 2.0) - 1.0))
	return Vector3(cos(t * 5.2) * r, piano, sin(t * 5.2) * r)


func accenno(t: float) -> Vector3:
	return Vector3(cos(t * 3.0) * 0.07, piano, sin(t * 3.0) * 0.05)


func _process(delta: float) -> void:
	var meta := Vector3(dito.x, 0, dito.z).limit_length(R) if premuto else Vector3(0.04, 0, 0.05)
	_dove = _dove.lerp(meta, 1.0 - exp(-delta * 16.0))
	_spatola.position = _dove + Vector3(0, _quota + (0.0 if premuto else 0.025), 0)
	if fatto >= 1.0:
		_spatola.visible = false
		scosta(1, delta)
		return
	impugna(1, _spatola.position + Vector3(0, 0.055, 0.15), Vector3(0, -0.4, -1.0), Vector3(-1.0, -0.45, -0.2), delta, 24.0)
