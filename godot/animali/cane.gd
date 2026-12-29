class_name Cane
extends Bestia
## Il cane della masseria, davanti al portale: fa la guardia seduto, gironzola, si gratta, dorme di notte; se la nonna
## passa vicino le va incontro scodinzolando e si siede a guardarla.

## vezzi: che cosa si può fare seduti, ritti, stesi ([s minimi, massimi])
const SEDUTO := {&"guarda": Vector2(2.2, 3.6), &"gratta": Vector2(1.8, 2.6), &"annusa_aria": Vector2(1.4, 2.2),
	&"zampa": Vector2(2.2, 3.2), &"sbadiglio": Vector2(1.3, 1.8), &"testa_storta": Vector2(1.2, 2.0), &"scodinzola": Vector2(1.5, 2.8)}
const RITTO := {&"annusa_terra": Vector2(2.4, 3.6), &"scrolla": Vector2(1.0, 1.3), &"stira": Vector2(2.0, 2.6),
	&"guarda": Vector2(2.0, 3.2), &"scodinzola": Vector2(1.5, 2.5)}
const APPENA_STESO := {&"orecchie": Vector2(0.6, 1.0), &"coda": Vector2(1.2, 2.2)}
const STESO := {&"orecchie": Vector2(0.6, 1.0), &"coda": Vector2(1.2, 2.2), &"alza_testa": Vector2(2.0, 3.2)}

## la sua cuccia davanti al portale: di notte dorme lì, fuori dalla strada delle galline che vanno al riparo (steso in
## mezzo, ne lasciava una a spingergli contro fino al mattino)
const CUCCIA := Vector2(9.8, -4.9)

var corpo: Quadrupede
var vezzi := Vezzi.new(Vector2(0.5, 2.2))
var _da := 0.0  ## s nello stato
var _alzarsi := 0.0  ## s che restano seduto, alzandosi da steso (prima il davanti, poi la groppa)
var _pausa_incontro := 0.0
var _tocchi := 0
var _curioso := 0.0  ## s che restano con la testa piegata
var _volta_a := NAN  ## verso dove si gira, sul posto, per tirare muso o coda fuori da un muro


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
	# arrivato col muso o la coda in un muro (le caselle del suo prato sono di 25 cm): prima di mettersi a fare altro
	# si volta, sul posto, dalla parte più vicina dove ci sta tutto
	var giro := _giro_fuori_dal_muro()
	if giro != 0.0 and corpo.in_piedi():
		cambia(&"ferma", absf(giro) / giro_max + 0.3)
		_volta_a = _yaw + giro
		return
	if Ambiente.notte_k > 0.6:
		if piano().distance_to(CUCCIA) > 0.8 and not calmo:
			cambia(&"gira", 1.0)
			vai(CUCCIA, 0.7)
		else:
			cambia(&"dorme", randf_range(20.0, 40.0))
		return
	var r := randf()
	if stato == &"scansa":
		cambia(&"guardia", randf_range(4.0, 9.0))
	elif stato == &"gira":
		cambia(&"guardia" if r < 0.35 else (&"ferma" if r < 0.7 else (&"gratta" if r < 0.82 else &"annusa")), randf_range(4.0, 8.0))
	elif r < 0.65 and not calmo:
		cambia(&"gira", 1.0)
	else:
		cambia(&"guardia", randf_range(4.0, 9.0))


## Di quanto girarsi perché il corpo stia tutto fuori dai muri (0: ci sta già, o non c'è verso)
func _giro_fuori_dal_muro() -> float:
	var c: Array = Ingombro.CORPI[specie]
	for i in 13:
		for verso: float in [1.0, -1.0]:
			var a := _yaw + verso * i * PI / 12.0
			var avanti := Vector2(sin(a), cos(a))
			var libero := true
			for k in 7:
				var p := piano() + avanti * lerpf(c[0], c[1], k / 6.0)
				libero = libero and not Recinto.ostacolo(p.x, p.y)
			if libero:
				return verso * i * PI / 12.0
	return 0.0


func entra() -> void:
	_volta_a = NAN
	var v := corpo.voglio
	var era_steso: bool = v.sdraiato > 0.5
	_da = 0.0
	_alzarsi = 0.0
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
			v.collo = 1.35  # la testa giù e di lato, incontro alla zampa che gratta
			v.testa = 0.2
			v.collo_gira = 1.9
			v.testa_inclina = 0.6
		&"annusa":
			v.collo = 1.25
			v.testa = -0.2
			v.abbassa = 0.02
		&"dorme":
			# prima si siede (in `anima` poi scivola giù), il muso sulle zampe davanti, la coda per terra
			v.seduto = 1.0
			v.collo = 1.3
			v.testa = -0.3
			v.collo_gira = 0.75  # raccolto da un lato, il muso verso le zampe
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
	if era_steso and stato in [&"ferma", &"gira", &"annusa"]:
		v.seduto = 1.0
		_alzarsi = 0.45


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
	vezzi.smetti()
	corpo.vezzo_peso = 0.0
	corpo.scosse = {}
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
	# seduto ha già il petto ritto: con la testa anche alzata restava col naso al cielo e il collo a tubo
	v.collo = -0.45 if scatto else 0.35
	v.testa = -0.4 if scatto else 0.3
	v.orecchie = -0.5 if scatto else -0.2
	v.coda_alza = 0.8 if scatto else 0.0
	v.coda_onda = 0.6
	v.coda_ritmo = 14.0
	# dà la zampa (due volte se è la seconda carezza), poi testa di lato, poi due «bau»
	v.zampa = 1.0 if (t > 1.8 and t < 3.4) else 0.0
	v.testa_inclina = (0.45 if _tocchi % 2 == 1 else -0.45) if (t > 3.5 and t < 4.6) else 0.0
	if t > 4.7 and t < 5.9 and fmod(t - 4.7, 0.55) < 0.2:
		v.testa = -0.15
		v.collo = 0.1
	corpo.morbido = 12.0 if t < 1.0 else 7.0


func anima(dt: float) -> void:
	var v := corpo.voglio
	corpo.morbido = 12.0 if stato == &"scansa" else 4.0
	var d := distanza_nonna()
	if not is_nan(_volta_a):
		_yaw += clampf(angle_difference(_yaw, _volta_a), -giro_max * dt, giro_max * dt)
		rotation.y = _yaw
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
	_da += dt
	if stato == &"dorme" and _da > 0.7:
		v.sdraiato = 1.0
		v.seduto = 0.0
	if _alzarsi > 0.0:
		_alzarsi -= dt
		if _alzarsi <= 0.0:
			v.seduto = 0.0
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
	_vezzo(dt)
	corpo.velocita = velocita
	corpo.aggiorna(dt)


func _si_puo() -> Dictionary:
	if calmo or fermo_per > 0.0 or in_scanso > 0.0 or _alzarsi > 0.0:
		return {}
	if in_cammino():
		return {&"fiuta": Vector2(1.4, 2.6)} if stato == &"gira" else {}
	match stato:
		&"guardia", &"festa":
			return SEDUTO
		&"ferma", &"gira":
			return RITTO
		&"dorme":  # la testa la rialza solo dopo essersi assestato
			return STESO if _da > 6.0 else APPENA_STESO
	return {}


## Mai una statua: annusa, si gratta, si lecca la zampa, si stiracchia, si scrolla, guarda di qua e di là
func _vezzo(dt: float) -> void:
	vezzi.avanza(dt, _si_puo())
	var k := vezzi.t
	var lato := vezzi.lato
	var posa := {}
	var colpi := {}
	match vezzi.nome:
		&"guarda":
			var g := sin(k * 1.8) * lato
			posa = {"collo_gira": g * 0.6, "testa_gira": g * 0.55, "testa": -0.1, "testa_inclina": 0.0}
		&"gratta":
			posa = {"gratta": 1.0, "collo": 1.35, "testa": 0.2, "collo_gira": 1.9, "testa_inclina": 0.6, "occhi": 0.2}
		&"annusa_aria":
			posa = {"collo": -0.4, "testa": -0.45, "collo_gira": 0.25 * lato}
			colpi = {"testa": sin(k * 15.0) * 0.07}
		&"zampa":
			posa = {"lecca": 1.0, "collo": 0.4, "testa": 0.55, "collo_gira": 0.12}
			colpi = {"testa": sin(k * 9.0) * 0.18, "collo": sin(k * 9.0) * 0.06}
		&"sbadiglio":
			posa = {"collo": 0.05, "testa": -0.65, "orecchie": 0.7, "occhi": 0.05}
		&"testa_storta":
			posa = {"testa_inclina": 0.55 * lato, "orecchie": -0.35, "collo": -0.2}
		&"scodinzola":
			posa = {"coda_onda": 0.75, "coda_ritmo": 13.0, "orecchie": -0.3, "testa": -0.2}
		&"annusa_terra", &"fiuta":
			var g := sin(k * 2.3) * lato
			posa = {"collo": 1.2, "testa": -0.2, "collo_gira": g * 0.45, "testa_gira": g * 0.25}
			colpi = {"testa": sin(k * 13.0) * 0.06}
			if vezzi.nome == &"annusa_terra":
				posa.abbassa = 0.025
				posa.coda_onda = 0.3
		&"scrolla":
			posa = {"collo": 0.3, "orecchie": 0.5, "occhi": 0.1}
			colpi = {"scrolla": 0.9, "coda_gira": sin(k * 22.0) * 0.5, "rollio": sin(k * 24.0) * 0.16}
		&"stira":
			posa = {"inchino": 1.0, "collo": -0.1, "testa": -0.35, "coda_alza": 0.7, "coda_onda": 0.35}
		&"orecchie":
			colpi = {"orecchie": sin(k * 24.0) * 0.35, "testa": sin(k * 6.0) * 0.04}
		&"coda":
			posa = {"coda_onda": 0.45, "coda_ritmo": 6.0}
		&"alza_testa":
			posa = {"collo": 0.25, "testa": -0.15, "collo_gira": 0.55 * lato, "testa_gira": 0.35 * lato}
	vezzi.vesti(corpo, posa, colpi)
