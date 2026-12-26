class_name Bestia
extends Node3D
## Un animale della masseria: sta nel suo recinto, va da un punto all'altro girando piano e senza attraversare niente,
## alterna stati con le loro durate, guarda la nonna. Il corpo (maglia e animazione) lo mette chi la estende.

const DURATA_TOCCO := 6.5  ## s in cui chi è stato toccato resta fermo e si fa guardare
const GONNA := 0.29  ## m: il raggio della nonna all'altezza degli animali
const ANTICIPO := 0.9  ## s: ci si scansa guardando dove sarà, sennò si è già sotto la gonna
const PREAVVISO := 1.6  ## s: chi è seduto o sdraiato si alza quando lei sta per arrivargli addosso
const GIRO_SCANSO := 7.0  ## rad/s: togliendosi di mezzo ci si volta da quella parte, come chi trotta via

## da quanto la nonna non si muove (s), uguale per tutti: la aggiorna `animali.gd`
static var nonna_ferma_da := 0.0
## come si muove la nonna adesso (m/s sul piano), per tutti: la aggiorna `animali.gd`
static var nonna_va := Vector2.ZERO

var specie: StringName = &""
var recinto: Recinto
var stato: StringName = &"ferma"
var nel_mondo := true  ## gli animali in casa non seguono il terreno
var sopra := 0.0  ## quanto sta sopra il terreno (il gatto sul muretto)
var velocita := 0.0  ## m/s effettivi
var vel_voluta := 0.4
var giro_max := 2.5  ## rad/s
var calmo := false
var altri: Array = []  ## le altre bestie, per non pestarsi
var fermo_per := 0.0  ## s che restano dell'esibizione dopo un tocco
var guarda_chi := Vector3.INF  ## dov'era la camera al tocco
var largo := 0.3  ## spazio che lascia alla nonna
var vel_scanso := 2.4  ## m/s al massimo per togliersi di mezzo: oltre, le zampe non starebbero al passo
var in_scanso := 0.0  ## s per cui resta in piedi perché lei sta passando
const SALTO_VIA := 2.4  ## m/s di chi ha la gonna già addosso (oltre, le zampe non starebbero al passo)
const DRITTO := 0.15  ## m: chi è di lato meno di così rispetto alla sua strada le sta dritto davanti
const BLOCCATA_S := 1.5  ## s di passi senza avvicinarsi dopo i quali lascia perdere (un dietrofront ne chiede 1,3)

var _resta := 0.0
var _strada := PackedVector2Array()
var _tappa := Vector2.INF  ## la tappa a cui sta andando, per accorgersi se non avanza
var _tappa_minimo := 0.0  ## m: la minor distanza raggiunta da quella tappa
var _tappa_ferma := 0.0
var _yaw := 0.0
var _t := 0.0


func metti(x: float, z: float, yaw: float = 0.0) -> void:
	var p := Vector2(x, z)
	if recinto:
		p = recinto.vicino(p)
	position = Vector3(p.x, _quota(p.x, p.y), p.y)
	_yaw = yaw
	rotation.y = yaw
	_strada.clear()
	riposa_piedi()


## Da estendere: dopo uno spostamento improvviso le zampe si rimettono giù dove si è
func riposa_piedi() -> void:
	pass


## Da estendere: chi è sdraiato o seduto prima si alza, poi cammina
func pronta_a_muovere() -> bool:
	return true


func piano() -> Vector2:
	return Vector2(position.x, position.z)


func in_cammino() -> bool:
	return not _strada.is_empty()


func vai(a: Vector2, veloce: float = -1.0) -> void:
	if calmo or recinto == null:
		return
	if _strada.is_empty():
		_tappa = Vector2.INF  # camminata nuova: il conto di chi non avanza riparte
	_strada = recinto.percorso(piano(), a)
	if veloce > 0.0:
		vel_voluta = veloce


func fermati() -> void:
	_strada.clear()


func cambia(nuovo: StringName, durata: float) -> void:
	stato = nuovo
	_resta = durata
	entra()


## Da estendere: che cosa succede entrando nello stato e quando finisce il suo tempo
func entra() -> void:
	pass


func scegli() -> void:
	cambia(&"ferma", randf_range(2.0, 5.0))


## Un tocco di chi gioca: si ferma dov'è per qualche secondo e fa la sua scena (la estende ognuno)
func reagisci() -> void:
	fermo_per = DURATA_TOCCO
	fermati()
	velocita = 0.0
	var cam := get_viewport().get_camera_3d()
	guarda_chi = cam.global_position if cam else global_position + global_basis.z * 3.0
	Eventi.gesto.emit(specie, global_position + Vector3.UP * altezza_corpo())


## Secondi passati dal tocco
func da_tocco() -> float:
	return DURATA_TOCCO - fermo_per


## Si volta verso un punto; true quando è arrivato a «basta» radianti. «svelto» (rad/s) per gli scatti
func volgi_a(p: Vector3, dt: float, basta: float = 0.15, svelto: float = 0.0) -> bool:
	var scarto := angle_difference(_yaw, atan2(p.x - position.x, p.z - position.z))
	if absf(scarto) <= basta:
		return true
	var passo := (svelto if svelto > 0.0 else minf(giro_max, 2.2)) * dt
	_yaw += clampf(scarto, -passo, passo)
	return false


## L'altezza (m) di un saltino alto «alto» che parte a «da» secondi e ne dura «durata»
static func balzo(t: float, alto: float, durata: float, da: float = 0.0) -> float:
	return alto * sin(PI * (t - da) / durata) if t > da and t < da + durata else 0.0


## Una spintarella (da un'altra bestia o dalla nonna), solo dove c'è posto
func scosta(v: Vector2) -> void:
	for p: Vector2 in [piano() + v, piano() + Vector2(v.x, 0), piano() + Vector2(0, v.y)]:
		if recinto.libero(p):
			position = Vector3(p.x, _quota(p.x, p.y), p.y)
			return


func altezza_corpo() -> float:
	return 0.3


## Da estendere: muove il corpo
func anima(_dt: float) -> void:
	pass


func aggiorna(dt: float) -> void:
	_t += dt
	_resta -= dt
	in_scanso = maxf(0.0, in_scanso - dt)
	if fermo_per > 0.0:
		fermo_per = maxf(0.0, fermo_per - dt)
		fermati()
		if fermo_per <= 0.0:
			scegli()
	elif _resta <= 0.0 and not in_cammino():
		scegli()
	_muovi(dt)
	anima(dt)


func _quota(x: float, z: float) -> float:
	return (Quote.altezza(x, z) if nel_mondo else 0.0) + sopra


func _muovi(dt: float) -> void:
	var voluta := 0.0
	if not _strada.is_empty():
		var meta := _strada[0]
		var d := meta - piano()
		if d.length() < 0.06 + velocita * dt:
			_strada.remove_at(0)
		elif _bloccata(meta, d.length(), dt):
			_strada.clear()
		else:
			var verso := atan2(d.x, d.y)
			var scarto := angle_difference(_yaw, verso)
			_yaw += clampf(scarto, -giro_max * dt, giro_max * dt)
			voluta = vel_voluta * clampf(1.0 - absf(scarto) / 1.4, 0.08, 1.0)
			# l'ultimo tratto si fa frenando
			if _strada.size() == 1:
				voluta = minf(voluta, 0.08 + d.length() * 1.6)
			if not pronta_a_muovere():
				voluta = 0.0
				_yaw -= clampf(scarto, -giro_max * dt, giro_max * dt)
	velocita = move_toward(velocita, voluta, dt * maxf(vel_voluta, 0.3) * 2.5)
	if velocita > 0.001 and not _strada.is_empty():
		var d := _strada[0] - piano()
		var passo := d.normalized() * minf(velocita * dt, d.length())
		# mentre gira da ferma quasi non si sposta di lato
		var p := piano() + passo
		# rasente uno spigolo il passo corto può finire in una casella piena che la strada scavalca: si striscia lungo
		# un asse solo (sennò si restava inchiodati lì, a rifare sempre la stessa strada)
		var lungo_x := Vector2(passo.x, 0.0)
		var lungo_z := Vector2(0.0, passo.y)
		if recinto.libero(p):
			position.x = p.x
			position.z = p.y
		elif absf(passo.x) > passo.length() * 0.1 and recinto.libero(piano() + lungo_x):
			position.x += passo.x
		elif absf(passo.y) > passo.length() * 0.1 and recinto.libero(piano() + lungo_z):
			position.z += passo.y
		else:
			_strada.clear()
			velocita = 0.0
	rotation.y = _yaw
	_fai_largo(dt)
	position.y = _quota(position.x, position.z)


## In due che si puntano addosso, o con la meta sotto un'altra bestia, camminavano sul posto anche mezzo minuto
func _bloccata(meta: Vector2, lontano: float, dt: float) -> bool:
	if meta != _tappa or lontano < _tappa_minimo - 0.05:
		_tappa = meta
		_tappa_minimo = lontano
		_tappa_ferma = 0.0
	elif pronta_a_muovere():
		_tappa_ferma += dt
	if _tappa_ferma <= BLOCCATA_S:
		return false
	_tappa = Vector2.INF
	return true


## La nonna non si attraversa: se lei arriva addosso (lei non schiva nessuno) l'animale si toglie, anche da fermo.
## Chi è seduto o sdraiato prima si alza e poi si sposta: spinto com'è scivolava sul sedere, come trascinato
func _fai_largo(dt: float) -> void:
	var n := dov_e_la_nonna()
	if n == Vector3.INF or recinto == null:
		return
	var lei := Vector2(n.x, n.z)
	if in_arrivo(lei):
		alzati()
	var passo := scansata(lei, dt)
	if passo == Vector2.ZERO:
		return
	alzati()
	# chi l'ha addosso non finisce di alzarsi: scatta via mentre si tira su
	passo *= maxf(ritta(), 0.8) if addosso(lei) else ritta()
	var prima := piano()
	scosta(passo)
	if piano().distance_to(prima) < passo.length() * 0.3:
		scosta(passo.orthogonal())  # di là c'è un muro: scivola di lato
	volta_scansando(passo, dt, lei)


## Lei sta camminando proprio verso il suo posto?
func in_arrivo(lei: Vector2) -> bool:
	if nonna_va.length() <= 0.2 or piano().distance_to(lei) > 3.0:
		return false
	var e := Ingombro.estremi(self)
	var v := Geometry2D.get_closest_points_between_segments(lei, lei + nonna_va * PREAVVISO, e[0], e[1])
	return v[0].distance_to(v[1]) < GONNA + Ingombro.raggio(self) + 0.08


## Si mette (e resta) in piedi per lasciare il posto
func alzati() -> void:
	in_scanso = 1.2
	if fermo_per > 0.0:
		return  # la scena del tocco va avanti, ma in piedi
	if stato == &"scansa":
		_resta = maxf(_resta, 1.0)
	elif ritta() < 0.9:
		cambia(&"scansa", 1.2)


## Da estendere: quanto è ritta sulle zampe (0 = seduta o sdraiata, 1 = in piedi)
func ritta() -> float:
	return 1.0


## Voltarsi verso dove si sta scappando, se non sta già andando per conto suo. Il muso non passa davanti a «lei»: se
## per la via corta ci passerebbe, si gira dall'altra (sennò, scappando all'indietro, glielo metteva fra i piedi)
func volta_scansando(passo: Vector2, dt: float, lei := Vector2.INF) -> void:
	if in_cammino() or fermo_per > 0.0 or passo.length() < 0.4 * dt:
		return
	var scarto := angle_difference(_yaw, atan2(passo.x, passo.y))
	if lei != Vector2.INF and piano().distance_to(lei) < 0.8:  # da più lontano il muso non ci arriva
		var la := angle_difference(_yaw, atan2(lei.x - position.x, lei.y - position.z))
		if signf(la) == signf(scarto) and absf(la) < absf(scarto):
			scarto -= signf(scarto) * TAU
	_yaw += clampf(scarto, -GIRO_SCANSO * dt, GIRO_SCANSO * dt)
	rotation.y = _yaw


## Di quanto deve spostarsi in questo passo per non trovarsi sotto la gonna di «lei». Se lei cammina ci si toglie solo
## di lato rispetto a dove va (mai in avanti: se lo porterebbe dietro) e per tempo; se è ferma, via da lei.
## Conta il centro (il suo spazio più la gonna) e tutta la capsula dalla coda al muso
func scansata(lei: Vector2, dt: float) -> Vector2:
	if piano().distance_to(lei) > 2.5:
		return Vector2.ZERO
	var cammina := nonna_va.length() > 0.2
	var arrivo := lei + nonna_va * ANTICIPO if cammina else lei
	var e := Ingombro.estremi(self)
	var v := Geometry2D.get_closest_points_between_segments(lei, arrivo, e[0], e[1])
	var centro := Geometry2D.get_closest_point_to_segment(piano(), lei, arrivo)
	var manca := maxf(GONNA + Ingombro.raggio(self) - v[0].distance_to(v[1]), GONNA + largo - centro.distance_to(piano()))
	if manca <= 0.0:
		return Vector2.ZERO
	var via := piano() - lei
	if cammina:
		var lato := nonna_va.normalized().orthogonal()
		if via.dot(lato) < 0.0:
			lato = -lato
		# se da quella parte non c'è posto per togliersi, si passa dall'altra
		var serve := maxf(GONNA + largo - absf(via.dot(lato)), manca)
		if _fa_in_tempo(via, lato):
			if not c_e_posto(piano() + lato * serve) and c_e_posto(piano() - lato * serve):
				lato = -lato
			elif meglio_di_la(lei, lato) and c_e_posto(piano() - lato * serve):  # un animale si sposta, un muro no
				lato = -lato
		via = lato
	elif via.length() < 0.001:
		via = Vector2.RIGHT
	# se ce l'ha già addosso salta via: il cane, che si toglie piano quanto lei cammina, altrimenti le restava dentro
	return via.normalized() * minf(manca, (maxf(vel_scanso, SALTO_VIA) if addosso(lei) else vel_scanso) * dt)


## Passare dall'altra parte vuol dire attraversarle la strada: si fa solo se le è quasi dritto davanti (un lato vale
## l'altro) o se ci riesce prima che lei arrivi. Sennò un pulcino appena sfiorato le finiva sotto i piedi
func _fa_in_tempo(via: Vector2, lato: Vector2) -> bool:
	var di_lato := via.dot(lato)
	if di_lato < DRITTO:
		return true
	var lei_arriva := (via.dot(nonna_va.normalized()) - GONNA - Ingombro.raggio(self)) / nonna_va.length()
	return lei_arriva > (di_lato + GONNA + largo) / vel_scanso


## La gonna lo tocca già
func addosso(lei: Vector2) -> bool:
	var e := Ingombro.estremi(self)
	return Geometry2D.get_closest_point_to_segment(lei, e[0], e[1]).distance_to(lei) < GONNA + Ingombro.raggio(self)


## Da estendere: conviene togliersi dall'altra parte?
func meglio_di_la(_lei: Vector2, _lato: Vector2) -> bool:
	return false


## Ci si può mettere lì?
func c_e_posto(p: Vector2) -> bool:
	return recinto == null or recinto.libero(p)


## La nonna, se è all'aperto e si vede (altrimenti INF)
func dov_e_la_nonna() -> Vector3:
	var n := Gioco.nonna
	if n == null or not is_instance_valid(n) or not nel_mondo or n.dentro:
		return Vector3.INF
	return n.global_position


func distanza_nonna() -> float:
	var p := dov_e_la_nonna()
	return INF if p == Vector3.INF else Vector2(p.x, p.z).distance_to(piano())


## Di quanto dovrebbe girare il collo per guardare il punto (rad, limitato)
func angolo_verso(p: Vector3, limite: float = 1.2) -> float:
	return clampf(angle_difference(_yaw, atan2(p.x - position.x, p.z - position.z)), -limite, limite)


## Si gira piano verso chi guarda, solo se è troppo di lato per il collo e solo se è in piedi
func guarda_verso(p: Vector2, dt: float, oltre: float = 0.0) -> void:
	var d := p - piano()
	var scarto := angle_difference(_yaw, atan2(d.x, d.y))
	if pronta_a_muovere() and absf(scarto) > oltre:
		_yaw += clampf(scarto, -1.2 * dt, 1.2 * dt)
