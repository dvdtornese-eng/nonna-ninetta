extends GestoMani
## Impiattare: si porta il mestolo sopra il piatto e nasce il piatto di quella ricetta; poi, se ci va,
## il filo d'olio (o la grattata, il prezzemolo, lo zucchero) disegnato in tondo.

## Il piatto di ogni ricetta, dalla parola che lo riconosce (vale la prima che combacia):
## [parola, colore del fondo («» = niente), [[cibo, quanti, grandezza], …], che cosa ci va sopra]
const PIATTI := [
	["pasticciott", "", [[&"pasticciotto", 3, 1.35]], ""],
	["pittul", "", [[&"pittula", 9, 0.9]], ""],
	["fris", "", [[&"frisa", 1, 1.0], [&"pomodoro", 8, 0.9]], "olio"],
	["(ciceri|tria\\b)", "cda45a", [[&"tria", 18, 0.85], [&"ceci", 22, 1.0], [&"tria_fritta", 7, 0.9]], "olio"],
	["fav.*pane", "d8c46c", [[&"pane", 1, 1.0], [&"cicoria", 6, 0.62]], "olio"],
	["fav", "d8c46c", [[&"cicoria", 8, 0.62]], "olio"],
	["sagn", "a8341a", [[&"sagne", 14, 0.75]], "formaggio"],
	["gnocch", "a8341a", [[&"gnocchi", 20, 0.95]], "formaggio"],
	["orecchiett", "a8341a", [[&"orecchietta", 26, 0.95]], "formaggio"],
	["grano", "", [[&"grano", 170, 1.0], [&"ceci", 16, 1.0], [&"peperone", 10, 0.8]], "prezzemolo"],
	["zuppa", "b7843a", [[&"ceci", 46, 1.0], [&"pomodoro", 3, 0.7], [&"sedano", 3, 0.5]], "olio"],
	["carciof", "", [[&"carciofo", 14, 1.0]], "zucchero"],
	["(agnello|coniglio)", "", [[&"carne", 4, 1.0], [&"patata", 11, 0.95]], ""],
]
## sopra → [istruzione, colore dei granelli, misura]
const SOPRA := {
	"olio": ["Ora un filo d'olio: disegna in tondo", Color(0.86, 0.7, 0.1), Vector3(0.0075, 0.003, 0.0075)],
	"formaggio": ["Ora una bella grattata: disegna in tondo", Color("fbf3d8"), Vector3(0.009, 0.0025, 0.0028)],
	"prezzemolo": ["Ora il prezzemolo: disegna in tondo", Color("3f7a1e"), Vector3(0.008, 0.002, 0.007)],
	"zucchero": ["Ora una punta di zucchero: disegna in tondo", Color("ffffff"), Vector3(0.0035, 0.003, 0.0035)],
}

var sopra_cosa := "olio"
var _mestolo := Node3D.new()
var _porzione := Node3D.new()
var _fondo: MeshInstance3D
var _pezzi: Array[MultiMeshInstance3D] = []
var _nel_mestolo: Node3D
var _goccia: MeshInstance3D
var _olio: MultiMeshInstance3D
var _fase := 0  ## 0 mestolata, 1 sopra
var _sopra := 0.0
var _gocce := 0
var _ultimo := Vector3.INF


## La riga di PIATTI per questo passo: conta il nome della ricetta, se no le parole del passo
func _piatto() -> Array:
	for testo: String in [ricetta_nome, testo_passo()]:
		for r: Array in PIATTI:
			if Cibo.dice(testo, r[0]):
				return r
	# un piatto che non si conosce: un mucchio del colore di quello che il passo nomina
	var q := cibo([&"fave", &"ceci", &"cicoria", &"carne", &"patata"])
	var colore: String = {&"fave": "cfae52", &"ceci": "cda45a", &"cicoria": "667026", &"carne": "8a4a2c", &"patata": "dfb95e"}.get(q, "b9522a")
	if ha_parola(["dolc", "crema", "zucchero"]):
		colore = "e2b25c"
	return ["", colore, [], "olio"]


## Quota della superficie del mucchio a distanza `r` dal centro
func _su(r: float) -> float:
	if _fondo == null:
		return 0.008
	return maxf(0.008, 0.048 - r * r * 4.6)


func prepara() -> void:
	istruzione = "Porta il mestolo sopra il piatto e tieni premuto"
	raggio = 0.22
	alto = 0.17
	piano = 0.04
	elevazione = 55.0
	var p := _piatto()
	sopra_cosa = p[3]
	if sopra_cosa == "" and ha_parola(["olio"]) and not (p[0] in ["pittul", "pasticciott"]):
		sopra_cosa = "olio"
	Forme.ombra(self, 0.42, 0.42, Vector3(0, -0.008, 0), 0.55)
	var piatto := [Vector2(0.001, -0.006), Vector2(0.09, -0.006), Vector2(0.15, 0.018), Vector2(0.168, 0.024), Vector2(0.166, 0.029), Vector2(0.14, 0.026), Vector2(0.1, 0.007), Vector2(0.001, 0.006)]
	Forme.pezzo(self, Forme.tornio(piatto, 56), Forme.smalto())
	var riga := TorusMesh.new()
	riga.inner_radius = 0.146
	riga.outer_radius = 0.156
	riga.rings = 56
	riga.ring_segments = 4
	var r := Forme.pezzo(self, riga, Forme.materiale(Color("2f5d8c"), 0.25), Vector3(0, 0.025, 0))
	r.scale.y = 0.4
	add_child(_porzione)
	var m: StandardMaterial3D = null
	if str(p[1]) != "":
		var colore := Color(str(p[1]))
		m = Forme.materiale(Color.WHITE, 0.35)
		m.albedo_texture = Forme.tessitura("cibo" + str(p[1]), colore.darkened(0.2), colore.lightened(0.2), Vector2.ONE, 0.13)
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE * 6.0
		var mucchio: Array = [Vector2(0.104, 0.006), Vector2(0.095, 0.015), Vector2(0.082, 0.022), Vector2(0.064, 0.031), Vector2(0.046, 0.039), Vector2(0.03, 0.044), Vector2(0.015, 0.047), Vector2(0.001, 0.048)]
		_fondo = Forme.pezzo(_porzione, Forme.grumi(Forme.tornio(mucchio, 40), 0.006), m)
	for c: Array in p[2]:
		_metti_cibo(c[0], c[1], c[2])
	_porzione.visible = false
	add_child(_mestolo)
	var coppa := [Vector2(0.001, -0.028), Vector2(0.026, -0.022), Vector2(0.042, 0.004), Vector2(0.038, 0.006), Vector2(0.024, -0.015), Vector2(0.001, -0.02)]
	Forme.pezzo(_mestolo, Forme.tornio(coppa, 28), Forme.acciaio())
	if m:
		_nel_mestolo = Forme.pezzo(_mestolo, Forme.tornio(Forme.sagoma_palla(0.03, 0.014, 8), 20), m, Vector3(0, -0.006, 0))
	else:
		var primo: StringName = p[2][0][0]
		var uno := Forme.pezzo(_mestolo, Cibo.maglia(primo), Cibo.materiale(Cibo.ruvido(primo)))
		uno.scale = Vector3.ONE * (0.34 if primo == &"frisa" else 0.85)
		_nel_mestolo = uno
	var manico := Forme.pezzo(_mestolo, Forme.lastra(0.014, 0.19, 0.005, 0.006, 0.0015), Forme.acciaio(), Vector3(0, 0.04, 0.12))
	manico.rotation.x = deg_to_rad(-24.0)
	_mestolo.position = Vector3(-0.12, 0.12, 0.08)
	if sopra_cosa != "":
		_prepara_sopra()


## I pezzi del piatto, ognuno dove starebbe: la frisa sotto, la verdura di lato, il resto a mucchio
func _metti_cibo(nome: StringName, quanti: int, grandezza: float) -> void:
	var n := Cibo.mucchio(_porzione, nome, quanti)
	var mm := n.multimesh
	_pezzi.append(n)
	for i in quanti:
		var k := sqrt((i + 0.5) / quanti)
		var a := i * 2.39996
		var largo := 0.082
		var dove := Vector3(cos(a) * largo * k, 0, sin(a) * largo * k)
		var base := Basis(Vector3.UP, i * 4.1) * Basis(Vector3.RIGHT, sin(i * 5.3) * 0.28)
		dove.y = _su(largo * k) + 0.004 + 0.0018 * (i % 3)
		match nome:
			&"frisa":
				dove = Vector3(0, 0.022, 0)
				base = Basis.IDENTITY
			&"pane":
				dove = Vector3(0, 0.014, 0)
				base = Basis(Vector3.UP, 0.4)
				_fondo.scale = Vector3(0.56, 0.85, 0.56)
				_fondo.position.y = 0.012
			&"pasticciotto":
				dove = Vector3(cos(i * TAU / 3.0 - 1.2) * 0.058, 0.02, sin(i * TAU / 3.0 - 1.2) * 0.058)
				base = Basis(Vector3.UP, i * 1.9 + 0.5)
			&"pittula":
				# il mucchio delle pittule: sei sotto, tre sopra
				var giu := i < 6
				var ang := i * TAU / (6.0 if giu else 3.0)
				dove = Vector3(cos(ang), 0, sin(ang)) * (0.056 if giu else 0.026) + Vector3(0, 0.026 if giu else 0.058, 0)
			&"pomodoro":
				if _pezzi.size() > 1:
					dove = Vector3(cos(a) * 0.052 * k, 0.047, sin(a) * 0.052 * k)
			&"cicoria":
				# le foglie di lato, come si servono
				dove = Vector3(0.048 + 0.012 * sin(i * 2.0), _su(0.05) + 0.004 + 0.0035 * i, -0.05 + i * 0.013)
				base = Basis(Vector3.UP, 1.1 + 0.4 * sin(i * 3.0))
			&"carne":
				dove = Vector3(cos(i * TAU / 4.0 + 0.6) * 0.044, 0.028, sin(i * TAU / 4.0 + 0.6) * 0.044)
			&"patata":
				dove = Vector3(cos(a) * (0.03 + 0.062 * k), 0.018 + 0.002 * (i % 3), sin(a) * (0.03 + 0.062 * k))
		mm.set_instance_transform(i, Transform3D(base.scaled(Vector3.ONE * grandezza), dove))


func _prepara_sopra() -> void:
	var d: Array = SOPRA[sopra_cosa]
	var mat := Forme.materiale(d[1], 0.06 if sopra_cosa == "olio" else 0.6, 0.25 if sopra_cosa == "olio" else 0.0)
	var goccia := SphereMesh.new()
	goccia.radius = 0.5
	goccia.height = 1.0
	goccia.radial_segments = 8
	goccia.rings = 4
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = goccia
	mm.instance_count = 270
	mm.visible_instance_count = 0
	_olio = MultiMeshInstance3D.new()
	_olio.multimesh = mm
	_olio.material_override = mat
	_olio.custom_aabb = AABB(Vector3(-0.2, 0, -0.2), Vector3(0.4, 0.15, 0.4))
	add_child(_olio)
	var c := CylinderMesh.new()
	c.top_radius = 0.004
	c.bottom_radius = 0.0025
	c.height = 0.1
	c.radial_segments = 8
	_goccia = Forme.pezzo(self, c if sopra_cosa == "olio" else null, mat)
	_goccia.visible = false
	if sopra_cosa == "olio":
		# l'oliera di rame col beccuccio lungo, sopra il filo
		var rame := Forme.materiale(Color("c8773c"), 0.3, 0.75)
		var oliera := Node3D.new()
		oliera.position = Vector3(0.062, 0.072, 0)
		oliera.rotation.z = 0.42
		_goccia.add_child(oliera)
		Forme.pezzo(oliera, Forme.tornio([Vector2(0.001, -0.032), Vector2(0.03, -0.03), Vector2(0.031, 0.012), Vector2(0.014, 0.027), Vector2(0.012, 0.038), Vector2(0.001, 0.042)], 24), rame)
		var becco := CylinderMesh.new()
		becco.top_radius = 0.0035
		becco.bottom_radius = 0.008
		becco.height = 0.07
		becco.radial_segments = 8
		Forme.pezzo(oliera, becco, rame, Vector3(-0.047, 0.012, 0)).rotation.z = deg_to_rad(68.0)
		var manico := TorusMesh.new()
		manico.inner_radius = 0.018
		manico.outer_radius = 0.025
		manico.rings = 20
		manico.ring_segments = 6
		Forme.pezzo(oliera, manico, rame, Vector3(0.033, 0.0, 0)).rotation.x = PI / 2.0
	elif sopra_cosa == "formaggio":
		# lo spicchio di ricotta dura che si grattugia
		var spicchio := Forme.pezzo(_goccia, Forme.lastra(0.06, 0.036, 0.026, 0.012, 0.004), Forme.materiale(Color("f4ead0"), 0.7), Vector3(0.016, 0.045, 0))
		spicchio.rotation = Vector3(0, 0.5, 0.45)
	elif sopra_cosa == "prezzemolo":
		for k in 7:
			var foglia := Forme.pezzo(_goccia, Cibo.maglia(&"basilico"), Cibo.materiale(0.6), Vector3(0.012 + 0.009 * cos(k * 0.9), 0.045 + 0.003 * k, 0.009 * sin(k * 0.9)))
			foglia.rotation = Vector3(0.5, k * 0.9, 0.3)
			foglia.scale = Vector3.ONE * 0.6
	else:
		# la ciotolina da cui si prende il pizzico
		var ciotola := Forme.pezzo(_goccia, Forme.tornio([Vector2(0.001, -0.012), Vector2(0.02, -0.01), Vector2(0.033, 0.01), Vector2(0.029, 0.011), Vector2(0.018, -0.004), Vector2(0.001, -0.005)], 24), Forme.smalto(), Vector3(0.022, 0.045, 0))
		ciotola.rotation.z = deg_to_rad(40.0)


func muovi(p: Vector3) -> void:
	super(p)
	var lontano := Vector2(p.x, p.z).length()
	if _fase != 1 or not premuto or lontano > 0.12:
		return
	var q := Vector3(p.x, _su(lontano) + (0.006 if _pezzi.is_empty() else 0.022), p.z)
	if _ultimo == Vector3.INF:
		_ultimo = q
	var mm := _olio.multimesh
	var misura: Vector3 = SOPRA[sopra_cosa][2]
	var fitto := 0.0058 if sopra_cosa == "olio" else 0.009
	while _ultimo.distance_to(q) > fitto and _gocce < mm.instance_count:
		_ultimo = _ultimo.move_toward(q, fitto)
		var sparso := Vector3(sin(_gocce * 1.3), 0.0, cos(_gocce * 0.9)) * 0.0022 if sopra_cosa == "olio" else Vector3(sin(_gocce * 7.0), sin(_gocce * 3.0) * 0.2, cos(_gocce * 5.0)) * 0.012
		var base := Basis(Vector3.UP, _gocce * 2.3).scaled_local(misura)
		mm.set_instance_transform(_gocce, Transform3D(base, _ultimo + sparso))
		_gocce += 1
		mm.visible_instance_count = _gocce
		avanza(0.5 * fitto / 1.5)


func rilascia() -> void:
	super()
	_ultimo = Vector3.INF


func guida(t: float) -> Vector3:
	if _fase == 0:
		return Vector3(0, piano, 0)
	return Vector3(cos(t * 3.0) * 0.06, piano, sin(t * 3.0) * 0.06)


## La porzione cresce man mano che il mestolo si vuota: prima il fondo, poi i pezzi uno a uno
func _cresci(k: float) -> void:
	_porzione.visible = true
	if _fondo:
		var largo := 0.56 if _fondo.position.y > 0.0 else 1.0
		_fondo.scale = Vector3(largo * (0.3 + 0.7 * k), k * (0.85 if largo < 1.0 else 1.0), largo * (0.3 + 0.7 * k))
	for n in _pezzi:
		n.multimesh.visible_instance_count = ceili(k * n.multimesh.instance_count)


func _process(delta: float) -> void:
	if _goccia:
		_goccia.visible = _fase == 1 and premuto
		continuo(&"versa", 0.35 if _goccia.visible and sopra_cosa == "olio" else 0.0)
		_goccia.position = Vector3(dito.x, 0.11, dito.z)
	var meta := Vector3(-0.11, 0.05, 0.2)
	if _fase == 0:
		if premuto:
			meta = Vector3(dito.x, 0.12, dito.z)
			var sopra := Vector2(_mestolo.position.x, _mestolo.position.z).length() < 0.06
			_sopra = _sopra + delta if sopra else 0.0
			_mestolo.rotation.z = clampf(_sopra * 2.6, 0.0, 1.9)
			if _sopra > 0.25:
				var k := clampf((_sopra - 0.25) / 0.9, 0.0, 1.0)
				_cresci(k)
				_nel_mestolo.visible = k < 0.6
				fatto = maxf(fatto, k * (0.5 if sopra_cosa != "" else 1.0))
				suono(&"piatto", 2000)
				if k >= 1.0:
					_fase = 1
					if sopra_cosa != "":
						istruzione = SOPRA[sopra_cosa][0]
					vibra(20)
	else:
		_mestolo.rotation.z = lerpf(_mestolo.rotation.z, 0.0, 1.0 - exp(-delta * 6.0))
	_mestolo.position = _mestolo.position.lerp(meta, 1.0 - exp(-delta * 9.0))


func _exit_tree() -> void:
	continuo(&"versa", 0.0)
