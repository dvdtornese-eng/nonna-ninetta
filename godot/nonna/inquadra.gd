extends Node
## Solo per le prove col regista: mette la camera ferma davanti alla nonna o a un luogo, dovunque sia.
## Si usa con {"mostra":"res://nonna/inquadra.tscn"} e poi {"chiama":["Principale/Inquadra","viso",[0.6,0.0]]}.

const Luoghi := preload("res://nonna/luoghi.gd")


func _davanti(t: Vector3, verso: float, dist: float, alto: float, campo: float) -> void:
	Gioco.camera.fissa(true, t + Vector3(sin(verso) * dist, alto, cos(verso) * dist), t, campo)


## primo piano; «gira» in radianti rispetto a dove guarda lei
func viso(dist: float, gira: float = 0.0, campo: float = 24.0) -> void:
	_davanti(Gioco.nonna.testa() + Vector3(0, 0.08, 0), Gioco.nonna.direzione() + gira, dist, 0.0, campo)


## lei e il suo lavoro, visti di fianco
func gesto(dist: float = 1.9, gira: float = 1.15, alto: float = 0.55, campo: float = 42.0) -> void:
	var f := Gioco.nonna.direzione()
	var t := Gioco.nonna.global_position + Vector3(sin(f) * 0.25, 1.0, cos(f) * 0.25)
	_davanti(t, f + gira, dist, alto, campo)


## il mobile di un luogo, anche quando lei è altrove
func posto(nome: String, dist: float = 1.8, gira: float = 0.7, alto: float = 0.8, campo: float = 45.0) -> void:
	var f: float = Luoghi.stazioni()[StringName(nome)].faccia
	var t: Vector3 = Luoghi.nodi()[StringName(nome)].p + Vector3(sin(f) * 0.5, 0.75, cos(f) * 0.5)
	_davanti(t, f + PI + gira, dist, alto, campo)


## dove cadono testa e bacino sullo schermo, in frazioni della parte libera (0,5 = al centro)
func dove() -> String:
	var c := Gioco.camera
	c.fissa(false)
	var libero: Rect2 = c.get("_libero")
	if not libero.has_area():
		libero = get_viewport().get_visible_rect()
	var t := c.unproject_position(Gioco.nonna.testa())
	var b := c.unproject_position(Gioco.nonna.global_position + Vector3(0, 0.9, 0))
	return "%s testa %.2f,%.2f busto %.2f,%.2f libero %s" % [Gioco.nonna.luogo, (t.x - libero.position.x) / libero.size.x,
		(t.y - libero.position.y) / libero.size.y, (b.x - libero.position.x) / libero.size.x, (b.y - libero.position.y) / libero.size.y, libero]


## i piedi visti di fianco, da vicino
func piedi(dist: float = 1.4, gira: float = 1.35, campo: float = 34.0) -> void:
	_davanti(Gioco.nonna.global_position + Vector3(0, 0.25, 0), Gioco.nonna.direzione() + gira, dist, 0.35, campo)


## un dito vero sull'animale (passa dalla coda degli eventi, come quello di chi gioca); «quale» = asino, cane, gatto…
func tocca_animale(quale: String, n: int = 0) -> String:
	var bestie: Array = get_tree().get_first_node_in_group(&"animali").get("bestie")
	var scelte := bestie.filter(func(b: Bestia) -> bool: return b.specie == StringName(quale) and b.is_visible_in_tree())
	if n >= scelte.size():
		return "non c'è " + quale
	var b: Bestia = scelte[n]
	var p := Gioco.camera.unproject_position(b.global_position + Vector3.UP * b.altezza_corpo() * 0.7)
	for giu: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = giu
		e.position = get_tree().root.get_final_transform() * p
		e.global_position = e.position
		Input.parse_input_event(e)
	return "%s a %s sullo schermo %s" % [quale, b.global_position.snappedf(0.01), p.snappedf(1.0)]


## apre il primo piano su un animale anche se non è sullo schermo (per le foto); il tocco vero è tocca_animale
func guarda_animale(quale: String, n: int = 0) -> String:
	var bestie: Array = get_tree().get_first_node_in_group(&"animali").get("bestie")
	var scelte := bestie.filter(func(b: Bestia) -> bool: return b.specie == StringName(quale) and b.is_visible_in_tree())
	if n >= scelte.size():
		return "non c'è " + quale
	Gioco.camera.set("_toccando", true)
	(scelte[n] as Bestia).reagisci()
	Gioco.camera.set("_toccando", false)
	# «call»: le funzioni del primo piano stanno in camera/, di un altro reparto
	return "%s %s camera %s" % [quale, Gioco.camera.call("guarda_animale"), Gioco.camera.global_position.snappedf(0.01)]


## manda avanti solo la camera di «s» secondi: senza scheda grafica i fotogrammi sono pochi e le sfumature lentissime
func passa(s: float, anche_lei: bool = false) -> void:
	for i in roundi(s * 30.0):
		if anche_lei:
			Gioco.nonna.passo_mondo(1.0 / 30.0)
		Gioco.camera.call("passo_camera", 1.0 / 30.0)


## un tocco in un punto, premuto e lasciato nello stesso fotogramma (con pochi fotogrammi il «tocca» del regista
## dura più di un tocco vero)
func tocca_punto(x: float, y: float) -> void:
	for giu: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = giu
		e.position = get_tree().root.get_final_transform() * Vector2(x, y)
		e.global_position = e.position
		Input.parse_input_event(e)
