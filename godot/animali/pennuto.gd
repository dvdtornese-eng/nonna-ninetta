class_name Pennuto
extends Bestia
## Galline, gallo e pulcini: razzolano e beccano, la gallina si scosta quando passa la nonna, i pulcini seguono la
## chioccia, di notte tutti si accovacciano al riparo. Il modello ha le sue clip: il passo va alla velocità vera.

const PASSO_CLIP := {&"gallina": 0.52, &"gallo": 0.56, &"pulcino": 0.2}  ## m/s a cui i piedi delle clip non scivolano

var chioccia: Pennuto
var posto := Vector2.ZERO  ## del pulcino attorno alla chioccia
var riparo := Vector2.ZERO
var scala := 1.0

var _anim: AnimationPlayer
var _modello: Node3D
var _clip := ""
var _salto := 0.0
var _torna := Vector2.INF  ## dove stava prima di scappare da un tocco
var _giu := 0.0


func prepara(che: StringName, modello: Node3D, s: float) -> void:
	specie = che
	scala = s
	_modello = modello
	_modello.scale = Vector3.ONE * s
	add_child(_modello)
	_anim = _modello.find_child("AnimationPlayer", true, false)
	for c in _anim.get_animation_list():
		_anim.get_animation(c).loop_mode = Animation.LOOP_LINEAR
	for m: MeshInstance3D in _modello.find_children("*", "MeshInstance3D", true, false):
		m.extra_cull_margin = 0.3
		if che == &"pulcino":
			m.visibility_range_end = 30.0  # da lontano è un punto: un disegno risparmiato
	vel_voluta = 0.35 * s if che != &"pulcino" else 0.2
	giro_max = 5.0


func altezza_corpo() -> float:
	return 0.08 if specie == &"pulcino" else 0.3


func suona(nome: String, velocita_clip: float = 1.0, sfuma: float = 0.25) -> void:
	_anim.speed_scale = velocita_clip
	if _clip == nome:
		return
	_clip = nome
	_anim.play("%s_%s" % [specie, nome], sfuma)
	_anim.seek(randf() * _anim.current_animation_length, false)


## Subito giù (all'avvio di notte)
func accovaccia() -> void:
	_giu = 1.0
	anima(0.0)


func scegli() -> void:
	if chioccia:
		cambia(&"segue", randf_range(1.0, 3.0))
		return
	if _torna != Vector2.INF and Ambiente.notte_k <= 0.5 and not calmo:
		cambia(&"cammina", 0.5)
		vai(_torna, 0.45 * scala)
		_torna = Vector2.INF
		return
	if Ambiente.notte_k > 0.5:
		if piano().distance_to(riparo) > 0.5 and not calmo:
			cambia(&"cammina", 0.5)
			vai(riparo, 0.4)
		else:
			cambia(&"dorme", randf_range(15.0, 30.0))
		return
	var r := randf()
	if r < 0.45 and not calmo:
		cambia(&"cammina", 0.3)
		vel_voluta = 0.35 * scala
		vai(recinto.a_caso(piano(), 1.6, 0.3))
	elif r < 0.85:
		cambia(&"becca", randf_range(1.5, 4.5))
	else:
		cambia(&"ferma", randf_range(1.0, 3.0))


func entra() -> void:
	if stato == &"dorme" or stato == &"becca" or stato == &"canta":
		fermati()


func reagisci() -> void:
	super()
	_salto = 0.55
	if specie == &"gallo" and not calmo:
		cambia(&"canta", 2.2)  # lui non scappa: si impettisce e canta
	elif chioccia == null and not calmo:
		_torna = piano()
		cambia(&"scappa", 1.2)
		var via := piano() + Vector2.from_angle(randf() * TAU) * 1.5
		vai(recinto.a_caso(via, 1.0, 0.0), 1.1)


func anima(dt: float) -> void:
	# la nonna passa: la gallina si scosta di corsa
	var d := distanza_nonna()
	if chioccia == null and d < 1.1 and stato != &"scappa" and not calmo:
		var n := dov_e_la_nonna()
		var via := piano() + (piano() - Vector2(n.x, n.z)).normalized() * 1.6
		cambia(&"scappa", 1.5)
		vai(recinto.vicino(via), 1.0)
	if chioccia:
		_segui()
	if _salto > 0.0:
		_salto -= dt
	_giu = move_toward(_giu, 1.0 if stato == &"dorme" else 0.0, dt * 1.5)
	# accovacciata: il corpo scende fino a coprire le zampe; il saltino quando la si tocca
	_modello.position.y = -_giu * (0.03 if specie == &"pulcino" else 0.11 * scala) + maxf(0.0, sin(PI * clampf(_salto / 0.55, 0.0, 1.0))) * (0.1 if specie == &"pulcino" else 0.28)
	_modello.rotation.x = move_toward(_modello.rotation.x, -0.38 if stato == &"canta" else (-0.12 * sin(_t * 18.0) * clampf(_salto * 4.0, 0.0, 1.0)), dt * 2.0)
	if velocita > 0.03:
		suona("cammina", clampf(velocita / (PASSO_CLIP[specie] * scala), 0.4, 2.6), 0.15)
	elif stato == &"dorme":
		suona("ferma", 0.25, 0.4)
	elif stato == &"becca":
		suona("becca", 1.0)
	else:
		suona("ferma", 1.0)


## Il pulcino sta al suo posto dietro la chioccia; corre se resta indietro, becca quando lei becca, sotto di lei di notte
func _segui() -> void:
	var c := chioccia
	var dove := c.piano() + posto.rotated(-c.rotation.y) * (0.35 if c.stato == &"dorme" else 1.0)
	var d := dove.distance_to(piano())
	if d > (0.06 if c.stato == &"dorme" else 0.18):
		if not in_cammino() or fmod(_t, 0.4) < 0.034:
			vai(dove, clampf(d * 1.6, 0.14, 0.7))
	elif not in_cammino():
		if c.stato == &"dorme":
			stato = &"dorme"
		elif c.stato == &"becca" or fmod(_t + posto.x * 7.0, 5.0) < 2.0:
			stato = &"becca"
		else:
			stato = &"ferma"
	if stato == &"dorme" and c.stato != &"dorme":
		stato = &"segue"
