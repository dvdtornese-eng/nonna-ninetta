class_name Bestia
extends Node3D
## Un animale della masseria: sta nel suo recinto, va da un punto all'altro girando piano e senza attraversare niente,
## alterna stati con le loro durate, guarda la nonna. Il corpo (maglia e animazione) lo mette chi la estende.

const DURATA_TOCCO := 6.5  ## s in cui chi è stato toccato resta fermo e si fa guardare

## da quanto la nonna non si muove (s), uguale per tutti: la aggiorna `animali.gd`
static var nonna_ferma_da := 0.0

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

var _resta := 0.0
var _strada := PackedVector2Array()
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


## Si volta verso un punto; true quando è arrivato a «basta» radianti
func volgi_a(p: Vector3, dt: float, basta: float = 0.15) -> bool:
	var scarto := angle_difference(_yaw, atan2(p.x - position.x, p.z - position.z))
	if absf(scarto) <= basta:
		return true
	_yaw += clampf(scarto, -minf(giro_max, 2.2) * dt, minf(giro_max, 2.2) * dt)
	return false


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
		if recinto.libero(p):
			position.x = p.x
			position.z = p.y
		elif recinto.libero(piano() + passo):
			position.x += passo.x
			position.z += passo.y
		else:
			_strada.clear()
			velocita = 0.0
	rotation.y = _yaw
	_fai_largo(dt)
	position.y = _quota(position.x, position.z)


## La nonna non si attraversa: se lei arriva addosso (lei non schiva nessuno) l'animale si sposta, anche da fermo.
## Conta il centro (il suo spazio più la gonna) e tutta la capsula dalla coda al muso
func _fai_largo(dt: float) -> void:
	var n := dov_e_la_nonna()
	if n == Vector3.INF or recinto == null:
		return
	var lei := Vector2(n.x, n.z)
	var v := piano() - lei
	if v.length() > 2.0:
		return
	var manca := 0.3 + largo - v.length()
	var e := Ingombro.estremi(self)
	var vicino := Geometry2D.get_closest_point_to_segment(lei, e[0], e[1])
	var manca_corpo := 0.29 + Ingombro.raggio(self) - vicino.distance_to(lei)
	if manca_corpo > maxf(manca, 0.0):
		manca = manca_corpo
		v = vicino - lei
	if manca <= 0.0 or v.length() < 0.001:
		return
	var passo := v.normalized() * minf(manca, 2.0 * dt)
	var prima := piano()
	scosta(passo)
	if piano().distance_to(prima) < passo.length() * 0.3:
		scosta(v.orthogonal().normalized() * 1.2 * dt)  # dietro ha un muro: scivola di lato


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
