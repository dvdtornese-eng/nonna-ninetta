extends Control
## La tavola della fine ricetta: il piatto in 3D, col cibo di quella ricetta, su un tavolo di noce col tovagliolo.
## Se la ricetta è appena finita c'è la festa (faville dorate e il piatto che si presenta girando); poi si ferma,
## così a pagina ferma non resta acceso niente. Col movimento ridotto è subito una fotografia.

const Cibo := preload("res://cucina/cibo.gd")
const Portata := preload("res://cucina/portata.gd")

const PROPORZIONE := 0.66  ## alto / largo
const QUOTA_SCHERMO := 0.34  ## al massimo questa parte dello schermo: il saluto e il quaderno restano in vista
const FESTA_S := 6.0
const CAMPO := 30.0
const RAGGIO_GRADI := 0.6  ## quanto gira presentandosi (radianti)
const CALDI := ["pasticciott", "pittul", "(ciceri|tria\\b)", "fav", "zuppa", "sagn", "gnocch", "orecchiett", "grano", "(agnello|coniglio)", "caviale"]

var ricetta: Dictionary = {}
var riga: Array = []  ## la riga del piatto scelta (vedi portata.gd)
var piatto := Node3D.new()
var _tavola := Node3D.new()  ## tutto ciò che sta attorno al piatto
var faville: Array[CPUParticles3D] = []
var _vista := SubViewport.new()
var _schermo := TextureRect.new()
var _camera := Camera3D.new()
var _festa := false
var _t := 0.0


func _init(r: Dictionary = {}, festa: bool = false) -> void:
	ricetta = r
	_festa = festa
	name = "Tavola"
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	custom_minimum_size.y = 200.0
	mouse_filter = Control.MOUSE_FILTER_PASS  # il dito ci scorre sopra come sul resto del pannello
	accessibility_name = "Il piatto pronto: %s" % str(r.get("titolo", ""))


func _ready() -> void:
	var cornice := Panel.new()
	cornice.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	cornice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tondo := StyleBoxFlat.new()
	tondo.bg_color = Color.WHITE
	tondo.set_corner_radius_all(16)
	cornice.add_theme_stylebox_override(&"panel", tondo)
	cornice.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cornice)
	_vista.own_world_3d = true
	_vista.msaa_3d = Viewport.MSAA_2X
	_vista.size = Vector2i(360, 238)
	add_child(_vista)
	_schermo.texture = _vista.get_texture()
	_schermo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_schermo.stretch_mode = TextureRect.STRETCH_SCALE
	_schermo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_schermo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cornice.add_child(_schermo)
	_vista.add_child(_tavola)
	_luci()
	_apparecchia()
	_tavola.add_child(piatto)
	imbandisci()
	resized.connect(_misura)
	_misura()
	if _festa and not Preferenze.calmo():
		_fai_festa()
		piatto.rotation.y = -RAGGIO_GRADI
		piatto.scale = Vector3.ONE * 0.82
		_vista.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	else:
		set_process(false)
		_vista.render_target_update_mode = SubViewport.UPDATE_ONCE


## Il piatto di quella ricetta: la stoviglia, il cibo, il condimento, il vapore di ciò che si mangia caldo
func imbandisci() -> void:
	var nomi := PackedStringArray()
	for i: Dictionary in ricetta.get("ingredienti", []):
		nomi.append(str(i.get("nome", "")))
	riga = Portata.riga_di(str(ricetta.get("titolo", "")).to_lower(), "", ", ".join(nomi).to_lower())
	if str(ricetta.get("categoria", "")) == "dolci" and riga[0] == "":
		riga[1] = "e2b25c"
		riga[3] = "zucchero"
	Portata.stoviglia(piatto, riga[4])
	Portata.porzione(piatto, riga)
	Portata.condisci(piatto, riga)
	if riga[0] in CALDI and not Preferenze.calmo():
		var vapore := Forme.nuvola(piatto, 7, 2.6, 0.075, Color(1, 0.98, 0.95, 0.16), Vector3(0, 0.012, 0), 0.035, 14.0, true)
		vapore.position = Vector3(0, 0.07, -0.02)
		vapore.emission_sphere_radius = 0.05
		vapore.preprocess = 2.0
		vapore.emitting = true


## Noce, tovagliolo a righe piegato e due foglie d'alloro: la tavola di casa, non uno sfondo vuoto
func _apparecchia() -> void:
	Forme.pezzo(_tavola, Forme.lastra(1.4, 0.9, 0.04, 0.02), Forme.legno(false), Vector3(0, -0.03, 0))
	var telo := Forme.materiale(Color("e9dcc0"), 0.95)
	telo.albedo_texture = Forme.tessitura("tela", Color("d8d0c0"), Color.WHITE, Vector2.ONE, 0.4)
	telo.uv1_triplanar = true
	telo.uv1_scale = Vector3.ONE * 9.0
	var tovagliolo := Node3D.new()
	tovagliolo.position = Vector3(-0.21, -0.006, 0.035)
	tovagliolo.rotation.y = 0.22
	_tavola.add_child(tovagliolo)
	Forme.ombra(tovagliolo, 0.16, 0.3, Vector3(0, -0.002, 0), 0.5)
	Forme.pezzo(tovagliolo, Forme.lastra(0.11, 0.24, 0.008, 0.008), telo)
	for x: float in [-0.036, -0.024, 0.032]:
		Forme.pezzo(tovagliolo, Forme.lastra(0.006, 0.238, 0.002, 0.002, 0.0004), Forme.materiale(Color("9b3b26"), 0.95), Vector3(x, 0.0045, 0))
	Forme.ombra(_tavola, 0.43, 0.43, Vector3(0, -0.0085, 0.006), 0.65)
	for k in 2:
		var foglia := Forme.pezzo(_tavola, Cibo.maglia(&"alloro", k + 1), Cibo.materiale(0.45), Vector3(0.19 + k * 0.018, -0.006, 0.07 - k * 0.04))
		foglia.rotation = Vector3(0, -0.6 + k * 0.9, 0.12 * k)


func _luci() -> void:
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
	_vista.add_child(mondo)
	var sole := DirectionalLight3D.new()
	sole.rotation_degrees = Vector3(-46, -38, 0)
	sole.light_color = Color(1.0, 0.9, 0.74)
	sole.light_energy = 1.05
	_vista.add_child(sole)
	var finestra := DirectionalLight3D.new()
	finestra.rotation_degrees = Vector3(-25, 128, 0)
	finestra.light_color = Color(0.72, 0.82, 1.0)
	finestra.light_energy = 0.3
	_vista.add_child(finestra)
	_camera.fov = CAMPO
	_camera.near = 0.05
	_camera.far = 6.0
	_vista.add_child(_camera)
	var meta := Vector3(-0.012, 0.012, 0.004)
	var e := deg_to_rad(41.0)
	_camera.look_at_from_position(meta + Vector3(0, sin(e), cos(e)) * 0.66, meta)


## Il soffio di faville quando il piatto arriva, e poche che continuano a salire
func _fai_festa() -> void:
	var oro := Color(1.0, 0.78, 0.3)
	var scoppio := Forme.nuvola(_tavola, 80, 1.8, 0.02, oro, Vector3(0, -0.14, 0), 0.26, 55.0)
	scoppio.position = Vector3(0, 0.07, 0)
	scoppio.emission_sphere_radius = 0.12
	scoppio.one_shot = true
	scoppio.explosiveness = 0.9
	scoppio.emitting = true
	var lente := Forme.nuvola(_tavola, 22, 2.0, 0.013, oro.lightened(0.35), Vector3(0, 0.02, 0), 0.03, 180.0)
	lente.position = Vector3(0, 0.09, 0)
	lente.emission_sphere_radius = 0.2
	lente.emitting = true
	faville = [scoppio, lente]


func _misura() -> void:
	if size.x <= 1.0 or not is_inside_tree():
		return
	var alto := floorf(minf(size.x * PROPORZIONE, maxf(170.0, get_viewport_rect().size.y * QUOTA_SCHERMO)))
	custom_minimum_size.y = alto
	# i punti dell'interfaccia non sono i punti dello schermo: si disegna alla misura vera, al massimo il doppio
	var scala := clampf(get_viewport().get_screen_transform().get_scale().x, 1.0, 2.0)
	_vista.size = Vector2i((Vector2(size.x, alto) * scala).ceil())
	# il piatto intero con un poco di tavola, anche quando il riquadro è stretto
	_camera.keep_aspect = Camera3D.KEEP_WIDTH if size.x / alto < 1.5 else Camera3D.KEEP_HEIGHT
	_camera.fov = 36.0 if _camera.keep_aspect == Camera3D.KEEP_WIDTH else CAMPO
	if not is_processing():
		_vista.render_target_update_mode = SubViewport.UPDATE_ONCE


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_t += delta
	var arriva := 1.0 - pow(1.0 - minf(1.0, _t / 1.4), 3.0)
	piatto.rotation.y = -RAGGIO_GRADI * (1.0 - arriva)
	piatto.scale = Vector3.ONE * lerpf(0.82, 1.0, arriva)
	if _t > FESTA_S - 2.0 and faville.size() > 1:
		faville[1].emitting = false
	if _t > FESTA_S:
		ferma()


## La festa è finita: resta l'ultima immagine
func ferma() -> void:
	set_process(false)
	piatto.rotation.y = 0.0
	piatto.scale = Vector3.ONE
	for f in faville:
		f.queue_free()
	faville.clear()
	_vista.render_target_update_mode = SubViewport.UPDATE_ONCE
