extends Node3D
## Scena di prova del reparto verde: sole, cielo semplice, terreno grezzo e le piante. Fa le foto chieste da un elenco:
##   godot --path . res://mondo/verde/prova_verde.tscn -- --scatti=/tmp/scatti.json
## Ogni scatto: {"p":[x,y,z],"t":[x,y,z],"fov":50,"ora":0.42,"stagione":"estate","tempo":"sereno","aspetta":0.4,"foto":"/tmp/a.png","nome":"x"}

const SUOLO := """shader_type spatial;
global uniform float ora_giorno;
varying vec3 w;
float h(vec2 q){return fract(sin(dot(q,vec2(127.1,311.7)))*43758.5453);}
float vn(vec2 q){vec2 i=floor(q),f=fract(q);f=f*f*(3.0-2.0*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1)),f.x),f.y);}
void vertex(){w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){
	vec2 q=vec2(0.98*w.x+0.2*w.z,-0.2*w.x+0.98*w.z);
	float rk=floor(q.y/18.0);q.x+=mod(rk,2.0)*11.0+rk*3.7;
	vec2 ci=floor(q/vec2(26,18));
	float t=fract(fract(ci.x*0.1234+ci.y*0.3871+0.17)*(37.7+ci.x*1.3-ci.y*0.7));
	float n=vn(w.xz*0.7)*0.5+vn(w.xz*0.13)*0.5;
	vec3 terra=vec3(0.23,0.085,0.045),prato=vec3(0.13,0.14,0.055),secco=vec3(0.30,0.23,0.12);
	vec3 c=t<0.38?terra:(t<0.72?mix(prato,secco,0.4):mix(terra,prato,0.45));
	ALBEDO=c*(0.7+0.6*n);ROUGHNESS=1.0;SPECULAR=0.0;
}
"""

var _sole: DirectionalLight3D
var _amb: Environment
var _cielo: ProceduralSkyMaterial
var _cam: Camera3D


func _ready() -> void:
	var finestra := get_window()
	finestra.content_scale_factor = Preferenze.densita
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED if Preferenze.leggera() else Viewport.MSAA_4X
	_luce()
	_terreno()
	var prima := Time.get_ticks_msec()
	var verde: Node = (load("res://mondo/verde/verde.tscn") as PackedScene).instantiate()
	add_child(verde)
	print("MISURE montaggio %d ms" % (Time.get_ticks_msec() - prima))
	# per misurare quanto pesa ogni gruppo: --nascondi=unite,erba,Alberi  e --ombre=0
	for n: Node in verde.get_children():
		for pezzo in Avvio.parametro("nascondi").split(",", false):
			if str(n.name).begins_with(pezzo):
				(n as Node3D).visible = false
	if Avvio.parametro("ombre") == "0":
		_sole.shadow_enabled = false
	_cam = Camera3D.new()
	_cam.far = 900.0
	add_child(_cam)
	_cam.make_current()
	Ambiente.fermo = true
	_scatta()


func _luce() -> void:
	_sole = DirectionalLight3D.new()
	_sole.shadow_enabled = not Preferenze.leggera()
	_sole.directional_shadow_max_distance = 45.0
	_sole.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	_sole.shadow_blur = 1.4
	add_child(_sole)
	_cielo = ProceduralSkyMaterial.new()
	var sky := Sky.new()
	sky.sky_material = _cielo
	_amb = Environment.new()
	_amb.background_mode = Environment.BG_SKY
	_amb.sky = sky
	_amb.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_amb.tonemap_mode = Environment.TONE_MAPPER_AGX
	_amb.tonemap_exposure = 1.15
	_amb.fog_enabled = true
	_amb.fog_mode = Environment.FOG_MODE_DEPTH
	_amb.fog_depth_begin = 40.0
	_amb.fog_depth_end = 320.0
	_amb.fog_sky_affect = 0.15
	var w := WorldEnvironment.new()
	w.environment = _amb
	add_child(w)


func _ora() -> void:
	var g := Ambiente.giorno_k
	var c := Ambiente.crepuscolo_k
	var dir := Ambiente.sole_dir if Ambiente.alto > -0.05 else Ambiente.luna_dir
	_sole.look_at_from_position(Vector3.ZERO, -dir, Vector3.UP if absf(dir.y) < 0.99 else Vector3.RIGHT)
	_sole.light_color = Color(1.0, 0.94, 0.84).lerp(Color(1.0, 0.62, 0.34), c) if Ambiente.alto > -0.05 else Color(0.55, 0.66, 1.0)
	var nuvole := 0.45 if Ambiente.tempo != &"sereno" else 1.0
	_sole.light_energy = (0.25 + 1.55 * g) * nuvole if Ambiente.alto > -0.05 else 0.18
	_amb.ambient_light_color = Color(0.14, 0.18, 0.32).lerp(Color(0.62, 0.72, 0.92), g).lerp(Color(0.66, 0.56, 0.66), c * 0.6)
	_amb.ambient_light_energy = 0.35 + 0.55 * g
	var alto := Color(0.02, 0.04, 0.1).lerp(Color(0.25, 0.48, 0.82), g)
	var basso := Color(0.06, 0.08, 0.14).lerp(Color(0.72, 0.8, 0.88), g).lerp(Color(0.95, 0.66, 0.48), c * 0.7)
	_cielo.sky_top_color = alto
	_cielo.sky_horizon_color = basso
	_cielo.ground_horizon_color = basso
	_cielo.ground_bottom_color = basso.darkened(0.4)
	_amb.fog_light_color = basso


func _terreno() -> void:
	var sh := Shader.new()
	sh.code = SUOLO
	var mat := ShaderMaterial.new()
	mat.shader = sh
	var t: Node3D = (load("res://modelli/terreno.glb") as PackedScene).instantiate()
	for m: Node in t.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).material_override = mat
		(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(t)
	if Avvio.parametro("nascondi").contains("terreno"):
		t.visible = false
	var piano := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = Vector2(800, 440)
	piano.mesh = p
	piano.position = Vector3(0, -0.6, -185)
	piano.material_override = mat
	add_child(piano)
	var mare := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(900, 500)
	mare.mesh = pm
	mare.position = Vector3(0, Quote.MARE_Y, 260)
	var acqua := StandardMaterial3D.new()
	acqua.albedo_color = Color(0.04, 0.22, 0.3)
	acqua.roughness = 0.25
	mare.material_override = acqua
	add_child(mare)


func _scatta() -> void:
	var scatti: Array = JSON.parse_string(FileAccess.get_file_as_string(Avvio.parametro("scatti")))
	for s: Dictionary in scatti:
		if s.has("stagione") or s.has("tempo"):
			Ambiente.imposta(StringName(s.get("stagione", "estate")), StringName(s.get("tempo", "sereno")), &"")
		Ambiente.imposta_ora(s.get("ora", 0.42))
		_ora()
		_cam.fov = s.get("fov", 50.0)
		_cam.look_at_from_position(Vector3(s.p[0], s.p[1], s.p[2]), Vector3(s.t[0], s.t[1], s.t[2]))
		await get_tree().create_timer(s.get("aspetta", 0.5)).timeout
		for i in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		if s.has("foto"):
			get_viewport().get_texture().get_image().save_png(s.foto)
		print("MISURE %s chiamate=%d triangoli=%d oggetti=%d immagini_mb=%.1f fps=%.1f" % [s.get("nome", ""),
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0, Engine.get_frames_per_second()])
	get_tree().quit(0)
