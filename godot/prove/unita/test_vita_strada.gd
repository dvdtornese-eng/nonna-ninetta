extends GutTest
## «La nonna si stava trascinando un gatto in giro»: riprodotto alla lettera. Il gatto di casa dormiva su una delle
## corsie della cucina; lei arrivava, lui scivolava di lato ancora sdraiato, con le zampe rimaste indietro di mezzo
## metro. Qui si cammina come nel gioco (vai_a, a piedi) e si misura quanto si striscia e quanto restano indietro le zampe.

const Luoghi := preload("res://nonna/luoghi.gd")
const PASSO := 1.0 / 30.0
const GONNA := 0.29  ## m: il raggio della nonna all'altezza degli animali
const STRISCIO_MAX := 0.04  ## m: quanto al massimo ci si sposta da seduti o sdraiati
const DENTRO_MAX := 0.08  ## m: quanto al massimo lei può entrargli addosso, per un istante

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
	# senza effetti: i passi pescano dal dado di tutti (volume e tono), e quanti suonano dipende dall'orologio vero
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
	Ambiente.imposta_ora(0.45)
	nonna = (load("res://nonna/nonna.tscn") as PackedScene).instantiate()
	add_child_autofree(nonna)
	nonna.set_process(false)
	nonna.giro(false)
	nonna._cammino.casa_pronta = func() -> bool: return true
	animali = (load("res://animali/animali.tscn") as PackedScene).instantiate()
	add_child_autofree(animali)
	animali.set_process(false)
	seed(5)


func _b(specie: StringName, quale: int = 0) -> Bestia:
	return animali.bestie.filter(func(b: Bestia) -> bool: return b.specie == specie)[quale]


## Lei va da «da» ad «a» camminando; rende [strisciato da seduto/sdraiato (m), zampa più indietro (m), dentro (m)]
func _cammina(da: StringName, a: StringName, chi: Bestia, secondi: float = 14.0) -> Array[float]:
	var corpo: Quadrupede = chi.get("corpo")
	var strisciato := 0.0
	var zampa := 0.0
	var dentro := 0.0
	var prima := chi.piano()
	var lei_prima := Vector2(nonna.global_position.x, nonna.global_position.z)
	nonna.vai_a(a)
	for i in int(secondi / PASSO):
		nonna.passo_mondo(PASSO)
		animali.passo(PASSO)
		var lei := Vector2(nonna.global_position.x, nonna.global_position.z)
		var cammina := lei.distance_to(lei_prima) > 0.25 * PASSO
		lei_prima = lei
		if corpo._adesso.seduto > 0.4 or corpo._adesso.sdraiato > 0.4:
			strisciato += chi.piano().distance_to(prima)
		else:
			for g: Dictionary in corpo.gambe:
				var c := corpo.andatura.casa(g, corpo.global_transform)
				zampa = maxf(zampa, Vector2(g.pianta.x - c.x, g.pianta.z - c.z).length())
		prima = chi.piano()
		if cammina:
			var e := Ingombro.estremi(chi)
			var vicino := Geometry2D.get_closest_point_to_segment(lei, e[0], e[1])
			dentro = maxf(dentro, GONNA + Ingombro.raggio(chi) - vicino.distance_to(lei))
	gut.p("%s, da %s a %s: strisciato %.0f cm, zampa indietro %.0f cm, dentro %.0f cm" % [chi.specie, da, a, strisciato * 100.0, zampa * 100.0, dentro * 100.0])
	return [strisciato, zampa, dentro]


func test_il_gatto_che_dorme_sulla_corsia_si_alza_e_se_ne_va() -> void:
	var g := _b(&"gatto", 1) as Gatto
	for tratto: Array in [[&"sala", &"focolare"], [&"focolare", &"sala"], [&"forno", &"sala"]]:
		nonna.salta(tratto[0])
		animali._dentro_fuori(true)
		g.metti(1.75, -1.1, 0.0)
		g.cambia(&"dorme", 100.0)
		for i in int(3.0 / PASSO):
			g.anima(PASSO)
		var m := _cammina(tratto[0], tratto[1], g)
		assert_lt(m[0], STRISCIO_MAX, "non scivola da sdraiato")
		assert_lt(m[1], 0.2, "le zampe non restano indietro")
		assert_lt(m[2], DENTRO_MAX, "lei non lo attraversa")


func test_il_cane_seduto_sulla_strada_si_alza_e_se_ne_va() -> void:
	var cane := _b(&"cane") as Cane
	nonna.salta(&"pozzo")
	# sul tratto dal pozzo alla piazza e al sentiero del mare, seduto a guardare
	cane.metti(3.6, 0.85, -0.4)
	cane.cambia(&"guardia", 100.0)
	cane._pausa_incontro = 100.0
	for i in int(3.0 / PASSO):
		cane.anima(PASSO)
	var m := _cammina(&"pozzo", &"belvedere", cane, 16.0)
	assert_lt(m[0], STRISCIO_MAX, "non scivola da seduto")
	assert_lt(m[1], 0.28, "le zampe non restano indietro (un trotto normale: mezzo passo, 25 cm)")
	assert_lt(m[2], DENTRO_MAX, "lei non lo attraversa")


func test_chi_gli_cammina_addosso_non_sposta_il_cane_seduto() -> void:
	var cane := _b(&"cane") as Cane
	var gallina := _b(&"gallina")
	cane.metti(3.6, 0.85, -0.4)
	cane.cambia(&"guardia", 100.0)
	cane._pausa_incontro = 100.0
	for i in int(3.0 / PASSO):
		cane.anima(PASSO)
	assert_lt(cane.ritta(), 0.5, "seduto")
	var dove := cane.piano()
	gallina.metti(dove.x + 0.7, dove.y, -PI * 0.5)
	var coppia: Array[Bestia] = [cane, gallina]
	for i in int(5.0 / PASSO):
		gallina.scosta((dove - gallina.piano()).limit_length(0.3 * PASSO))  # la sua camminata, dritta su di lui
		Ingombro.separa(coppia, PASSO)
	assert_lt(cane.piano().distance_to(dove), STRISCIO_MAX, "resta dov'è")
	assert_lt(Ingombro.dentro(cane, gallina).length(), 0.02, "e lei non gli entra dentro")


## Gallo e gallina con la meta l'uno alle spalle dell'altra: si fermano invece di camminare sul posto
func test_chi_non_avanza_lascia_perdere() -> void:
	var a := _b(&"gallo")
	var b := _b(&"gallina")
	a.metti(8.4, 1.4, -2.0)
	b.metti(7.9, 1.1, 1.2)
	for chi: Bestia in [a, b]:
		chi.cambia(&"cammina", 60.0)
	a.vai(Vector2(8.05, 1.2), 0.3)
	b.vai(Vector2(8.25, 1.3), 0.3)
	var coppia: Array[Bestia] = [a, b]
	for i in int(4.0 / PASSO):
		for chi in coppia:
			chi._muovi(PASSO)
		Ingombro.separa(coppia, PASSO)
	assert_false(a.in_cammino() or b.in_cammino(), "nessuno dei due insiste")


## I posti dove il gatto di casa dorme, si lava e passeggia stanno fuori dalle corsie di lei
func test_le_corsie_della_cucina_non_passano_sul_posto_del_gatto() -> void:
	var g := _b(&"gatto", 1) as Gatto
	var stazioni := Luoghi.stazioni()
	var dentro: Array = stazioni.keys().filter(func(k: StringName) -> bool: return stazioni[k].dentro)
	var corsie: Array[PackedVector2Array] = []
	for a: StringName in dentro:
		for b: StringName in dentro:
			if a == b:
				continue
			nonna.salta(a)
			nonna.vai_a(b)
			for p: Dictionary in nonna._cammino.pezzi:
				if p.tipo == &"via":
					var tratto := PackedVector2Array()
					for k in p.X.size():
						tratto.append(Vector2(p.X[k], p.Z[k]))
					corsie.append(tratto)
	assert_gt(corsie.size(), 30, "ci sono le strade della cucina")
	var peggio := INF
	var dove := ""
	var posti: Array = []
	for i in 11:
		posti.append((g.posti[0] as Vector3).lerp(g.posti[1], i / 10.0))
	for q: Vector3 in posti:
		for tratto in corsie:
			for k in tratto.size() - 1:
				var c := Vector2(q.x, q.z)
				var d := Geometry2D.get_closest_point_to_segment(c, tratto[k], tratto[k + 1]).distance_to(c)
				if d < peggio:
					peggio = d
					dove = "%.2f, %.2f" % [q.x, q.z]
	gut.p("gatto di casa: la corsia più vicina passa a %.0f cm dal suo posto (%s)" % [peggio * 100.0, dove])
	assert_gt(peggio, GONNA + 0.25, "nessuna corsia gli passa addosso")
