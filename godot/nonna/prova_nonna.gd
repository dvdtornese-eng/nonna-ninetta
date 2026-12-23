extends Node
## La scena di prova della nonna: sole, terreno, edifici e interni grezzi, la camera e la nonna. Il mondo avanza solo
## quando lo si chiede (`avanti(secondi)`), a passi di 1/30: le foto non dipendono da quanto è lento il disegno.
## Uso: nonna/prova.sh 390x844 '[…passi del regista…]' [--ora=0.42 …]

var _fuori := Node3D.new()
var _dentro := Node3D.new()
var _sole := DirectionalLight3D.new()
var _aria := Environment.new()
var _vivo := false


func _ready() -> void:
	name = "ProvaNonna"
	Preferenze.densita = float(Avvio.parametro("densita", "1"))
	get_window().content_scale_factor = Preferenze.densita
	get_viewport().msaa_3d = Viewport.MSAA_2X
	Ambiente.fermo = true
	add_child(_fuori)
	add_child(_dentro)
	_dentro.position.y = Quote.INTERNI_Y
	_dentro.visible = false
	Gioco.fuori = _fuori
	Gioco.dentro = _dentro
	for n: String in ["terreno", "masseria-edifici", "muri", "pozzo"]:
		_fuori.add_child((load("res://modelli/%s.glb" % n) as PackedScene).instantiate())
	_dentro.add_child((load("res://modelli/interni.glb") as PackedScene).instantiate())
	_sole.rotation_degrees = Vector3(-42, 38, 0)
	_sole.light_energy = 0.7
	_sole.light_color = Color(1.0, 0.95, 0.86)
	_sole.shadow_enabled = true
	_sole.directional_shadow_max_distance = 40.0
	_fuori.add_child(_sole)
	for p: Vector3 in [Vector3(0, 2.3, 0.3), Vector3(-1.5, 1.6, -1.8), Vector3(6.6, 2.3, 0.5), Vector3(-6.8, 2.2, 0.3)]:
		var l := OmniLight3D.new()
		l.position = p
		l.omni_range = 7.0
		l.light_energy = 1.0
		l.light_color = Color(1.0, 0.82, 0.62)
		_dentro.add_child(l)
	var we := WorldEnvironment.new()
	_aria.background_mode = Environment.BG_COLOR
	_aria.background_color = Color(0.62, 0.74, 0.86)
	_aria.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_aria.ambient_light_color = Color(0.62, 0.66, 0.74)
	_aria.ambient_light_energy = 0.5
	_aria.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = _aria
	add_child(we)
	Eventi.dentro_fuori.connect(func(d: bool) -> void:
		_dentro.visible = d
		_fuori.visible = not d
		_aria.ambient_light_color = Color(0.7, 0.58, 0.46) if d else Color(0.62, 0.66, 0.74)
		_aria.background_color = Color(0.07, 0.05, 0.035) if d else Color(0.62, 0.74, 0.86))
	add_child((load("res://camera/camera.tscn") as PackedScene).instantiate())
	add_child((load("res://nonna/nonna.tscn") as PackedScene).instantiate())
	Gioco.nonna.set_process(false)
	Gioco.camera.set_process(false)
	if Avvio.parametro("giro") != "1":
		Gioco.nonna.giro(false)
	if Avvio.parametro("prova") != "":
		add_child((load("res://prove/regista.gd") as GDScript).new())
	await get_tree().process_frame
	Eventi.mondo_pronto.emit()


## fa avanzare nonna e camera di «s» secondi
func avanti(s: float) -> void:
	for i in maxi(1, roundi(s * 30.0)):
		Gioco.nonna.passo_mondo(1.0 / 30.0)
		Gioco.camera.passo_camera(1.0 / 30.0)


## lascia scorrere il tempo da sé (per guardare il velo e le fusioni)
func vivo(si: bool) -> void:
	_vivo = si


func _process(dt: float) -> void:
	if _vivo:
		avanti(minf(dt, 0.1))


func stato() -> String:
	var n := Gioco.nonna
	return "%s %s cammino=%s clip=%s pos=%s dir=%.2f v=%.2f t=%.2f" % [n.luogo, n.atto, n.in_cammino, n._anim.corrente(), n.position.snappedf(0.01),
		n.rotation.y, n.velocita(), n._anim.voce().get("t", 0.0)]


## un clic vero del mouse sul petto della nonna (passa dalla coda degli eventi, come un dito)
func clicca_lei() -> Vector2:
	var p := Gioco.camera.unproject_position(Gioco.nonna.global_position + Vector3(0, 1.1, 0))
	for giu: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = giu
		e.position = get_tree().root.get_final_transform() * p
		e.global_position = e.position
		Input.parse_input_event(e)
	return p


func pannello(x: float, y: float, w: float, h: float) -> void:
	Gioco.camera.inquadra_libero(Rect2(x, y, w, h))


func vista() -> String:
	return "imbardata=%.2f alzo=%.2f zoom=%.2f fumetto=%s battuta=%s" % [Gioco.camera.imbardata, Gioco.camera.alzo, Gioco.camera.zoom,
		Gioco.camera.punto_fumetto().snappedf(1.0), Gioco.nonna.pagina_corrente()]


## avanza finché è arrivata; rende quanti secondi ci ha messo
func fino_all_arrivo() -> float:
	var s := 0.0
	while (Gioco.nonna.in_cammino or s < 1.0) and s < 90.0:
		avanti(1.0 / 30.0)
		s += 1.0 / 30.0
	return s
