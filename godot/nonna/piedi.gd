extends RefCounted
## I piedi a terra: un piede appoggiato resta dov'è (niente scivolate nelle curve, nelle partenze e nelle fusioni) e
## segue la pendenza del terreno; il bacino scende quel che serve perché la gamba arrivi. Quando il piede fermo è rimasto
## lontano da dove lo vuole la posa (all'arrivo, dopo un saluto voltata) non torna strisciando: fa un passetto.
## Due ossa per gamba, risolte in modo analitico sullo scheletro appena posato dalle clip.

const APPOGGIO := 0.022  ## m sopra l'altezza di riposo: sotto, il piede è a terra
const STACCO := 0.031
const MOLLA := 0.22  ## m: oltre, il piede non può più restare dov'è
const RILASCIO_S := 0.14
const RILASCIO_MAX := 1.0  ## m/s
const ASSESTA_M := 0.025  ## m: fino a qui resta dov'è (sotto i 3 cm non si vede); oltre fa un passetto
const ASSESTA_ATTESA := 0.2  ## s da ferma prima del primo passetto: la fusione fra le clip è quasi finita
const PASSETTO_S := 0.3
const PASSETTO_ALTO := 0.05  ## m
const PASSETTO_ATTENDE := 0.4  ## m/s: se intanto la clip porta in giro quel piede, il passetto resta alzato e lo segue
const ATTESA_MAX := 0.8  ## s: ma non per sempre (camminando restava a mezz'aria per tutta la strada)
const ALLUNGO_MAX := 0.06  ## m: di tanto scende il bacino perché la gamba arrivi al piede fermo
const TORSIONE_MAX := 0.6  ## rad: oltre, il piede fermo non resta girato dov'era, fa un passetto
const AFFONDA := 0.01  ## m: di tanto il piede può entrare nel pavimento (rotola sul tallone)
const SALTATO := 0.7  ## m: il mondo è cambiato sotto i piedi (porta), si riparte da capo

## un piede ha appena toccato terra (posizione nel mondo)
signal appoggio(pos: Vector3)

var _sk: Skeleton3D
var _anca := -1
var _gambe: Array[Dictionary] = []
var _scala := 1.0
var _bacino := 0.0
var _ferma_da := 0.0  ## s che non cammina
var attivi := true
var fermi_sul_posto := false  ## non cammina e non si volta


func prepara(sk: Skeleton3D, scala: float) -> void:
	_sk = sk
	_scala = scala
	_anca = sk.find_bone("mixamorig_Hips")
	for lato: String in ["Left", "Right"]:
		var g := {
			"su": sk.find_bone("mixamorig_%sUpLeg" % lato), "giu": sk.find_bone("mixamorig_%sLeg" % lato),
			"piede": sk.find_bone("mixamorig_%sFoot" % lato), "punta": sk.find_bone("mixamorig_%sToeBase" % lato),
			"fermo": false, "blocco": Vector3.ZERO, "scarto": Vector3.ZERO, "terra": true, "ora": Vector3.ZERO,
			"passo": -1.0, "da": Vector3.ZERO, "verso": 0.0, "torto": 0.0, "da_torto": 0.0, "posa": Vector3.ZERO, "via": 0.0, "atteso": 0.0,
		}
		g.riposo_piede = sk.get_bone_global_rest(g.piede).origin.y * scala
		g.riposo_punta = sk.get_bone_global_rest(g.punta).origin.y * scala
		var anca := sk.get_bone_global_rest(g.su).origin
		var ginocchio := sk.get_bone_global_rest(g.giu).origin
		g.lunga = (anca.distance_to(ginocchio) + ginocchio.distance_to(sk.get_bone_global_rest(g.piede).origin)) * scala * 0.999
		_gambe.append(g)


## la posizione (nel mondo) delle punte dei piedi dopo l'ultima correzione
func punte() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for g in _gambe:
		out.append(_sk.global_transform * _sk.get_bone_global_pose(g.punta).origin)
	return out


func appoggiati() -> Array[bool]:
	var out: Array[bool] = []
	for g in _gambe:
		out.append(g.fermo)
	return out


func scorda() -> void:
	for g in _gambe:
		g.fermo = false
		g.terra = false
		g.scarto = Vector3.ZERO
		g.passo = -1.0
		g.torto = 0.0
	_bacino = 0.0
	_ferma_da = 0.0


## un piede è in aria per il suo passetto
func passetto() -> bool:
	return _gambe[0].passo >= 0.0 or _gambe[1].passo >= 0.0


## stacca il piede e lo porta, con un piccolo arco, dove lo vuole la posa
func _stacca(g: Dictionary) -> void:
	g.passo = 0.0
	g.via = 0.0
	g.atteso = 0.0
	g.fermo = false


## radice = i piedi della nonna nel mondo; terreno = fuori (quote vere) o pavimento piatto; cala = quanto può scendere
## il bacino (poco quando le mani sono sugli oggetti); passo = quanto è lungo il passo (1 = quello della clip): in curva e
## in casa fa passi più corti e più fitti, così il piede a terra non deve rincorrerla
func applica(dt: float, radice: Vector3, terreno: bool, cala: float, passo: float, avanti: Vector3) -> void:
	if not attivi:
		return
	var mondo := _sk.global_transform
	_ferma_da = _ferma_da + dt if fermi_sul_posto else 0.0
	if _ferma_da > ASSESTA_ATTESA and not passetto():
		# arrivata: il piede rimasto più lontano torna al suo posto, uno alla volta
		var peggio: Dictionary = {}
		var quanto := ASSESTA_M
		for g in _gambe:
			if g.fermo and (g.scarto as Vector3).length() > quanto:
				quanto = (g.scarto as Vector3).length()
				peggio = g
		if not peggio.is_empty():
			_stacca(peggio)
	var bersagli: Array[Vector3] = []
	var piu_basso := 0.0
	for g in _gambe:
		var piede := mondo * _sk.get_bone_global_pose(g.piede).origin
		var punta := mondo * _sk.get_bone_global_pose(g.punta).origin
		var alto: float = minf(piede.y - radice.y - g.riposo_piede, punta.y - radice.y - g.riposo_punta)
		var corto: Vector3 = avanti * ((punta - radice).dot(avanti) * (passo - 1.0))
		piede += corto
		punta += corto
		var alzata := 0.0
		var verso := atan2(punta.x - piede.x, punta.z - piede.z)  # dove punta il piede nella posa di adesso
		var svelta := Vector2(punta.x - g.posa.x, punta.z - g.posa.z).length() > PASSETTO_ATTENDE * dt
		g.posa = punta
		if g.passo >= 0.0:
			# posato mentre la clip lo sta spostando striscerebbe: torna su e aspetta
			if svelta and g.passo >= 0.5 and g.atteso < ATTESA_MAX:
				g.atteso += dt
				g.passo = move_toward(g.passo, 0.5, 2.0 * dt / PASSETTO_S)
			else:
				g.passo = move_toward(g.passo, 1.0, dt / PASSETTO_S)
			var u: float = g.passo
			# prima si alza (e intanto resta sopra il punto dov'era), poi si sposta, poi si posa: basso e in movimento striscerebbe
			if g.via <= 0.0:
				g.da = Vector3(g.blocco.x - punta.x, 0.0, g.blocco.z - punta.z)
				g.da_torto = angle_difference(verso, g.verso)
				if (g.da as Vector3).length() > SALTATO:  # il mondo è cambiato mentre si alzava (porta): niente da recuperare
					g.da = Vector3.ZERO
					g.da_torto = 0.0
			g.via = maxf(g.via, smoothstep(0.15, 0.85, u))
			g.scarto = (g.da as Vector3) * (1.0 - g.via)
			g.torto = float(g.da_torto) * (1.0 - g.via)
			alzata = maxf(0.0, sin(u * PI) * PASSETTO_ALTO - maxf(0.0, alto))
			g.terra = false
			if u >= 1.0:
				g.passo = -1.0
		else:
			var a_terra: bool = alto < (STACCO if g.terra else APPOGGIO)
			if a_terra:
				# si blocca la parte che tocca: la punta (il tallone si alza ruotandole intorno)
				if not g.terra:
					g.fermo = true
					g.blocco = punta + g.scarto
					g.verso = verso + g.torto
					appoggio.emit(punta)
				if g.fermo:
					var scarto: Vector3 = g.blocco - punta
					scarto.y = 0.0
					if scarto.length() > SALTATO:
						g.blocco = punta  # si riblocca dov'è adesso: lasciato libero striscerebbe per tutto l'appoggio
						g.verso = verso
						scarto = Vector3.ZERO
					g.scarto = scarto
					g.torto = angle_difference(verso, g.verso)  # anche la direzione resta: se no il tallone spazza
					if (scarto.length() > MOLLA or absf(g.torto) > TORSIONE_MAX) and not passetto():
						_stacca(g)  # la gamba non arriva: alza il piede invece di strisciarlo
					elif scarto.length() > MOLLA * 2.0:
						g.fermo = false  # l'altro è in aria e questo resta troppo indietro: si libera piano, senza scatti
			else:
				g.fermo = false
			if not g.fermo and g.passo < 0.0:
				var resta := maxf(0.0, 1.0 - dt / RILASCIO_S * 2.0)
				# e mai più svelto di un piede che cammina: se no il piede liberato salta
				g.scarto = (g.scarto as Vector3).move_toward((g.scarto as Vector3) * resta, RILASCIO_MAX * dt)
				g.torto = float(g.torto) * resta
			g.terra = a_terra
		# la punta va dov'è bloccata anche col piede girato di «torto»: la caviglia le gira intorno
		var tacco := punta - piede
		var meta: Vector3 = piede + (g.scarto as Vector3) + tacco - tacco.rotated(Vector3.UP, g.torto)
		var suolo: float = Quote.altezza(meta.x, meta.z) - radice.y if terreno else 0.0
		suolo = clampf(suolo, -0.22, 0.22)
		# mai sotto il pavimento (qualche posa ci affonda); nel passetto si parte da terra, non da sotto
		meta.y += suolo + alzata + maxf(0.0, -alto - (0.0 if g.passo >= 0.0 else AFFONDA))
		g.ora = meta
		piu_basso = minf(piu_basso, suolo)
		bersagli.append(meta)
	# la gamba tesa non arriva al piede rimasto indietro: piega le ginocchia invece di strisciarlo
	var allungo := 0.0
	for i in 2:
		var g: Dictionary = _gambe[i]
		if not g.fermo:
			continue
		var anca := mondo * _sk.get_bone_global_pose(g.su).origin
		var lunga: float = g.lunga
		var lontano := Vector2(bersagli[i].x - anca.x, bersagli[i].z - anca.z).length()
		var manca := anca.y - bersagli[i].y - sqrt(maxf(0.0, lunga * lunga - lontano * lontano))
		allungo = maxf(allungo, manca)
	var scende := minf(maxf(piu_basso, -cala), -minf(allungo, ALLUNGO_MAX))
	_bacino += (scende - _bacino) * minf(1.0, dt * (22.0 if scende < _bacino else 10.0))
	var piedi_prima: Array[Quaternion] = []
	var su := (mondo.basis.orthonormalized().inverse() * Vector3.UP).normalized()
	for g in _gambe:
		piedi_prima.append(Quaternion(su, g.torto) * _sk.get_bone_global_pose(g.piede).basis.get_rotation_quaternion())
	if absf(_bacino) > 0.0005:
		var genitore := _sk.get_bone_parent(_anca)
		var giu := Vector3(0, _bacino / _scala, 0)
		if genitore >= 0:
			giu = _sk.get_bone_global_pose(genitore).basis.inverse() * giu
		_sk.set_bone_pose_position(_anca, _sk.get_bone_pose_position(_anca) + giu)
	var inverso := mondo.affine_inverse()
	for i in 2:
		_ik(_gambe[i], inverso * bersagli[i], piedi_prima[i])


func _ik(g: Dictionary, meta: Vector3, rot_piede: Quaternion) -> void:
	var ta := _sk.get_bone_global_pose(g.su)
	var tb := _sk.get_bone_global_pose(g.giu)
	var a := ta.origin
	var b := tb.origin
	var c := _sk.get_bone_global_pose(g.piede).origin
	if c.distance_to(meta) < 0.0008 and absf(g.torto) < 0.005:
		return
	var ab := a.distance_to(b)
	var bc := b.distance_to(c)
	var at := clampf(a.distance_to(meta), absf(ab - bc) + 0.001, ab + bc - 0.001)
	var u := (a - b).normalized()
	var w := (c - b).normalized()
	var ora := acos(clampf(u.dot(w), -1.0, 1.0))
	var vuole := acos(clampf((ab * ab + bc * bc - at * at) / (2.0 * ab * bc), -1.0, 1.0))
	var asse := u.cross(w)
	if asse.length() < 0.05:
		asse = Vector3.LEFT  # gamba tesa: il ginocchio si piega in avanti
	var q_ginocchio := Quaternion(asse.normalized(), vuole - ora)
	var c2 := b + q_ginocchio * (c - b)
	var q_anca := Quaternion((c2 - a).normalized(), (meta - a).normalized())
	var g_su := q_anca * ta.basis.get_rotation_quaternion()
	var g_giu := q_anca * q_ginocchio * tb.basis.get_rotation_quaternion()
	var padre := _sk.get_bone_global_pose(_sk.get_bone_parent(g.su)).basis.get_rotation_quaternion()
	_sk.set_bone_pose_rotation(g.su, (padre.inverse() * g_su).normalized())
	_sk.set_bone_pose_rotation(g.giu, (g_su.inverse() * g_giu).normalized())
	_sk.set_bone_pose_rotation(g.piede, (g_giu.inverse() * rot_piede).normalized())
