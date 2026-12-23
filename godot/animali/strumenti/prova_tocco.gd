extends Node
## Solo per le prove col regista: un clic VERO (InputEvent nella coda, come il mouse di chi gioca) su un animale, e che
## cosa è successo. Si usa con {"mostra":"res://animali/strumenti/prova_tocco.tscn"} e poi
## {"chiama":["Principale/ProvaTocco","mira",["cane",0,4.0]]}, ["…","clic",["cane",0]], ["…","chi"].


func _bestia(quale: String, n: int) -> Bestia:
	var tutte: Array = get_tree().get_first_node_in_group(&"animali").get("bestie")
	var scelte := tutte.filter(func(b: Bestia) -> bool: return b.specie == StringName(quale) and b.is_visible_in_tree())
	return scelte[n] if n < scelte.size() else null


## la camera ferma a «lontano» metri dall'animale, di tre quarti
func mira(quale: String, n: int = 0, lontano: float = 4.0, alto: float = 1.4, giro: float = 0.8) -> String:
	var b := _bestia(quale, n)
	if b == null:
		return "non c'è " + quale
	var centro := b.global_position + Vector3.UP * b.altezza_corpo() * 0.6
	var da := centro + Vector3(sin(b.rotation.y + giro), 0.0, cos(b.rotation.y + giro)) * lontano + Vector3.UP * alto
	Gioco.camera.fissa(true, da, centro, 40.0)
	return "%s a %s" % [quale, b.global_position.snappedf(0.01)]


## un clic vero nel punto dello schermo dove si vede l'animale; «alza» sposta il bersaglio (m sopra i piedi)
func clic(quale: String, n: int = 0, alza: float = -1.0, avanti: float = 0.0) -> String:
	var b := _bestia(quale, n)
	if b == null:
		return "non c'è " + quale
	var su := alza if alza >= 0.0 else b.altezza_corpo() * 0.7
	var punto := b.global_position + Vector3.UP * su + b.global_basis.z * avanti
	var p := Gioco.camera.unproject_position(punto)
	for giu: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = giu
		e.position = get_tree().root.get_final_transform() * p
		e.global_position = e.position
		Input.parse_input_event(e)
	return "clic su %s in %s, schermo %s di %s" % [quale, punto.snappedf(0.01), p.snappedf(1.0), get_viewport().get_visible_rect().size]


## gli animali si muovono solo con «avanti»: senza scheda grafica i fotogrammi sono pochi e le foto non sarebbero
## confrontabili
func ferma() -> void:
	get_tree().get_first_node_in_group(&"animali").set_process(false)


func avanti(secondi: float) -> void:
	var a := get_tree().get_first_node_in_group(&"animali")
	for i in roundi(secondi * 30.0):
		a.call(&"passo", 1.0 / 30.0)


## chi ha risposto e che cosa sta facendo
func chi() -> String:
	var a := get_tree().get_first_node_in_group(&"animali")
	var t: Bestia = a.get("toccato")
	return "nessuno" if t == null else "%s %s, resta %.1f s" % [t.specie, t.stato, t.fermo_per]
