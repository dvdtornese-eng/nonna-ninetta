extends RefCounted
## La scena attorno al piatto della fine ricetta: la tavola di casa (noce, tovagliolo, alloro), le luci di giorno
## e le sfumature che servono alla festa. Solo costruzione: chi muove le cose è piatto_finale.gd.

const Cibo := preload("res://cucina/cibo.gd")

const DISTANZA := 0.66  ## m dalla camera al piatto
const ELEVAZIONE_GRADI := 41.0


## Noce, tovagliolo a righe piegato, due foglie d'alloro e una luce calda sotto il piatto. Rende l'ombra del piatto
static func apparecchia(tavola: Node3D) -> MeshInstance3D:
	Forme.pezzo(tavola, Forme.lastra(1.4, 0.9, 0.04, 0.02), Forme.legno(false), Vector3(0, -0.03, 0))
	# il tovagliolo e le sue righe sono un disegno solo: la trama nella tessitura, i colori nei vertici
	var telo := Forme.materiale(Color.WHITE, 0.95)
	telo.vertex_color_use_as_albedo = true
	telo.vertex_color_is_srgb = true
	telo.albedo_texture = Forme.grana("tela")
	telo.uv1_triplanar = true
	telo.uv1_scale = Vector3.ONE * 9.0
	var tovagliolo := Node3D.new()
	tovagliolo.position = Vector3(-0.21, -0.006, 0.035)
	tovagliolo.rotation.y = 0.22
	tavola.add_child(tovagliolo)
	Forme.ombra(tovagliolo, 0.16, 0.3, Vector3(0, -0.002, 0), 0.5)
	var tutto := _tinto(Forme.lastra(0.11, 0.24, 0.008, 0.008), Color("e9dcc0"))
	var riga := _tinto(Forme.lastra(0.006, 0.238, 0.002, 0.002, 0.0004), Color("9b3b26"))
	var st := SurfaceTool.new()
	st.append_from(tutto, 0, Transform3D.IDENTITY)
	for x: float in [-0.036, -0.024, 0.032]:
		st.append_from(riga, 0, Transform3D(Basis.IDENTITY, Vector3(x, 0.0045, 0)))
	Forme.pezzo(tovagliolo, st.commit(), telo)
	# l'ombra del piatto e attorno una luce calda, in un disco solo
	var scuro := Color(0.08, 0.04, 0.02)
	var ombra := alone(tavola, 0.66, [0.0, 0.42, 0.58, 0.68, 1.0], [Color(scuro, 0.65), Color(scuro, 0.45), Color(0.9, 0.55, 0.2, 0.2), Color(1.0, 0.6, 0.22, 0.14), Color(1.0, 0.5, 0.15, 0.0)], -0.0085, false)
	var foglie: Array[Transform3D] = []
	for k in 2:
		foglie.append(Transform3D(Basis.from_euler(Vector3(0, -0.6 + k * 0.9, 0.12 * k)), Vector3(0.19 + k * 0.018, -0.006, 0.07 - k * 0.04)))
	Forme.pezzo(tavola, _insieme([Cibo.maglia(&"alloro", 1), Cibo.maglia(&"alloro", 2)], foglie), Cibo.materiale(0.45))
	return ombra


## La maglia con lo stesso colore in tutti i vertici
static func _tinto(maglia: ArrayMesh, colore: Color) -> ArrayMesh:
	var dati := maglia.surface_get_arrays(0)
	var tinte := PackedColorArray()
	tinte.resize((dati[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
	tinte.fill(colore)
	dati[Mesh.ARRAY_COLOR] = tinte
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dati)
	return m


## Più pezzi dello stesso materiale in una maglia sola: un disegno invece di tanti
static func _insieme(maglie: Array, posti: Array[Transform3D]) -> ArrayMesh:
	var st := SurfaceTool.new()
	for i in maglie.size():
		st.append_from(maglie[i], 0, posti[i])
	return st.commit()


## Il fondo scuro, il sole caldo, il riflesso freddo della finestra e la camera che guarda il piatto di sbieco
static func luci(vista: SubViewport, camera: Camera3D) -> void:
	var aria := Environment.new()
	aria.background_mode = Environment.BG_COLOR
	aria.background_color = Color("2e1d12")
	aria.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	aria.ambient_light_color = Color(0.82, 0.74, 0.66)
	aria.ambient_light_energy = 0.5
	aria.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	aria.tonemap_exposure = 0.95
	var mondo := WorldEnvironment.new()
	mondo.environment = aria
	vista.add_child(mondo)
	var sole := DirectionalLight3D.new()
	sole.rotation_degrees = Vector3(-46, -38, 0)
	sole.light_color = Color(1.0, 0.9, 0.74)
	sole.light_energy = 1.05
	vista.add_child(sole)
	var finestra := DirectionalLight3D.new()
	finestra.rotation_degrees = Vector3(-25, 128, 0)
	finestra.light_color = Color(0.72, 0.82, 1.0)
	finestra.light_energy = 0.3
	vista.add_child(finestra)
	camera.near = 0.05
	camera.far = 6.0
	vista.add_child(camera)
	var meta := Vector3(-0.012, 0.012, 0.004)
	var e := deg_to_rad(ELEVAZIONE_GRADI)
	camera.look_at_from_position(meta + Vector3(0, sin(e), cos(e)) * DISTANZA, meta)


static func gradiente(fermate: Array, colori: Array, da: Vector2, a: Vector2, tondo: bool) -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array(fermate)
	g.colors = PackedColorArray(colori)
	var t := GradientTexture2D.new()
	t.width = 64
	t.height = 64
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL if tondo else GradientTexture2D.FILL_LINEAR
	t.fill_from = da
	t.fill_to = a
	return t


## Un tondo sfumato steso sulla tavola; «somma» aggiunge luce a ciò che c'è sotto invece di coprirlo
static func alone(tavola: Node3D, lato: float, fermate: Array, colori: Array, quota: float, somma: bool = true) -> MeshInstance3D:
	var piano := PlaneMesh.new()
	piano.size = Vector2(lato, lato)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if somma else BaseMaterial3D.BLEND_MODE_MIX
	m.render_priority = 0 if somma else -1  # l'ombra sta sotto ogni altra trasparenza
	m.albedo_texture = gradiente(fermate, colori, Vector2(0.5, 0.5), Vector2(1.0, 0.5), true)
	return Forme.pezzo(tavola, piano, m, Vector3(0, quota, 0))
