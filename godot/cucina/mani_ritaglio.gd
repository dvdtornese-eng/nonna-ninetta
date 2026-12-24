extends RefCounted
## Il ritaglio delle mani dal modello della nonna (lo usa mani_nonna.gd): vertici di mano, avambraccio e risvolto,
## con ossa e pesi. Si fa a fette, da riprendere dov'era.

const MANICA := 0.15  ## metri di braccio tenuti oltre il gomito: il risvolto della manica
const MARGINE := 0.06  ## i vertici fin qui oltre il taglio si riportano sul taglio
const TRATTO_DA := 0.04  ## la stoffa da ripetere comincia qui, oltre il gomito
const TRATTO := 0.072  ## ogni ripetizione si sposta di tanto verso la spalla
const RIPETI := 5
const DITA := ["Thumb", "Index", "Middle", "Ring", "Pinky"]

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

func apri(da: Node, modello: String) -> bool:
	# la nonna in scena ha già il modello in memoria; senza (scena di prova) lo si apre
	var scena: Node = null
	var k: Skeleton3D = null
	if da != null:
		var trovati := da.find_children("*", "Skeleton3D", true, false)
		if not trovati.is_empty():
			k = trovati[0]
	if k == null:
		scena = (load(modello) as PackedScene).instantiate()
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
