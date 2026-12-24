extends GutTest
## La risposta che si vede da lontano: toccata (o al timer) mentre ha le mani sul lavoro alza la mano libera, l'altra
## resta dov'è, e ogni tanto guarda chi gioca anche dalla vista di partenza (9,5 m). Prima: la mano saliva fino alla
## testa 16 volte su 70, e al pozzo non alzava mai gli occhi su chi gioca.

const Luoghi := preload("res://nonna/luoghi.gd")
const DT := 1.0 / 60.0
const AVANTI_DT := 0.1  ## s: per arrivare all'istante da provare senza misurare, a passi lunghi
const ISTANTI := 5
const ALLA_TESTA := -0.10  ## m: il polso entro tanto sotto il centro della testa si vede da lontano
const ALZATE_MINIME := 0.85  ## quota dei tocchi al lavoro (le altre volte tiene qualcosa con tutte e due)
const ALTRA_FERMA_M := 0.02
const SALTO_M := 0.06

var nonna: Nonna
var sk: Skeleton3D


func before_each() -> void:
	seed(5)
	Gioco.in_cucina = false
	Ambiente.imposta(Ambiente.stagione, &"sereno", &"")
	nonna = (load("res://nonna/nonna.tscn") as PackedScene).instantiate()
	add_child(nonna)
	nonna.set_process(false)
	nonna.giro(false)
	sk = nonna.scheletro()


func after_each() -> void:
	nonna.free()


func _osso(nome: String) -> Vector3:
	return sk.global_transform * sk.get_bone_global_pose(sk.find_bone("mixamorig_" + nome)).origin


func _avanti(secondi: float, passo: float = DT) -> void:
	for i in int(secondi / passo):
		nonna.passo_mondo(passo)


## porta la nonna all'istante «t» del lavoro di «luogo»
func _al_lavoro(luogo: StringName, t: float) -> void:
	# chi la tocca la tiene sveglia: senza, dopo tre minuti simulati andava a riposare a metà di un saluto (e la prova
	# passava o no secondo quanto duravano le frasi a caso)
	nonna.attivita()
	nonna.salta(luogo)
	_avanti(t - 0.2, AVANTI_DT)
	_avanti(0.2)


func test_toccata_al_lavoro_alza_la_mano_libera_e_l_altra_resta() -> void:
	var al_lavoro := 0
	var alzate := 0
	var altra := 0.0
	var salto := 0.0
	var dove := ""
	for luogo: StringName in Luoghi.GESTO:
		var clip: StringName = Luoghi.GESTO[luogo][0]
		for k in ISTANTI:
			var t: float = nonna._anim.durata(clip) * (k + 0.5) / ISTANTI
			_al_lavoro(luogo, t)
			nonna.saluta()
			if nonna._saluto.in_corso.get("nome", &"") != &"Cenno":
				continue
			al_lavoro += 1
			var lato: int = nonna._richiamo.lato
			var mani := ["LeftHand", "RightHand"]
			var prima := [_osso(mani[0]), _osso(mani[1])]
			var ferma := Vector3.ZERO
			var alta := -9.0
			var passato := 0.0
			while passato < 2.2:
				nonna.passo_mondo(DT)
				passato += DT
				var ora := [_osso(mani[0]), _osso(mani[1])]
				for i in 2:
					alta = maxf(alta, ora[i].y - _osso("Head").y)
				if lato >= 0:
					salto = maxf(salto, (ora[lato] as Vector3).distance_to(prima[lato]))
					# il lavoro si ferma nei primi 0,3 s; da lì l'altra mano non si muove
					if passato < 0.35:
						ferma = ora[1 - lato]
					elif (ora[1 - lato] as Vector3).distance_to(ferma) > altra:
						altra = (ora[1 - lato] as Vector3).distance_to(ferma)
						dove = "%s a %.1f s" % [clip, t]
				prima = ora
			if alta >= ALLA_TESTA:
				alzate += 1
	gut.p("    al lavoro %d, mano alla testa %d; l'altra %.0f mm (%s), salto %.0f mm" % [al_lavoro, alzate, altra * 1000.0, dove, salto * 1000.0])
	assert_gt(al_lavoro, 20, "la maggior parte dei tocchi arriva mentre lavora")
	assert_gte(float(alzate) / al_lavoro, ALZATE_MINIME, "alza la mano dove si vede")
	assert_lt(altra, ALTRA_FERMA_M, "l'altra resta sull'attrezzo: " + dove)
	assert_lt(salto, SALTO_M, "senza scatti")


func test_la_mano_che_tiene_qualcosa_non_si_alza() -> void:
	# al tagliere, col coltello in mano
	_al_lavoro(&"tagliere", 4.0)
	assert_true(nonna._richiamo.impegnata(1), "la destra tiene il coltello")
	nonna.saluta()
	assert_ne(nonna._richiamo.lato, 1)


func test_finito_di_salutare_torna_al_lavoro() -> void:
	_al_lavoro(&"pozzo", 8.0)
	nonna.saluta()
	assert_gte(nonna._richiamo.lato, 0, "alza una mano")
	var t: float = nonna.voce_clip().t
	_avanti(1.5)
	assert_almost_eq(float(nonna.voce_clip().t), t, 0.4, "il lavoro aspetta")
	_avanti(2.0)
	assert_false(nonna._richiamo.attivo(), "la mano è tornata")
	assert_almost_eq(float(nonna.voce_clip().vel), 1.0, 0.01, "e il lavoro riprende")


func test_chiamata_altrove_mentre_saluta_non_la_trattiene() -> void:
	_al_lavoro(&"tagliere", 6.0)
	nonna.saluta()
	_avanti(0.6)
	nonna.vai_a(&"sala")
	_avanti(0.6)
	assert_false(nonna._richiamo.attivo(), "la mano va giù svelta")
	_avanti(5.0)
	assert_ne(nonna.clip_corrente(), &"Taglia", "e parte")


func test_il_timer_la_fa_voltare_e_chiamare() -> void:
	_al_lavoro(&"pozzo", 8.0)
	_avanti(4.0)
	Eventi.timer_finito.emit("prova")
	assert_eq(nonna.viso.espressione_corrente(), &"sorpresa")
	var alta := -9.0
	for i in int(1.5 / DT):
		nonna.passo_mondo(DT)
		alta = maxf(alta, maxf(_osso("LeftHand").y, _osso("RightHand").y) - _osso("Head").y)
	gut.p("    al timer il polso a %.0f cm dalla testa" % (alta * 100.0))
	assert_gte(alta, ALLA_TESTA)


## dove guarda il viso, nel mondo
func _faccia() -> Vector3:
	var testa := sk.find_bone("mixamorig_Head")
	var giro := sk.get_bone_global_pose(testa).basis.get_rotation_quaternion() * sk.get_bone_global_rest(testa).basis.get_rotation_quaternion().inverse()
	return sk.global_transform.basis.orthonormalized() * (giro * Vector3.BACK)


func test_al_pozzo_ogni_tanto_guarda_chi_gioca_anche_da_lontano() -> void:
	var camera := CameraNonna.new()
	add_child_autofree(camera)
	camera.set_process(false)
	_al_lavoro(&"pozzo", 1.0)
	# dove sta la vista di partenza: 9,5 m, di fianco (79°), più in alto
	camera.global_position = nonna.to_global(Vector3(sin(1.38) * 9.0, 3.6, cos(1.38) * 9.0))
	var sguardi := 0
	var guarda := false
	var vicino := 180.0
	for i in int(34.0 / DT):
		nonna.passo_mondo(DT)
		var a := rad_to_deg(_faccia().angle_to(camera.global_position - _osso("Head")))
		vicino = minf(vicino, a)
		if a < 55.0 and not guarda:
			sguardi += 1
		guarda = a < (70.0 if guarda else 55.0)
	gut.p("    occhiate in 34 s: %d, il viso arriva a %.0f° da chi gioca" % [sguardi, vicino])
	assert_between(sguardi, 2, 4, "ogni tanto, non di continuo")
	assert_lt(vicino, 50.0, "gira il viso verso chi gioca (gli occhi fanno il resto)")
