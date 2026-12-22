class_name Cane
extends Bestia
## Il cane della masseria, davanti al portale: fa la guardia seduto, gironzola, si gratta, dorme di notte; se la nonna
## passa vicino le va incontro scodinzolando e si siede a guardarla.

var corpo: Quadrupede
var _pausa_incontro := 0.0
var _tocchi := 0
var _chi_tocca := Vector3.INF  ## dove sta chi gioca (la camera), quando lo chiama


func prepara() -> void:
	specie = &"cane"
	recinto = Recinto.new(Rect2(2.0, -7.6, 14.0, 9.0), 0.3)
	vel_voluta = 0.6
	giro_max = 3.0
	corpo = Quadrupede.new()
	add_child(corpo)
	corpo.prepara(Modelli.cane(), Ricette.cane())
	corpo.passo_lungo = 0.5
	corpo.alza_piede = 0.06
	metti(9.8, -4.9, 0.3)
	corpo.pianta()
	cambia(&"guardia", randf_range(5.0, 10.0))


func altezza_corpo() -> float:
	return 0.45


func scegli() -> void:
	if Ambiente.notte_k > 0.6:
		cambia(&"dorme", randf_range(20.0, 40.0))
		return
	var r := randf()
	if stato == &"gira":
		cambia(&"guardia" if r < 0.55 else (&"gratta" if r < 0.75 else &"annusa"), randf_range(3.0, 8.0))
	elif r < 0.65 and not calmo:
		cambia(&"gira", 1.0)
	else:
		cambia(&"guardia", randf_range(4.0, 9.0))


func entra() -> void:
	var v := corpo.voglio
	for k: String in ["sdraiato", "seduto", "gratta", "collo", "testa", "collo_gira", "testa_gira", "abbassa", "coda_alza"]:
		v[k] = 0.0
	match stato:
		&"guardia":
			v.seduto = 1.0
			v.collo = -0.15
		&"gira":
			vai(recinto.a_caso(Vector2(9.5, -4.0), 4.5, 1.2), 0.6)
		&"gratta":
			v.seduto = 1.0
			v.gratta = 1.0
			v.collo = 0.35
			v.collo_gira = 0.55
		&"annusa":
			v.collo = 1.25
			v.testa = -0.2
			v.abbassa = 0.02
		&"dorme":
			v.sdraiato = 1.0
			v.collo = 0.85
			v.testa = 0.2
			v.collo_gira = 0.5
		&"incontro":
			pass
		&"festa":
			v.seduto = 1.0
			v.collo = -0.25
		&"abbaia":
			fermati()
			v.collo = -0.2


## Una volta viene verso chi l'ha chiamato e si siede a farsi accarezzare, una volta abbaia e fa le feste sul posto
func reagisci() -> void:
	super()
	_tocchi += 1
	var cam := get_viewport().get_camera_3d()
	_chi_tocca = cam.global_position if cam else Vector3.INF
	fretta_tocco = 9.0
	if _tocchi % 2 == 1 and _chi_tocca != Vector3.INF and not calmo:
		var verso := Vector2(_chi_tocca.x, _chi_tocca.z) - piano()
		cambia(&"vieni", 7.0)
		vai(recinto.vicino(piano() + verso.limit_length(maxf(0.0, verso.length() - 1.3))), 0.9)
	else:
		cambia(&"abbaia", 1.6)


func anima(dt: float) -> void:
	var v := corpo.voglio
	var d := distanza_nonna()
	_pausa_incontro = maxf(0.0, _pausa_incontro - dt)
	if d < 6.5 and _pausa_incontro <= 0.0 and stato != &"incontro" and stato != &"dorme" and stato != &"abbaia" and stato != &"vieni" and fretta_tocco <= 0.0 and not calmo:
		_pausa_incontro = 40.0
		cambia(&"incontro", 8.0)
	if stato == &"incontro":
		var n := dov_e_la_nonna()
		if n == Vector3.INF or _resta < 0.1:
			fermati()
			cambia(&"festa", 5.0)
		elif d > 1.3:
			if not in_cammino() or fmod(_t, 0.7) < dt:
				var verso := (piano() - Vector2(n.x, n.z)).normalized()
				vai(Vector2(n.x, n.z) + verso * 1.0, 0.85)
		else:
			fermati()
			cambia(&"festa", 6.0)
	if stato == &"vieni" and (not in_cammino() or _resta < 0.1):
		fermati()
		cambia(&"festa", 5.0)
	var contento := stato == &"vieni" or stato == &"festa" or stato == &"incontro" or stato == &"abbaia" or d < 3.0
	v.coda_onda = 0.55 if contento and stato != &"dorme" else (0.0 if stato == &"dorme" else 0.08)
	v.coda_ritmo = 13.0 if contento else 3.0
	if stato in [&"guardia", &"festa", &"abbaia"]:
		var n := dov_e_la_nonna()
		var a := sin(_t * 0.37) * 0.5
		var chi := _chi_tocca if fretta_tocco > 0.0 else (n if d < 6.0 else Vector3.INF)
		if chi != Vector3.INF:
			a = angolo_verso(chi, 1.1)
			guarda_verso(Vector2(chi.x, chi.z))
		v.collo_gira = a * 0.65
		v.testa_gira = a * 0.4
		v.testa = -0.25 if d < 2.5 else 0.05
	if stato == &"abbaia":
		v.testa = -0.45 if fmod(_t, 0.45) < 0.18 else 0.1
	corpo.velocita = velocita
	corpo.aggiorna(dt)
