extends Control
## La tavola della fine ricetta: il piatto in 3D, col cibo di quella ricetta, su un tavolo di noce col tovagliolo,
## e sopra il titolo. Se la ricetta è appena finita c'è la festa: il piatto scende, si assesta con un tintinnio,
## parte un'onda dorata con faville e petali, il titolo entra e il piatto gira piano. Poi si ferma, così a pagina
## ferma non resta acceso niente. Si gira col dito in ogni momento. Col movimento ridotto è subito una fotografia.

const Portata := preload("res://cucina/portata.gd")
const Petali := preload("res://cucina/finale_petali.gd")
const Tavola := preload("res://cucina/finale_tavola.gd")

const PROPORZIONE := 0.9  ## alto / largo
const QUOTA_STRETTO := 0.345  ## sul telefono al massimo questa parte dello schermo: col foglio a metà si vede tutto
const QUOTA_LARGO := 0.46  ## nella colonna c'è più posto
const ALTO_MINIMO := 170.0
const BASSO_PT := 240.0  ## riquadro basso (telefono girato o piccolo): titolo su una riga, più piccolo
const FESTA_S := 8.0
const DISCESA_S := 0.6  ## quando il piatto tocca la tavola
const PASSO_MAX_S := 0.05  ## come nonna e camera: il primo disegno può durare e non deve saltare la discesa
const CADUTA_M := 0.17  ## da quanto in alto arriva
const GIRO_RAD_S := 0.42  ## quanto gira da sé durante la festa
const RAD_PER_PUNTO := 0.012  ## col dito
const ATTRITO_GIRO := 2.4  ## quanto presto si ferma lo slancio
const SOGLIA_DITO := 6.0  ## punti di lato prima di prendere il piatto: in verticale la pagina deve scorrere
const VUOLE_ALTO := 0.265  ## m di scena che il piatto col cibo chiede in altezza, visto di sbieco
const VUOLE_LARGO := 0.425  ## e in larghezza, con un poco di tovagliolo
const CREMA := Color("fff3d6")
const NOTTE := Color(0.11, 0.05, 0.02)
const ORO := Color(1.0, 0.78, 0.3)
const CALDI := ["pasticciott", "pittul", "(ciceri|tria\\b)", "fav", "zuppa", "sagn", "gnocch", "orecchiett", "grano", "(agnello|coniglio)", "caviale"]

var ricetta: Dictionary = {}
var riga: Array = []  ## la riga del piatto scelta (vedi portata.gd)
var piatto := Node3D.new()
var _tavola := Node3D.new()  ## tutto ciò che sta attorno al piatto
var faville: Array[CPUParticles3D] = []
var _vista := SubViewport.new()
var _schermo := TextureRect.new()
var _camera := Camera3D.new()
var _titolo := Label.new()
var _aiuto := Label.new()
var _ombra: MeshInstance3D
var _onda: MeshInstance3D  ## l'anello dorato che si allarga quando il piatto tocca
var _petali: CanvasLayer
var _festa := false  ## la ricetta è appena finita
var _in_festa := false  ## la festa è in corso
var _atterrato := false
var _t := 0.0
var _campo := 30.0  ## apertura della camera per questa misura
var _giu := false
var _preso := false
var _toccato := false  ## chi gioca l'ha girato: da allora non gira più da sé
var _spinta := 0.0  ## radianti al secondo lasciati dal dito
var _da := Vector2.ZERO
var _quando := 0.0


func _init(r: Dictionary = {}, festa: bool = false) -> void:
	ricetta = r
	_festa = festa
	name = "Tavola"
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	custom_minimum_size.y = 200.0
	mouse_filter = Control.MOUSE_FILTER_PASS  # il dito in su e in giù ci scorre sopra come sul resto del pannello
	mouse_default_cursor_shape = Control.CURSOR_DRAG
	accessibility_name = "Il piatto pronto: %s" % str(r.get("titolo", ""))


func _ready() -> void:
	var cornice := Panel.new()
	cornice.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	cornice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tondo := StyleBoxFlat.new()
	tondo.bg_color = Color.WHITE
	tondo.set_corner_radius_all(18)
	cornice.add_theme_stylebox_override(&"panel", tondo)
	cornice.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cornice)
	_vista.own_world_3d = true
	_vista.msaa_3d = Viewport.MSAA_2X
	_vista.size = Vector2i(360, 324)
	add_child(_vista)
	_schermo.texture = _vista.get_texture()
	_stendi(cornice, _schermo)
	_schermo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# un'ombra sola attorno: tiene l'occhio sul piatto e, scura in cima, fa leggere il titolo
	var ombreggio := TextureRect.new()
	ombreggio.texture = Tavola.gradiente([0.0, 0.46, 0.74, 1.0], [Color(NOTTE, 0.0), Color(NOTTE, 0.0), Color(NOTTE, 0.55), Color(NOTTE, 0.88)], Vector2(0.5, 0.67), Vector2(0.5, -0.07), true)
	_stendi(cornice, ombreggio)
	ombreggio.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scritte(cornice)
	_vista.add_child(_tavola)
	Tavola.luci(_vista, _camera)
	_ombra = Tavola.apparecchia(_tavola)
	_tavola.add_child(piatto)
	imbandisci()
	resized.connect(_misura)
	_misura()
	if _festa and not Preferenze.calmo():
		_comincia_festa()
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
		var vapore := Forme.nuvola(piatto, 10, 2.8, 0.085, Color(1, 0.98, 0.95, 0.17), Vector3(0, 0.014, 0), 0.035, 14.0, true)
		vapore.position = Vector3(0, 0.07, -0.02)
		vapore.emission_sphere_radius = 0.05
		vapore.preprocess = 2.0
		vapore.emitting = true


# ---------------------------------------------------------------- le scritte


func _scritte(dentro: Control) -> void:
	_titolo.theme_type_variation = &"Titolo"
	_titolo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_titolo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_titolo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_titolo.add_theme_color_override(&"font_color", CREMA)
	dentro.add_child(_titolo)
	_aiuto.theme_type_variation = &"Muto"
	_aiuto.text = "Gira il piatto col dito" if Preferenze.tocco else "Trascina per girare"
	_aiuto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_aiuto.add_theme_color_override(&"font_color", CREMA)
	_aiuto.add_theme_font_size_override(&"font_size", 12)
	dentro.add_child(_aiuto)


## Il titolo in cima al riquadro; rende quanto è alto
func _impagina(largo: float, alto: float) -> float:
	var basso := alto < BASSO_PT
	_titolo.text = "%s%sè in tavola!" % [str(ricetta.get("titolo", "")), " " if basso else "\n"]
	var corpo := 19 if basso else (24 if largo < 420.0 else 30)
	_titolo.add_theme_font_size_override(&"font_size", corpo)
	var dentro := largo - 24.0
	var righe := _titolo.get_theme_font(&"font").get_multiline_string_size(_titolo.text, HORIZONTAL_ALIGNMENT_CENTER, dentro, corpo)
	var spazio := (righe.y / maxf(1.0, _titolo.get_theme_font(&"font").get_height(corpo))) * _titolo.get_theme_constant(&"line_spacing")
	_titolo.position = Vector2(12, 8)
	_titolo.size = Vector2(dentro, ceilf(righe.y + spazio))
	_titolo.pivot_offset = _titolo.size / 2.0
	_aiuto.size = _aiuto.get_minimum_size()
	_aiuto.position = Vector2(largo, alto) - _aiuto.size - Vector2(12, 6)
	return _titolo.position.y + _titolo.size.y


func _misura() -> void:
	if size.x <= 1.0 or not is_inside_tree():
		return
	var schermo := get_viewport_rect().size
	var quota := QUOTA_LARGO if schermo.x >= 600.0 else QUOTA_STRETTO
	var alto := floorf(clampf(size.x * PROPORZIONE, ALTO_MINIMO, maxf(ALTO_MINIMO, schermo.y * quota)))
	custom_minimum_size.y = alto
	# i punti dell'interfaccia non sono i punti dello schermo: si disegna alla misura vera, al massimo il doppio
	var scala := clampf(get_viewport().get_screen_transform().get_scale().x, 1.0, 2.0)
	_vista.size = Vector2i((Vector2(size.x, alto) * scala).ceil())
	# il piatto quanto più grande si può sotto il titolo: la camera si apre e scende di quel tanto
	var titolo := _impagina(size.x, alto)
	var libero := clampf(1.0 - titolo / alto, 0.5, 1.0)
	var vede := maxf(VUOLE_ALTO / libero, VUOLE_LARGO * alto / size.x)  # m di scena dall'alto al basso
	_campo = rad_to_deg(2.0 * atan(vede / 2.0 / Tavola.DISTANZA))
	_camera.fov = _campo
	_camera.v_offset = titolo / alto * vede / 2.0
	if not is_processing():
		_vista.render_target_update_mode = SubViewport.UPDATE_ONCE


# ---------------------------------------------------------------- la festa


func _comincia_festa() -> void:
	_in_festa = true
	var scoppio := Forme.nuvola(_tavola, 100, 1.5, 0.01, ORO.lightened(0.15), Vector3(0, -0.14, 0), 0.3, 62.0)
	scoppio.position = Vector3(0, 0.06, 0)
	scoppio.emission_sphere_radius = 0.13
	scoppio.one_shot = true
	scoppio.explosiveness = 0.92
	var lente := Forme.nuvola(_tavola, 26, 2.2, 0.008, ORO.lightened(0.4), Vector3(0, 0.02, 0), 0.03, 180.0)
	lente.position = Vector3(0, 0.09, 0)
	lente.emission_sphere_radius = 0.2
	faville = [scoppio, lente]
	_onda = Tavola.alone(_tavola, 0.44, [0.0, 0.7, 0.84, 1.0], [Color(ORO, 0.0), Color(ORO, 0.0), Color(ORO.lightened(0.3), 0.9), Color(ORO, 0.0)], -0.007)
	_onda.visible = false
	_titolo.modulate.a = 0.0
	_aiuto.modulate.a = 0.0
	_arriva()
	_vista.render_target_update_mode = SubViewport.UPDATE_ALWAYS


## La posa di ogni cosa all'istante `_t` della festa: il piatto che scende e si assesta, l'onda, il titolo
func _arriva() -> void:
	var k := clampf(_t / DISCESA_S, 0.0, 1.0)
	var su := 1.0 - k * k  # cadendo accelera
	var dopo := maxf(0.0, _t - DISCESA_S)
	var botta := sin(dopo * 21.0) * exp(-dopo * 8.0)
	piatto.position.y = CADUTA_M * su + maxf(0.0, botta) * 0.016
	piatto.rotation.x = -0.32 * su
	piatto.rotation.z = 0.06 * sin(dopo * 16.0) * exp(-dopo * 5.0)
	piatto.scale = Vector3(1.0 + 0.045 * botta, 1.0 - 0.08 * botta, 1.0 + 0.045 * botta)
	_ombra.scale = Vector3.ONE * lerpf(0.55, 1.0, k * k)
	_camera.fov = _campo * (1.0 + 0.09 * pow(1.0 - minf(1.0, _t / 2.4), 3.0))  # la camera si avvicina piano
	var largo := clampf(dopo / 0.7, 0.0, 1.0)
	_onda.visible = dopo > 0.0 and largo < 1.0
	_onda.scale = Vector3.ONE * lerpf(0.75, 1.75, 1.0 - pow(1.0 - largo, 3.0))
	(_onda.material_override as StandardMaterial3D).albedo_color.a = 1.0 - largo
	# il titolo entra con un piccolo rimbalzo, appena il piatto è giù
	var e := clampf((_t - DISCESA_S) / 0.5, 0.0, 1.0)
	_titolo.modulate.a = minf(1.0, e * 2.0)
	_titolo.scale = Vector2.ONE * lerpf(0.6, 1.0, 1.0 + 2.70158 * pow(e - 1.0, 3.0) + 1.70158 * pow(e - 1.0, 2.0))
	_aiuto.modulate.a = 0.0 if _toccato else clampf(_t - 2.0, 0.0, 1.0)


func _atterra() -> void:
	_atterrato = true
	faville[0].emitting = true
	faville[1].emitting = true
	Suoni.effetto(&"piatto")  # il suono della festa lo dà già «ricetta finita»
	_petali = CanvasLayer.new()
	_petali.name = "Petali"
	_petali.layer = 10
	_petali.add_child(Petali.new())
	get_viewport().add_child.call_deferred(_petali)  # su tutto lo schermo, fuori dal pannello che scorre


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	delta = minf(delta, PASSO_MAX_S)
	if _in_festa:
		_t += delta
		_arriva()
		if not _atterrato and _t >= DISCESA_S:
			_atterra()
		if not _toccato:
			# gira piano: parte dopo l'assestamento e si spegne da sé
			var voglia := smoothstep(DISCESA_S, DISCESA_S + 0.9, _t) * (1.0 - smoothstep(FESTA_S - 3.0, FESTA_S, _t))
			piatto.rotation.y += GIRO_RAD_S * voglia * delta
		if _t > FESTA_S - 2.2 and faville.size() > 1:
			faville[1].emitting = false
		if _t > FESTA_S:
			_fine_festa()
	if not _giu and _spinta != 0.0:
		piatto.rotation.y += _spinta * delta
		_spinta *= exp(-ATTRITO_GIRO * delta)
		if absf(_spinta) < 0.05:
			_spinta = 0.0
	if not _in_festa and not _giu and _spinta == 0.0:
		ferma()


func _fine_festa() -> void:
	_in_festa = false
	piatto.position.y = 0.0
	piatto.rotation = Vector3(0, piatto.rotation.y, 0)
	piatto.scale = Vector3.ONE
	_ombra.scale = Vector3.ONE
	_camera.fov = _campo
	_titolo.modulate.a = 1.0
	_titolo.scale = Vector2.ONE
	_aiuto.modulate.a = 0.0 if _toccato else 1.0
	for f in faville:
		f.queue_free()
	faville.clear()
	if _onda:
		_onda.queue_free()
		_onda = null


## Tutto fermo: resta l'ultima immagine (il piatto rimane girato come è stato lasciato)
func ferma() -> void:
	if _in_festa:
		_fine_festa()
	_spinta = 0.0
	set_process(false)
	_vista.render_target_update_mode = SubViewport.UPDATE_ONCE


func _exit_tree() -> void:
	if is_instance_valid(_petali):
		_petali.queue_free()


# ---------------------------------------------------------------- il dito


## Gira il piatto; col movimento ridotto si ridisegna solo quando si muove il dito, senza slancio
func gira(radianti: float) -> void:
	_toccato = true
	_aiuto.modulate.a = 0.0
	piatto.rotation.y += radianti
	if Preferenze.calmo():
		_vista.render_target_update_mode = SubViewport.UPDATE_ONCE
		return
	set_process(true)
	_vista.render_target_update_mode = SubViewport.UPDATE_ALWAYS


func _gui_input(evento: InputEvent) -> void:
	var tasto := evento as InputEventMouseButton
	if tasto:
		if tasto.button_index != MOUSE_BUTTON_LEFT:
			return
		var ora := Time.get_ticks_usec() / 1000000.0
		if tasto.pressed:
			_spinta = 0.0  # un tocco ferma lo slancio
			_da = tasto.position
		else:
			if _preso:
				accept_event()
			if ora - _quando > 0.1:
				_spinta = 0.0  # il dito si era già fermato
		_giu = tasto.pressed
		_preso = false
		_quando = ora
		return
	var mosso := evento as InputEventMouseMotion
	if not mosso or not _giu:
		return
	if not mosso.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_giu = false  # il dito se n'è andato senza dircelo (l'ha preso la lista che scorre)
		return
	if not _preso:
		var d := mosso.position - _da
		if absf(d.x) < SOGLIA_DITO or absf(d.x) < absf(d.y):
			return
		_preso = true
	var adesso := Time.get_ticks_usec() / 1000000.0
	var quanto := mosso.relative.x * RAD_PER_PUNTO
	_spinta = 0.0 if Preferenze.calmo() else clampf(quanto / maxf(0.016, adesso - _quando), -7.0, 7.0)
	_quando = adesso
	gira(quanto)
	accept_event()


# ---------------------------------------------------------------- attrezzi


static func _stendi(padre: Control, t: TextureRect) -> void:
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	padre.add_child(t)
