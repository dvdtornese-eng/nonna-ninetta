extends RefCounted
## La nonna seduta sul sedile del belvedere. Non è una clip: sopra la posa di quando sta ferma si porta il bacino
## indietro e giù, e le gambe si piegano coi piedi che restano dove sono (mani in grembo, gonna sul sedile).

const DURA_S := 1.4  ## s per sedersi, e per rialzarsi
const INDIETRO := 0.32  ## m: il bacino va sopra il sedile (lei sta un passo davanti)
const GIU := 0.30  ## m
const CHINA := 0.45  ## rad: il busto va avanti mentre si cala e mentre si rialza

var k := 0.0  ## 0 in piedi, 1 seduta

var _sk: Skeleton3D
var _anche := -1
var _schiena := -1
var _gambe: Array[PackedInt32Array] = []
var _caviglie: Array[Transform3D] = []  ## dov'erano in piedi; vuoto = non è seduta
var _prima: Array[Quaternion] = []  ## le gambe com'erano in piedi
var _scala := 1.0


func prepara(sk: Skeleton3D, scala: float) -> void:
	_sk = sk
	_scala = scala
	_anche = sk.find_bone("mixamorig_Hips")
	_schiena = sk.find_bone("mixamorig_Spine")
	for lato: String in ["Left", "Right"]:
		_gambe.append(PackedInt32Array([sk.find_bone("mixamorig_%sUpLeg" % lato), sk.find_bone("mixamorig_%sLeg" % lato),
			sk.find_bone("mixamorig_%sFoot" % lato)]))


func azzera() -> void:
	k = 0.0
	_lascia()


## Dopo le clip e i piedi, a ogni fotogramma
func applica(dt: float, vuole: bool) -> void:
	k = move_toward(k, 1.0 if vuole else 0.0, dt / DURA_S)
	if k <= 0.0:
		_lascia()
		return
	# le gambe si piegano sempre a partire da com'erano in piedi: ripiegando quelle del fotogramma prima, ciò che le
	# clip non riscrivono si sommava e i piedi salivano da terra
	if _caviglie.is_empty():
		for g in _gambe:
			_caviglie.append(_sk.get_bone_global_pose(g[2]))
			for osso in g:
				_prima.append(_sk.get_bone_pose_rotation(osso))
	_rimetti()
	var quanto := smoothstep(0.0, 1.0, k)
	var anche := _sk.get_bone_global_pose(_anche)
	anche.origin += Vector3(0.0, -GIU, -INDIETRO) * quanto / _scala
	_sk.set_bone_global_pose(_anche, anche)
	var busto := _sk.get_bone_global_pose(_schiena)
	busto.basis = Basis(Vector3.RIGHT, CHINA * sin(PI * quanto)) * busto.basis
	_sk.set_bone_global_pose(_schiena, busto)
	for i in _gambe.size():
		_piega(_gambe[i], _caviglie[i])


func _rimetti() -> void:
	var i := 0
	for g in _gambe:
		for osso in g:
			_sk.set_bone_pose_rotation(osso, _prima[i])
			i += 1


func _lascia() -> void:
	if _caviglie.is_empty():
		return
	_rimetti()
	_caviglie.clear()
	_prima.clear()


## due ossa: la caviglia resta dov'era, il ginocchio va avanti
func _piega(g: PackedInt32Array, caviglia: Transform3D) -> void:
	var anca := _sk.get_bone_global_pose(g[0]).origin
	var ginocchio := _sk.get_bone_global_pose(g[1]).origin
	var l1 := anca.distance_to(ginocchio)
	var l2 := ginocchio.distance_to(_sk.get_bone_global_pose(g[2]).origin)
	var d := caviglia.origin - anca
	var lungo := clampf(d.length(), absf(l1 - l2) + 0.001, l1 + l2 - 0.001)
	var verso := d.normalized()
	var avanti := (Vector3.BACK - verso * verso.dot(Vector3.BACK)).normalized()  # BACK è +Z: il davanti del modello
	var c := clampf((l1 * l1 + lungo * lungo - l2 * l2) / (2.0 * l1 * lungo), -1.0, 1.0)
	_volta(g[0], ginocchio, anca + (verso * c + avanti * sqrt(1.0 - c * c)) * l1)
	_volta(g[1], _sk.get_bone_global_pose(g[2]).origin, caviglia.origin)
	var piede := _sk.get_bone_global_pose(g[2])
	piede.basis = caviglia.basis
	_sk.set_bone_global_pose(g[2], piede)


## gira l'osso perché il punto «ora» (un suo discendente) vada verso «meta»
func _volta(osso: int, ora: Vector3, meta: Vector3) -> void:
	var t := _sk.get_bone_global_pose(osso)
	t.basis = Basis(Quaternion((ora - t.origin).normalized(), (meta - t.origin).normalized())) * t.basis
	_sk.set_bone_global_pose(osso, t)
