extends RefCounted
## La camera dentro casa: tre stanze in fila unite da due archi. Da una stanza all'altra si passa solo per l'arco,
## e mentre la nonna cammina si sceglie il posto davanti a lei da cui la si vede senza muri in mezzo.

const Luoghi := preload("res://nonna/luoghi.gd")

const MARGINE := 0.25  ## m dai muri di testa delle stanze
const FONDO_Z := 2.55
const FONDO_VIA := 2.4  ## m: andando, un palmo più lontani dai muri lunghi
const ARCO_Z := 0.38  ## m di mezza larghezza utile dell'arco (il vano va da −0,6 a 0,6)
const ARCO_ALTO := 2.0  ## m dal pavimento: sotto la volta dell'arco
const LONTANA := 1.8  ## m in pianta: la distanza da lei che si cerca camminando
const BOCCA := 0.3  ## m prima e dopo il muro dove si imbocca l'arco
## posti provati camminando, in ordine di preferenza: [avanti, di lato] in metri rispetto a dove lei va
const POSTI := [[2.3, 0.9], [2.3, -0.9], [2.2, 0.0], [1.7, 0.6], [1.7, -0.6], [-2.0, 0.6], [-2.0, -0.6], [3.0, 0.0]]

var _posto := 0


## la stanza (indice di Luoghi.STANZE) più vicina alla x
static func indice(x: float) -> int:
	var meglio := 0
	var quanto := INF
	for i in Luoghi.STANZE.size():
		var s: Vector2 = Luoghi.STANZE[i]
		var d := maxf(0.0, maxf(s.x - x, x - s.y))
		if d < quanto:
			quanto = d
			meglio = i
	return meglio


## tiene il punto dentro la casa: nella sua stanza, o nel vano dell'arco se è a cavallo del muro
static func dentro_le_mura(q: Vector3) -> Vector3:
	q.y = clampf(q.y, Quote.INTERNI_Y + 0.5, Quote.INTERNI_Y + 3.2)
	q.z = clampf(q.z, -FONDO_VIA, FONDO_VIA)
	var s: Vector2 = Luoghi.STANZE[indice(q.x)]
	if q.x >= s.x + MARGINE and q.x <= s.y - MARGINE:
		return q
	if _tra_stanze(q.x) and absf(q.z) <= ARCO_Z + 0.02:
		q.y = minf(q.y, Quote.INTERNI_Y + ARCO_ALTO)
		return q
	q.x = clampf(q.x, s.x + MARGINE, s.y - MARGINE)
	return q


## accanto a un muro divisorio (e non al muro di fondo della casa)
static func _tra_stanze(x: float) -> bool:
	for arco: float in [3.775, -3.775]:
		if absf(x - arco) < 0.175 + MARGINE + 0.01:
			return true
	return false


## tiene il punto nella stanza che contiene la x (quella dove sta la nonna)
static func nella_stanza(q: Vector3, x: float) -> Vector3:
	var s := Luoghi.stanza(x)
	q.x = clampf(q.x, s.x + MARGINE, s.y - MARGINE)
	q.y = clampf(q.y, Quote.INTERNI_Y + 0.5, Quote.INTERNI_Y + 3.2)
	q.z = clampf(q.z, -FONDO_Z, FONDO_Z)
	return q


## dove andare adesso per arrivare a «meta» da «da» senza attraversare il muro: la meta stessa nella stessa stanza,
## altrimenti l'imbocco dell'arco e poi l'altra parte
static func via(da: Vector3, meta: Vector3) -> Vector3:
	var a := indice(da.x)
	var b := indice(meta.x)
	if a == b:
		return meta
	var s: Vector2 = Luoghi.STANZE[a]
	var verso := signf((Luoghi.STANZE[b] as Vector2).x - s.x)
	var muro := s.y if verso > 0.0 else s.x
	var y := minf(meta.y, Quote.INTERNI_Y + ARCO_ALTO - 0.1)
	if absf(da.z) > ARCO_Z:
		return Vector3(muro - verso * BOCCA, y, 0.0)
	return Vector3(muro + verso * (0.35 + BOCCA), y, 0.0)


## Il posto da cui vederla mentre cammina per casa: davanti a lei, se no dietro, se no dall'angolo della stanza
func davanti(piedi: Vector3, testa: Vector3, rotta: float, cam: Vector3, vede: Callable, stretto: Callable, scala: float = 1.0) -> Vector3:
	var avanti := Vector3(sin(rotta), 0, cos(rotta))
	var scelte: Array[Vector3] = []
	for v: Array in POSTI:
		scelte.append(piedi + (avanti * float(v[0]) + Vector3(avanti.z, 0, -avanti.x) * float(v[1])) * scala)
	var s: Vector2 = Luoghi.STANZE[indice(piedi.x)]
	for x: float in [s.x + 0.35, s.y - 0.35]:
		for z: float in [-2.2, 2.2]:
			scelte.append(Vector3(x, 0, z))
	var meglio := Vector3.ZERO
	var voto := INF
	for i in scelte.size():
		var q := scelte[i]
		q.y = piedi.y + 1.6
		q = dentro_le_mura(q)
		var lontano := Vector2(q.x - testa.x, q.z - testa.z).length()
		q.y += clampf((LONTANA - lontano) * 0.8, 0.0, 0.7)  # se si sta vicini, da un poco più in alto
		# conta di più vederla e non starle addosso; poi non saltare da un posto all'altro
		var v_i := minf(i, POSTI.size()) * 0.12 + q.distance_to(cam) * 0.3 + maxf(0.0, LONTANA - lontano) * 4.0 - (0.5 if i == _posto else 0.0)
		if indice(q.x) == indice(cam.x) and not vede.call(cam, q):
			v_i += 3.0  # per andarci si passerebbe in un muro
		if not vede.call(testa, q):
			v_i += 20.0
		elif stretto.call(q):
			v_i += 8.0  # a filo di un muro o di una volta
		if v_i < voto:
			voto = v_i
			meglio = q
			_posto = i
	return meglio
