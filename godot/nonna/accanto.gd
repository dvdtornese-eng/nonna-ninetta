extends RefCounted
## Dove si mette mentre chi gioca ha le mani sul piano («Lo faccio io»): di lato lungo il mobile e un passo indietro,
## fuori dal piano e dall'inquadratura delle mani (un suo braccio tagliato dal bordo pareva un moncone). Il lato è
## quello più lontano da dove guarda la camera delle mani, che la casa consiglia per ogni posto.

const Luoghi := preload("res://nonna/luoghi.gd")

const DI_LATO := 0.95  ## m dal punto di lavoro
const INDIETRO := 0.2  ## m: le braccia che gesticolano non arrivano al piano
const CAMERA_M := 1.6  ## m: circa quanto la camera delle mani sta lontana dal lavoro


## «qui» dove sta, «punto» dove lavorano le mani (nel mondo); rende dove andare (x, z)
static func posto(punto: Vector3, qui: Vector2, luogo: StringName, faccia: float, dentro: bool) -> Vector2:
	var mani := Vector2(punto.x, punto.z)
	if qui.distance_to(mani) >= 0.85 and _camera(punto) == null:
		return qui
	var f: float = Luoghi.stazioni().get(luogo, {}).get("faccia", faccia)
	var destra := Vector2(-cos(f), sin(f))
	var avanti := Vector2(sin(f), cos(f))
	var base := mani - avanti * maxf((mani - qui).dot(avanti), 0.0) - avanti * INDIETRO
	var lati: Array[Vector2] = [base + destra * DI_LATO, base - destra * DI_LATO]
	# senza la camera della casa: dalla parte opposta alle mani
	if destra.dot(mani - qui) > 0.01:
		lati.reverse()
	var occhio: Variant = _camera(punto)
	if occhio != null:
		var cam: Vector3 = occhio
		lati.sort_custom(func(a: Vector2, b: Vector2) -> bool: return _fuori(a, punto, cam) > _fuori(b, punto, cam))
	if dentro:
		var r := Luoghi.stanza(qui.x)
		if lati[0].x < r.x + 0.35 or lati[0].x > r.y - 0.35:
			return lati[1]
	elif lati[0].distance_to(Luoghi.BACINELLA) < Luoghi.BACINELLA_R + 0.3:
		return lati[1]  # di là c'è la bacinella del pozzo
	return lati[0]


## quanto il petto, messo in «a», resta lontano dal centro della vista (rad); addosso alla camera non va
static func _fuori(a: Vector2, punto: Vector3, cam: Vector3) -> float:
	var petto := Vector3(a.x, punto.y + 0.4, a.y)
	if Vector2(cam.x, cam.z).distance_to(a) < 0.75:
		return -1.0
	return (punto - cam).angle_to(petto - cam)


## dove starà la camera delle mani per il posto di «punto», o null (senza casa)
static func _camera(punto: Vector3) -> Variant:
	var casa := Casa.attiva
	if casa == null:
		return null
	for nome: StringName in ManiCasa.POSTI:
		if casa.punto(nome).distance_to(punto) < 0.1:
			return punto + (casa.camera_mani(nome).origin - casa.punto(nome)).normalized() * CAMERA_M
	return null
