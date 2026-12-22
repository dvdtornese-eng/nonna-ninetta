extends GestoMani
## Impiattare: si porta il mestolo sopra il piatto e si versa la mestolata, poi un filo d'olio in tondo.

var _mestolo := Node3D.new()
var _porzione: MeshInstance3D
var _nel_mestolo: MeshInstance3D
var _goccia: MeshInstance3D
var _olio: MultiMeshInstance3D
var _fase := 0  ## 0 mestolata, 1 olio
var _sopra := 0.0
var _gocce := 0
var _ultimo := Vector3.INF


func prepara() -> void:
	istruzione = "Porta il mestolo sopra il piatto e tieni premuto"
	raggio = 0.22
	alto = 0.17
	piano = 0.04
	elevazione = 55.0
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
	var cibo := Color("b9522a")
	if ha_parola(["fave", "legum", "ceci", "purè", "purea"]):
		cibo = Color("cfae52")
	elif ha_parola(["verdur", "cicori", "rape"]):
		cibo = Color("667026")
	elif ha_parola(["dolc", "crema", "pasticc", "zucchero"]):
		cibo = Color("e2b25c")
	var m := Forme.materiale(cibo, 0.4)
	m.albedo_color = Color.WHITE
	m.albedo_texture = Forme.tessitura("cibo" + cibo.to_html(false), cibo.darkened(0.35), cibo.lightened(0.28), Vector2.ONE, 0.16)
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * 7.0
	var mucchio: Array = [Vector2(0.094, 0.006), Vector2(0.086, 0.015), Vector2(0.074, 0.024), Vector2(0.06, 0.031), Vector2(0.046, 0.037), Vector2(0.03, 0.042), Vector2(0.015, 0.045), Vector2(0.001, 0.046)]
	_porzione = Forme.pezzo(self, Forme.grumi(Forme.tornio(mucchio, 40), 0.012), m)
	_porzione.visible = false
	add_child(_mestolo)
	var coppa := [Vector2(0.001, -0.028), Vector2(0.026, -0.022), Vector2(0.042, 0.004), Vector2(0.038, 0.006), Vector2(0.024, -0.015), Vector2(0.001, -0.02)]
	Forme.pezzo(_mestolo, Forme.tornio(coppa, 28), Forme.acciaio())
	_nel_mestolo = Forme.pezzo(_mestolo, Forme.tornio(Forme.sagoma_palla(0.03, 0.014, 8), 20), m, Vector3(0, -0.006, 0))
	var manico := Forme.pezzo(_mestolo, Forme.lastra(0.014, 0.19, 0.005, 0.006, 0.0015), Forme.acciaio(), Vector3(0, 0.04, 0.12))
	manico.rotation.x = deg_to_rad(-24.0)
	_mestolo.position = Vector3(-0.12, 0.12, 0.08)
	var olio := Forme.materiale(Color(0.72, 0.6, 0.08), 0.06, 0.25)
	var goccia := SphereMesh.new()
	goccia.radius = 0.0055
	goccia.height = 0.006
	goccia.radial_segments = 8
	goccia.rings = 4
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = goccia
	mm.instance_count = 130
	mm.visible_instance_count = 0
	_olio = MultiMeshInstance3D.new()
	_olio.multimesh = mm
	_olio.material_override = olio
	_olio.custom_aabb = AABB(Vector3(-0.2, 0, -0.2), Vector3(0.4, 0.1, 0.4))
	add_child(_olio)
	var c := CylinderMesh.new()
	c.top_radius = 0.004
	c.bottom_radius = 0.0025
	c.height = 0.1
	c.radial_segments = 8
	_goccia = Forme.pezzo(self, c, olio)
	_goccia.visible = false
	# l'ampolla dell'olio, sopra il filo
	var ampolla := Forme.pezzo(_goccia, Forme.tornio([Vector2(0.004, -0.045), Vector2(0.008, -0.02), Vector2(0.026, 0.0), Vector2(0.022, 0.022), Vector2(0.001, 0.028)], 20), Forme.coccio(), Vector3(0.014, 0.085, 0))
	ampolla.rotation.z = deg_to_rad(38.0)


func muovi(p: Vector3) -> void:
	super(p)
	if _fase != 1 or not premuto or Vector2(p.x, p.z).length() > 0.12:
		return
	var y := 0.049 - Vector2(p.x, p.z).length() * 0.36
	var q := Vector3(p.x, maxf(0.008, y), p.z)
	if _ultimo == Vector3.INF:
		_ultimo = q
	var mm := _olio.multimesh
	while _ultimo.distance_to(q) > 0.006 and _gocce < mm.instance_count:
		_ultimo = _ultimo.move_toward(q, 0.006)
		mm.set_instance_transform(_gocce, Transform3D(Basis.IDENTITY, _ultimo))
		_gocce += 1
		mm.visible_instance_count = _gocce
		avanza(0.5 / 100.0)


func rilascia() -> void:
	super()
	_ultimo = Vector3.INF


func guida(t: float) -> Vector3:
	if _fase == 0:
		return Vector3(0, piano, 0)
	return Vector3(cos(t * 3.0) * 0.06, piano, sin(t * 3.0) * 0.06)


func _process(delta: float) -> void:
	_goccia.visible = _fase == 1 and premuto
	continuo(&"versa", 0.35 if _goccia.visible else 0.0)
	_goccia.position = Vector3(dito.x, 0.1, dito.z)
	var meta := Vector3(-0.11, 0.05, 0.2)
	if _fase == 0:
		if premuto:
			meta = Vector3(dito.x, 0.11, dito.z)
			var sopra := Vector2(_mestolo.position.x, _mestolo.position.z).length() < 0.06
			_sopra = _sopra + delta if sopra else 0.0
			_mestolo.rotation.z = clampf(_sopra * 2.6, 0.0, 1.9)
			if _sopra > 0.25:
				var k := clampf((_sopra - 0.25) / 0.9, 0.0, 1.0)
				_porzione.visible = true
				_porzione.scale = Vector3(0.3 + 0.7 * k, k, 0.3 + 0.7 * k)
				_nel_mestolo.visible = k < 0.6
				fatto = maxf(fatto, k * 0.5)
				suono(&"piatto", 2000)
				if k >= 1.0:
					_fase = 1
					istruzione = "Ora un filo d'olio: disegna in tondo"
					vibra(20)
	else:
		_mestolo.rotation.z = lerpf(_mestolo.rotation.z, 0.0, 1.0 - exp(-delta * 6.0))
	_mestolo.position = _mestolo.position.lerp(meta, 1.0 - exp(-delta * 9.0))


func _exit_tree() -> void:
	continuo(&"versa", 0.0)
