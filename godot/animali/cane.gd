class_name Cane
extends Bestia
## Il cane della masseria, davanti al portale: fa la guardia seduto, gironzola, si gratta, dorme di notte; se la nonna
## passa vicino le va incontro scodinzolando e si siede a guardarla.

var corpo: Quadrupede
var _pausa_incontro := 0.0
var _tocchi := 0
var _curioso := 0.0  ## s che restano con la testa piegata


func prepara() -> void:
	specie = &"cane"
	recinto = Recinto.new(Rect2(2.0, -7.6, 14.0, 9.0), 0.45)
	largo = 0.3
	vel_voluta = 0.6
	giro_max = 2.4  # più svelto, da fermo, le zampe non gli stanno dietro
	corpo = Quadrupede.new()
	add_child(corpo)
	corpo.prepara(Modelli.cane(), Ricette.cane())
	corpo.passo_lungo = 0.5
	corpo.alza_piede = 0.06
	corpo.andatura.durata_min = 0.28  # scansandosi trotta: le zampe devono stargli dietro
	vel_scanso = 1.2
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
	if stato == &"scansa":
		cambia(&"guardia", randf_range(4.0, 9.0))
	elif stato == &"gira":
		cambia(&"guardia" if r < 0.55 else (&"gratta" if r < 0.75 else &"annusa"), randf_range(3.0, 8.0))
	elif r < 0.65 and not calmo:
		cambia(&"gira", 1.0)
	else:
		cambia(&"guardia", randf_range(4.0, 9.0))


func entra() -> void:
	var v := corpo.voglio
	for k: String in ["sdraiato", "seduto", "gratta", "collo", "testa", "collo_gira", "testa_gira", "abbassa", "coda_alza", "zampa", "testa_inclina", "orecchie"]:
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
			# il muso sulle zampe davanti, la coda per terra
			v.sdraiato = 1.0
			v.collo = 1.3
			v.testa = -0.3
			v.collo_gira = 0.25
			v.coda_alza = -1.0
		&"scansa":
			fermati()
			v.coda_alza = 0.3
		&"incontro":
			pass
		&"festa":
			v.seduto = 1.0
			v.collo = -0.25
		&"tocco":
			fermati()
			_tocchi += 1
			v.orecchie = -0.2


func pronta_a_muovere() -> bool:
	return corpo.in_piedi()


func ritta() -> float:
	return 1.0 if corpo == null else corpo.ritto()


func riposa_piedi() -> void:
	if corpo:
		corpo.andatura.pronta = false


## Toccato, fa due salti di festa voltandosi; poi si siede, dà la zampa, piega la testa e abbaia contento
func reagisci() -> void:
	super()
	cambia(&"tocco", DURATA_TOCCO)


func _scena(dt: float) -> void:
	var v := corpo.voglio
	var t := da_tocco()
	var scatto := t < 0.95
	volgi_a(guarda_chi, dt, 0.25, 7.0 if scatto else 0.0)
	var a := angolo_verso(guarda_chi, 1.0)
	# due saltini subito, e uno piccolo a ogni «bau»
	corpo.alzata = 0.0 if calmo else balzo(t, 0.24, 0.42) + balzo(t, 0.15, 0.36, 0.5) + balzo(t, 0.07, 0.2, 4.7) + balzo(t, 0.07, 0.2, 5.25)
	v.sdraiato = 0.0
	v.seduto = 0.0 if scatto or in_scanso > 0.0 else 1.0
	v.collo_gira = a * 0.65
	v.testa_gira = a * 0.4
	v.collo = -0.45 if scatto else -0.2
	v.testa = -0.4 if scatto else -0.15
	v.orecchie = -0.5 if scatto else -0.2
	v.coda_alza = 0.8 if scatto else 0.0
	v.coda_onda = 0.6
	v.coda_ritmo = 14.0
	# dà la zampa (due volte se è la seconda carezza), poi testa di lato, poi due «bau»
	v.zampa = 1.0 if (t > 1.8 and t < 3.4) else 0.0
	v.testa_inclina = (0.45 if _tocchi % 2 == 1 else -0.45) if (t > 3.5 and t < 4.6) else 0.0
	if t > 4.7 and t < 5.9 and fmod(t - 4.7, 0.55) < 0.2:
		v.testa = -0.6
		v.collo = -0.35
	corpo.morbido = 12.0 if t < 1.0 else 7.0


func anima(dt: float) -> void:
	var v := corpo.voglio
	corpo.morbido = 12.0 if stato == &"scansa" else 4.0
	var d := distanza_nonna()
	_pausa_incontro = maxf(0.0, _pausa_incontro - dt)
	corpo.alzata = 0.0
	if fermo_per > 0.0 and stato == &"tocco":
		_scena(dt)
		corpo.velocita = velocita
		corpo.aggiorna(dt)
		return
	if d < 6.5 and _pausa_incontro <= 0.0 and stato != &"incontro" and stato != &"dorme" and not calmo:
		_pausa_incontro = 15.0
		cambia(&"incontro", 6.0)
	if stato == &"incontro":
		var n := dov_e_la_nonna()
		# finché lei cammina nei paraggi le va dietro
		if nonna_ferma_da < 0.3 and d < 7.0:
			_resta = maxf(_resta, 2.0)
		if n == Vector3.INF or _resta < 0.1:
			fermati()
			cambia(&"festa", 5.0)
		elif d > 1.45:
			if not in_cammino() or fmod(_t, 0.5) < dt:
				var qui := Vector2(n.x, n.z)
				var meta := qui + (piano() - qui).normalized() * 1.15
				if nonna_va.length() > 0.2:  # le sta dietro e di fianco, mai davanti ai piedi
					var avanti := nonna_va.normalized()
					var lato := avanti.orthogonal()
					meta = qui - avanti * 0.9 + lato * (0.8 if (piano() - qui).dot(lato) >= 0.0 else -0.8)
				vai(meta, 1.25 if d > 2.6 else 0.85)
		elif nonna_ferma_da > 0.6:
			fermati()
			cambia(&"festa", 6.0)
		else:
			fermati()
	var contento := stato == &"festa" or stato == &"incontro" or d < 3.0
	v.coda_onda = 0.55 if contento and stato != &"dorme" else (0.0 if stato == &"dorme" else 0.08)
	v.coda_ritmo = 13.0 if contento else 3.0
	if stato in [&"guardia", &"festa"]:
		var n := dov_e_la_nonna()
		var a := sin(_t * 0.37) * 0.5
		if d < 6.0:
			a = angolo_verso(n, 1.1)
		v.collo_gira = a * 0.65
		v.testa_gira = a * 0.4
		v.testa = -0.25 if d < 2.5 else 0.05
		# mai una statua: ogni tanto piega la testa di lato
		_curioso = maxf(0.0, _curioso - dt)
		if _curioso <= 0.0 and randf() < dt * 0.12:
			_curioso = randf_range(0.8, 1.8)
			v.testa_inclina = 0.35 * (1.0 if randf() < 0.5 else -1.0)
		elif _curioso <= 0.0:
			v.testa_inclina = 0.0
	corpo.velocita = velocita
	corpo.aggiorna(dt)
