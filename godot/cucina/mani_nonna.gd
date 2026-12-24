extends RefCounted
## Le mani della nonna nei gesti: ritagliate dal suo modello (stessa pelle, stesse maniche rimboccate), messe in
## posa una volta sola muovendo le dita e tenute come maglie ferme: due disegni e circa 5 mila triangoli.
## La maglia ha il polso in origine, le dita verso -Z e il dorso verso +Y; il pollice della destra sta a -X.

const MODELLO := "res://modelli/nonna-ninetta.glb"
const SCALA := 0.979  ## quella della nonna nel mondo
const DITA := ["Thumb", "Index", "Middle", "Ring", "Pinky"]
const Ritaglio := preload("res://cucina/mani_ritaglio.gd")

## Le pose: per dito [piega alle tre nocche, apertura] in gradi; `pollice` in più lo porta davanti al palmo.
const POSE := {
	&"piatta": {"Index": [6, 8, 5, -2], "Middle": [8, 10, 6, 0], "Ring": [10, 12, 6, 2], "Pinky": [13, 12, 8, 5], "Thumb": [2, 8, 8, -6], "pollice": 0},
	&"conca": {"Index": [14, 20, 12, -3], "Middle": [18, 24, 14, 0], "Ring": [22, 27, 16, 3], "Pinky": [27, 30, 18, 8], "Thumb": [4, 10, 10, -4], "pollice": 8},
	# la presa: le falangi stanno a 2,2 cm dall'asse del pugno, attorno a un manico di un paio di centimetri
	&"presa": {"Index": [34, 50, 52, 0], "Middle": [44, 48, 54, 0], "Ring": [46, 44, 50, 0], "Pinky": [42, 34, 40, 1], "Thumb": [10, 14, 26, 0], "pollice": 14},
	&"pizzico": {"Index": [34, 40, 26, 0], "Middle": [52, 70, 46, 0], "Ring": [62, 76, 48, 1], "Pinky": [66, 78, 50, 3], "Thumb": [8, 18, 22, 0], "pollice": 36},
	&"artiglio": {"Index": [20, 78, 62, 0], "Middle": [24, 84, 66, 0], "Ring": [28, 82, 62, 0], "Pinky": [34, 76, 56, 2], "Thumb": [10, 36, 30, 0], "pollice": 20},
}

## Quanto si chiudono in più le dita quando stringono, per posa: [gradi a ogni nocca, gradi del pollice].
## È la forma «stretta» della maglia: la mano in scena la sfuma da 0 (in posa) a 1 (stretta), e sotto zero si apre.
const STRETTA := {&"piatta": [13.0, 6.0], &"conca": [13.0, 7.0], &"presa": [6.0, 4.0], &"pizzico": [9.0, 7.0], &"artiglio": [9.0, 5.0]}

const PUGNO := Vector3(0, -0.026, 0.004)  ## dal mezzo delle nocche al centro del pugno chiuso
const LUCE_PROPRIA := 0.3  ## quanta della sua tinta rende da sola (lineare)
const FETTA := 1500  ## vertici guardati prima di controllare l'orologio

static var _pezzi: Dictionary = {}  ## per lato: il ritaglio in posa di riposo
static var _lavoro: Ritaglio
static var _maglie: Dictionary = {}  ## "lato posa polso" → [maglia, punti]
static var _mezze: Dictionary = {}  ## le maglie a metà: la posa è fatta, manca la stretta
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
	m.set_blend_shape_value(0, float(m.get_meta(&"stretta", 0.0)))
	m.set_meta(&"punti", fatta[1])


## Quanto stringono le dita: 0 in posa, 1 strette, negativo un poco aperte. Si tocca la maglia solo se cambia
static func stringi(m: MeshInstance3D, quanto: float) -> void:
	if absf(quanto - float(m.get_meta(&"stretta", 0.0))) < 0.004:
		return
	m.set_meta(&"stretta", quanto)
	m.set_blend_shape_value(0, quanto)


## Un punto notevole della mano (coordinate sue): &"presa" (dentro il pugno), &"pizzico" (fra pollice e indice),
## &"palmo" (sotto il palmo), &"punta" (cima del medio), &"sotto" (il punto più basso), &"asse" (il verso del pugno,
## dal mignolo al pollice)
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


## Prepara in anticipo una posa (chiamato da `scalda`, dopo il ritaglio), in due volte per non pesare su un
## fotogramma solo: prima la mano in posa, poi la sua stretta. Vero quando è pronta
static func scalda_posa(lato: int, posa: StringName, polso: int = 8) -> bool:
	var chiave := "%d %s %d" % [lato, posa, polso]
	if not _maglie.has(chiave) and not _mezze.has(chiave):
		_mezze[chiave] = _mezza(lato, posa, polso)
		return false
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
		if not _lavoro.apri(da, MODELLO):
			_lavoro = null
			_pezzi = {1: {}, -1: {}}
			return true
		if Time.get_ticks_usec() - inizio >= tempo_us:
			return false
	while _lavoro.avanti(FETTA):
		if Time.get_ticks_usec() - inizio >= tempo_us:
			return false
	_pezzi = _lavoro.chiudi()
	_materiale = _schiarito(_lavoro.pelle_mat)
	_lavoro = null
	return true


## L'avambraccio arriva dai bordi scuriti dello schermo, lontano dalle lampade, e veniva nero: un filo di luce
## propria, con la sua stessa pelle e la sua stoffa
static func _schiarito(m: Material) -> Material:
	var base := m as BaseMaterial3D
	if base == null:
		return m
	var c := base.duplicate() as BaseMaterial3D
	c.emission_enabled = true
	c.emission = Color.BLACK
	c.emission_texture = base.albedo_texture
	c.emission_energy_multiplier = LUCE_PROPRIA
	return c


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
	var mezza: Dictionary = _mezze[chiave] if _mezze.has(chiave) else _mezza(lato, posa, polso)
	_mezze.erase(chiave)
	if mezza.is_empty():
		return []
	var d: Dictionary = _pezzi[lato]
	# la stretta: le stesse dita piegate un poco di più; si rifanno solo i vertici delle dita
	var piu: Array = STRETTA[posa]
	var stretta: Dictionary = (POSE[posa] as Dictionary).duplicate(true)
	for dito: String in DITA:
		for i in 3:
			stretta[dito][i] += float(piu[1 if dito == "Thumb" else 0])
	var arr: Array = mezza.arr
	var forma := _pelle(d, _finali(d, _piega(lato, d, stretta, polso), mezza.in_mano), _dita(d),
		arr[Mesh.ARRAY_VERTEX], arr[Mesh.ARRAY_NORMAL], arr[Mesh.ARRAY_TANGENT])
	var mesh := ArrayMesh.new()
	mesh.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
	mesh.add_blend_shape(&"stretta")
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [forma])
	var fatta := [mesh, _punti(lato, d, mezza.mosse, mezza.in_mano, mesh)]
	_maglie[chiave] = fatta
	return fatta


## La prima metà del lavoro: le ossa piegate e la maglia in posa (vuoto se il modello non c'è)
static func _mezza(lato: int, posa: StringName, polso: int) -> Dictionary:
	var scena := Engine.get_main_loop() as SceneTree
	var gioco := scena.root.get_node_or_null(^"Gioco") if scena else null
	ritaglio_a_fette(1 << 40, gioco.get(&"nonna") if gioco else null)
	var d: Dictionary = _pezzi[lato]
	if d.is_empty():
		return {}
	var mosse := _piega(lato, d, POSE[posa], polso)
	var t := _telaio(lato, d)
	var in_mano := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * SCALA), Vector3.ZERO) * t.affine_inverse()
	var v: PackedVector3Array = d.v
	var vuoti := PackedVector3Array()
	var vuote := PackedFloat32Array()
	vuoti.resize(v.size())
	vuote.resize(v.size() * 4)
	var arr := _pelle(d, _finali(d, mosse, in_mano), PackedInt32Array(range(v.size())), vuoti, vuoti, vuote)
	arr[Mesh.ARRAY_TEX_UV] = d.uv
	arr[Mesh.ARRAY_INDEX] = d.indici
	return {"arr": arr, "mosse": mosse, "in_mano": in_mano}


static func _finali(d: Dictionary, mosse: Dictionary, in_mano: Transform3D) -> Array[Transform3D]:
	var finali: Array[Transform3D] = []
	for b in (d.legame as Array).size():
		var osso: int = d.legame_osso[b]
		var m: Transform3D = mosse.get(osso, Transform3D.IDENTITY)
		finali.append(in_mano * m * (d.legame[b] as Transform3D))
	return finali


## I vertici mossi dalle dita (gli altri nella stretta non si spostano)
static func _dita(d: Dictionary) -> PackedInt32Array:
	if d.has("dita"):
		return d.dita
	var ossa_dita := {}
	for dito: String in DITA:
		for i in range(1, 5):
			ossa_dita[d.nomi[dito + str(i)]] = true
	var quali := PackedInt32Array()
	var per: int = d.per
	var ossa: PackedInt32Array = d.ossa
	var pesi: PackedFloat32Array = d.pesi
	for i in (d.v as PackedVector3Array).size():
		for j in per:
			if pesi[i * per + j] > 0.0 and ossa_dita.has(d.legame_osso[ossa[i * per + j]]):
				quali.append(i)
				break
	d["dita"] = quali
	return quali


## La pelle sulle ossa (posizioni, normali, tangenti) per i vertici di `quali`; gli altri restano come arrivano
static func _pelle(d: Dictionary, finali: Array[Transform3D], quali: PackedInt32Array, di_v: PackedVector3Array, di_n: PackedVector3Array, di_t: PackedFloat32Array) -> Array:
	var v: PackedVector3Array = d.v
	var n: PackedVector3Array = d.n
	var tg: PackedFloat32Array = d.t
	var ossa: PackedInt32Array = d.ossa
	var pesi: PackedFloat32Array = d.pesi
	var per: int = d.per
	var nv := di_v.duplicate()
	var nn := di_n.duplicate()
	var nt := di_t.duplicate()
	for i in quali:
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
	return arr


static func _punti(lato: int, d: Dictionary, mosse: Dictionary, in_mano: Transform3D, mesh: ArrayMesh) -> Dictionary:
	var r: Dictionary = d.riposo
	var o: Dictionary = d.nomi
	var dove := func(nome: String) -> Vector3:
		var osso: int = o[nome]
		return in_mano * ((mosse.get(osso, Transform3D.IDENTITY) as Transform3D) * (r[osso] as Transform3D).origin)
	var medio1: Vector3 = dove.call("Middle1")
	# il pugno: l'asse corre lungo le nocche (un poco storto, come un manico nel palmo), sotto di loro
	var indice1: Vector3 = dove.call("Index1")
	var mignolo1: Vector3 = dove.call("Pinky1")
	var nocche: Vector3 = (indice1 + medio1 + (dove.call("Ring1") as Vector3) + mignolo1) / 4.0
	var lungo := indice1 - mignolo1
	var asse := (Vector3(lungo.x, 0, lungo.z).normalized() + Vector3(0, 0, -0.14)).normalized()
	var pizzico: Vector3 = (dove.call("Index4") as Vector3).lerp(dove.call("Thumb4"), 0.5)
	return {
		&"palmo": Vector3(medio1.x * 0.5, -0.024, medio1.z * 0.8),
		&"presa": nocche + PUGNO,
		&"asse": asse,
		&"pizzico": pizzico,
		&"punta": dove.call("Middle4"),
		&"indice": dove.call("Index4"),
		&"sotto": Vector3(0, mesh.get_aabb().position.y, medio1.z),
	}
