extends RefCounted
## Il primo piano sugli animali («gli animali anche visti da vicino»): toccandone uno la camera gli va accanto, di
## tre quarti sul muso, lo segue per qualche secondo e torna dalla nonna. Il dito intanto gli gira intorno, due dita
## avvicinano, un tocco altrove richiude. La camera di inseguimento continua a lavorare sotto: qui si sfuma e basta.

const Stanze := preload("res://camera/stanze.gd")
const DURA_S := 5.0  ## quanto resta, dall'ultimo comando
const SFUMA_S := 0.9  ## andata e ritorno
const CAMPO := 42.0  ## gradi
## specie → [ingombro da far stare nello schermo (m), altezza del punto guardato (m)], misurati sui modelli
const MISURE := {&"asino": [1.75, 1.05], &"cane": [0.9, 0.4], &"gatto": [0.55, 0.18], &"gallina": [0.6, 0.22],
	&"gallo": [0.75, 0.3], &"pulcino": [0.2, 0.05]}
const RIEMPIE := 0.8  ## quanta parte del riquadro libero prende l'animale
const PIU_SU := 0.07  ## di quanto sta sopra il centro (in riquadri), per lasciare posto a un fumetto in basso
## angoli provati rispetto al muso (rad)
const GIRI := [0.6, -0.6, 0.0, 1.2, -1.2, 1.9, -1.9, 2.6, -2.6, PI]
const ALZI := [0.3, 0.55, 0.85]  ## rad sopra l'orizzonte

var bestia: Bestia
var peso := 0.0  ## 0 = dalla nonna, 1 = sull'animale
var durata := DURA_S
var _resta := 0.0
var _mira := Vector3.ZERO
var _giro := 0.0  ## azimut della camera intorno all'animale
var _alzo := 0.3
var _lontano := 1.0
var _da := Transform3D.IDENTITY  ## il primo piano di prima, se si passa da un animale all'altro
var _cambio := 1.0
var _ultimo := Transform3D.IDENTITY


## c'è (ancora) qualcosa da mostrare sopra la vista della nonna
func attivo() -> bool:
	return peso > 0.0 or _resta > 0.0


## sta guardando l'animale (non sta tornando): dito e rotella comandano questa vista
func aperto() -> bool:
	return _resta > 0.0


func apri(camera: CameraNonna, specie: StringName, dove: Vector3) -> bool:
	if not MISURE.has(specie):
		return false
	var scelta := _trova(camera, specie, dove)
	if not scelta:
		return false
	if scelta == bestia and aperto():
		_resta = durata  # ancora lui: resta un altro po', senza cambiare angolo
		return true
	if peso > 0.0 and is_instance_valid(bestia):
		_da = _ultimo
		_cambio = 0.0
	bestia = scelta
	_mira = _punto()
	_lontano = _distanza(camera)
	_scegli_angolo(camera)
	_resta = durata
	return true


func chiudi(subito: bool = false) -> void:
	_resta = 0.0
	if subito:
		peso = 0.0


func gira(punti: Vector2) -> void:
	_giro = wrapf(_giro - punti.x * 0.008, -PI, PI)
	_alzo = clampf(_alzo + punti.y * 0.005, 0.05, 1.25)
	_resta = durata


func ingrandisci(camera: CameraNonna, fattore: float) -> void:
	var giusta := _distanza(camera)
	_lontano = clampf(_lontano * fattore, giusta * 0.55, giusta * 2.0)
	_resta = durata


## Un fotogramma: rende quanto pesa il primo piano (0..1) e scrive la sua vista in «vista()»
func passo(camera: CameraNonna, dt: float, calmo: bool) -> float:
	if not is_instance_valid(bestia) or not bestia.is_visible_in_tree():
		chiudi(true)
		return 0.0
	_resta = maxf(0.0, _resta - dt)
	var t := dt / SFUMA_S
	peso = 1.0 if calmo and _resta > 0.0 else clampf(peso + (t if _resta > 0.0 else (-1.0 if calmo else -t)), 0.0, 1.0)
	_mira = _punto() if calmo else _mira.lerp(_punto(), 1.0 - exp(-dt * 5.0))
	var q := _posto(camera, _giro, _alzo, _lontano)
	# si guarda un filo sotto di lui: sullo schermo sta un poco più su del centro
	var visibile := 2.0 * q.distance_to(_mira) * tan(deg_to_rad(CAMPO) / 2.0)
	var riquadro := camera.riquadro_libero().size.y / maxf(1.0, camera.get_viewport().get_visible_rect().size.y)
	var v := Transform3D(Basis.IDENTITY, q).looking_at(_mira - Vector3.UP * visibile * riquadro * PIU_SU)
	if _cambio < 1.0:
		_cambio = 1.0 if calmo else minf(1.0, _cambio + t)
		v = _da.interpolate_with(v, _liscio(_cambio))
	_ultimo = v
	return _liscio(peso)


func vista() -> Transform3D:
	return _ultimo


static func _liscio(u: float) -> float:
	return u * u * u * (u * (u * 6.0 - 15.0) + 10.0)


## l'animale della specie più vicino al punto annunciato
func _trova(camera: CameraNonna, specie: StringName, dove: Vector3) -> Bestia:
	var gruppo := camera.get_tree().get_first_node_in_group(&"animali")
	if not gruppo:
		return null
	var meglio: Bestia = null
	var quanto := 3.0  # m: più lontano di così non è lui
	for b: Bestia in gruppo.get("bestie"):
		var d := b.global_position.distance_to(dove)
		if b.specie == specie and b.is_visible_in_tree() and d < quanto:
			quanto = d
			meglio = b
	return meglio


func _punto() -> Vector3:
	return bestia.global_position + Vector3.UP * float(MISURE[bestia.specie][1])


## abbastanza lontano perché stia tutto nella parte libera dello schermo, in altezza e in larghezza
func _distanza(camera: CameraNonna) -> float:
	var s := camera.get_viewport().get_visible_rect().size
	var libero := camera.riquadro_libero()
	var apre := 2.0 * tan(deg_to_rad(CAMPO) / 2.0) * RIEMPIE / maxf(1.0, s.y)
	var ingombro: float = MISURE[bestia.specie][0]
	return maxf(0.45, ingombro / (apre * maxf(1.0, minf(libero.size.x, libero.size.y))))


func _posto(camera: CameraNonna, giro: float, alzo: float, lontano: float) -> Vector3:
	var q := _mira + Vector3(sin(giro) * cos(alzo), sin(alzo), cos(giro) * cos(alzo)) * lontano
	if bestia.nel_mondo:
		q.y = maxf(q.y, Quote.altezza(q.x, q.z) + 0.2)
		q = camera.ostacoli.libera(_mira, q, camera.ostacoli._maglie, lontano * 0.4)
		return camera.ostacoli.stacca(_mira, q, false, lontano * 0.4)
	q = Stanze.dentro_le_mura(q)
	q = camera.ostacoli.libera(_mira, q, camera.ostacoli.maglie_casa(), lontano * 0.4)
	return camera.ostacoli.stacca(_mira, q, true, lontano * 0.4)


## Il primo angolo pulito: di tre quarti sul muso, senza muri, foglie, la nonna o un'altra bestia in mezzo
func _scegli_angolo(camera: CameraNonna) -> void:
	var muso := bestia.global_rotation.y
	var da_dove := camera.global_position - _mira
	var adesso := atan2(da_dove.x, da_dove.z)
	var voto := INF
	for alzo: float in ALZI:
		for i in GIRI.size():
			var giro: float = muso + GIRI[i]
			# conta vedergli il muso; fra due angoli simili si prende quello dalla parte in cui si è già
			var v: float = absf(GIRI[i]) * 4.0 + absf(angle_difference(adesso, giro)) * 0.8 + alzo * 3.0
			if v >= voto:
				continue
			var q := _mira + Vector3(sin(giro) * cos(alzo), sin(alzo), cos(giro) * cos(alzo)) * _lontano
			if _coperto(camera, q):
				continue
			voto = v
			_giro = giro
			_alzo = alzo
	if voto == INF:
		_giro = adesso
		_alzo = 0.85


func _coperto(camera: CameraNonna, q: Vector3) -> bool:
	var o := camera.ostacoli
	if bestia.nel_mondo:
		if q.y < Quote.altezza(q.x, q.z) + 0.2 or o.colpisce(_mira, q) or o.tocca(q, o._maglie):
			return true
		if o.in_chioma(q) or o.chioma_in_mezzo(_mira, q):
			return true
	else:
		# in casa si deve vedere anche la testa: il gatto sta spesso sotto una panca o una sedia
		var testa := _mira + Vector3(sin(bestia.global_rotation.y), 0.3, cos(bestia.global_rotation.y)) * 0.2
		if Stanze.dentro_le_mura(q).distance_to(q) > 0.01 or o.colpisce(_mira, q, o.maglie_casa()):
			return true
		if o.mobile_in_mezzo(_mira, q) or o.mobile_in_mezzo(testa, q):
			return true
	var n := Gioco.nonna
	if n and n.is_visible_in_tree():
		var vicina := Geometry3D.get_closest_point_to_segment(n.global_position + Vector3.UP, _mira, q)
		if Vector2(vicina.x - n.global_position.x, vicina.z - n.global_position.z).length() < 0.45 and vicina.y < n.testa().y + 0.3:
			return true
	for b: Bestia in bestia.altri:
		if b != bestia and b.is_visible_in_tree() and b.altezza_corpo() >= 0.2:
			var c := b.global_position + Vector3.UP * b.altezza_corpo() * 0.6
			if Geometry3D.get_closest_point_to_segment(c, _mira, q).distance_to(c) < b.altezza_corpo() * 0.7:
				return true
	return false
