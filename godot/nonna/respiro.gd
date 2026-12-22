extends RefCounted
## Il respiro, sommato alla posa: il petto si apre un poco e le spalle salgono. La clip «Idle» sposta il peso e gira la
## testa ma non respira; i gesti dei luoghi hanno le mani sugli oggetti e qui respirano solo le spalle. Va applicato dopo
## le clip e prima dello sguardo: le pose si riscrivono a ogni fotogramma, quindi non si accumula.

const PERIODO_S := 3.8  ## un respiro calmo (circa 16 al minuto)
const PETTO := 0.028  ## rad: il busto si raddrizza inspirando
const SPALLE := 0.045  ## rad

var _sk: Skeleton3D
var _ossa: Array[Dictionary] = []  ## {osso, asse (locale), ampiezza, mani: se muove le mani}
var _fase := 0.0
var _quanto := 1.0  ## 1 = petto e spalle, 0 = solo spalle


func prepara(sk: Skeleton3D) -> void:
	_sk = sk
	# nel modello +Z è avanti e +X la sua sinistra: il busto gira intorno a X, le spalle intorno a Z
	for x: Array in [["Spine1", Vector3.RIGHT, -PETTO, true], ["Neck", Vector3.RIGHT, PETTO, true],
			["LeftShoulder", Vector3.BACK, SPALLE, false], ["RightShoulder", Vector3.BACK, -SPALLE, false]]:
		var osso := sk.find_bone("mixamorig_" + str(x[0]))
		var asse: Vector3 = (sk.get_bone_global_rest(osso).basis.inverse() * (x[1] as Vector3)).normalized()
		# la spalla sale ma il braccio resta orientato com'era: sennò le mani si staccherebbero di 2 cm dagli oggetti
		var braccio := sk.find_bone("mixamorig_" + str(x[0]).replace("Shoulder", "Arm")) if str(x[0]).ends_with("Shoulder") else -1
		_ossa.append({"osso": osso, "asse": asse, "ampiezza": x[2], "mani": x[3], "braccio": braccio})


## quanto ha inspirato adesso (0 = fuori, 1 = dentro)
func pieno() -> float:
	return 0.5 - 0.5 * cos(_fase * TAU)


## libera: non ha le mani su un oggetto e non cammina
func applica(dt: float, libera: bool) -> void:
	_fase = fposmod(_fase + dt / PERIODO_S, 1.0)
	_quanto = move_toward(_quanto, 1.0 if libera else 0.0, dt * 1.5)
	var k := pieno()
	for o: Dictionary in _ossa:
		var q := Quaternion(o.asse, float(o.ampiezza) * k * (_quanto if o.mani else 1.0))
		_sk.set_bone_pose_rotation(o.osso, _sk.get_bone_pose_rotation(o.osso) * q)
		if o.braccio >= 0:
			_sk.set_bone_pose_rotation(o.braccio, q.inverse() * _sk.get_bone_pose_rotation(o.braccio))
