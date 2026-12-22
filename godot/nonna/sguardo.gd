extends RefCounted
## Lo sguardo verso chi gioca, sommato all'animazione (mondo.js sguardoTick). La testa (e per tre quinti il collo) si
## orienta nello spazio verso la camera: funziona anche quando è china. Fin dove arriva lo decide il petto: 40° di lato
## quando parla o la si tocca, 78° salutando da sopra la spalla, 24° quando il lavoro tiene la testa.

const LIMITE := 0.7  ## rad
const LIMITE_OLTRE := 1.36
const LIMITE_OCCUPATA := 0.42
const LIMITE_CURIOSA := 0.61  ## 35°: uno sguardo, non si volta

var peso := 0.0
var limite := LIMITE
var _passo_k := 7.0  ## 1/s: prontezza del collo

var _sk: Skeleton3D
var _testa := -1
var _collo := -1
var _petto := -1
var _ax_testa := Vector3.BACK
var _ax_avanti := Vector3.BACK
var _ax_su := Vector3.UP
var _ax_lato := Vector3.RIGHT
var _rif := Vector3.ZERO
var _lato := 0.0


func prepara(sk: Skeleton3D) -> void:
	_sk = sk
	_testa = sk.find_bone("mixamorig_Head")
	_collo = sk.find_bone("mixamorig_Neck")
	_petto = sk.get_bone_parent(_collo)
	var t := sk.get_bone_global_rest(_testa).basis.get_rotation_quaternion().inverse()
	var p := sk.get_bone_global_rest(_petto).basis.get_rotation_quaternion().inverse()
	_ax_testa = t * Vector3.BACK  # +Z del modello = avanti
	_ax_avanti = p * Vector3.BACK
	_ax_su = p * Vector3.UP
	_ax_lato = p * Vector3.RIGHT


## vuole: 0 no, 1 guarda, 2 si volta di più; occupata: la testa serve al lavoro; occhio: posizione della camera nel
## mondo; annuisce: rad del «sì» mentre parla; china: testa bassa sul lavoro (gesti generici); fisso: durante il
## cenno il riferimento non insegue la testa, così il «sì» col capo si vede
func applica(dt: float, vuole: int, occupata: bool, occhio: Vector3, annuisce: float, china: float, fisso: bool, piano: bool = false) -> void:
	# lo sguardo curioso arriva e se ne va piano; chiamata o salutata, si volta pronta
	if vuole > 0:
		_passo_k = 2.2 if piano else 7.0
	var k := 1.0 - exp(-dt * _passo_k)
	peso += ((1.0 if vuole > 0 else 0.0) - peso) * k
	if vuole > 0:
		var meta := LIMITE_OCCUPATA if occupata else (LIMITE_OLTRE if vuole > 1 else (LIMITE_CURIOSA if piano else LIMITE))
		limite += (meta - limite) * k
	var q_petto := _sk.get_bone_global_pose(_petto).basis.get_rotation_quaternion()
	var q_collo := q_petto * _sk.get_bone_pose_rotation(_collo)
	var q_testa := q_collo * _sk.get_bone_pose_rotation(_testa)
	var guarda := (q_testa * _ax_testa).normalized()
	if _rif == Vector3.ZERO:
		_rif = guarda
	elif not fisso:
		_rif = _rif.slerp(guarda, 1.0 - exp(-dt * 12.0)).normalized()
	if peso > 0.003:
		var occhi := _sk.global_transform * _sk.get_bone_global_pose(_testa).origin
		var verso := (_sk.global_transform.basis.orthonormalized().inverse() * (occhio - occhi)).normalized()
		var nel_petto := q_petto.inverse() * verso
		var gira := atan2(nel_petto.dot(_ax_lato), nel_petto.dot(_ax_avanti))
		var alza := asin(clampf(nel_petto.dot(_ax_su), -1.0, 1.0))
		if absf(gira) > 2.6 and _lato != 0.0:
			gira = absf(gira) * _lato  # dietro di lei: non cambia spalla a ogni passo della camera
		_lato = -1.0 if gira < 0.0 else 1.0
		var fuori := absf(gira) > limite
		var su := 0.15 if occupata else 0.5
		gira = clampf(gira, -limite, limite)
		alza = clampf(alza, 0.04 if fuori else -su, su)
		var meta_dir := q_petto * (_ax_avanti * (cos(alza) * cos(gira)) + _ax_lato * (cos(alza) * sin(gira)) + _ax_su * sin(alza))
		var arco := Quaternion(_rif, meta_dir.normalized())
		var tutto := Quaternion.IDENTITY.slerp(arco, peso)
		var parte := Quaternion.IDENTITY.slerp(arco, peso * 0.6)
		var nuovo_collo := parte * q_collo
		_sk.set_bone_pose_rotation(_collo, (q_petto.inverse() * nuovo_collo).normalized())
		_sk.set_bone_pose_rotation(_testa, (nuovo_collo.inverse() * (tutto * q_testa)).normalized())
	var giu := annuisce * 0.8 * peso + china * 0.8
	if giu != 0.0:
		_sk.set_bone_pose_rotation(_testa, _sk.get_bone_pose_rotation(_testa) * Quaternion(Vector3.RIGHT, giu))
