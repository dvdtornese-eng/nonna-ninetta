extends Node3D
## Banco di prova di animali ed effetti: il terreno grezzo e le case (senza gli altri reparti), un sole che segue
## `Ambiente`, la camera e il regista delle prove. Uso: animali/prova.sh MISURA 'PASSI' [--ora=…]

@export var con_animali := true
@export var con_effetti := false

var _sole := DirectionalLight3D.new()
var _amb := Environment.new()
var _fuori := Node3D.new()
var _dentro := Node3D.new()


func _ready() -> void:
	get_window().content_scale_factor = Preferenze.densita
	add_child(_fuori)
	_dentro.position.y = Quote.INTERNI_Y
	_dentro.visible = false
	add_child(_dentro)
	Eventi.dentro_fuori.connect(func(d: bool) -> void:
		_dentro.visible = d
		_fuori.visible = not d
		_sole.visible = not d)
	var w := WorldEnvironment.new()
	_amb.background_mode = Environment.BG_COLOR
	_amb.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_amb.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_amb.fog_enabled = true
	_amb.fog_density = 0.004
	w.environment = _amb
	add_child(w)
	_sole.shadow_enabled = true
	_sole.directional_shadow_max_distance = 40.0
	add_child(_sole)
	var senza := Avvio.parametro("senza").split(",")
	for nome: String in ["terreno", "muri", "masseria-edifici", "pozzo"]:
		var s := "-leggera" if Preferenze.leggera() and nome != "pozzo" else ""
		_fuori.add_child((load("res://modelli/%s%s.glb" % [nome, s]) as PackedScene).instantiate())
	# finché il suolo di «terra» non c'è, il terreno grezzo sarebbe bianco: una terra rossa tinta unita
	var suolo := StandardMaterial3D.new()
	suolo.albedo_color = Color(0.56, 0.42, 0.28)
	suolo.roughness = 1.0
	for m: MeshInstance3D in _fuori.get_child(0).find_children("*", "MeshInstance3D", true, false):
		m.material_override = suolo
	_dentro.add_child((load("res://modelli/interni.glb") as PackedScene).instantiate())
	var fuoco := OmniLight3D.new()
	fuoco.light_color = Color(1.0, 0.6, 0.3)
	fuoco.position = Vector3(0.1, 0.9, -1.8)
	fuoco.omni_range = 7.0
	fuoco.light_energy = 1.6
	_dentro.add_child(fuoco)
	var cam := (load("res://camera/camera.tscn") as PackedScene).instantiate() as Camera3D
	add_child(cam)
	cam.current = true
	cam.fov = 40.0
	cam.look_at_from_position(Vector3(8, 2, 6), Vector3(6, 0.4, 0))
	var nonna := (load("res://nonna/nonna.tscn") as PackedScene).instantiate() as Node3D
	nonna.position = Vector3(-60, 0, 0)
	add_child(nonna)
	if con_animali and not senza.has("animali"):
		add_child((load("res://animali/animali.tscn") as PackedScene).instantiate())
	if con_effetti and not senza.has("effetti"):
		add_child((load("res://effetti/effetti.tscn") as PackedScene).instantiate())
	_luce()
	if Avvio.parametro("prova") != "":
		add_child((load("res://prove/regista.gd") as GDScript).new())
	await get_tree().process_frame
	Eventi.mondo_pronto.emit()


func _process(_d: float) -> void:
	_luce()


func _luce() -> void:
	var g := Ambiente.giorno_k
	var c := Ambiente.crepuscolo_k
	var sole := Color(1.0, 0.94, 0.85).lerp(Color(1.0, 0.6, 0.35), c)
	var giorno := Ambiente.alto > 0.0
	_sole.look_at_from_position(Ambiente.sole_dir if giorno else Ambiente.luna_dir, Vector3.ZERO)
	_sole.light_color = sole if giorno else Color(0.55, 0.68, 1.0)
	_sole.light_energy = lerpf(0.0, 1.15, clampf(Ambiente.alto * 4.0, 0.0, 1.0)) if giorno else 0.22
	_amb.background_color = Color(0.05, 0.07, 0.15).lerp(Color(0.55, 0.72, 0.9), g).lerp(Color(0.85, 0.55, 0.45), c * 0.5)
	_amb.ambient_light_color = Color(0.25, 0.3, 0.5).lerp(Color(0.68, 0.74, 0.88), g)
	_amb.ambient_light_energy = lerpf(0.55, 0.65, g)
	_amb.fog_light_color = _amb.background_color
	if _dentro.visible:
		_amb.ambient_light_color = Color(0.5, 0.42, 0.36)
		_amb.ambient_light_energy = 0.6


## Per il regista: {"chiama":["ProvaEffetti","prova_gesto",["farina",0.5,-199.1,0.3]]}
func prova_gesto(nome: String, x: float, y: float, z: float) -> void:
	Eventi.gesto.emit(StringName(nome), Vector3(x, y, z))


func prova_passo(x: float, z: float) -> void:
	Eventi.passo_nonna.emit(Vector3(x, Quote.altezza(x, z), z), false)


func prova_casa(si: bool) -> void:
	Eventi.dentro_fuori.emit(si)


## Per le foto degli animali: la camera a «lontano» metri dalla bestia, «giro» radianti dal suo muso
func inquadra(specie: String, lontano: float = 2.0, alto: float = 0.8, giro: float = 0.7, quale: int = 0) -> void:
	var b: Bestia = _bestia(specie, quale)
	var centro := b.global_position + Vector3.UP * b.altezza_corpo() * 0.8
	var da := centro + Vector3(sin(b.rotation.y + giro), 0.0, cos(b.rotation.y + giro)) * lontano + Vector3.UP * alto
	Gioco.camera.fissa(true, da, centro, 40.0)


func tocca_bestia(specie: String, quale: int = 0) -> void:
	_bestia(specie, quale).reagisci()


## Il disegno senza scheda grafica va a pochi fotogrammi: il tempo degli animali si porta avanti a passi fissi
func avanti(secondi: float) -> void:
	var a := get_tree().get_first_node_in_group(&"animali")
	for i in int(secondi * 30.0):
		a.passo(1.0 / 30.0)


func _bestia(specie: String, quale: int) -> Bestia:
	var trovate: Array = get_tree().get_first_node_in_group(&"animali").bestie.filter(func(x: Bestia) -> bool: return x.specie == StringName(specie))
	return trovate[quale]


## La nonna ferma in un punto dell'aia, per le foto delle reazioni
func metti_nonna(x: float, z: float, yaw: float = 0.0) -> void:
	var n := Gioco.nonna
	n.set_process(false)
	n.position = Vector3(x, Quote.altezza(x, z), z)
	n.rotation.y = yaw
