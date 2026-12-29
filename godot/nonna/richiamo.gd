extends RefCounted
## La risposta che si vede anche da lontano quando ha le mani sul lavoro (il tocco, il timer): lascia un attimo con la
## mano che non tiene niente, la alza e saluta; il resto resta dov'è (la schiena china, l'altra mano sull'attrezzo).
## Prima, in quei momenti, faceva solo «sì» col capo: a 9 m, sul telefono, non si vedeva. La posa è quella delle clip
## SalutoS/SalutoD, ma il braccio è rimesso in piedi rispetto al corpo: da china, copiato com'è, finiva in avanti.
## Va applicato subito dopo le clip (prima di respiro, sguardo e piedi).

const CLIP: Array[StringName] = [&"SalutoS", &"SalutoD"]  ## sinistra, destra
const LATI := ["Left", "Right"]
const SALE_S := 0.4
const SCENDE_S := 0.45
const PRESA_M := 0.08  ## m dal polso: una cosa spostata dal suo posto più vicina di così è in quella mano
const SPOSTATA_M := 0.03  ## m: meno di tanto è ancora dove stava (il tavolo, la pentola)
const FUORI_DAL_VISO_M := 0.22  ## m: visto da chi gioca, il polso alzato sta almeno tanto discosto dal viso
const VISO_M := 0.08  ## m: il mezzo del viso, sopra l'osso della testa

var lato := -1  ## 0 sinistra, 1 destra, −1 = non sta salutando

var _sk: Skeleton3D
var _ossa: Array = [[], []]  ## per lato: indici delle ossa dalla spalla alle dita
var _braccio: Array[int] = [-1, -1]  ## l'osso alto del braccio
var _mano: Array[int] = [-1, -1]
var _testa := -1
var _catena: Array = [[], []]  ## dal bacino al braccio: serve a sapere come sta il braccio nella clip, col busto dritto
var _clip: Array = [null, null]
var _tracce: Array = [{}, {}]  ## osso → traccia di rotazione nella clip
var _cose: Array[Dictionary] = []  ## {n, posto}: gli oggetti che può avere in mano
var _saluto: RefCounted
var _mio: Dictionary = {}  ## il cenno che accompagna: se cambia o finisce, il braccio torna giù
var _t := 0.0
var _fine := 0.0


func prepara(sk: Skeleton3D, modello: Node3D, anim: RefCounted, saluto: RefCounted) -> void:
	_sk = sk
	_saluto = saluto
	_testa = sk.find_bone("mixamorig_Head")
	for n: MeshInstance3D in modello.find_children("og_*", "MeshInstance3D", true, false):
		_cose.append({"n": n, "posto": n.position})
	for i in 2:
		var spalla := sk.find_bone("mixamorig_%sShoulder" % LATI[i])
		_braccio[i] = sk.find_bone("mixamorig_%sArm" % LATI[i])
		_mano[i] = sk.find_bone("mixamorig_%sHand" % LATI[i])
		# in ordine di indice: un osso viene sempre dopo suo padre
		for b in sk.get_bone_count():
			var p := b
			while p >= 0 and p != spalla:
				p = sk.get_bone_parent(p)
			if p == spalla:
				_ossa[i].append(b)
		var c: int = _braccio[i]
		while c >= 0:
			_catena[i].push_front(c)
			c = sk.get_bone_parent(c)
		var a: Animation = anim.clip.get(CLIP[i])
		_clip[i] = a
		if not a:
			continue
		for t in a.get_track_count():
			var via := a.track_get_path(t)
			if a.track_get_type(t) == Animation.TYPE_ROTATION_3D and via.get_subname_count() > 0:
				_tracce[i][sk.find_bone(via.get_subname(0))] = t


## Ha in quella mano (0 sinistra, 1 destra) qualcosa che, lasciato, resterebbe per aria?
func impegnata(i: int) -> bool:
	var p := _sk.global_transform * _sk.get_bone_global_pose(_mano[i]).origin
	for c: Dictionary in _cose:
		var n: MeshInstance3D = c.n
		if not n.is_visible_in_tree() or n.position.distance_to(c.posto) < SPOSTATA_M:
			continue
		var scatola: AABB = n.global_transform * n.mesh.get_aabb()
		if p.distance_to(p.clamp(scatola.position, scatola.end)) < PRESA_M:
			return true
	return false


## Accompagna il saluto appena cominciato; «a_sinistra»: chi gioca è dalla parte della sua sinistra. Se quella mano
## tiene qualcosa usa l'altra; se sono impegnate tutte e due rende false e resta il cenno.
func comincia(cenno: Dictionary, a_sinistra: bool) -> bool:
	var primo := 0 if a_sinistra else 1
	for i: int in [primo, 1 - primo]:
		if _clip[i] and not impegnata(i):
			lato = i
			_mio = cenno
			_t = 0.0
			_fine = (_clip[i] as Animation).length
			cenno.dur = _fine  # il lavoro aspetta finché la mano è tornata
			return true
	return false


func attivo() -> bool:
	return lato >= 0


## La chiamano altrove o deve riprendere il lavoro: la mano torna giù svelta, e il cenno con lei
func lascia() -> void:
	if not attivo():
		return
	_fine = minf(_fine, _t + SCENDE_S)
	if is_same(_saluto.in_corso, _mio):
		_mio.dur = minf(float(_mio.dur), float(_mio.t) + SCENDE_S)


## quanto il braccio è su, da 0 a 1
func peso() -> float:
	if not attivo() or not is_same(_saluto.in_corso, _mio):
		return 0.0
	return smoothstep(0.0, SALE_S, _t) * smoothstep(0.0, SCENDE_S, _fine - _t)


func avanza(dt: float) -> void:
	if not attivo():
		return
	# un salto o un altro saluto hanno preso il posto del cenno: le ossa sono già state riscritte
	if not is_same(_saluto.in_corso, _mio):
		lato = -1
		return
	if _mio.base.is_empty():  # il cenno ha ridato il passo al lavoro («Fammi vedere»)
		lascia()
	_t += dt
	if _t >= _fine:
		lato = -1


## occhio: da dove guarda chi gioca, nel mondo
func applica(occhio: Vector3) -> void:
	var w := peso()
	if w <= 0.0:
		return
	for osso: int in _ossa[lato]:
		var meta := _nella_clip(osso)
		if osso == _braccio[lato]:
			var padre := _sk.get_bone_global_pose(_sk.get_bone_parent(osso)).basis.get_rotation_quaternion()
			var dritto := Quaternion.IDENTITY
			for c: int in _catena[lato]:
				dritto *= _nella_clip(c)
			meta = padre.inverse() * dritto
		_sk.set_bone_pose_rotation(osso, _sk.get_bone_pose_rotation(osso).slerp(meta.normalized(), w))
	_scosta(occhio, w)


## Con la schiena china e chi gioca di fianco, la mano alzata finiva davanti al viso: si porta più in là
func _scosta(occhio: Vector3, w: float) -> void:
	var unita := _sk.global_transform.basis.get_scale().x
	var viso := _sk.get_bone_global_pose(_testa).origin + Vector3.UP * (VISO_M / unita)
	var raggio := (viso - _sk.global_transform.affine_inverse() * occhio).normalized()
	var mano := _sk.get_bone_global_pose(_mano[lato]).origin
	var v := mano - viso
	var fianco := v - raggio * v.dot(raggio)  # quanto se ne discosta, visto da là
	var davanti := clampf((0.1 / unita - v.dot(raggio)) / (0.1 / unita), 0.0, 1.0)  # dietro la testa non copre
	var manca := (FUORI_DAL_VISO_M / unita - fianco.length()) * davanti
	if manca <= 0.0:
		return
	var braccio: int = _braccio[lato]
	var a := mano - _sk.get_bone_global_pose(braccio).origin
	var verso := (fianco.normalized() + Vector3.UP * 0.4).normalized()  # di lato e un poco in su
	var gira := Quaternion(a.normalized(), (a + verso * manca * w).normalized())
	var padre := _sk.get_bone_global_pose(_sk.get_bone_parent(braccio)).basis.get_rotation_quaternion()
	_sk.set_bone_pose_rotation(braccio, (padre.inverse() * gira * padre * _sk.get_bone_pose_rotation(braccio)).normalized())


func _nella_clip(osso: int) -> Quaternion:
	if _tracce[lato].has(osso):
		return (_clip[lato] as Animation).rotation_track_interpolate(_tracce[lato][osso], _t)
	return _sk.get_bone_rest(osso).basis.get_rotation_quaternion()
