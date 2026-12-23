extends Node
## Prova della casa da sola: camere fisse nei luoghi (le CAM del gioco di prima), con la nonna ferma sul posto.
## Uso: casa/strumenti/foto.sh 390x844 scatti.json [--densita=1 --qualita=leggera …]
## Un file di scatti è un elenco: {"foto":"/tmp/a.png","luogo":"tavola","ora":0.42,"tempo":"sereno","stagione":"inverno","taglio":true,
##   "da":[x,y,z],"a":[x,y,z],"fov":50,"nonna":"tavola","fuoco":1}  (da/a locali della casa)

var casa: Casa
var camera: CameraNonna
var nonna: Nonna


func _ready() -> void:
	var dentro := Node3D.new()
	dentro.position.y = Quote.INTERNI_Y
	add_child(dentro)
	Gioco.dentro = dentro
	camera = CameraNonna.new()
	camera.near = 0.08
	add_child(camera)
	camera.make_current()
	nonna = (load("res://nonna/nonna.tscn") as PackedScene).instantiate()
	add_child(nonna)
	# il modello fermo, solo per vedere le proporzioni e ciò che la copre
	var figura := (load("res://modelli/nonna-ninetta.glb") as PackedScene).instantiate()
	nonna.add_child(figura)
	for og: Node3D in figura.find_children("og_*", "Node3D", true, false):
		og.visible = false
	casa = (load("res://casa/casa.tscn") as PackedScene).instantiate()
	casa.a_rate = false  # le foto partono subito: la casa serve intera
	dentro.add_child(casa)
	nonna.dentro = true
	Eventi.dentro_fuori.emit(true)
	Ambiente.fermo = true
	get_window().content_scale_factor = Preferenze.densita
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED if Preferenze.leggera() else Viewport.MSAA_4X
	var scatti: Variant = JSON.parse_string(FileAccess.get_file_as_string(Avvio.parametro("scatti")))
	for s: Dictionary in scatti:
		await _scatta(s)
	get_tree().quit()


func _v(a: Array) -> Vector3:
	return casa.global_position + Vector3(a[0], a[1], a[2])


func _scatta(s: Dictionary) -> void:
	var luogo := StringName(s.get("luogo", "tavola"))
	Ambiente.imposta_ora(s.get("ora", 0.42))
	Ambiente.imposta(StringName(s.get("stagione", Ambiente.stagione)), StringName(s.get("tempo", "sereno")), &"")
	var t := casa.ancora(StringName(s.get("nonna", luogo)))
	nonna.global_transform = t
	nonna.visible = not s.get("senza_nonna", false)
	casa.taglio = s.get("taglio", true)
	casa.fuoco(&"focolare", s.get("fuoco", 1.0))
	var da := _v(s.da) if s.has("da") else casa.camera_di(luogo)
	var verso := _v(s.a) if s.has("a") else t.origin + Vector3(0, 1.05, 0)
	var misura := get_viewport().get_visible_rect().size
	camera.fov = s.get("fov", 56.0 if misura.x < misura.y else 44.0)
	camera.fissa(true, da, verso, camera.fov)  # ferma: sennò insegue la nonna e la foto esce da lontano (nera)
	for g: String in ["SPIANATOIA", "TAGLIERE", "panini", "ciotola", "tagliere", "pentola"]:
		casa.nascondi(StringName(g), false)
	if s.has("nascondi"):
		casa.nascondi(StringName(s.nascondi), true)
	if s.has("mani"):
		camera.global_transform = casa.camera_mani(StringName(s.mani))  # con la camera ferma non viene ripresa
		camera.fov = s.get("fov", 48.0)
	for i in int(s.get("fotogrammi", 5)):
		await get_tree().process_frame
	for c: CanvasLayer in find_children("*", "CanvasLayer", true, false):
		c.visible = false
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(s.foto)
	print("FOTO ", s.foto.get_file(), " chiamate=", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		" triangoli=", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		" immagini_mb=", snappedf(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0, 0.1),
		" stanze=", casa.stanze_visibili())
