extends Node3D
## Banco di prova del reparto terra: sole, cielo e nebbia semplici finché non c'è il reparto cielo.
## Uso: mondo/terra/prova.sh 390x844 scatti.json [--qualita=leggera --stagione=autunno --tempo=pioggia --densita=2]
## scatti.json: [{"cam":[x,y,z],"mira":[x,y,z],"fov":50,"ora":0.42,"foto":"/tmp/a.png","ambiente":["estate","sereno",""]}]

@onready var sole: DirectionalLight3D = %Sole
@onready var camera: Camera3D = %Camera
var _env: Environment
var _cielo: ProceduralSkyMaterial


func _ready() -> void:
	Ambiente.fermo = true
	Ambiente.imposta(&"estate", &"sereno", &"")
	get_window().content_scale_factor = Preferenze.densita
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED if Preferenze.leggera() or Avvio.parametro("msaa") == "0" else Viewport.MSAA_4X
	_env = %Mondo.environment
	_cielo = _env.sky.sky_material
	add_child((load("res://mondo/terra/terra.tscn") as PackedScene).instantiate())
	# un piano piatto al posto del mare, solo per vedere la linea di costa
	var mare := MeshInstance3D.new()
	var piano := PlaneMesh.new()
	piano.size = Vector2(1800, 870)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.05, 0.3, 0.36)
	m.roughness = 0.25
	piano.material = m
	mare.mesh = piano
	mare.position = Vector3(0, Quote.MARE_Y, Quote.COSTA_Z - 1.0 + 435.0)
	add_child(mare)
	var file := Avvio.parametro("scatti")
	if file == "":
		camera.look_at_from_position(Vector3(30, 25, 35), Vector3(4, 0, -12))
		return
	await _scatta(JSON.parse_string(FileAccess.get_file_as_string(file)))
	get_tree().quit()


func _process(_delta: float) -> void:
	var alto := Ambiente.alto
	var g := Ambiente.giorno_k
	var cr := Ambiente.crepuscolo_k
	var notte := Ambiente.notte_k
	var dir := Ambiente.sole_dir if alto > -0.06 else Ambiente.luna_dir
	sole.look_at_from_position(dir * 10.0, Vector3.ZERO)
	var colore := Color(1.0, 0.95, 0.86).lerp(Color(1.0, 0.62, 0.32), cr)
	sole.light_color = colore.lerp(Color(0.5, 0.62, 0.9), notte)
	sole.light_energy = lerpf(0.95 * smoothstep(-0.05, 0.2, alto), 0.22, notte)
	var zenit := Color(0.02, 0.035, 0.09).lerp(Color(0.2, 0.42, 0.78), g)
	var oriz := Color(0.06, 0.09, 0.17).lerp(Color(0.66, 0.76, 0.86), g).lerp(Color(0.98, 0.6, 0.38), cr * 0.8)
	if Ambiente.tempo != &"sereno":
		sole.light_energy *= 0.35
		zenit = zenit.lerp(Color(0.32, 0.36, 0.42) * maxf(g, 0.15), 0.85)
		oriz = oriz.lerp(Color(0.55, 0.58, 0.62) * maxf(g, 0.15), 0.85)
	_cielo.sky_top_color = zenit
	_cielo.sky_horizon_color = oriz
	_cielo.ground_horizon_color = oriz
	_cielo.ground_bottom_color = oriz * 0.6
	_env.ambient_light_color = Color(0.1, 0.14, 0.27).lerp(Color(0.56, 0.66, 0.84), g).lerp(Color(0.62, 0.5, 0.58), cr * 0.6)
	_env.fog_light_color = oriz


func _scatta(scatti: Array) -> void:
	for s: Dictionary in scatti:
		if s.has("ambiente"):
			Ambiente.imposta(StringName(s.ambiente[0]), StringName(s.ambiente[1]), StringName(s.ambiente[2]))
			get_node("Terra").set("_bagnato", 0.99 if s.ambiente[1] == "pioggia" else 0.01)
		Ambiente.imposta_ora(float(s.get("ora", 0.42)))
		camera.fov = float(s.get("fov", 50))
		camera.look_at_from_position(_v(s.cam), _v(s.mira))
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(s.foto)
		print("FOTO ", s.foto, " tri=", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
			" chiamate=", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			" texMB=", snappedf(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0, 0.1))


func _v(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])
