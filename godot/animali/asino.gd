class_name Asino
extends Bestia
## L'asino di Martina Franca fra la costa e gli ulivi: bruca, si guarda attorno, fa due passi, raglia se lo si tocca,
## di notte riposa con la testa bassa e un posteriore sollevato sulla punta.

var corpo: Quadrupede
var _guarda := 0.0


func prepara() -> void:
	specie = &"asino"
	recinto = Recinto.new(Rect2(12.0, 25.6, 10.0, 5.8), 0.55)
	vel_voluta = 0.45
	giro_max = 1.2
	corpo = Quadrupede.new()
	add_child(corpo)
	corpo.prepara(Modelli.scena("asino"), Ricette.asino())
	corpo.passo_lungo = 0.68
	corpo.alza_piede = 0.11
	corpo.morbido = 2.2
	metti(16.0, 28.5, 1.9)
	corpo.pianta()
	cambia(&"bruca", randf_range(5.0, 9.0))


func altezza_corpo() -> float:
	return 1.1


func scegli() -> void:
	if Ambiente.notte_k > 0.6:
		cambia(&"riposa", randf_range(12.0, 25.0))
	else:
		var r := randf()
		if stato == &"bruca" and r < 0.6:
			cambia(&"cammina", 0.5)
		elif r < 0.8:
			cambia(&"bruca", randf_range(6.0, 12.0))
		else:
			cambia(&"guarda", randf_range(3.0, 6.0))


func entra() -> void:
	var v := corpo.voglio
	v.collo = 0.0
	v.testa = 0.0
	v.bruca = 0.0
	v.abbassa = 0.0
	v.orecchie = 0.0
	v.collo_gira = 0.0
	v.testa_gira = 0.0
	v.coda_alza = 0.0
	v.beccheggio = 0.0
	v.allunga = 0.0
	match stato:
		&"bruca":
			# il muso deve arrivare all'erba (misurato: a 3-4 cm da terra): gambe davanti appena piegate, spalle giù, collo disteso
			v.collo = 2.7
			v.testa = -1.3
			v.bruca = 1.0
			v.abbassa = 0.07
			v.beccheggio = -0.22
			v.allunga = 0.68
		&"cammina":
			vai(recinto.a_caso(piano(), 3.5, 0.8), 0.45)
		&"guarda":
			_guarda = randf_range(-0.9, 0.9)
		&"riposa":
			v.collo = 0.8
			v.testa = 0.25
			v.orecchie = 0.55
			v.abbassa = 0.02
		&"raglia":
			fermati()
			v.collo = -0.35
			v.testa = -0.7
			v.orecchie = 0.8
			v.coda_alza = 0.3


func reagisci() -> void:
	super()
	cambia(&"raglia", 2.2)


func anima(dt: float) -> void:
	var v := corpo.voglio
	v.coda_onda = 0.3 if stato != &"riposa" else 0.05
	v.coda_ritmo = 2.0 + sin(_t * 0.4)
	if stato == &"guarda" or (stato == &"cammina" and not in_cammino()):
		var n := dov_e_la_nonna()
		var a := _guarda
		if distanza_nonna() < 7.0:
			a = angolo_verso(n, 1.4)
		v.collo_gira = a * 0.6
		v.testa_gira = a * 0.45
	if stato == &"raglia":
		# il raglio: la testa che va su e giù
		v.testa = -0.7 + sin(_t * 11.0) * 0.22
	corpo.velocita = velocita
	corpo.aggiorna(dt)
