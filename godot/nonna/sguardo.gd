extends RefCounted
## Lo sguardo verso chi gioca, sommato all'animazione (mondo.js sguardoTick). La testa (e per tre quinti il collo) si
## orienta nello spazio verso la camera, tenendo le orecchie in piano: girare attorno all'asse del petto, quando è
## china, le coricava la testa fin quasi sottosopra. Fin dove arriva: 40° di lato quando parla o la si tocca, 78°
## salutando da sopra la spalla, 24° quando il lavoro tiene la testa; e da china il collo si alza solo fin dove può.

const LIMITE := 0.7  ## rad
const LIMITE_OLTRE := 1.36
const LIMITE_OCCUPATA := 0.42
const LIMITE_CURIOSA := 0.61  ## 35°: uno sguardo, non si volta
const ESTENDE := 1.0  ## rad: di quanto al massimo la testa si alza sopra la china del petto…
const FLETTE := 0.8  ## …e si abbassa sotto
const GIU_MAX := 0.6  ## rad: per guardare qualcuno il viso non resta più in giù di così (35°), anche se è piegata in due
const DAL_PETTO := 1.7  ## rad: di quanto al massimo la testa è girata rispetto al petto, tutto compreso
## rad: di quanto al massimo è inclinata di lato mentre lavora (nell'orto e con la legna la clip arriva a 37°, e
## vista dall'alto pare che abbia il collo rotto)
const INCLINATA := 0.24

var peso := 0.0
var limite := LIMITE
var _passo_k := 7.0  ## 1/s: prontezza del collo

var _sk: Skeleton3D
var _testa := -1
var _collo := -1
var _petto := -1
var _riposo_testa := Quaternion.IDENTITY
var _ax_avanti := Vector3.BACK
var _ax_lato := Vector3.RIGHT
var _rif := Quaternion.IDENTITY  ## come teneva la testa l'animazione (insegue piano)
var _ha_rif := false
var _lato := 0.0


func prepara(sk: Skeleton3D) -> void:
	_sk = sk
	_testa = sk.find_bone("mixamorig_Head")
	_collo = sk.find_bone("mixamorig_Neck")
	_petto = sk.get_bone_parent(_collo)
	_riposo_testa = sk.get_bone_global_rest(_testa).basis.get_rotation_quaternion()
	var p := sk.get_bone_global_rest(_petto).basis.get_rotation_quaternion().inverse()
	_ax_avanti = p * Vector3.BACK  # +Z del modello = avanti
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
	# quanto la testa è girata dal riposo, nello spazio dello scheletro (+Y in su, +Z avanti)
	var come := q_testa * _riposo_testa.inverse()
	if not _ha_rif:
		_rif = come
		_ha_rif = true
	elif not fisso:
		_rif = _rif.slerp(come, 1.0 - exp(-dt * 12.0)).normalized()
	if peso > 0.003:
		var occhi := _sk.global_transform * _sk.get_bone_global_pose(_testa).origin
		var verso := (_sk.global_transform.basis.orthonormalized().inverse() * (occhio - occhi)).normalized()
		# il fianco del petto, steso in piano, dice dov'è rivolta anche quando è piegata in due
		var fianco := q_petto * _ax_lato
		fianco = Vector3(fianco.x, 0.0, fianco.z).normalized()
		var avanti := fianco.cross(Vector3.UP)
		var gira := atan2(verso.dot(fianco), verso.dot(avanti))
		var alza := asin(clampf(verso.y, -1.0, 1.0))
		if absf(gira) > 2.6 and _lato != 0.0:
			gira = absf(gira) * _lato  # dietro di lei: non cambia spalla a ogni passo della camera
		_lato = -1.0 if gira < 0.0 else 1.0
		var fuori := absf(gira) > limite
		var su := 0.15 if occupata else 0.5
		gira = clampf(gira, -limite, limite)
		alza = clampf(alza, 0.04 if fuori else -su, su)
		# con atan2: piegata oltre l'orizzontale il petto guarda indietro, e la china non deve «tornare su»
		var fronte := q_petto * _ax_avanti
		var china_petto := atan2(fronte.y, fronte.dot(avanti))
		# almeno fin dove la tiene già l'animazione: guardando qualcuno non abbassa il viso più di come lavora
		var come_va := _rif * Vector3.BACK
		var sua := asin(clampf(come_va.y, -1.0, 1.0))
		alza = maxf(clampf(alza, china_petto - FLETTE, maxf(china_petto + ESTENDE, sua)), -GIU_MAX)
		var dir := (avanti * cos(gira) + fianco * sin(gira)) * cos(alza) + Vector3.UP * sin(alza)
		var orecchio := Vector3.UP.cross(dir).normalized()  # in piano: niente rollio
		var torso := q_petto * _sk.get_bone_global_rest(_petto).basis.get_rotation_quaternion().inverse()
		var meta_giro := _entro_il_petto(Basis(orecchio, dir.cross(orecchio), dir).get_rotation_quaternion(), _livella(_rif), torso)
		var arco := meta_giro * _rif.inverse()
		var tutto := Quaternion.IDENTITY.slerp(arco, peso)
		var parte := Quaternion.IDENTITY.slerp(arco, peso * 0.6)
		var nuovo_collo := parte * q_collo
		_sk.set_bone_pose_rotation(_collo, (q_petto.inverse() * nuovo_collo).normalized())
		_sk.set_bone_pose_rotation(_testa, (nuovo_collo.inverse() * (tutto * q_testa)).normalized())
	var giu := annuisce * 0.8 * peso + china * 0.8
	if giu != 0.0:
		_sk.set_bone_pose_rotation(_testa, _sk.get_bone_pose_rotation(_testa) * Quaternion(Vector3.RIGHT, giu))
	_raddrizza()


## La stessa testa («come» = quanto è girata dal riposo) con le orecchie non più inclinate di INCLINATA: ruota
## intorno a dove guarda, il viso non si sposta
func _livella(come: Quaternion) -> Quaternion:
	var orecchio := (come * Vector3.RIGHT).normalized()
	var soglia := sin(INCLINATA)
	if absf(orecchio.y) <= soglia:
		return come
	var avanti := (come * Vector3.BACK).normalized()
	var su := (Vector3.UP - avanti * avanti.y).normalized()  # dove l'orecchio salirebbe di più
	var piano := su.cross(avanti).normalized()
	if piano.dot(orecchio) < 0.0:
		piano = -piano
	var a := asin(clampf(signf(orecchio.y) * soglia / maxf(su.y, 0.01), -1.0, 1.0))
	return Quaternion(orecchio, (piano * cos(a) + su * sin(a)).normalized()) * come


## Qualunque cosa faccia la clip, la testa non resta coricata
func _raddrizza() -> void:
	var come := _sk.get_bone_global_pose(_testa).basis.get_rotation_quaternion() * _riposo_testa.inverse()
	var dritta := _livella(come)
	if dritta.is_equal_approx(come):
		return
	var collo := _sk.get_bone_global_pose(_collo).basis.get_rotation_quaternion()
	var torso := _sk.get_bone_global_pose(_petto).basis.get_rotation_quaternion() * _sk.get_bone_global_rest(_petto).basis.get_rotation_quaternion().inverse()
	# piegata in due, raddrizzandola non deve torcersi rispetto al petto più di quanto si permette allo sguardo
	dritta = _entro_il_petto(dritta, come, torso)
	_sk.set_bone_pose_rotation(_testa, (collo.inverse() * (dritta * _riposo_testa)).normalized())


## Se per arrivare a «meta» la testa dovesse torcersi troppo rispetto al petto (china fino a terra), si ferma prima,
## sulla strada dalla posa dell'animazione
func _entro_il_petto(meta: Quaternion, da: Quaternion, torso: Quaternion) -> Quaternion:
	if torso.angle_to(meta) <= DAL_PETTO:
		return meta
	var fa := 0.0
	var troppo := 1.0
	for i in 7:
		var mezzo := (fa + troppo) / 2.0
		if torso.angle_to(da.slerp(meta, mezzo)) <= DAL_PETTO:
			fa = mezzo
		else:
			troppo = mezzo
	return da.slerp(meta, fa)
