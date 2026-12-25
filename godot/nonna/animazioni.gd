extends RefCounted
## Il miscelatore delle clip della nonna. Le legge dalle Animation del modello e scrive da sé ossa e oggetti, così:
## le fusioni si possono interrompere a metà senza scatti (ogni clip nuova sfuma sopra il miscuglio di prima), il tempo
## di ogni clip si comanda (camminata al passo della velocità, giri a tempo, prove) e il saluto si somma come strato
## solo sulle ossa che muove davvero. Dopo di lui passano sguardo e piedi, senza accumuli: le pose si riscrivono.

const T_POS := 0
const T_ROT := 1
const T_SCALA := 2
## clip che si ripetono; le altre si fermano sull'ultimo istante
const UNA_VOLTA := [&"GiraS45", &"GiraS90", &"GiraS135", &"GiraD45", &"GiraD90", &"GiraD135", &"Gira180", &"SalutoD", &"SalutoS", &"SalutoT", &"Cenno", &"Serve",
	&"PausaGrembiule", &"PausaCiocca", &"PausaReni", &"PausaFianco", &"PausaMento", &"PausaAnnusa"]

var scheletro: Skeleton3D
var clip: Dictionary = {}  ## StringName → Animation
## {nome, t, vel, quota 0..1, fusione s, cicli}: dal più vecchio al più nuovo
var pila: Array[Dictionary] = []
## strati sopra la pila: {nome, t, peso 0..1, alto = solo dalla vita in su: le gambe restano alla pila}
var strati: Array[Dictionary] = []

var _tracce: Array[Dictionary] = []


func prepara(modello: Node3D, sk: Skeleton3D) -> void:
	scheletro = sk
	var ap: AnimationPlayer = modello.find_child("AnimationPlayer", true, false)
	var radice: Node = ap.get_node(ap.root_node)
	var per_chiave := {}
	for nome: String in ap.get_animation_list():
		var a := ap.get_animation(nome)
		clip[StringName(nome)] = a
		for i in a.get_track_count():
			var tipo := -1
			match a.track_get_type(i):
				Animation.TYPE_POSITION_3D: tipo = T_POS
				Animation.TYPE_ROTATION_3D: tipo = T_ROT
				Animation.TYPE_SCALE_3D: tipo = T_SCALA
			if tipo < 0:
				continue
			var via := a.track_get_path(i)
			var chiave := "%s#%d" % [via, tipo]
			if not per_chiave.has(chiave):
				var t := {"tipo": tipo, "osso": -1, "nodo": null, "idx": {}, "mossa": {}, "nome": String(via), "gambe": false}
				if via.get_subname_count() > 0:
					t.osso = sk.find_bone(via.get_subname(0))
					t.gambe = _di_gamba(String(via.get_subname(0)))
					var r := sk.get_bone_rest(t.osso)
					t.riposo = r.origin if tipo == T_POS else (r.basis.get_rotation_quaternion() if tipo == T_ROT else r.basis.get_scale())
				else:
					var n: Node3D = radice.get_node(via)
					t.nodo = n
					t.riposo = n.position if tipo == T_POS else (n.quaternion if tipo == T_ROT else n.scale)
				per_chiave[chiave] = t
				_tracce.append(t)
			per_chiave[chiave].idx[StringName(nome)] = i
	ap.queue_free()
	# quali tracce una clip muove davvero (costante e uguale al riposo = non sua)
	for t: Dictionary in _tracce:
		for nome: StringName in t.idx:
			var a: Animation = clip[nome]
			var i: int = t.idx[nome]
			var mossa := false
			for k in a.track_get_key_count(i):
				if not _uguali(a.track_get_key_value(i, k), t.riposo):
					mossa = true
					break
			t.mossa[nome] = mossa


## bacino, cosce, stinchi e piedi: ciò che la porta a spasso
static func _di_gamba(osso: String) -> bool:
	return ["Hips", "Leg", "Foot", "Toe"].any(func(parte: String) -> bool: return osso.contains(parte))


func _uguali(a: Variant, b: Variant) -> bool:
	if a is Quaternion:
		return absf((a as Quaternion).dot(b)) > 0.99999
	return (a as Vector3).distance_to(b) < 1e-4


func durata(nome: StringName) -> float:
	return (clip[nome] as Animation).length if clip.has(nome) else 0.0


## Nome della clip in primo piano (l'ultima chiesta)
func corrente() -> StringName:
	return &"" if pila.is_empty() else pila[-1].nome


## Quanto pesa adesso una clip nel miscuglio (0..1)
func peso(nome: StringName) -> float:
	var w := 0.0
	for i in pila.size():
		var q: float = pila[i].quota
		var sua := 1.0 if pila[i].nome == nome else 0.0
		w = sua if i == 0 else lerpf(w, sua, q * q * (3.0 - 2.0 * q))
	return w


func voce() -> Dictionary:
	return {} if pila.is_empty() else pila[-1]


## Passa a «nome» sfumando in «fusione» secondi (0 = subito)
func suona(nome: StringName, fusione: float) -> void:
	if not clip.has(nome) or corrente() == nome:
		return
	var v := {"nome": nome, "t": 0.0, "vel": 1.0, "quota": 0.0 if fusione > 0.0 and not pila.is_empty() else 1.0, "fusione": fusione, "cicli": 0}
	if v.quota >= 1.0:
		pila.clear()
	elif pila.size() >= 4:  # non accumulare: la più vecchia ormai pesa pochissimo
		pila.pop_front()
	pila.append(v)


func avanza(dt: float) -> void:
	var primo := 0
	for i in pila.size():
		var v: Dictionary = pila[i]
		var d := durata(v.nome)
		v.t += dt * float(v.vel)
		if v.nome in UNA_VOLTA:
			v.t = minf(v.t, d)
		elif v.t >= d or v.t < 0.0:  # sotto zero: il gesto torna indietro
			v.t = fposmod(v.t, d)
			v.cicli += 1
		if v.quota < 1.0:
			v.quota = minf(1.0, float(v.quota) + dt / float(v.fusione))
		if v.quota >= 1.0:
			primo = i
	while primo > 0:
		pila.pop_front()
		primo -= 1


## La clip in primo piano ricomincia da capo, sfumando dalla posa di adesso
func ricomincia(fusione: float) -> void:
	if pila.is_empty():
		return
	var nome: StringName = pila[-1].nome
	pila.append({"nome": nome, "t": 0.0, "vel": 1.0, "quota": 0.0, "fusione": fusione, "cicli": 0})


## Ferma tutto su un istante (prove)
func ferma_su(nome: StringName, t: float) -> void:
	if not clip.has(nome):
		return
	pila.clear()
	strati.clear()
	pila.append({"nome": nome, "t": clampf(t, 0.0, durata(nome)), "vel": 0.0, "quota": 1.0, "fusione": 0.0, "cicli": 0})


func _leggi(t: Dictionary, nome: StringName, tempo: float) -> Variant:
	if not t.idx.has(nome):
		return t.riposo
	var a: Animation = clip[nome]
	match t.tipo:
		T_POS: return a.position_track_interpolate(t.idx[nome], tempo)
		T_ROT: return a.rotation_track_interpolate(t.idx[nome], tempo)
	return a.scale_track_interpolate(t.idx[nome], tempo)


func applica() -> void:
	if pila.is_empty():
		return
	for t: Dictionary in _tracce:
		var tipo: int = t.tipo
		var v: Variant = null
		for p: Dictionary in pila:
			var w: Variant = _leggi(t, p.nome, p.t)
			if v == null:
				v = w
			else:
				var q: float = p.quota
				q = q * q * (3.0 - 2.0 * q)
				v = (v as Quaternion).slerp(w, q) if tipo == T_ROT else (v as Vector3).lerp(w, q)
		for s: Dictionary in strati:
			if s.peso <= 0.001 or not t.mossa.get(s.nome, false) or (t.gambe and s.get("alto", false)):
				continue
			var w: Variant = _leggi(t, s.nome, s.t)
			v = (v as Quaternion).slerp(w, s.peso) if tipo == T_ROT else (v as Vector3).lerp(w, s.peso)
		if t.osso >= 0:
			match tipo:
				T_POS: scheletro.set_bone_pose_position(t.osso, v)
				T_ROT: scheletro.set_bone_pose_rotation(t.osso, v)
				T_SCALA: scheletro.set_bone_pose_scale(t.osso, v)
		else:
			var n: Node3D = t.nodo
			match tipo:
				T_POS: n.position = v
				T_ROT: n.quaternion = v
				T_SCALA: n.scale = v
