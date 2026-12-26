extends GutTest
## La nonna non si porta dietro nessuno: cammina addosso agli animali (lei non schiva nessuno) e loro si tolgono di
## lato o stanno fermi. Si misura quanto li attraversa e quanto li spinge avanti (collaudo sul Mac: «la nonna si
## stava trascinando un gatto in giro»).

const PASSO := 1.0 / 30.0
const GONNA := 0.29  ## m: il raggio della nonna all'altezza degli animali
const PASSO_LEI := 1.2  ## m/s
const DENTRO_MAX := 0.06  ## m: quanto al massimo può entrare nella gonna, per un istante
const AVANTI_MAX := 0.12  ## m: quanto al massimo lo si può portare avanti nella sua direzione

var animali: Node3D
var nonna: Nonna
var _ora_prima: float
var _voce: Object
var _effetti: bool


## Senza voce: quanto dura una frase lo dice l'orologio vero, e spostava tutti i tiri a sorte venuti dopo (queste prove
## passavano o no secondo quanto era carica la macchina)
func before_all() -> void:
	_voce = Suoni.voce
	Suoni.voce = null
	# senza effetti: i passi pescano dal dado di tutti, e quanti suonano dipende dall'orologio vero
	_effetti = Suoni.canali.effetti.on
	Suoni.canali.effetti.on = false
	_ora_prima = Ambiente.ora
	Ambiente.fermo = true


func after_all() -> void:
	Suoni.voce = _voce
	Suoni.canali.effetti.on = _effetti
	Ambiente.fermo = false
	Ambiente.imposta_ora(_ora_prima)


func before_each() -> void:
	_nuovo()


func _nuovo() -> void:
	Ambiente.imposta_ora(0.45)
	nonna = (load("res://nonna/nonna.tscn") as PackedScene).instantiate()
	add_child_autofree(nonna)
	nonna.set_process(false)
	nonna.position = Vector3(-50, 0, 0)
	animali = (load("res://animali/animali.tscn") as PackedScene).instantiate()
	add_child_autofree(animali)
	animali.set_process(false)
	_dadi(5)


## I dadi della nonna (le pause) e quelli di tutti: con questi la corsa si ripete uguale
func _dadi(seme: int) -> void:
	nonna.pause.semina(seme)
	nonna.pause.scorda()
	seed(seme)


func _b(specie: StringName, quale: int = 0) -> Bestia:
	return animali.bestie.filter(func(b: Bestia) -> bool: return b.specie == specie)[quale]


## La nonna va da «a» a «b» a passo costante; rende [quanto lo attraversa (m), quanto lo porta avanti (m)]
func _passa(bestia: Bestia, a: Vector2, b: Vector2, y: float = 0.2) -> Array[float]:
	var verso := (b - a).normalized()
	var prima := bestia.piano()
	var dentro := 0.0
	var avanti := 0.0
	for i in int(a.distance_to(b) / PASSO_LEI / PASSO):
		var lei := a + verso * PASSO_LEI * PASSO * i
		nonna.position = Vector3(lei.x, y, lei.y)
		animali.passo(PASSO)
		var e := Ingombro.estremi(bestia)
		var vicino := Geometry2D.get_closest_point_to_segment(lei, e[0], e[1])
		dentro = maxf(dentro, GONNA + Ingombro.raggio(bestia) - vicino.distance_to(lei))
		# mosso nella direzione di lei mentre le sta davanti, a portata: trascinato
		if vicino.distance_to(lei) < 0.9 and (bestia.piano() - lei).dot(verso) > -0.2:
			avanti += maxf(0.0, (bestia.piano() - prima).dot(verso))
		prima = bestia.piano()
	return [dentro, avanti]


func _controlla(nome: String, misure: Array[float]) -> void:
	gut.p("%s: attraversato %.0f cm, portato avanti %.0f cm" % [nome, misure[0] * 100.0, misure[1] * 100.0])
	assert_lt(misure[0], DENTRO_MAX, nome + ": lei non lo attraversa")
	assert_lt(misure[1], AVANTI_MAX, nome + ": non lo spinge né lo trascina")


func test_il_gatto_di_casa_si_toglie_dalla_sua_strada() -> void:
	var g := _b(&"gatto", 1)
	assert_false(g.nel_mondo, "il secondo è quello di casa")
	nonna.salta(&"tavola")
	animali._dentro_fuori(true)
	for prova: Array in [["venendo da sinistra", Vector2(-1.0, 0.0)], ["venendo dal basso", Vector2(0.0, 1.0)], ["venendo da destra", Vector2(1.0, 0.0)]]:
		g.cambia(&"sveglio", 100.0)
		nonna.position = Vector3(-9.0, Quote.INTERNI_Y, 0.0)
		animali.passo(PASSO)
		var lui := g.piano()
		var da: Vector2 = prova[1]
		_controlla("gatto di casa, " + prova[0], _passa(g, lui + da * 1.8, lui - da * 0.8, Quote.INTERNI_Y))
		for i in int(8.0 / PASSO):
			animali.passo(PASSO)


## Lei al focolare: il gatto di casa può venirle vicino, ma non finisce mai dentro lo sgabello, testa compresa
func test_il_gatto_di_casa_non_entra_nello_sgabello() -> void:
	var g := _b(&"gatto", 1)
	nonna.salta(&"tavola")
	animali._dentro_fuori(true)
	nonna.position = Vector3(0.0, Quote.INTERNI_Y, -1.74)
	var sgabello: Rect2 = preload("res://nonna/luoghi.gd").SGABELLO
	var peggio := 0.0
	for i in int(60.0 / PASSO):
		animali.passo(PASSO)
		for punto in Ingombro.estremi(g):
			var vicino := punto.clamp(sgabello.position, sgabello.end)
			peggio = maxf(peggio, Ingombro.raggio(g) - punto.distance_to(vicino))
	gut.p("gatto di casa: dentro lo sgabello di %.0f cm" % (peggio * 100.0))
	assert_lt(peggio, 0.02)


func test_il_gatto_toccato_si_toglie_lo_stesso() -> void:
	var g := _b(&"gatto", 1)
	nonna.salta(&"tavola")
	animali._dentro_fuori(true)
	nonna.position = Vector3(-9.0, Quote.INTERNI_Y, 0.0)
	animali.passo(PASSO)
	g.reagisci()
	assert_gt(g.fermo_per, 0.0, "sta facendo la sua scena")
	var lui := g.piano()
	_controlla("gatto toccato", _passa(g, lui + Vector2(0.0, 1.8), lui - Vector2(0.0, 0.8), Quote.INTERNI_Y))


func test_il_cane_non_viene_spinto_avanti() -> void:
	var cane := _b(&"cane")
	cane.metti(8.0, -3.0, 0.0)
	cane.cambia(&"gratta", 100.0)
	_controlla("cane seduto sulla strada", _passa(cane, Vector2(5.5, -3.0), Vector2(11.0, -3.0)))


func test_la_gallina_scappa_di_lato() -> void:
	var g := _b(&"gallina")
	g.metti(6.5, 0.5, PI * 0.5)
	g.cambia(&"becca", 100.0)
	_controlla("gallina sulla strada", _passa(g, Vector2(4.5, 0.5), Vector2(9.0, 0.5)))


func test_il_gatto_non_la_insegue_mentre_cammina() -> void:
	var g := _b(&"gatto") as Gatto
	g.cambia(&"sveglio", 100.0)
	nonna.position = Vector3(-4.5, 0.2, 5.4)
	var i := 0
	while g.stato != &"accorre" and i < 900:
		animali.passo(PASSO)
		i += 1
	assert_eq(g.stato, &"accorre", "le va incontro quando lei è ferma")
	for k in int(1.0 / PASSO):
		nonna.position.x -= PASSO_LEI * PASSO
		animali.passo(PASSO)
	assert_ne(g.stato, &"accorre", "lei riparte: lui resta dov'è")


## Il caso peggiore: riparte a due passi e gli va dritta addosso, al cane seduto (che cammina quanto lei) come al
## gallo. Da così vicino un poco ci arriva, ma non ci passa attraverso (prima: 28 cm dentro il cane)
func test_ripartendogli_addosso_non_lo_passa_da_parte_a_parte() -> void:
	# più giorni e scelti (le bestie nascono secondo il giorno): così l'esito non cambia con la data
	var oggi: Variant = Ambiente.data.get("day", 1)
	for giorno: int in [5, 7, 8, 12, 18]:
		animali.free()
		nonna.free()
		Ambiente.data["day"] = giorno
		_nuovo()
		_addosso(giorno)
	Ambiente.data["day"] = oggi


func _addosso(giorno: int) -> void:
	for caso: Array in [[&"cane", &"gratta"], [&"cane", &"guardia"], [&"gallo", &"ferma"]]:
		var peggio := 0.0
		for giro in 4:
			var b := _b(caso[0])
			b.metti(6.5, -2.5, PI * 0.5 * giro)
			b.cambia(caso[1], 100.0)
			nonna.position = Vector3(-50, 0, 0)
			for i in 90:
				animali.passo(PASSO)
			var lui := b.piano()
			var da := lui + Vector2(0.0, GONNA + Ingombro.raggio(b) + 0.2)
			peggio = maxf(peggio, _passa(b, da, lui - Vector2(0.0, 1.5))[0])
		gut.p("%s %s, ripartendogli addosso il %d: %.0f cm" % [caso[0], caso[1], giorno, peggio * 100.0])
		assert_lt(peggio, 0.15, "%s %s il %d: lei non lo passa da parte a parte" % [caso[0], caso[1], giorno])


## La nonna vera, con le sue strade: in tutto il giro nessuno le resta davanti ai piedi a farsi portare.
## Più giorni: le bestie nascono in posti decisi dal giorno. I semi del 17 e del 24 sono i due casi trovati in cui un
## pulcino le finiva sotto i piedi (30 e 32 cm): le tagliava la strada, o fra muro e fratelli non sapeva da che parte
func test_nel_giro_dell_aia_nessuno_le_sta_fra_i_piedi() -> void:
	var oggi: Variant = Ambiente.data.get("day", 1)
	for caso: Vector2i in [Vector2i(5, 5), Vector2i(17, 404), Vector2i(24, 109)]:  # giorno, seme
		animali.free()
		nonna.free()
		Ambiente.data["day"] = caso.x
		_nuovo()
		_dadi(caso.y)
		_giro_dell_aia(caso.x)
	Ambiente.data["day"] = oggi


func _giro_dell_aia(giorno: int) -> void:
	nonna.giro(false)
	var tratti := [&"pozzo", &"porta_fuori", &"pozzo", &"orto", &"porta_fuori", &"belvedere", &"pozzo", &"uliveto", &"orto", &"pozzo"]
	nonna.salta(tratti[0])
	var peggio_avanti := 0.0
	var peggio_dentro := 0.0
	var chi := ""
	var strada := 0.0
	for k in range(1, tratti.size()):
		nonna.vai_a(tratti[k])
		var avanti := {}
		var prima := {}
		var lei_prima := Vector2(nonna.global_position.x, nonna.global_position.z)
		for i in int(40.0 / PASSO):
			nonna.passo_mondo(PASSO)
			animali.passo(PASSO)
			var lei := Vector2(nonna.global_position.x, nonna.global_position.z)
			var va: Vector2 = lei - lei_prima
			lei_prima = lei
			strada += va.length()
			for b: Bestia in animali.bestie:
				if not b.nel_mondo or b is Gatto:
					continue
				var m: Vector2 = b.piano() - prima.get(b, b.piano())
				prima[b] = b.piano()
				var e := Ingombro.estremi(b)
				var q := Geometry2D.get_closest_point_to_segment(lei, e[0], e[1])
				if va.length() < 0.005:
					continue
				var sopra := GONNA + Ingombro.raggio(b) - q.distance_to(lei)
				if sopra > peggio_dentro:
					peggio_dentro = sopra
					if sopra > 0.06:  # capita di rado e non si ripete: si scrive dove, per trovarne la causa
						gut.p("  addosso a %s (%s) di %.0f cm fra %s e %s dopo %.1f s: lei %s, lui %s" % [b.specie, b.stato, sopra * 100.0,
							tratti[k - 1], tratti[k], i * PASSO, lei, b.piano()])
				# davanti ai suoi piedi e mosso nella sua stessa direzione
				var av := va.normalized()
				if q.distance_to(lei) < 0.8 and (q - lei).dot(av) > 0.3 and absf((q - lei).dot(av.orthogonal())) < 0.35:
					avanti[b] = avanti.get(b, 0.0) + maxf(0.0, m.dot(av))
		for b: Bestia in avanti:
			if avanti[b] > peggio_avanti:
				peggio_avanti = avanti[b]
				chi = "%s fra %s e %s" % [b.specie, tratti[k - 1], tratti[k]]
	gut.p("giro del %d: attraversata di %.0f cm al massimo; il più portato avanti %.0f cm (%s)" % [giorno, peggio_dentro * 100.0, peggio_avanti * 100.0, chi])
	assert_gt(strada, 100.0, "giorno %d: il giro si è fatto davvero (%.0f m)" % [giorno, strada])
	gut.p("giorno %d: %.0f m di strada" % [giorno, strada])
	assert_lt(peggio_dentro, 0.08, "giorno %d: lei non passa attraverso nessuno" % giorno)
	assert_lt(peggio_avanti, 0.3, "giorno %d: nessuno portato davanti ai piedi" % giorno)
