extends Node3D
## La fontana di farina con dentro quello che nomina il passo (uova, burro, zucchero, acqua, lievito…): è ciò che si
## vede prima di mettere le mani. Mentre si impasta crolla verso il centro e sparisce dentro la palla.

var _anello: Node3D
var _dentro := Node3D.new()


## `testo` è il passo (più il titolo), in minuscolo
func prepara(testo: String) -> void:
	var semola := testo.contains("semola")
	var patate := testo.contains("gnocch") or testo.contains("patat")
	var carne := testo.contains("carne") and not testo.contains("farina") and not semola
	var chiara := Color("e8d296") if semola else (Color("efdfae") if patate else Color("f3ead3"))
	if carne:
		chiara = Color("a9503f")
	# dall'orlo di fuori al pozzo: `tornio` vuole le facce in su percorse verso il centro
	var profilo := [Vector2(0.13, 0.0005), Vector2(0.122, 0.008), Vector2(0.11, 0.022), Vector2(0.096, 0.035), Vector2(0.082, 0.039),
		Vector2(0.069, 0.032), Vector2(0.058, 0.016), Vector2(0.05, 0.0005)]
	var colore := func(i: int, a: float) -> Color:
		var k := 0.5 + 0.5 * sin(a * 13.0 + i * 2.1) * sin(a * 29.0 + i * 5.3)
		return chiara.darkened(0.1 * k).lightened(0.05 if i >= 3 and i <= 5 else 0.0)
	var m := Forme.farina().duplicate() as StandardMaterial3D
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.albedo_color = Color.WHITE
	if carne:  # il macinato è un mucchio di granelli, non una fontana col pozzo
		_anello = _macinato()
	else:
		_anello = Forme.pezzo(self, _grinzoso(Forme.tornio(profilo, 72, colore), 0.008), m)
		_granelli_sopra(_anello, profilo, chiara)
	# il fondo del pozzo: un velo sottile, sennò si vedeva il legno come in un anello
	var fondo := Forme.pezzo(_dentro, Forme.tornio([Vector2(0.062, 0.0012), Vector2(0.035, 0.0026), Vector2(0.0005, 0.003)], 24,
		func(_i: int, _a: float) -> Color: return chiara.darkened(0.05)), m)
	fondo.position.y = 0.0004
	add_child(_dentro)
	fondo.visible = not carne
	_riempi(testo)
	if carne:
		_dentro.position.y = 0.044  # uova, pangrattato e prezzemolo stanno sopra il mucchio
		Forme.granelli(_dentro, 70, 0.06, 0.055, Color("3f7a1e"), 0.0045, 41, 0.006)
		Forme.granelli(_dentro, 90, 0.062, 0.058, Color("d8b270"), 0.004, 43, 0.005)
	else:
		Forme.granelli(self, 320, 0.2, 0.15, chiara, 0.0042, 7)


## I granelli sul dorso della fontana: senza, liscia e pallida, da sopra pareva un disco di carta
static func _granelli_sopra(padre: Node3D, profilo: Array, chiara: Color) -> void:
	var caso := RandomNumberGenerator.new()
	caso.seed = 17
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var grano := SphereMesh.new()
	grano.radius = 0.5
	grano.height = 1.0
	grano.radial_segments = 5
	grano.rings = 2
	mm.mesh = grano
	mm.instance_count = 520
	for i in mm.instance_count:
		var t := caso.randf() * (profilo.size() - 1)
		var k := mini(int(t), profilo.size() - 2)
		var p: Vector2 = (profilo[k] as Vector2).lerp(profilo[k + 1], t - k)
		var a := caso.randf() * TAU
		var r := p.x + caso.randf_range(-0.004, 0.006)
		var largo := caso.randf_range(0.0025, 0.0065)
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3(largo, largo * 0.55, largo)), Vector3(cos(a) * r, p.y + 0.0012, sin(a) * r)))
		mm.set_instance_color(i, chiara.darkened(caso.randf_range(0.0, 0.16)).lightened(caso.randf_range(0.0, 0.12)))
	var m := Forme.materiale(Color.WHITE, 0.95).duplicate() as StandardMaterial3D
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	padre.add_child(n)


## La farina non è tornita: cresta a sbuffi e orlo che si sfrangia
static func _grinzoso(maglia: ArrayMesh, quanto: float) -> ArrayMesh:
	var a := maglia.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var r := FastNoiseLite.new()
	r.seed = 23
	r.frequency = 26.0
	for i in v.size():
		var p := v[i]
		var k := 1.0 + r.get_noise_3d(p.x, 0.0, p.z) * 0.065
		v[i] = Vector3(p.x * k, maxf(0.0003, p.y * (1.0 + r.get_noise_3dv(p * 2.3) * 0.7) + r.get_noise_3dv(p * 5.0) * quanto * minf(1.0, p.y * 90.0)), p.z * k)
	a[Mesh.ARRAY_VERTEX] = v
	var st := SurfaceTool.new()
	st.create_from_arrays(a)
	st.generate_normals()
	return st.commit()


## La carne trita: tanti pezzetti a cupola, di rosso diverso e col bianco del grasso
func _macinato() -> Node3D:
	var caso := RandomNumberGenerator.new()
	caso.seed = 31
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var grano := SphereMesh.new()
	grano.radius = 0.5
	grano.height = 1.0
	grano.radial_segments = 7
	grano.rings = 4
	mm.mesh = grano
	mm.instance_count = 420
	for i in mm.instance_count:
		var r := 0.098 * sqrt((i + 0.5) / mm.instance_count)
		var a := i * 2.39996
		var su := 0.04 * cos(r / 0.098 * PI / 2.0) * caso.randf_range(0.6, 1.05)
		var base := Basis.from_euler(Vector3(caso.randf(), caso.randf(), caso.randf()) * TAU)
		mm.set_instance_transform(i, Transform3D(base.scaled_local(Vector3(caso.randf_range(0.012, 0.022), 0.01, 0.011)), Vector3(cos(a) * r, su + 0.003, sin(a) * r)))
		var rosso := Color("8c372c").lerp(Color("c4675a"), caso.randf())
		mm.set_instance_color(i, Color("e8cfc0") if caso.randf() > 0.9 else rosso)
	var m := Forme.materiale(Color.WHITE, 0.5).duplicate() as StandardMaterial3D
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	return n


func _riempi(testo: String) -> void:
	var dice := func(parole: Array) -> bool:
		return parole.any(func(p: String) -> bool: return testo.contains(p))
	var tuorli := 2 if dice.call(["tuorl"]) else (1 if dice.call(["uov"]) else 0)
	if dice.call(["acqua", "latte"]) or (tuorli == 0 and not dice.call(["burro", "strutto", "pecorino"])):
		_pozza(Color(0.86, 0.9, 0.92, 0.38), 0.047, Vector3(0.002, 0.0055, 0.002))
	if tuorli > 0:
		_pozza(Color(0.98, 0.95, 0.83, 0.55), 0.036, Vector3(-0.008, 0.0062, -0.004))
		var giallo := Forme.materiale(Color("f2a51c"), 0.16)
		giallo.emission_enabled = true
		giallo.emission = Color("7a3d00")
		giallo.emission_energy_multiplier = 0.35
		for i in tuorli:
			var t := Forme.pezzo(_dentro, Forme.tornio(Forme.sagoma_palla(0.019, 0.0125, 10), 20), giallo)
			t.position = Vector3(-0.018 + i * 0.03, 0.014, -0.008 + i * 0.017)
	if dice.call(["burro", "strutto", "sugna"]):
		var b := Forme.pezzo(_dentro, Forme.lastra(0.042, 0.03, 0.024, 0.008, 0.005), Forme.materiale(Color("f4dc8a"), 0.38))
		b.position = Vector3(0.022, 0.016, -0.026)
		b.rotation = Vector3(0.08, 0.6, -0.05)
	if dice.call(["zucchero"]):
		var z := Forme.farina().duplicate() as StandardMaterial3D
		z.albedo_color = Color(1.06, 1.05, 1.04)
		z.roughness = 0.45
		Forme.pezzo(_dentro, _grinzoso(Forme.tornio([Vector2(0.028, 0.0005), Vector2(0.021, 0.008), Vector2(0.01, 0.018), Vector2(0.0005, 0.022)], 24), 0.003), z, Vector3(-0.022, 0.003, 0.024))
	if dice.call(["pecorino", "formaggio"]):
		Forme.granelli(_dentro, 90, 0.035, 0.03, Color("f5e6b0"), 0.007, 5, 0.012).position = Vector3(0.012, 0, 0.016)
	if dice.call(["lievito"]):
		Forme.granelli(_dentro, 26, 0.02, 0.02, Color("c9ac76"), 0.009, 11, 0.01).position = Vector3(-0.012, 0, 0.012)
	if dice.call(["limone", "scorza"]):
		Forme.granelli(_dentro, 46, 0.045, 0.04, Color("f4cf1f"), 0.0036, 3, 0.02)
	if dice.call([" sale", "sale,", "pepe"]):
		Forme.granelli(_dentro, 30, 0.04, 0.04, Color("fdfdfb"), 0.0028, 29, 0.012)
		if dice.call(["pepe"]):
			Forme.granelli(_dentro, 22, 0.04, 0.04, Color("2e241a"), 0.0028, 31, 0.0125)


func _pozza(colore: Color, r: float, dove: Vector3) -> void:
	var m := Forme.materiale(colore, 0.04)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.metallic_specular = 0.9
	var profilo := [Vector2(r, 0.0), Vector2(r * 0.92, 0.0012), Vector2(r * 0.6, 0.002), Vector2(0.0005, 0.0022)]
	Forme.pezzo(_dentro, _grinzoso(Forme.tornio(profilo, 36), 0.0), m, dove)


## Quanto è già entrata nell'impasto: 0 intatta, 1 sparita
func assorbi(k: float) -> void:
	var anello := 1.0 - smoothstep(0.02, 0.17, k)
	_anello.visible = anello > 0.02
	# stringendosi resta un mucchietto e finisce sotto la palla: spianato, pareva un disco di carta
	_anello.scale = Vector3(lerpf(0.2, 1.0, anello), lerpf(0.35, 1.0, anello), lerpf(0.2, 1.0, anello))
	var cose := 1.0 - smoothstep(0.0, 0.13, k)
	_dentro.visible = cose > 0.03
	_dentro.scale = Vector3(lerpf(0.5, 1.0, cose), maxf(0.02, cose), lerpf(0.5, 1.0, cose))
