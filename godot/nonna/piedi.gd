extends RefCounted
## I piedi a terra: un piede appoggiato resta dov'è (niente scivolate nelle curve, nelle partenze e nelle fusioni) e
## segue la pendenza del terreno; il bacino scende quel che serve perché la gamba arrivi. Due ossa per gamba, risolte
## in modo analitico sullo scheletro appena posato dalle clip.

const APPOGGIO := 0.022  ## m sopra l'altezza di riposo: sotto, il piede è a terra
const STACCO := 0.031
const MOLLA := 0.22  ## m: oltre, il piede bloccato si libera (scivolando, senza scatti)
const RILASCIO_S := 0.14
const ASSESTA := 0.04  ## m/s

## un piede ha appena toccato terra (posizione nel mondo)
signal appoggio(pos: Vector3)

var _sk: Skeleton3D
var _anca := -1
var _gambe: Array[Dictionary] = []
var _scala := 1.0
var _bacino := 0.0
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
		}
		g.riposo_piede = sk.get_bone_global_rest(g.piede).origin.y * scala
		g.riposo_punta = sk.get_bone_global_rest(g.punta).origin.y * scala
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
	_bacino = 0.0


## radice = i piedi della nonna nel mondo; terreno = fuori (quote vere) o pavimento piatto; cala = quanto può scendere
## il bacino (poco quando le mani sono sugli oggetti); passo = quanto è lungo il passo (1 = quello della clip): in curva e
## in casa fa passi più corti e più fitti, così il piede a terra non deve rincorrerla
func applica(dt: float, radice: Vector3, terreno: bool, cala: float, passo: float, avanti: Vector3) -> void:
	if not attivi:
		return
	var mondo := _sk.global_transform
	var bersagli: Array[Vector3] = []
	var piu_basso := 0.0
	for g in _gambe:
		var piede := mondo * _sk.get_bone_global_pose(g.piede).origin
		var punta := mondo * _sk.get_bone_global_pose(g.punta).origin
		var alto: float = minf(piede.y - radice.y - g.riposo_piede, punta.y - radice.y - g.riposo_punta)
		var corto: Vector3 = avanti * ((punta - radice).dot(avanti) * (passo - 1.0))
		piede += corto
		punta += corto
		var a_terra: bool = alto < (STACCO if g.terra else APPOGGIO)
		if a_terra:
			# si blocca la parte che tocca: la punta (il tallone si alza ruotandole intorno)
			if not g.terra:
				g.fermo = true
				g.blocco = punta + g.scarto
				appoggio.emit(punta)
			if g.fermo:
				var scarto: Vector3 = g.blocco - punta
				scarto.y = 0.0
				if scarto.length() > MOLLA:
					g.fermo = false  # troppo lontano: lascia andare piano, e riprende al passo dopo
				else:
					g.scarto = scarto
		else:
			g.fermo = false
		if not g.fermo:
			g.scarto = (g.scarto as Vector3) * maxf(0.0, 1.0 - dt / RILASCIO_S * 2.0)
		g.terra = a_terra
		if fermi_sul_posto:  # arrivata: un piede rimasto indietro torna al suo posto piano piano
			g.scarto = (g.scarto as Vector3).move_toward(Vector3.ZERO, dt * ASSESTA)
			g.blocco = punta + g.scarto
		var meta: Vector3 = piede + (g.scarto as Vector3)
		var suolo: float = Quote.altezza(meta.x, meta.z) - radice.y if terreno else 0.0
		suolo = clampf(suolo, -0.22, 0.22)
		meta.y += suolo
		g.ora = meta
		piu_basso = minf(piu_basso, suolo)
		bersagli.append(meta)
	_bacino += (maxf(piu_basso, -cala) - _bacino) * minf(1.0, dt * 10.0)
	var piedi_prima: Array[Quaternion] = []
	for g in _gambe:
		piedi_prima.append(_sk.get_bone_global_pose(g.piede).basis.get_rotation_quaternion())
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
	if c.distance_to(meta) < 0.0008:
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
