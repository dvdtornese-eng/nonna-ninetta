class_name Pennuto
extends Bestia
## Galline, gallo e pulcini: razzolano e beccano, la gallina si scosta quando passa la nonna, i pulcini seguono la
## chioccia, di notte tutti si accovacciano al riparo. Il modello ha le sue clip: il passo va alla velocità vera.

const PASSO_CLIP := {&"gallina": 0.52, &"gallo": 0.56, &"pulcino": 0.2}  ## m/s a cui i piedi delle clip non scivolano
## dormendo il collo rientra fra le spalle (le ossa e quanto restano lunghe) e il becco va giù: accovacciati ma a
## testa alta parevano svegli
const COLLO := {&"gallina": {"Bone_018": 0.3, "Bone_017": 0.3, "Bone_016": 0.3}, &"gallo": {"testa": 0.45, "Backbone_002": 0.5},
	&"pulcino": {"testa": 0.6}}
const BECCO_GIU := {&"gallina": 0.55, &"gallo": 0.55, &"pulcino": 0.35}  ## rad
## di quanto scende il corpo accovacciandosi (m, alla misura 1): il gallo ha le gambe lunghe e restava in piedi
const SI_ABBASSA := {&"gallina": 0.14, &"gallo": 0.19, &"pulcino": 0.03}

var chioccia: Pennuto
var posto := Vector2.ZERO  ## del pulcino attorno alla chioccia
var riparo := Vector2.ZERO
var scala := 1.0

var _anim: AnimationPlayer
var _modello: Node3D
var _clip := ""
var _salto := 0.0
var _giro_base := 0.0
var _giu := 0.0
var zampette: Zampette  ## gallina e gallo: piedi piantati sopra la clip
var _sk: Skeleton3D
var _testa := -1
var _testa_riposo := Quaternion.IDENTITY
var _collo := {}  ## osso → quanto resta lungo nel sonno
var _incassata := false
var _guarda_t := 0.0
var _gira_testa := Vector2.ZERO  ## (di lato, piegata) voluti
var _testa_ora := Vector2.ZERO
var _pausa_accorri := 4.0
var _punto_accorri := Vector2.INF
var _dove_guarda := Vector2.INF


func prepara(che: StringName, modello: Node3D, s: float) -> void:
	specie = che
	scala = s
	_modello = modello
	_modello.scale = Vector3.ONE * s
	_giro_base = _modello.rotation.y
	add_child(_modello)
	_anim = _modello.find_child("AnimationPlayer", true, false)
	# la clip avanza a mano: subito dopo si posano le zampe e si gira la testa
	_anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_sk = _modello.find_children("*", "Skeleton3D", true, false)[0]
	_testa = _sk.find_bone("testa")
	_testa_riposo = _sk.get_bone_rest(_testa).basis.get_rotation_quaternion()
	for nome: String in COLLO[che]:
		var k := _sk.find_bone(nome)
		if k < 0:
			k = _sk.find_bone(nome.replace("_0", ".0"))
		if k >= 0:
			_collo[k] = COLLO[che][nome]
	if che != &"pulcino":
		zampette = Zampette.new()
		zampette.prepara(self, _sk, che, s)
		zampette.andatura.quota = func(x: float, z: float) -> float: return _quota(x, z)
	for c in _anim.get_animation_list():
		_anim.get_animation(c).loop_mode = Animation.LOOP_LINEAR
	for m: MeshInstance3D in _modello.find_children("*", "MeshInstance3D", true, false):
		m.extra_cull_margin = 0.3
		if che == &"pulcino":
			m.visibility_range_end = 30.0  # da lontano è un punto: un disegno risparmiato
	vel_voluta = 0.35 * s if che != &"pulcino" else 0.2
	giro_max = 5.0


func riposa_piedi() -> void:
	if zampette:
		zampette.andatura.pronta = false


## Verso il becchime (o la nonna che si è fermata): arriva di corsa e si mette a becchettare lì attorno. Di notte no:
## chi sta rientrando non si lascia richiamare
func accorri(dove: Vector2) -> void:
	if calmo or recinto == null or fermo_per > 0.0 or stato == &"dorme" or Ambiente.notte_k > 0.5:
		return
	_punto_accorri = dove
	_pausa_accorri = 25.0
	var posto_suo := dove + Vector2.from_angle(float(get_index()) * 1.7) * (0.75 + 0.08 * (get_index() % 3))
	cambia(&"accorre", 6.0)
	vai(recinto.vicino(posto_suo), 0.8 * scala)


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
	if stato == &"accorre":
		cambia(&"becca", randf_range(3.0, 5.0))
		return
	_dove_guarda = Vector2.INF
	if chioccia:
		cambia(&"segue", randf_range(1.0, 3.0))
		return
	if Ambiente.notte_k > 0.5:
		if piano().distance_to(riparo) > 0.5 and not calmo:
			# di sera si affrettano: col passo di giorno a buio fatto erano ancora in giro per l'aia
			cambia(&"cammina", 0.5)
			vai(riparo, 0.8)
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
	if stato == &"dorme" or stato == &"becca" or stato == &"canta" or stato == &"tocco":
		fermati()


## Toccata, non scappa: salta arruffandosi (il pulcino fa una giravolta), ti guarda di lato e becca; il gallo si
## impettisce e canta
func reagisci() -> void:
	super()
	cambia(&"canta" if specie == &"gallo" else &"tocco", DURATA_TOCCO)
	if not calmo:
		_salto = 0.55


func _scena(dt: float) -> void:
	var t := da_tocco()
	# il gallo si mette di tre quarti, per la coda
	var di_lato := 0.8 if specie == &"gallo" else 0.0
	var verso := guarda_chi - global_position
	volgi_a(global_position + verso.rotated(Vector3.UP, di_lato), dt, 0.2)
	rotation.y = _yaw
	var a := angolo_verso(guarda_chi, 1.1)
	var arruffa := t < 0.6 or (t > 0.9 and t < 1.6) or (t > 3.3 and t < 4.0)
	_modello.rotation.z = sin(t * 34.0) * (0.3 if t < 0.6 else 0.16) if arruffa and not calmo else 0.0
	var gonfio := 1.0 + ((0.3 if t < 0.6 else 0.12) if arruffa else 0.0)
	if specie == &"pulcino" and not calmo:
		_modello.rotation.y = _giro_base + TAU * smoothstep(0.0, 0.5, t)
	_modello.scale = _modello.scale.lerp(Vector3(gonfio, 1.0 + (gonfio - 1.0) * 0.5, gonfio) * scala, 1.0 - exp(-10.0 * dt))
	if t > 1.7 and t - dt <= 1.7 and not calmo and specie != &"gallo":  # il gallo canta: fermo sulle zampe
		_salto = 0.55
	_gira_testa = Vector2(a, 0.0)
	if specie == &"gallo":
		stato = &"canta" if (t < 2.6 or (t > 4.1 and t < 5.6)) else &"tocco"
	else:
		# testa di lato, di qua e di là, poi torna a beccare
		if t > 2.3 and t < 4.6:
			_gira_testa = Vector2(a, 0.55 if fmod(t, 1.5) < 0.75 else -0.55)
		stato = &"becca" if t > 4.8 else &"tocco"

func anima(dt: float) -> void:
	var d := distanza_nonna()
	_pausa_accorri = maxf(0.0, _pausa_accorri - dt)
	if fermo_per > 0.0:
		_scena(dt)
	elif stato != &"tocco":
		_modello.rotation.z = 0.0
		_modello.rotation.y = _giro_base
		_modello.scale = Vector3.ONE * scala
	# la nonna si ferma: accorrono; lei passa: si scostano di corsa
	if chioccia == null and fermo_per <= 0.0 and _pausa_accorri <= 0.0 and nonna_ferma_da > 1.2 and d > 1.1 and d < 4.5 and stato != &"dorme" and stato != &"scappa":
		var n := dov_e_la_nonna()
		accorri(Vector2(n.x, n.z))
	if stato == &"accorre" and not in_cammino():
		cambia(&"becca", randf_range(3.0, 5.0))
	if _punto_accorri != Vector2.INF and not in_cammino() and fermo_per <= 0.0:
		guarda_verso(_punto_accorri, dt, 0.3)
		rotation.y = _yaw
		if stato != &"becca" and stato != &"ferma":
			_punto_accorri = Vector2.INF
	if chioccia == null and fermo_per <= 0.0 and d < 1.0 and nonna_ferma_da < 0.4 and stato != &"scappa" and not calmo:
		var n := dov_e_la_nonna()
		var via := piano() + (piano() - Vector2(n.x, n.z)).normalized() * 1.6
		if nonna_va.length() > 0.2:  # lei cammina: si scappa di lato, non davanti ai suoi piedi
			var lato := nonna_va.normalized().orthogonal()
			var qui := Vector2(n.x, n.z)
			if (piano() - qui).dot(lato) < 0.0:
				lato = -lato
			if meglio_di_la(qui, lato):
				lato = -lato
			via = piano() + lato * 1.5
		cambia(&"scappa", 1.5)
		vai(recinto.vicino(via), 1.0)
	if chioccia and fermo_per <= 0.0:
		_segui()
	if _salto > 0.0:
		_salto -= dt
	_giu = move_toward(_giu, 1.0 if stato == &"dorme" else 0.0, dt * 1.5)
	# accovacciata: il corpo scende fino a coprire le zampe; il saltino quando la si tocca
	_modello.position.y = -_giu * SI_ABBASSA[specie] * (1.0 if specie == &"pulcino" else scala) + maxf(0.0, sin(PI * clampf(_salto / 0.55, 0.0, 1.0))) * (0.2 if specie == &"pulcino" else 0.36)
	_modello.rotation.x = move_toward(_modello.rotation.x, -0.38 if stato == &"canta" else (-0.12 * sin(_t * 18.0) * clampf(_salto * 4.0, 0.0, 1.0)), dt * 2.0)
	_sk.set_bone_pose_rotation(_testa, _testa_riposo)  # la clip non sempre la riscrive
	if velocita > 0.03:
		suona("cammina", clampf(velocita / (PASSO_CLIP[specie] * scala), 0.4, 2.6), 0.15)
	elif stato == &"dorme":
		suona("ferma", 0.25, 0.4)
	elif stato == &"becca":
		suona("becca", 1.0)
	else:
		suona("ferma", 1.0)
	_anim.advance(dt)
	# accovacciata o a mezz'aria le zampe stanno col corpo
	if zampette:
		if _giu > 0.02 or _salto > 0.0:
			zampette.andatura.pronta = false
		else:
			zampette.posa(dt, global_transform)
	_incassa()
	_occhiate(dt)


## Lei arriva quasi dritta e da quella parte c'è un'altra bestia: scappandoci contro restava incastrato fra quella e
## la gonna
func meglio_di_la(lei: Vector2, lato: Vector2) -> bool:
	return absf((piano() - lei).dot(lato)) < 0.15 and _ingombrato(piano() + lato * 0.6) and not _ingombrato(piano() - lato * 0.6)


func _ingombrato(p: Vector2) -> bool:
	var tutti := get_tree().get_first_node_in_group(&"animali")
	for o: Bestia in (tutti.bestie if tutti else []):
		if o != self and o.recinto and o.piano().distance_to(p) < Ingombro.raggio(o) + Ingombro.raggio(self) + 0.35:
			return true
	return false


## La testa fra le spalle di chi dorme, quanto è giù
func _incassa() -> void:
	if _giu <= 0.0 and not _incassata:
		return
	_incassata = _giu > 0.0
	for k: int in _collo:
		_sk.set_bone_pose_position(k, _sk.get_bone_rest(k).origin * lerpf(1.0, _collo[k], _giu))


## Mai statue: scatti di testa di lato, come fanno le galline; se la nonna è vicina la guardano
func _occhiate(dt: float) -> void:
	if fermo_per <= 0.0:
		_guarda_t -= dt
		if stato == &"dorme" or stato == &"becca" or calmo:
			_gira_testa = Vector2.ZERO
		elif _guarda_t <= 0.0:
			_guarda_t = randf_range(0.5, 2.2)
			var lei := dov_e_la_nonna()
			if distanza_nonna() < 3.0 and randf() < 0.7:
				_gira_testa = Vector2(angolo_verso(lei, 1.2), randf_range(-0.3, 0.3))
			else:
				_gira_testa = Vector2(randf_range(-0.9, 0.9), randf_range(-0.25, 0.25)) if randf() < 0.75 else Vector2.ZERO
	_testa_ora = _testa_ora.lerp(_gira_testa, 1.0 - exp(-14.0 * dt))
	if _testa_ora.length() < 0.01 and _giu <= 0.0:
		return
	var padre := _sk.get_bone_global_pose(_sk.get_bone_parent(_testa)).basis.orthonormalized()
	var testa := _sk.get_bone_global_pose(_testa).basis.orthonormalized()
	testa = Basis(Vector3.UP, _testa_ora.x) * Basis(Vector3.BACK, _testa_ora.y) * testa
	# il becco va giù attorno all'asse di traverso del corpo, comunque sia girato lo scheletro
	var traverso := (_sk.global_basis.orthonormalized().inverse() * _modello.global_basis.orthonormalized()) * Vector3.RIGHT
	testa = Basis(traverso.normalized(), BECCO_GIU[specie] * _giu) * testa
	_sk.set_bone_pose_rotation(_testa, (padre.inverse() * testa).get_rotation_quaternion())


## Il pulcino sta al suo posto dietro la chioccia; corre se resta indietro, becca quando lei becca, sotto di lei di notte
## Dove dorme il pulcino: accanto alla chioccia, non dentro (due ai fianchi e il terzo dietro)
func accanto(c: Pennuto) -> Vector2:
	var lato := signf(posto.x)
	var q := Vector2(lato * 0.15, -0.04) if lato != 0.0 else Vector2(0.0, -0.25)
	return c.piano() + q.rotated(-c.rotation.y)


func _segui() -> void:
	var c := chioccia
	var dove := accanto(c) if c.stato == &"dorme" else c.piano() + posto.rotated(-c.rotation.y)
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
