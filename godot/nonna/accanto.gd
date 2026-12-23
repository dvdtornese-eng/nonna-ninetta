extends RefCounted
## Dove si mette mentre chi gioca ha le mani sul piano («Lo faccio io»): di lato lungo il mobile e un passo indietro,
## fuori dal piano e dall'inquadratura delle mani (un suo braccio tagliato dal bordo pareva un moncone). Il lato è
## quello più lontano da dove guarda la camera delle mani, che la casa consiglia per ogni posto.

const Luoghi := preload("res://nonna/luoghi.gd")

const DI_LATO := 0.95  ## m dal punto di lavoro
const INDIETRO := 0.2  ## m: le braccia che gesticolano non arrivano al piano
const DIETRO := 0.65  ## m: il punto dietro il posto da cui si rientra
const PIEDI := 0.22  ## m: mezzo passo attorno al centro del corpo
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
		var sgabello := Luoghi.SGABELLO.grow(PIEDI)
		if lati[0].x < r.x + 0.35 or lati[0].x > r.y - 0.35 or (sgabello.has_point(lati[0]) and not sgabello.has_point(lati[1])):
			return lati[1]  # di là c'è il muro, o ci finirebbe dentro lo sgabello
	elif _sfiora_bacinella(qui, lati[0]) and not _sfiora_bacinella(qui, lati[1]):
		return lati[1]  # di là, andando o tornando, pesterebbe la bacinella del pozzo
	return lati[0]


## tornando al posto accanto alla bacinella ci arriva da dietro, non di traverso: il piede avanti ci finiva dentro
static func tappa(posto_suo: Vector2, faccia: float) -> Vector2:
	if posto_suo.distance_to(Luoghi.BACINELLA) > Luoghi.BACINELLA_R + 2.0 * PIEDI:
		return Vector2.INF
	return posto_suo - Vector2(sin(faccia), cos(faccia)) * DIETRO


## ci va diritta e diritta torna: conta tutto il tratto, con lo spazio per i piedi
static func _sfiora_bacinella(da: Vector2, a: Vector2) -> bool:
	var vicino := Geometry2D.get_closest_point_to_segment(Luoghi.BACINELLA, da, a)
	return vicino.distance_to(Luoghi.BACINELLA) < Luoghi.BACINELLA_R + PIEDI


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
