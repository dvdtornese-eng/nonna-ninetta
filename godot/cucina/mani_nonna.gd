extends RefCounted
## Le mani della nonna nei gesti: ritagliate dal suo modello (stessa pelle, stesse maniche rimboccate), messe in
## posa una volta sola muovendo le dita e tenute come maglie ferme: due disegni e circa 5 mila triangoli.
## La maglia ha il polso in origine, le dita verso -Z e il dorso verso +Y; il pollice della destra sta a -X.

const MODELLO := "res://modelli/nonna-ninetta.glb"
const SCALA := 0.979  ## quella della nonna nel mondo
const MANICA := 0.15  ## metri di braccio tenuti oltre il gomito: il risvolto della manica
const MARGINE := 0.06  ## i vertici fin qui oltre il taglio si riportano sul taglio
const TRATTO_DA := 0.04  ## la stoffa da ripetere comincia qui, oltre il gomito
const TRATTO := 0.072  ## ogni ripetizione si sposta di tanto verso la spalla
const RIPETI := 3
const DITA := ["Thumb", "Index", "Middle", "Ring", "Pinky"]

## Le pose: per dito [piega alle tre nocche, apertura] in gradi; `pollice` in più lo porta davanti al palmo.
const POSE := {
	&"piatta": {"Index": [6, 8, 5, -2], "Middle": [8, 10, 6, 0], "Ring": [10, 12, 6, 2], "Pinky": [13, 12, 8, 5], "Thumb": [2, 8, 8, -6], "pollice": 0},
	&"conca": {"Index": [14, 20, 12, -3], "Middle": [18, 24, 14, 0], "Ring": [22, 27, 16, 3], "Pinky": [27, 30, 18, 8], "Thumb": [4, 10, 10, -4], "pollice": 8},
	&"presa": {"Index": [58, 72, 46, 0], "Middle": [66, 80, 52, 0], "Ring": [70, 82, 54, 0], "Pinky": [72, 82, 54, 1], "Thumb": [14, 30, 36, 0], "pollice": 34},
	&"pizzico": {"Index": [34, 40, 26, 0], "Middle": [52, 70, 46, 0], "Ring": [62, 76, 48, 1], "Pinky": [66, 78, 50, 3], "Thumb": [8, 18, 22, 0], "pollice": 36},
	&"artiglio": {"Index": [20, 78, 62, 0], "Middle": [24, 84, 66, 0], "Ring": [28, 82, 62, 0], "Pinky": [34, 76, 56, 2], "Thumb": [10, 36, 30, 0], "pollice": 20},
}

const FETTA := 1500  ## vertici guardati prima di controllare l'orologio

static var _pezzi: Dictionary = {}  ## per lato: il ritaglio in posa di riposo
static var _lavoro: Ritaglio
static var _maglie: Dictionary = {}  ## "lato posa polso" → [maglia, punti]
static var _materiale: Material


## Il modello c'è? (senza, i gesti restano senza mani: meglio niente che mani brutte)
static func ci_sono() -> bool:
	return ResourceLoader.exists(MODELLO)


## Una mano in posa. `lato` +1 destra, -1 sinistra; `polso` = gradi di cui l'avambraccio sale dietro la mano
static func nuova(lato: int, posa: StringName, polso: int = 8) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = "ManoDestra" if lato > 0 else "ManoSinistra"
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vesti(m, lato, posa, polso)
	return m


## Cambia posa a una mano già in scena
static func vesti(m: MeshInstance3D, lato: int, posa: StringName, polso: int = 8) -> void:
	var fatta := _fatta(lato, posa, polso)
	if fatta.is_empty():
		return
	m.mesh = fatta[0]
	m.material_override = _materiale
	m.set_meta(&"punti", fatta[1])


## Un punto notevole della mano (coordinate sue): &"presa" (dentro il pugno), &"pizzico" (fra pollice e indice),
## &"palmo" (sotto il palmo), &"punta" (cima del medio), &"sotto" (il punto più basso)
static func punto(m: MeshInstance3D, nome: StringName) -> Vector3:
	return (m.get_meta(&"punti", {}) as Dictionary).get(nome, Vector3.ZERO)


## Mette la mano in modo che il suo punto `nome` cada in `dove` (coordinate del padre), con la base data
static func porta(m: MeshInstance3D, nome: StringName, dove: Vector3, base: Basis) -> void:
	m.transform = Transform3D(base, dove - base * punto(m, nome))


## La base di una mano che arriva da chi guarda: girata di `giro` (verso l'interno), dita in giù di `china`,
## rollata di `rollio` attorno alle dita (positivo: il pollice si alza)
static func base_mano(lato: int, giro: float, china: float = 0.0, rollio: float = 0.0) -> Basis:
	var b := Basis(Vector3.UP, deg_to_rad(giro * lato))
	b = b * Basis(Vector3.RIGHT, -deg_to_rad(china))
	return b * Basis(Vector3.BACK, -deg_to_rad(rollio * lato))


## Prepara in anticipo una posa (chiamato da `scalda`, dopo il ritaglio): vero quando è pronta
static func scalda_posa(lato: int, posa: StringName, polso: int = 8) -> bool:
	_fatta(lato, posa, polso)
	return true


## Legge il modello una volta sola, per tutte e due le mani: i vertici di mano, avambraccio e risvolto, con le
## loro ossa e pesi. A fette di `tempo_us` (lo fa `scalda` in ozio): vero quando è pronto.
## `da`: la nonna in scena, che ha già il modello in memoria; senza, lo si apre.
static func ritaglio_a_fette(tempo_us: int, da: Node = null) -> bool:
	if not _pezzi.is_empty():
		return true
	var inizio := Time.get_ticks_usec()
	if _lavoro == null:
		_lavoro = Ritaglio.new()
		if not _lavoro.apri(da):
			_lavoro = null
			_pezzi = {1: {}, -1: {}}
			return true
		if Time.get_ticks_usec() - inizio >= tempo_us:
			return false
	while _lavoro.avanti(FETTA):
		if Time.get_ticks_usec() - inizio >= tempo_us:
			return false
	_pezzi = _lavoro.chiudi()
	_materiale = _lavoro.pelle_mat
	_lavoro = null
	return true


## Il lavoro del ritaglio, da riprendere dov'era
class Ritaglio:
	var a: Array
	var vertici: PackedVector3Array
	var pesi: PackedFloat32Array
	var quali: PackedInt32Array
	var per := 4
	var legame: Array[Transform3D] = []
	var legame_osso := PackedInt32Array()
	var riposo := {}
	var pelle_mat: Material
	var lati := {}  ## per lato: ossa, vertici scelti, dove sono finiti
	var v := 0

	func apri(da: Node) -> bool:
		# la nonna in scena ha già il modello in memoria; senza (scena di prova) lo si apre
		var scena: Node = null
		var k: Skeleton3D = null
		if da != null:
			var trovati := da.find_children("*", "Skeleton3D", true, false)
			if not trovati.is_empty():
				k = trovati[0]
		if k == null:
			scena = (load(MODELLO) as PackedScene).instantiate()
			k = scena.find_children("*", "Skeleton3D", true, false)[0]
		var maglia: MeshInstance3D = null
		for n: MeshInstance3D in k.find_children("*", "MeshInstance3D", true, false):
			if n.skin and (maglia == null or n.mesh.get_aabb().get_volume() > maglia.mesh.get_aabb().get_volume()):
				maglia = n
		var trovata := maglia != null
		if trovata:
			_leggi(k, maglia)
		if scena != null:
			scena.free()
		return trovata

	func _leggi(k: Skeleton3D, maglia: MeshInstance3D) -> void:
		for i in k.get_bone_count():
			riposo[i] = k.get_bone_global_rest(i)
		# ogni legame della pelle → osso dello scheletro e trasformazione a riposo
		var pelle := maglia.skin
		for b in pelle.get_bind_count():
			var i := pelle.get_bind_bone(b)
			if i < 0:
				i = k.find_bone(pelle.get_bind_name(b))
			legame_osso.append(i)
			legame.append((riposo[i] as Transform3D) * pelle.get_bind_pose(b))
		a = maglia.mesh.surface_get_arrays(0)
		pelle_mat = maglia.mesh.surface_get_material(0)
		vertici = a[Mesh.ARRAY_VERTEX]
		pesi = a[Mesh.ARRAY_WEIGHTS]
		quali = a[Mesh.ARRAY_BONES]
		per = pesi.size() / maxi(1, vertici.size())
		for lato: int in [1, -1]:
			var parte := "Right" if lato > 0 else "Left"
			var osso := func(nome: String) -> int: return k.find_bone("mixamorig_%s%s" % [parte, nome])
			var ossa := {"braccio": osso.call("Arm"), "avambraccio": osso.call("ForeArm"), "mano": osso.call("Hand")}
			for dito: String in DITA:
				for i in range(1, 5):
					ossa[dito + str(i)] = osso.call("Hand%s%d" % [dito, i])
			var tenute := {}
			for nome: String in ossa:
				tenute[ossa[nome]] = true
			var gomito: Vector3 = (riposo[ossa.avambraccio] as Transform3D).origin
			var nuovo := PackedInt32Array()
			nuovo.resize(vertici.size())
			nuovo.fill(-1)
			lati[lato] = {"nomi": ossa, "tenute": tenute, "gomito": gomito, "nuovo": nuovo, "scelti": PackedInt32Array(),
				"verso": (gomito - (riposo[ossa.braccio] as Transform3D).origin).normalized(), "tagliati": {}}

	## Guarda i prossimi `quanti` vertici: falso quando sono finiti
	func avanti(quanti: int) -> bool:
		var fine := mini(vertici.size(), v + quanti)
		while v < fine:
			for lato: int in lati:
				_guarda(lati[lato])
			v += 1
		return v < vertici.size()

	func _guarda(l: Dictionary) -> void:
		var tenute: Dictionary = l.tenute
		var braccio: int = l.nomi.braccio
		var somma := 0.0
		var sul_braccio := 0.0
		for j in per:
			var p := pesi[v * per + j]
			if p <= 0.0:
				continue
			var i := legame_osso[quali[v * per + j]]
			if tenute.has(i):
				somma += p
				if i == braccio:
					sul_braccio += p
		if somma < 0.55:
			return
		# quanto il vertice sta oltre il taglio della manica (lungo il braccio, verso la spalla)
		var oltre := 0.0
		var q := vertici[v]
		if sul_braccio > 0.3:
			var m := legame[quali[v * per]]
			oltre = -MANICA - ((m * q) - (l.gomito as Vector3)).dot(l.verso)
			if oltre > MARGINE:
				return
			if oltre > 0.0:
				# appena oltre: si riporta sul piano del taglio, e l'orlo viene dritto invece che a denti
				l.tagliati[v] = q + (m.basis.inverse() * (l.verso as Vector3)) * oltre
		var scelti: PackedInt32Array = l.scelti
		l.nuovo[v] = scelti.size()
		scelti.append(v)
		l.scelti = scelti

	func chiudi() -> Dictionary:
		var normali: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var tangenti: PackedFloat32Array = a[Mesh.ARRAY_TANGENT]
		var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
		var tutti: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var fatti := {}
		for lato: int in lati:
			var l: Dictionary = lati[lato]
			var nuovo: PackedInt32Array = l.nuovo
			var indici := PackedInt32Array()
			for t in range(0, tutti.size(), 3):
				var i0 := nuovo[tutti[t]]
				if i0 < 0:
					continue
				var i1 := nuovo[tutti[t + 1]]
				var i2 := nuovo[tutti[t + 2]]
				if i1 >= 0 and i2 >= 0:
					indici.append(i0)
					indici.append(i1)
					indici.append(i2)
			var d := {"v": PackedVector3Array(), "n": PackedVector3Array(), "t": PackedFloat32Array(), "uv": PackedVector2Array(),
				"ossa": PackedInt32Array(), "pesi": PackedFloat32Array(), "per": per, "indici": indici, "legame": legame,
				"legame_osso": legame_osso, "riposo": riposo, "nomi": l.nomi}
			for i: int in l.scelti:
				_copia_vertice(d, l.tagliati.get(i, vertici[i]), i, normali, uv, tangenti)
			_allunga(d, l)
			fatti[lato] = d
		return fatti

	func _copia_vertice(d: Dictionary, dove: Vector3, i: int, normali: PackedVector3Array, uv: PackedVector2Array, tangenti: PackedFloat32Array) -> void:
		d.v.append(dove)
		d.n.append(normali[i])
		d.uv.append(uv[i])
		for j in 4:
			d.t.append(tangenti[i * 4 + j])
		for j in per:
			d.ossa.append(quali[i * per + j])
			d.pesi.append(pesi[i * per + j])

	## La manica tagliata a metà braccio finiva in vista: il tratto di stoffa sopra il risvolto si ripete
	## verso la spalla finché esce dallo schermo
	func _allunga(d: Dictionary, l: Dictionary) -> void:
		var verso: Vector3 = l.verso
		var gomito: Vector3 = l.gomito
		var scelti: PackedInt32Array = l.scelti
		var indici: PackedInt32Array = d.indici
		var lungo := PackedFloat32Array()  # quanto ogni vertice sta oltre il gomito, verso la spalla
		for i in scelti.size():
			var m := legame[quali[scelti[i] * per]]
			lungo.append(-((m * (d.v[i] as Vector3)) - gomito).dot(verso))
		var stoffa := PackedInt32Array()
		for t in range(0, indici.size(), 3):
			if minf(lungo[indici[t]], minf(lungo[indici[t + 1]], lungo[indici[t + 2]])) > TRATTO_DA:
				stoffa.append_array([indici[t], indici[t + 1], indici[t + 2]])
		for giro in range(1, RIPETI + 1):
			var nuovo := {}
			for i in stoffa:
				if not nuovo.has(i):
					nuovo[i] = d.v.size()
					var m := legame[quali[scelti[i] * per]]
					d.v.append((d.v[i] as Vector3) - (m.basis.inverse() * verso) * TRATTO * giro)
					d.n.append(d.n[i])
					d.uv.append(d.uv[i])
					for j in 4:
						d.t.append(d.t[i * 4 + j])
					for j in per:
						d.ossa.append(d.ossa[i * per + j])
						d.pesi.append(d.pesi[i * per + j])
				indici.append(nuovo[i])
		d.indici = indici


## Il telaio della mano a riposo: polso in origine, dita verso -Z, dorso verso +Y
static func _telaio(lato: int, d: Dictionary) -> Transform3D:
	var r: Dictionary = d.riposo
	var o: Dictionary = d.nomi
	var polso: Vector3 = (r[o.mano] as Transform3D).origin
	var indice: Vector3 = (r[o.Index1] as Transform3D).origin - polso
	var mignolo: Vector3 = (r[o.Pinky1] as Transform3D).origin - polso
	var palmo := indice.cross(mignolo).normalized() * lato
	var z := -((r[o.Middle1] as Transform3D).origin - polso).normalized()
	var y := (-palmo - z * z.dot(-palmo)).normalized()
	return Transform3D(Basis(y.cross(z), y, z), polso)


## Le ossa piegate: per ogni osso lo spostamento rigido rispetto al riposo
static func _piega(lato: int, d: Dictionary, posa: Dictionary, polso_gradi: int) -> Dictionary:
	var r: Dictionary = d.riposo
	var o: Dictionary = d.nomi
	var t := _telaio(lato, d)
	var spostati := {}
	# l'avambraccio sale dietro la mano (la mano resta ferma, è il braccio che si alza)
	var su := _attorno(t.origin, t.basis.x, deg_to_rad(-polso_gradi))
	spostati[o.avambraccio] = su
	spostati[o.braccio] = su
	spostati[o.mano] = Transform3D.IDENTITY
	var palmo := -t.basis.y
	var medio: Vector3 = (r[o.Middle1] as Transform3D).origin
	for dito: String in DITA:
		var angoli: Array = posa[dito]
		var fin_qui := Transform3D.IDENTITY
		for i in range(1, 4):
			var qui: Vector3 = (r[o[dito + str(i)]] as Transform3D).origin
			var poi: Vector3 = (r[o[dito + str(i + 1)]] as Transform3D).origin
			var lungo := (poi - qui).normalized()
			var verso := palmo
			if dito == "Thumb":
				# il pollice chiude verso il centro del palmo, non solo in giù
				verso = (palmo * 0.6 + (medio - qui).normalized() * 0.8).normalized()
			var mossa := _attorno(qui, lungo.cross(verso).normalized(), deg_to_rad(float(angoli[i - 1])))
			if i == 1:
				if dito == "Thumb":
					mossa = _attorno(qui, (-t.basis.z).cross(palmo).normalized(), deg_to_rad(float(posa.pollice))) * mossa
				else:
					mossa = _attorno(qui, palmo, deg_to_rad(float(angoli[3]) * lato * -1.0)) * mossa
			fin_qui = fin_qui * mossa
			spostati[o[dito + str(i)]] = fin_qui
		spostati[o[dito + "4"]] = fin_qui
	return spostati


static func _attorno(centro: Vector3, asse: Vector3, angolo: float) -> Transform3D:
	var b := Basis(asse.normalized(), angolo)
	return Transform3D(b, centro - b * centro)


static func _fatta(lato: int, posa: StringName, polso: int) -> Array:
	var chiave := "%d %s %d" % [lato, posa, polso]
	if _maglie.has(chiave):
		return _maglie[chiave]
	var scena := Engine.get_main_loop() as SceneTree
	var gioco := scena.root.get_node_or_null(^"Gioco") if scena else null
	ritaglio_a_fette(1 << 40, gioco.get(&"nonna") if gioco else null)
	var d: Dictionary = _pezzi[lato]
	if d.is_empty():
		return []
	var mosse := _piega(lato, d, POSE[posa], polso)
	var t := _telaio(lato, d)
	var in_mano := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * SCALA), Vector3.ZERO) * t.affine_inverse()
	var finali: Array[Transform3D] = []
	for b in (d.legame as Array).size():
		var osso: int = d.legame_osso[b]
		var m: Transform3D = mosse.get(osso, Transform3D.IDENTITY)
		finali.append(in_mano * m * (d.legame[b] as Transform3D))
	var v: PackedVector3Array = d.v
	var n: PackedVector3Array = d.n
	var tg: PackedFloat32Array = d.t
	var ossa: PackedInt32Array = d.ossa
	var pesi: PackedFloat32Array = d.pesi
	var per: int = d.per
	var nv := PackedVector3Array()
	var nn := PackedVector3Array()
	var nt := PackedFloat32Array()
	nv.resize(v.size())
	nn.resize(v.size())
	nt.resize(v.size() * 4)
	for i in v.size():
		var p := Vector3.ZERO
		var q := Vector3.ZERO
		var u := Vector3.ZERO
		var somma := 0.0
		var tu := Vector3(tg[i * 4], tg[i * 4 + 1], tg[i * 4 + 2])
		for j in per:
			var w := pesi[i * per + j]
			if w <= 0.0:
				continue
			var m: Transform3D = finali[ossa[i * per + j]]
			p += (m * v[i]) * w
			q += (m.basis * n[i]) * w
			u += (m.basis * tu) * w
			somma += w
		nv[i] = p / somma
		nn[i] = q.normalized()
		u = u.normalized()
		nt[i * 4] = u.x
		nt[i * 4 + 1] = u.y
		nt[i * 4 + 2] = u.z
		nt[i * 4 + 3] = tg[i * 4 + 3]
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = nv
	arr[Mesh.ARRAY_NORMAL] = nn
	arr[Mesh.ARRAY_TANGENT] = nt
	arr[Mesh.ARRAY_TEX_UV] = d.uv
	arr[Mesh.ARRAY_INDEX] = d.indici
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var fatta := [mesh, _punti(lato, d, mosse, in_mano, mesh)]
	_maglie[chiave] = fatta
	return fatta


static func _punti(lato: int, d: Dictionary, mosse: Dictionary, in_mano: Transform3D, mesh: ArrayMesh) -> Dictionary:
	var r: Dictionary = d.riposo
	var o: Dictionary = d.nomi
	var dove := func(nome: String) -> Vector3:
		var osso: int = o[nome]
		return in_mano * ((mosse.get(osso, Transform3D.IDENTITY) as Transform3D) * (r[osso] as Transform3D).origin)
	var medio1: Vector3 = dove.call("Middle1")
	var pizzico: Vector3 = (dove.call("Index4") as Vector3).lerp(dove.call("Thumb4"), 0.5)
	return {
		&"palmo": Vector3(medio1.x * 0.5, -0.024, medio1.z * 0.8),
		&"presa": Vector3(medio1.x * 0.6, -0.032, medio1.z * 0.92),
		&"pizzico": pizzico,
		&"punta": dove.call("Middle4"),
		&"indice": dove.call("Index4"),
		&"sotto": Vector3(0, mesh.get_aabb().position.y, medio1.z),
	}
