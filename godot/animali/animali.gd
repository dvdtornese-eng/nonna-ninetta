extends Node3D
## Gli animali della masseria: asino, cane, gatti, galline, gallo, pulcini e le bestie in aria. Quelli all'aperto
## si spengono quando la nonna è in casa (e viceversa per il gatto del focolare).
## `tocca(pos_schermo)`: la camera chiede se sotto il dito c'è un animale; lui reagisce ed emette `Eventi.gesto`.

const GALLINE := Rect2(2.6, -3.9, 9.0, 7.6)
const RIPARO := Vector2(10.4, -3.2)  ## l'angolo accanto al portale dove passano la notte
## raggio (in punti dell'interfaccia) attorno all'animale sullo schermo che vale come tocco
const TOCCO_PUNTI := 34.0

var bestie: Array[Bestia] = []
var volanti: Node3D

@onready var _fuori: Node3D = %Fuori
@onready var _dentro: Node3D = %Dentro


func _ready() -> void:
	_dentro.position.y = Quote.INTERNI_Y
	_dentro.visible = false
	Eventi.dentro_fuori.connect(_dentro_fuori)
	Eventi.fase_cambiata.connect(_fase)
	Preferenze.cambiate.connect(_preferenze)
	seed(Ambiente.data.get("day", 1) * 31 + 7)
	_popola()
	randomize()
	_preferenze()
	_dentro_fuori(Gioco.nonna != null and Gioco.nonna.dentro)


func _popola() -> void:
	var leggera := Preferenze.leggera()
	var asino := Asino.new()
	_aggiungi(asino, _fuori)
	asino.prepara()
	var cane := Cane.new()
	_aggiungi(cane, _fuori)
	cane.prepara()
	# gatto nero in cima al muretto della vigna, gatto rosso davanti al focolare (coordinate della casa)
	var nero := Gatto.new()
	_aggiungi(nero, _fuori)
	nero.sopra = 1.45 - Quote.altezza(-3.9, 4.8)  # la cima delle pietre del muretto lì
	nero.position = Vector3(-3.9, 1.45, 4.8)
	nero.rotation.y = PI * 0.5
	nero._yaw = PI * 0.5
	nero.prepara(Color(0.2, 0.18, 0.17), Color(0.09, 0.08, 0.075), Color(0.36, 0.33, 0.3))
	var rosso := Gatto.new()
	rosso.nel_mondo = false
	_aggiungi(rosso, _dentro)
	rosso.position = Vector3(1.2, 0.0, -1.75)
	rosso.rotation.y = -0.9
	rosso._yaw = -0.9
	rosso.prepara(Color(0.82, 0.52, 0.2), Color(0.52, 0.24, 0.06), Color(0.93, 0.85, 0.72))

	var recinto := Recinto.new(GALLINE, 0.2)
	var piccoli := Recinto.new(GALLINE, 0.08)
	var manti := [[Color(0.93, 0.9, 0.82), Color(0.9, 0.87, 0.78)], [Color(0.62, 0.34, 0.16), Color(0.3, 0.15, 0.08)],
		[Color(0.83, 0.68, 0.46), Color(0.55, 0.38, 0.22)], [Color(0.26, 0.19, 0.16), Color(0.08, 0.09, 0.08)]]
	var posti := [Vector2(5.0, 0.2), Vector2(7.6, 2.0), Vector2(6.2, -2.2), Vector2(8.8, -0.8)]
	var galline: Array[Pennuto] = []
	for i in (3 if leggera else 4):
		var g := Pennuto.new()
		_aggiungi(g, _fuori)
		g.recinto = recinto
		g.prepara(&"gallina", Modelli.gallina(manti[i][0], manti[i][1]), 0.95 + i * 0.03)
		g.riparo = recinto.vicino(RIPARO + Vector2(-0.45 * i, 0.35 * (i % 2)))
		g.metti(posti[i].x, posti[i].y, randf() * TAU)
		g.scegli()
		galline.append(g)
	var gallo := Pennuto.new()
	_aggiungi(gallo, _fuori)
	gallo.recinto = recinto
	gallo.prepara(&"gallo", Modelli.scena("gallo"), 0.88)
	gallo.riparo = recinto.vicino(RIPARO + Vector2(0.4, -0.3))
	gallo.metti(8.0, 1.0, 2.2)
	gallo.scegli()
	for i in (3 if leggera else 5):
		var madre := galline[0] if i < 3 else galline[1]
		var p := Pennuto.new()
		_aggiungi(p, _fuori)
		p.recinto = piccoli
		p.chioccia = madre
		p.posto = Vector2((i % 3 - 1) * 0.2, -0.3 - 0.1 * (i % 2))
		p.prepara(&"pulcino", Modelli.scena("pulcino"), 1.0)
		var dove := madre.piano() + p.posto
		p.metti(dove.x, dove.y, madre.rotation.y)
		p.scegli()
	if Ambiente.notte_k > 0.5:
		_subito_notte()
	var tutte: Array = bestie.duplicate()
	for b in bestie:
		b.altri = tutte
	volanti = preload("res://animali/volanti.gd").new()
	_fuori.add_child(volanti)


## Chi apre il gioco di notte li trova già a dormire: le galline al riparo, il cane accucciato, l'asino fermo
func _subito_notte() -> void:
	for b in bestie:
		if b is Pennuto:
			var p := b as Pennuto
			var dove := p.riparo if p.chioccia == null else p.chioccia.piano() + p.posto * 0.35
			p.metti(dove.x, dove.y, p.rotation.y if p.chioccia == null else p.chioccia.rotation.y)
			p.cambia(&"dorme", randf_range(15.0, 30.0))
			p.accovaccia()
		elif b is Cane or b is Asino:
			b.scegli()
			for i in 50:
				b.anima(0.1)


func _aggiungi(b: Bestia, dove: Node3D) -> void:
	dove.add_child(b)
	bestie.append(b)


func _preferenze() -> void:
	for b in bestie:
		b.calmo = Preferenze.calmo()
		if b.calmo:
			b.fermati()


func _dentro_fuori(dentro: bool) -> void:
	_dentro.visible = dentro
	_fuori.visible = not dentro


func _fase(fase: StringName) -> void:
	for b in bestie:
		if b.specie == &"gallo" and fase == &"alba":
			b.cambia(&"canta", 2.5)
			Eventi.gesto.emit(&"gallo", b.global_position + Vector3.UP * 0.5)
		elif b.nel_mondo and not (b is Gatto) and not (b is Pennuto and (b as Pennuto).chioccia):
			# al calare della sera vanno al riparo subito, all'alba si rimettono in piedi
			b.fermati()
			b.scegli()


func _process(delta: float) -> void:
	passo(minf(delta, 0.05))


## Un passo di simulazione (le prove lo chiamano a ritmo fisso)
func passo(dt: float) -> void:
	for b in bestie:
		if b.is_visible_in_tree():
			b.aggiorna(dt)


## Il tocco di chi gioca, in punti dell'interfaccia: true se c'era un animale
func tocca(pos_schermo: Vector2) -> bool:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return false
	var meglio: Bestia = null
	var distanza := INF
	for b in bestie:
		if not b.is_visible_in_tree():
			continue
		var centro := b.global_position + Vector3.UP * b.altezza_corpo() * 0.7
		if cam.is_position_behind(centro):
			continue
		var p := cam.unproject_position(centro)
		var mezzo := cam.unproject_position(centro + cam.global_basis.x * maxf(0.15, b.altezza_corpo() * 0.6))
		var raggio := maxf(TOCCO_PUNTI, p.distance_to(mezzo))
		var d := p.distance_to(pos_schermo)
		if d < raggio and d / raggio < distanza:
			distanza = d / raggio
			meglio = b
	if meglio:
		meglio.reagisci()
	return meglio != null
