class_name Zampette
extends RefCounted
## Le zampe di gallina e gallo. La clip del modello le faceva scivolare di 5-15 cm a ogni passo: qui, sopra la
## clip (corpo, collo e testa restano suoi), i piedi si piantano nel mondo (`Andatura`) e le gambe ci arrivano.
## Il pulcino ha gambe da un osso solo e scivola meno di 2 cm: tiene la sua clip.

## anca, ginocchio, garretto, caviglia (da lì in giù il piede resta piano)
const CATENE := {
	&"gallina": [["gamba_L", "Bone_013", "Bone_012", "Bone_011"], ["gamba_R", "Bone_008", "Bone_007", "Bone_006"]],
	&"gallo": [["Leg_L", "Leg_L.001", "Leg_L.002", "Finger_L"], ["Leg_R", "Leg_R.001", "Leg_R.002", "Finger_R"]],
}

var andatura := Andatura.new()
var _sk: Skeleton3D


## «corpo» è la bestia (lo spazio dei piedi), «sk» lo scheletro del suo modello
func prepara(corpo: Node3D, sk: Skeleton3D, specie: StringName, scala: float) -> void:
	_sk = sk
	andatura.passo_lungo = 0.15 * scala
	andatura.alza = 0.035 * scala
	andatura.appoggio = 0.62
	andatura.durata_min = 0.2
	andatura.durata_max = 0.75
	var in_corpo := corpo.global_transform.affine_inverse() * sk.global_transform
	for i in 2:
		var ossa: Array[int] = []
		for n: String in CATENE[specie][i]:
			ossa.append(sk.find_bone(n))
		var r: Array[Transform3D] = []
		for o in ossa:
			r.append(sk.get_bone_global_rest(o))
		andatura.aggiungi(in_corpo * r[3].origin, 0.5 * i, {"ossa": ossa,
			"tarso": r[3].origin - r[2].origin, "l1": r[0].origin.distance_to(r[1].origin), "l2": r[1].origin.distance_to(r[2].origin),
			"d1": (r[1].origin - r[0].origin).normalized(), "d2": (r[2].origin - r[1].origin).normalized(),
			"d3": (r[3].origin - r[2].origin).normalized(),
			"q": [r[0].basis.orthonormalized(), r[1].basis.orthonormalized(), r[2].basis.orthonormalized(), r[3].basis.orthonormalized()]})


## Dove sta davvero la caviglia «i» nel mondo (per le misure)
func caviglia(i: int) -> Vector3:
	var ossa: Array[int] = andatura.piedi[i].ossa
	return _sk.global_transform * _sk.get_bone_global_pose(ossa[3]).origin


## Da chiamare dopo che la clip ha messo la sua posa
func posa(dt: float, xf: Transform3D) -> void:
	andatura.avanza(dt, xf)
	var dentro := _sk.global_transform.affine_inverse()
	for p in andatura.piedi:
		_gamba(p, dentro * ((p.pianta as Vector3) + Vector3.UP * (p.fine as Vector3).y))


func _gamba(p: Dictionary, meta: Vector3) -> void:
	var ossa: Array[int] = p.ossa
	var q: Array = p.q
	# in volo il piede si raccoglie
	var piega := Basis(Vector3.RIGHT, 0.7 * sin(PI * float(p.s)) if p.in_volo else 0.0)
	var tarso: Vector3 = piega * (p.tarso as Vector3)
	var anca := _sk.get_bone_global_pose(ossa[0]).origin
	var d := meta - tarso - anca
	var l1: float = p.l1
	var l2: float = p.l2
	var lungo := clampf(d.length(), absf(l1 - l2) + 0.001, l1 + l2 - 0.0005)
	var verso := d.normalized()
	var polo := (Vector3.BACK - verso * Vector3.BACK.dot(verso)).normalized()  # il ginocchio in avanti
	var a := (lungo * lungo + l1 * l1 - l2 * l2) / (2.0 * lungo)
	var ginocchio := anca + verso * a + polo * sqrt(maxf(0.0, l1 * l1 - a * a))
	var garretto := anca + verso * lungo
	var su := _sk.get_bone_global_pose(_sk.get_bone_parent(ossa[0])).basis.orthonormalized()
	su = _gira(ossa[0], su, Basis(Quaternion(p.d1, (ginocchio - anca).normalized())) * (q[0] as Basis))
	su = _gira(ossa[1], su, Basis(Quaternion(p.d2, (garretto - ginocchio).normalized())) * (q[1] as Basis))
	su = _gira(ossa[2], su, Basis(Quaternion(p.d3, tarso.normalized())) * (q[2] as Basis))
	_gira(ossa[3], su, piega * (q[3] as Basis))


func _gira(osso: int, padre: Basis, globale: Basis) -> Basis:
	_sk.set_bone_pose_rotation(osso, (padre.inverse() * globale).get_rotation_quaternion())
	return globale
