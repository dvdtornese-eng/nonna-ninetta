class_name Forme
extends RefCounted
## Le forme e i materiali della cucina, fatti a codice: solidi di rotazione, tavole, legno, coccio, rame, pasta.
## Tutto si crea una volta sola quando il gesto comincia; le tessiture restano in memoria per i gesti dopo.

static var _tessiture: Dictionary = {}
static var _stella: ImageTexture


## Solido di rotazione attorno a Y: `profilo` è la sagoma (raggio, quota) dal basso in fuori.
## `colore` (se dato) riceve (indice del punto, angolo) e colora i vertici.
static func tornio(profilo: Array, spicchi: int = 40, colore: Callable = Callable()) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in profilo.size():
		for j in spicchi:
			var a := TAU * j / spicchi
			var p: Vector2 = profilo[i]
			if colore.is_valid():
				st.set_color(colore.call(i, a))
			st.add_vertex(Vector3(cos(a) * p.x, p.y, sin(a) * p.x))
	for i in profilo.size() - 1:
		for j in spicchi:
			var a := i * spicchi + j
			var b := i * spicchi + (j + 1) % spicchi
			for k: int in [a, b, a + spicchi, b, b + spicchi, a + spicchi]:
				st.add_index(k)
	st.generate_normals()
	return st.commit()


## Rende irregolare una maglia (cibo nel piatto): sposta i vertici lungo la normale, sempre allo stesso modo
static func grumi(maglia: ArrayMesh, quanto: float) -> ArrayMesh:
	var dati := MeshDataTool.new()
	dati.create_from_surface(maglia, 0)
	var rumore := FastNoiseLite.new()
	rumore.frequency = 38.0
	for i in dati.get_vertex_count():
		var p := dati.get_vertex(i)
		dati.set_vertex(i, p + dati.get_vertex_normal(i) * rumore.get_noise_3dv(p) * quanto)
	var nuova := ArrayMesh.new()
	dati.commit_to_surface(nuova)
	return nuova


## Sagoma di una palla schiacciata
static func sagoma_palla(r: float, alto: float, punti: int = 16) -> Array:
	var s: Array = []
	for i in punti + 1:
		var t := -PI / 2.0 + PI * i / punti
		s.append(Vector2(maxf(cos(t) * r, 0.0005), sin(t) * alto))
	return s


## Lastra con gli angoli tondi e il bordo smussato (tagliere, spianatoia, lama)
static func lastra(largo: float, fondo: float, alto: float, raggio: float, smusso: float = 0.004) -> ArrayMesh:
	var contorno: Array[Vector2] = []
	var centri := [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]
	for q in 4:
		var c: Vector2 = centri[q] * Vector2(largo / 2.0 - raggio, fondo / 2.0 - raggio)
		for i in 7:
			var a := PI / 2.0 * (q + i / 6.0)
			contorno.append(c + Vector2(cos(a), sin(a)) * raggio)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var n := contorno.size()
	var anelli := [[-alto / 2.0, smusso], [-alto / 2.0 + smusso, 0.0], [alto / 2.0 - smusso, 0.0], [alto / 2.0, smusso]]
	var punto := func(k: int, i: int) -> Vector3:
		var p := contorno[i % n]
		var dentro: float = anelli[k][1]
		p -= p.normalized() * dentro
		return Vector3(p.x, anelli[k][0], p.y)
	for k in 3:
		for i in n:
			for v: Vector3 in [punto.call(k, i), punto.call(k, i + 1), punto.call(k + 1, i), punto.call(k + 1, i), punto.call(k, i + 1), punto.call(k + 1, i + 1)]:
				st.add_vertex(v)
	for i in n:
		for v: Vector3 in [Vector3(0, alto / 2.0, 0), punto.call(3, i), punto.call(3, i + 1), Vector3(0, -alto / 2.0, 0), punto.call(0, i + 1), punto.call(0, i)]:
			st.add_vertex(v)
	st.generate_normals()
	return st.commit()


## Le grane di sempre: [scuro, chiaro, stiratura, frequenza, lato]. Stanno qui perché `scalda.gd` le prepara in
## anticipo. Quelle quasi lisce o viste in piccolo stanno in 128 punti: un quarto della memoria e del tempo
const GRANE := {
	"ulivo": [Color("8f6338"), Color("b98d58"), Vector2(0.12, 1.6), 0.09, 256],
	"noce": [Color("3c281a"), Color("593b27"), Vector2(0.12, 1.6), 0.09, 256],
	"coccio": [Color("8f4526"), Color("b8653a"), Vector2.ONE, 0.07, 256],
	"smalto": [Color("d9cdb4"), Color("efe7d3"), Vector2.ONE, 0.12, 128],
	"farina": [Color("d9ccb0"), Color("f6efdf"), Vector2.ONE, 0.2, 256],
	"sfoglia": [Color("d2c29e"), Color.WHITE, Vector2.ONE, 0.13, 256],
	"frolla": [Color("dccca6"), Color.WHITE, Vector2.ONE, 0.12, 128],
	"crosta": [Color("cfc0a4"), Color.WHITE, Vector2.ONE, 0.16, 128],
	"pori": [Color("d8d2c6"), Color.WHITE, Vector2.ONE, 0.17, 128],
	"tela": [Color("d8d0c0"), Color.WHITE, Vector2.ONE, 0.4, 128],
	"calce": [Color("e4ddd0"), Color.WHITE, Vector2.ONE, 0.05, 128],
}

## Una grana a metà: la prepara `scalda` qualche riga a fotogramma
class Grana:
	var rumore := FastNoiseLite.new()
	var dati := PackedByteArray()
	var riga := 0

static var _a_meta: Dictionary = {}


static func grana(chiave: String) -> ImageTexture:
	var g: Array = GRANE[chiave]
	return tessitura(chiave, g[0], g[1], g[2], g[3], g[4])


## Tessitura a venature (legno) o a grana (coccio, pietra, farina) fra due colori
static func tessitura(chiave: String, scuro: Color, chiaro: Color, stira: Vector2, frequenza: float, lato: int = 256) -> ImageTexture:
	tessitura_a_fette(chiave, scuro, chiaro, stira, frequenza, lato, 1 << 40)
	return _tessiture[chiave]


## La tessitura fatta per righe, per al massimo `tempo_us`: rende vero quando è pronta
static func tessitura_a_fette(chiave: String, scuro: Color, chiaro: Color, stira: Vector2, frequenza: float, lato: int, tempo_us: int) -> bool:
	if _tessiture.has(chiave):
		return true
	var g: Grana = _a_meta.get(chiave)
	if g == null:
		g = Grana.new()
		g.rumore.seed = chiave.hash()
		g.rumore.frequency = frequenza
		g.rumore.fractal_octaves = 4
		g.dati.resize(lato * lato * 3)
		_a_meta[chiave] = g
	# campionata su un cerchio nei due versi: si ripete senza cuciture
	var cosi := PackedFloat32Array()
	var seni := PackedFloat32Array()
	for x in lato:
		cosi.append(cos(TAU * x / lato) * 40.0 * stira.x)
		seni.append(sin(TAU * x / lato) * 40.0 * stira.x)
	var da := scuro * 255.0
	var quanto := chiaro * 255.0 - da
	var inizio := Time.get_ticks_usec()
	var rumore := g.rumore
	while g.riga < lato:
		var v := TAU * g.riga / lato
		var sv := sin(v) * 40.0 * stira.y
		var cv := cos(v) * 40.0 * stira.y
		var i := g.riga * lato * 3
		for x in lato:
			var k := clampf(0.5 + rumore.get_noise_3d(cosi[x] + sv, seni[x], cv) * 1.1, 0.0, 1.0)
			g.dati[i] = int(da.r + quanto.r * k)
			g.dati[i + 1] = int(da.g + quanto.g * k)
			g.dati[i + 2] = int(da.b + quanto.b * k)
			i += 3
		g.riga += 1
		if Time.get_ticks_usec() - inizio >= tempo_us:
			break
	if g.riga < lato:
		return false
	var img := Image.create_from_data(lato, lato, false, Image.FORMAT_RGB8, g.dati)
	img.generate_mipmaps()
	_tessiture[chiave] = ImageTexture.create_from_image(img)
	_a_meta.erase(chiave)
	return true


static func materiale(colore: Color, ruvido: float = 0.7, metallo: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colore
	m.roughness = ruvido
	m.metallic = metallo
	return m


static func _con_tessitura(t: Texture2D, ruvido: float, scala: float) -> StandardMaterial3D:
	var m := materiale(Color.WHITE, ruvido)
	m.albedo_texture = t
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * scala
	return m


static func legno(chiaro: bool = true) -> StandardMaterial3D:
	if chiaro:
		return _con_tessitura(grana("ulivo"), 0.62, 2.6)
	return _con_tessitura(grana("noce"), 0.55, 2.0)


static func coccio() -> StandardMaterial3D:
	return _con_tessitura(grana("coccio"), 0.45, 5.0)


static func smalto() -> StandardMaterial3D:
	return _con_tessitura(grana("smalto"), 0.22, 4.0)


static func farina() -> StandardMaterial3D:
	return _con_tessitura(grana("farina"), 0.95, 6.0)


static func acciaio() -> StandardMaterial3D:
	return materiale(Color(0.84, 0.85, 0.87), 0.26, 0.4)  # pieno metallo, senza riflessi, veniva nero


## Granelli sparsi sul piano (semola, farina, zucchero), di ogni misura, in un disegno solo
static func granelli(padre: Node3D, quanti: int, largo: float, fondo: float, colore: Color, misura: float = 0.0045, seme: int = 18, alto: float = 0.0006) -> MultiMeshInstance3D:
	var caso := RandomNumberGenerator.new()
	caso.seed = seme
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var grano := SphereMesh.new()
	grano.radius = 0.5
	grano.height = 1.0
	grano.radial_segments = 5
	grano.rings = 2
	mm.mesh = grano
	mm.instance_count = quanti
	for i in quanti:
		# più fitti al centro, radi verso i bordi
		var dove := Vector3(caso.randfn(0.0, 0.5) * largo, alto, caso.randfn(0.0, 0.5) * fondo)
		var k := misura * (0.35 + pow(caso.randf(), 3.0))
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3(k, k * 0.45, k)), dove))
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = materiale(colore, 0.95)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb = AABB(Vector3(-largo * 1.6, -0.01, -fondo * 1.6), Vector3(largo * 3.2, 0.05, fondo * 3.2))
	padre.add_child(n)
	return n


## Mette un pezzo in scena
static func pezzo(padre: Node3D, maglia: Mesh, mat: Material, dove: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = maglia
	m.material_override = mat
	m.position = dove
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	padre.add_child(m)
	return m


## Ombra morbida di contatto: un disco sfumato appena sopra il piano
static func ombra(padre: Node3D, largo: float, fondo: float, dove: Vector3, forza: float = 0.45) -> MeshInstance3D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.62, 1.0])
	g.colors = PackedColorArray([Color(0.08, 0.04, 0.02, forza), Color(0.08, 0.04, 0.02, forza * 0.7), Color(0.08, 0.04, 0.02, 0.0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = t
	m.render_priority = -1
	var q := PlaneMesh.new()
	q.size = Vector2(largo, fondo)
	return pezzo(padre, q, m, dove)


## La nuvola si somma alla luce di sotto: faville, stelle e braci che brillano
static func splendi(p: CPUParticles3D) -> void:
	((p.mesh as QuadMesh).material as StandardMaterial3D).blend_mode = BaseMaterial3D.BLEND_MODE_ADD


## Stelline a quattro punte che brillano: un tondino pieno si leggeva come un coriandolo
static func stellata(p: CPUParticles3D) -> void:
	if _stella == null:
		var lato := 64
		var img := Image.create(lato, lato, false, Image.FORMAT_RGBA8)
		for y in lato:
			for x in lato:
				var q := Vector2(x + 0.5, y + 0.5) / lato * 2.0 - Vector2.ONE
				var punte := clampf((1.0 - sqrt(absf(q.x)) - sqrt(absf(q.y))) * 3.0, 0.0, 1.0)
				img.set_pixel(x, y, Color(1, 1, 1, clampf(punte + exp(-q.length_squared() * 22.0), 0.0, 1.0)))
		img.generate_mipmaps()
		_stella = ImageTexture.create_from_image(img)
	((p.mesh as QuadMesh).material as StandardMaterial3D).albedo_texture = _stella
	splendi(p)


## Un soffio che scoppia una volta e si spegne; si riaccende con restart()
static func scoppio(p: CPUParticles3D) -> CPUParticles3D:
	p.one_shot = true
	p.explosiveness = 0.9
	return p


## Granelli, gocce, vapore: pochi pezzi mossi dal processore (un disegno)
static func nuvola(padre: Node3D, quanti: int, vita: float, lato: float, colore: Color, gravita: Vector3, velocita: float, apertura: float, sfumato: bool = false) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = quanti
	p.lifetime = vita
	p.emitting = false
	p.local_coords = false
	p.direction = Vector3.UP
	p.spread = apertura
	p.initial_velocity_min = velocita * 0.5
	p.initial_velocity_max = velocita
	p.gravity = gravita
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.3
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.012
	var q := QuadMesh.new()
	q.size = Vector2(lato, lato)
	var m := materiale(colore, 1.0)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.vertex_color_use_as_albedo = true
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.3 if sfumato else 0.7, 1.0])
	g.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.55 if sfumato else 0.95), Color(1, 1, 1, 0)])
	var t := GradientTexture2D.new()
	t.width = 32
	t.height = 32
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	m.albedo_texture = t
	q.material = m
	p.mesh = q
	var sfuma := Gradient.new()
	sfuma.offsets = PackedFloat32Array([0.0, 0.7, 1.0])
	sfuma.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	p.color_ramp = sfuma
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	padre.add_child(p)
	return p
