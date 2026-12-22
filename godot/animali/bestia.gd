class_name Bestia
extends Node3D
## Un animale della masseria: sta nel suo recinto, va da un punto all'altro girando piano e senza attraversare niente,
## alterna stati con le loro durate, guarda la nonna. Il corpo (maglia e animazione) lo mette chi la estende.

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
var fretta_tocco := 0.0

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


## Un tocco di chi gioca
func reagisci() -> void:
	Eventi.gesto.emit(specie, global_position + Vector3.UP * altezza_corpo())


func altezza_corpo() -> float:
	return 0.3


## Da estendere: muove il corpo
func anima(_dt: float) -> void:
	pass


func aggiorna(dt: float) -> void:
	_t += dt
	_resta -= dt
	fretta_tocco = maxf(0.0, fretta_tocco - dt)
	if _resta <= 0.0 and not in_cammino():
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
	velocita = move_toward(velocita, voluta, dt * maxf(vel_voluta, 0.3) * 2.5)
	rotation.y = _yaw
	if velocita > 0.001 and not _strada.is_empty():
		var d := _strada[0] - piano()
		var passo := d.normalized() * minf(velocita * dt, d.length())
		# mentre gira da ferma quasi non si sposta di lato
		var p := piano() + passo
		for b: Bestia in altri:
			if b != self and b.nel_mondo == nel_mondo:
				var v: Vector2 = p - b.piano()
				var minimo: float = (recinto.raggio + (b.recinto.raggio if b.recinto else 0.2)) * 0.8
				if v.length() < minimo and v.length() > 0.001:
					p += v.normalized() * (minimo - v.length()) * minf(1.0, dt * 6.0)
		if recinto.libero(p):
			position.x = p.x
			position.z = p.y
		elif recinto.libero(piano() + passo):
			position.x += passo.x
			position.z += passo.y
		else:
			_strada.clear()
			velocita = 0.0
	_fai_largo(dt)
	position.y = _quota(position.x, position.z)


## La nonna non si attraversa: se lei arriva addosso (lei non schiva nessuno) l'animale si sposta, anche da fermo.
## Il raggio è il suo più quello della bestia, a misura di quanto è lunga
func _fai_largo(dt: float) -> void:
	var n := dov_e_la_nonna()
	if n == Vector3.INF or recinto == null:
		return
	var v := piano() - Vector2(n.x, n.z)
	var minimo := 0.3 + recinto.raggio
	var d := v.length()
	if d >= minimo or d < 0.001:
		return
	var p := piano() + v / d * minf(minimo - d, 2.0 * dt)
	if not recinto.libero(p):
		# dietro ha un muro: scivola di lato
		p = piano() + v.orthogonal() / d * 1.2 * dt
	if recinto.libero(p):
		position.x = p.x
		position.z = p.y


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


func guarda_verso(p: Vector2) -> void:
	var d := p - piano()
	_yaw += clampf(angle_difference(_yaw, atan2(d.x, d.y)), -0.02, 0.02)
