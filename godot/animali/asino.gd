class_name Asino
extends Bestia
## L'asino di Martina Franca al belvedere, accanto al sedile di pietra che guarda il mare: bruca, si guarda attorno, fa
## due passi, raglia se lo si tocca, di notte riposa con la testa bassa e un posteriore sollevato sulla punta.

## il suo pezzo di prato: di qui si vedono insieme lui, il sedile, il mare e la barchetta, e restano liberi il posto
## della nonna e le sue strade (le cassette delle olive a ovest, il sedile a sud)
const CASA := Rect2(2.0, 31.0, 0.75, 0.5)
const ORIENTATO := 1.5  ## rad: il muso verso chi guarda dal belvedere, sennò finisce dietro la nonna
## brucare davvero: il muso arriva all'erba davanti agli zoccoli, col collo teso in avanti e le gambe quasi dritte
const BRUCA := {&"collo": 2.1, &"testa": -1.05, &"bruca": 1.0, &"abbassa": 0.04, &"allunga": 0.55, &"collo_gira": 0.0, &"testa_gira": 0.0}
const VICINO := 2.3  ## m dal muso: la visuale più vicina di così, e con la nonna dietro, lo trova che bruca

## vezzi: ritto a guardare, con la testa nell'erba, di notte ([s minimi, massimi])
const IN_GUARDIA := {&"scrolla": Vector2(0.8, 1.1), &"zampa": Vector2(0.9, 1.2), &"mosche": Vector2(1.4, 2.4), &"fianco": Vector2(2.2, 3.2),
	&"orecchie": Vector2(1.1, 1.8), &"annusa": Vector2(2.2, 3.2), &"lontano": Vector2(2.0, 3.0)}
const NELL_ERBA := {&"mosche": Vector2(1.4, 2.4), &"orecchie": Vector2(1.0, 1.6), &"su": Vector2(2.2, 3.4)}
const SENZA_ALZARE := {&"mosche": Vector2(1.4, 2.4), &"orecchie": Vector2(1.0, 1.6)}
const DI_NOTTE := {&"orecchie": Vector2(1.0, 1.6), &"mosche": Vector2(1.0, 1.6)}

var corpo: Quadrupede
var vezzi := Vezzi.new(Vector2(0.5, 2.2))
var _da := 0.0  ## s nello stato
var _guarda := 0.0
var _pausa_saluto := 0.0


func prepara() -> void:
	specie = &"asino"
	recinto = Recinto.new(CASA, 0.2)
	largo = 0.55
	vel_voluta = 0.45
	giro_max = 1.2
	corpo = Quadrupede.new()
	add_child(corpo)
	corpo.prepara(Modelli.scena("asino"), Ricette.asino())
	corpo.passo_lungo = 0.6
	corpo.alza_piede = 0.11
	corpo.morbido = 2.2
	metti(2.3, 31.3, ORIENTATO)
	corpo.pianta()
	cambia(&"bruca", randf_range(5.0, 9.0))


func altezza_corpo() -> float:
	return 1.1


func scegli() -> void:
	if Ambiente.notte_k > 0.6:
		cambia(&"riposa", randf_range(12.0, 25.0))
	else:
		var r := randf()
		if stato == &"saluta":
			cambia(&"guarda", randf_range(3.0, 5.0))
		elif stato == &"bruca" and r < 0.6:
			cambia(&"cammina", 0.5)
		elif r < 0.8:
			cambia(&"bruca", randf_range(6.0, 12.0))
		else:
			cambia(&"guarda", randf_range(3.0, 6.0))


func entra() -> void:
	_da = 0.0
	var v := corpo.voglio
	v.collo = 0.0
	v.testa = 0.0
	v.bruca = 0.0
	v.abbassa = 0.0
	v.orecchie = 0.0
	v.bocca = 0.0
	v.pompa = 0.0
	v.collo_gira = 0.0
	v.testa_gira = 0.0
	v.coda_alza = 0.0
	v.beccheggio = 0.0
	v.allunga = 0.0
	v.zampa = 0.0
	v.scrolla = 0.0
	v.testa_inclina = 0.0
	match stato:
		&"bruca":
			# il muso arriva all'erba davanti agli zoccoli, col collo teso in avanti e le gambe quasi dritte
			v.collo = 2.1
			v.testa = -1.05
			v.bruca = 1.0
			v.abbassa = 0.04  # le gambe elastiche lo reggono senza piegare le ginocchia
			v.beccheggio = -0.12
			v.allunga = 0.55
		&"cammina":
			vai(recinto.a_caso(piano(), 0.7, 0.3), 0.3)
		&"guarda":
			_guarda = randf_range(-0.9, 0.9)
		&"riposa":
			v.collo = 0.8
			v.testa = 0.25
			v.orecchie = 0.55
			v.abbassa = 0.02
		&"raglia":
			fermati()
			v.orecchie = -0.25


func pronta_a_muovere() -> bool:
	return corpo.in_piedi()


func riposa_piedi() -> void:
	if corpo:
		corpo.andatura.pronta = false


## Toccato, sobbalza buttando su la testa; poi pianta le zampe, raglia, si scrolla, fa sì e batte lo zoccolo
func reagisci() -> void:
	super()
	vezzi.smetti()
	corpo.vezzo_peso = 0.0
	corpo.scosse = {}
	cambia(&"raglia", DURATA_TOCCO)


func _scena(dt: float) -> void:
	var v := corpo.voglio
	var t := da_tocco()
	var scatto := t < 0.55
	volgi_a(guarda_chi, dt, 0.7, 3.0 if scatto else 0.0)
	var a := angolo_verso(guarda_chi, 1.2)
	var raglio := t >= 0.55 and t < 3.0
	var cenni := t > 4.4
	corpo.alzata = 0.0 if calmo else balzo(t, 0.16, 0.45)
	v.collo_gira = 0.0 if raglio else a * 0.55
	v.testa_gira = 0.0 if raglio else a * 0.4
	# il raglio: collo teso in avanti, muso un po' alzato, bocca spalancata sull'«i» e socchiusa sull'«oh», con i
	# fianchi che pompano; i cenni: sì, sì
	var fiato := sin((t - 0.55) * 7.5)
	v.collo = 0.55 if raglio else (-0.1 + (0.35 * maxf(0.0, sin((t - 4.4) * 7.0)) if cenni else 0.0))
	v.testa = -0.8 - 0.1 * fiato if raglio else -0.15
	v.bocca = 0.75 + 0.25 * fiato if raglio else 0.0
	v.pompa = 0.5 - 0.5 * fiato if raglio else 0.0
	v.orecchie = 0.8 if raglio else -0.25
	v.beccheggio = 0.0
	v.allunga = 0.3 if raglio else 0.0
	v.bruca = 0.0
	v.abbassa = 0.0
	if scatto:  # la testa in alto di colpo, orecchie dritte, il petto che si alza
		v.collo = -0.4
		v.testa = -0.45
		v.orecchie = -0.5
		v.beccheggio = 0.2
	v.coda_alza = 0.4 if raglio else 0.1
	v.coda_onda = 0.45
	v.coda_ritmo = 5.0
	v.scrolla = 1.0 if (t > 3.1 and t < 4.0) else 0.0
	v.zampa = 0.55 if (t > 4.6 and t < 5.8 and sin((t - 4.6) * 10.0) > -0.2) else 0.0
	corpo.morbido = 11.0 if t < 0.6 else 5.0


## La nonna si ferma lì vicino: le va incontro piano e allunga il muso
func _saluta(dt: float) -> void:
	_pausa_saluto = maxf(0.0, _pausa_saluto - dt)
	if _pausa_saluto > 0.0 or calmo or stato == &"riposa" or nonna_ferma_da < 1.0 or distanza_nonna() > 5.5:
		return
	_pausa_saluto = 40.0
	var n := dov_e_la_nonna()
	var lei := Vector2(n.x, n.z)
	cambia(&"saluta", 14.0)
	if piano().distance_to(lei) > 1.9:
		vai(recinto.vicino(lei + (piano() - lei).normalized() * 1.7), 0.5)


func anima(dt: float) -> void:
	var v := corpo.voglio
	corpo.morbido = 2.2
	corpo.alzata = 0.0
	if fermo_per > 0.0:
		_scena(dt)
		corpo.velocita = velocita
		corpo.aggiorna(dt)
		return
	_saluta(dt)
	if stato == &"saluta" and not in_cammino():
		var n := dov_e_la_nonna()
		if n != Vector3.INF:
			guarda_verso(Vector2(n.x, n.z), dt, 0.6)
			var a := angolo_verso(n, 1.3)
			v.collo_gira = a * 0.6
			v.testa_gira = a * 0.45
			v.collo = 0.45 + sin(_t * 1.7) * 0.08  # annusa
			v.testa = -0.35 + sin(_t * 5.0) * 0.05
			v.orecchie = -0.2
		if distanza_nonna() > 4.0:
			_resta = minf(_resta, 0.5)
	# finiti i suoi giri torna di tre quarti, sennò resta di coda a chi guarda o col muso sul sedile
	if not in_cammino() and stato in [&"bruca", &"guarda", &"riposa"]:
		guarda_verso(piano() + Vector2(sin(ORIENTATO), cos(ORIENTATO)), dt, 0.5)
		rotation.y = _yaw
	v.coda_onda = 0.3 if stato != &"riposa" else 0.05
	v.coda_ritmo = 2.0 + sin(_t * 0.4)
	if stato == &"guarda" or (stato == &"cammina" and not in_cammino()):
		var n := dov_e_la_nonna()
		var a := _guarda
		if distanza_nonna() < 7.0:
			a = angolo_verso(n, 1.4)
		v.collo_gira = a * 0.6
		v.testa_gira = a * 0.45
	if _addosso_a_chi_guarda():
		# si rimette a brucare: la testa scende sotto la visuale. Sopra la posa dello stato, che poi torna com'era
		vezzi.smetti()
		corpo.vezzo = BRUCA
		corpo.vezzo_peso = 1.0
		corpo.scosse = {}
	else:
		_vezzo(dt)
	corpo.velocita = velocita
	corpo.aggiorna(dt)


## Girando la visuale gli si può arrivare addosso: col muso alzato fra chi guarda e la nonna, da vicino, riempiva mezzo
## schermo e la copriva
func _addosso_a_chi_guarda() -> bool:
	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	var n := dov_e_la_nonna()
	# nel suo primo piano lo si guarda apposta: resta com'è
	if camera == null or n == Vector3.INF or (Gioco.camera != null and Gioco.camera.guarda_animale()):
		return false
	var da := Vector2(camera.global_position.x, camera.global_position.z)
	var muso := Ingombro.estremi(self)[1]
	var lei := Vector2(n.x, n.z)
	return da.distance_to(muso) < VICINO and da.distance_to(muso) < da.distance_to(lei) \
			and absf((muso - da).angle_to(lei - da)) < 0.7


func _si_puo() -> Dictionary:
	if calmo or fermo_per > 0.0 or in_cammino():
		return {}
	match stato:
		&"guarda", &"cammina":
			return IN_GUARDIA
		&"bruca":  # prima si riempie la bocca: la testa la alza dopo un po'
			return NELL_ERBA if _da > 6.0 else SENZA_ALZARE
		&"riposa":
			return DI_NOTTE
	return {}


## Mai una statua: si scrolla, batte lo zoccolo, caccia le mosche con la coda, si morde il fianco, annusa, alza la testa
func _vezzo(dt: float) -> void:
	_da += dt
	vezzi.avanza(dt, _si_puo())
	var k := vezzi.t
	var lato := vezzi.lato
	var posa := {}
	var colpi := {}
	match vezzi.nome:
		&"scrolla":
			colpi = {"scrolla": 1.0, "orecchie": sin(k * 19.0) * 0.4}
		&"zampa":
			colpi = {"zampa": 0.3}
		&"mosche":
			posa = {"coda_alza": 0.25}
			colpi = {"coda_gira": sin(k * 8.0) * 0.9}
		&"fianco":
			posa = {"collo_gira": 1.25 * lato, "testa_gira": 0.7 * lato, "collo": 0.45, "testa": 0.35}
			colpi = {"testa": sin(k * 10.0) * 0.12}
		&"orecchie":
			colpi = {"orecchie": sin(k * 8.0) * 0.6, "testa_inclina": sin(k * 3.0) * 0.18}
		&"annusa":
			posa = {"collo": 1.3, "testa": -0.55, "allunga": 0.4, "collo_gira": 0.3 * lato}
			colpi = {"testa": sin(k * 11.0) * 0.07}
		&"lontano":
			posa = {"collo": -0.3, "testa": -0.25, "orecchie": -0.35, "collo_gira": 0.7 * lato, "testa_gira": 0.4 * lato}
		&"su":  # alza la testa dall'erba e mastica guardando in giro
			posa = {"collo": 0.2, "testa": -0.1, "allunga": 0.0, "beccheggio": 0.0, "collo_gira": 0.5 * lato, "testa_gira": 0.4 * lato}
			colpi = {"testa": sin(k * 9.0) * 0.07}
	vezzi.vesti(corpo, posa, colpi)
