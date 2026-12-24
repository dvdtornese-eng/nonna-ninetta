extends GutTest
## La nonna senza schermo: la strada fra i luoghi, gli stati, le pagine del fumetto, i piedi che non scivolano e nessuno
## scatto fra un fotogramma e l'altro. Il mondo avanza a passi fissi (passo_mondo), senza la camera.

const Luoghi := preload("res://nonna/luoghi.gd")
const Parlato := preload("res://nonna/parlato.gd")
const DT := 1.0 / 60.0

var nonna: Nonna


var _tempo_prima: StringName


func before_all() -> void:
	seed(7)
	# il tempo viene dalla data e con la pioggia la nonna fa altro (test_nonna_pioggia.gd): qui col sereno
	_tempo_prima = Ambiente.tempo
	Ambiente.imposta(Ambiente.stagione, &"sereno", Ambiente.festa)


func after_all() -> void:
	Ambiente.imposta(Ambiente.stagione, _tempo_prima, Ambiente.festa)


func before_each() -> void:
	Gioco.in_cucina = false
	nonna = (load("res://nonna/nonna.tscn") as PackedScene).instantiate()
	add_child(nonna)
	nonna.set_process(false)
	nonna.giro(false)


func after_each() -> void:
	nonna.free()


func test_grafo_connesso() -> void:
	var nodi := Luoghi.nodi()
	for k: StringName in nodi:
		if k == &"pozzo":
			continue
		var p := Luoghi.percorso(&"pozzo", k)
		assert_false(p.is_empty(), "dal pozzo si arriva a %s" % k)
		assert_eq(p.back(), k)


func test_luoghi_promessi() -> void:
	var l := nonna.luoghi()
	for k: StringName in [&"pozzo", &"orto", &"uliveto", &"belvedere", &"tavola", &"focolare", &"forno", &"dispensa", &"sala", &"cantina", &"tagliere"]:
		assert_has(l, k)


func test_passaggi_di_stato() -> void:
	assert_eq(nonna.stato, &"AttivitaQuotidiana")
	assert_true(nonna.vai_stato(&"Cucina"))
	assert_false(nonna.vai_stato(&"Riposo"), "da Cucina non si va a riposare")
	assert_false(nonna.vai_stato(&"SalutoContestuale"))
	assert_true(nonna.vai_stato(&"Spiegazione"))
	assert_true(nonna.vai_stato(&"AttivitaQuotidiana"))
	assert_true(nonna.vai_stato(&"Riposo"))
	assert_eq(nonna.luogo, &"belvedere", "a riposare va al belvedere")
	assert_false(nonna.vai_stato(&"Inesistente"))
	assert_true(nonna.attivita(), "un tocco la sveglia")
	assert_eq(nonna.stato, &"SalutoContestuale")


func test_la_cucina_si_segue_da_sola() -> void:
	Gioco.in_cucina = true
	nonna.passo_mondo(DT)
	assert_eq(nonna.stato, &"Cucina")
	Eventi.passo_ricetta.emit("prova", 0, {"luogo": "focolare", "azione": "stir"})
	assert_eq(nonna.luogo, &"focolare")
	assert_eq(nonna.atto, &"stir")
	Gioco.in_cucina = false
	nonna.passo_mondo(DT)
	assert_eq(nonna.stato, &"AttivitaQuotidiana")


func test_pagine_del_fumetto() -> void:
	var p := Parlato.pagine("Ciao. Questa è una frase molto lunga che non entra in due righe, e quindi va spezzata alla virgola o a uno spazio senza perdere parole per strada davvero. Fine!")
	assert_gt(p.size(), 2)
	for pagina in p:
		assert_lt(pagina.length(), 85, pagina)
	assert_eq(p[0], "Ciao.")
	assert_eq(Parlato.pagine("Ci vuole 1.5 kg di farina."), ["Ci vuole 1.5 kg di farina."] as Array[String])


func test_fumetto_scorre_e_finisce() -> void:
	var battute: Array = []
	var finiti: Array = []
	var su_battuta := func(t: String, i: int, n: int) -> void: battute.append([t, i, n])
	var su_fine := func() -> void: finiti.append(1)
	Eventi.battuta.connect(su_battuta)
	Eventi.discorso_finito.connect(su_fine)
	nonna.di("Prima frase. Seconda frase.", {"stato": &"Interazione"})
	assert_eq(battute.size(), 1)
	assert_eq(battute[0], ["Prima frase.", 1, 2])
	assert_true(nonna.sta_parlando())
	nonna.salta_battuta()  # finisce di scrivere
	assert_eq(nonna.caratteri_mostrati(), "Prima frase.".length())
	nonna.salta_battuta()  # passa alla pagina dopo
	assert_eq(battute.size(), 2)
	for i in 600:
		nonna.passo_mondo(DT)
	assert_eq(finiti.size(), 1)
	assert_eq(nonna.pagina_corrente(), "")
	assert_eq(nonna.stato, &"AttivitaQuotidiana", "finito di parlare torna alla base")
	Eventi.battuta.disconnect(su_battuta)
	Eventi.discorso_finito.disconnect(su_fine)


func test_aspetta_le_mani_libere() -> void:
	nonna.salta(&"pozzo", &"water")
	for i in int(5.0 / DT):
		nonna.passo_mondo(DT)  # sta tirando la corda
	nonna.vai_a(&"orto")
	nonna.passo_mondo(DT)
	assert_eq(nonna.luogo, &"pozzo", "con la corda in mano non parte")
	for i in int(20.0 / DT):
		nonna.passo_mondo(DT)
		if nonna.luogo == &"orto":
			break
	assert_eq(nonna.luogo, &"orto")


func test_secondo_tocco_cambia_posto() -> void:
	Eventi.mondo_pronto.emit()
	nonna.tocco()
	assert_eq(nonna.stato, &"Interazione")
	assert_eq(nonna.luogo, &"pozzo")
	nonna.tocco()
	for i in int(25.0 / DT):
		nonna.passo_mondo(DT)
	assert_ne(nonna.luogo, &"pozzo")


func test_dentro_fuori_dietro_il_velo() -> void:
	var cambi: Array = []
	var su := func(d: bool) -> void: cambi.append([d, nonna._velo.quanto()])
	Eventi.dentro_fuori.connect(su)
	nonna.salta(&"belvedere")
	nonna.vai_a(&"tavola", &"knead")
	for i in int(60.0 / DT):
		nonna.passo_mondo(DT)
		nonna._velo._process(DT)
		if not nonna.in_cammino and nonna.luogo == &"tavola" and i > 100:
			break
	assert_eq(cambi.size(), 1)
	assert_true(cambi[0][0])
	assert_gt(cambi[0][1], 0.99, "il passaggio si fa al buio")
	assert_true(nonna.dentro)
	assert_almost_eq(nonna.position.y, Quote.INTERNI_Y, 0.01)
	assert_false(nonna.in_cammino)
	Eventi.dentro_fuori.disconnect(su)


## un tratto di strada: rende [scivolamento peggiore di un piede appoggiato (m), salto peggiore (m), secondi]
func _cammina(da: StringName, a: StringName) -> Array:
	nonna.salta(da, &"wait")
	for i in 30:
		nonna.passo_mondo(DT)
	nonna.vai_a(a, &"wait")
	var sk: Skeleton3D = nonna._scheletro
	var ossa: Array = ["mixamorig_Hips", "mixamorig_Head"].map(func(n: String) -> int: return sk.find_bone(n))
	var appoggi: Array = [null, null]
	var scivolo := 0.0
	var salto := 0.0
	var prima: Array = []
	var dentro := nonna.dentro
	var passi := 0
	while passi < int(90.0 / DT):
		passi += 1
		nonna.passo_mondo(DT)
		var ora: Array = [nonna.global_position]
		for o: int in ossa:
			ora.append(sk.global_transform * sk.get_bone_global_pose(o).origin)
		if nonna.dentro != dentro:
			dentro = nonna.dentro
			prima = []
			appoggi = [null, null]
		for i in prima.size():
			salto = maxf(salto, (ora[i] as Vector3).distance_to(prima[i]))
		prima = ora
		var punte := nonna._piedi.punte()
		for i in 2:
			var p: Vector3 = punte[i]
			var suolo := nonna.position.y if nonna.dentro else Quote.altezza(p.x, p.z)
			# appoggiata = la punta a meno di 1,5 cm da dove sta a riposo (nei giri i passetti si alzano poco: sopra è in volo)
			if p.y - suolo < nonna._piedi._gambe[i].riposo_punta + 0.015:
				if appoggi[i] == null:
					appoggi[i] = p
				scivolo = maxf(scivolo, Vector2(p.x - appoggi[i].x, p.z - appoggi[i].z).length())
			else:
				appoggi[i] = null
		if not nonna.in_cammino and passi > 60:
			break
	assert_false(nonna.in_cammino, "%s → %s arriva" % [da, a])
	return [scivolo, salto, passi * DT]


func test_piedi_e_scatti_su_quattro_tratti() -> void:
	for tratto: Array in [[&"pozzo", &"orto"], [&"belvedere", &"pozzo"], [&"tavola", &"sala"], [&"focolare", &"cantina"]]:
		var m := _cammina(tratto[0], tratto[1])
		gut.p("%s → %s: scivolo %.1f mm, salto %.1f mm, %.1f s" % [tratto[0], tratto[1], m[0] * 1000.0, m[1] * 1000.0, m[2]])
		assert_lte(m[0], 0.03, "%s → %s: i piedi non scivolano" % tratto)
		assert_lte(m[1], 0.05, "%s → %s: nessun salto" % tratto)


func test_nessuno_scatto_nei_saluti() -> void:
	var sk: Skeleton3D = nonna._scheletro
	var ossa: Array = ["mixamorig_Hips", "mixamorig_Head", "mixamorig_RightHand", "mixamorig_LeftHand"].map(func(n: String) -> int: return sk.find_bone(n))
	for quando: Array in [[&"pozzo", &"water", 0.3], [&"pozzo", &"water", 6.0], [&"uliveto", &"pick", 1.0], [&"belvedere", &"wait", 1.0]]:
		nonna.salta(quando[0], quando[1])
		for i in int(float(quando[2]) / DT):
			nonna.passo_mondo(DT)
		var scelto := nonna.saluta()
		var prima: Array = []
		var peggio := 0.0
		for i in int(8.0 / DT):
			nonna.passo_mondo(DT)
			var ora: Array = ossa.map(func(o: int) -> Vector3: return sk.global_transform * sk.get_bone_global_pose(o).origin)
			for k in prima.size():
				peggio = maxf(peggio, (ora[k] as Vector3).distance_to(prima[k]))
			prima = ora
		gut.p("%s a %.1f s: %s, salto %.1f mm" % [quando[0], quando[2], scelto, peggio * 1000.0])
		assert_ne(scelto, &"", "saluta")
		assert_lte(peggio, 0.06, "%s: saluto senza scatti" % scelto)


func test_movimento_ridotto() -> void:
	var prima: String = Preferenze.scelte.movimento
	Preferenze.scelte.movimento = "ridotto"
	nonna.giro(true)
	nonna.vai_a(&"orto", &"pick")
	assert_false(nonna.in_cammino, "col movimento ridotto compare subito là")
	assert_eq(nonna.luogo, &"orto")
	Preferenze.scelte.movimento = prima


func test_camera_tocco_pannello_e_limiti() -> void:
	var camera: CameraNonna = (load("res://camera/camera.tscn") as PackedScene).instantiate()
	add_child(camera)
	camera.set_process(false)
	var misura := camera.get_viewport().get_visible_rect().size
	for riquadro: Rect2 in [Rect2(), Rect2(0, 0, misura.x, misura.y * 0.55), Rect2(0, 0, misura.x * 0.65, misura.y)]:
		camera.inquadra_libero(riquadro)
		camera.salta_dietro()
		var petto := camera.unproject_position(nonna.global_position + Vector3(0, 1.0, 0))
		assert_true(camera.tocca_nonna(petto), "il tocco sul petto vale col riquadro %s" % riquadro)
		assert_false(camera.tocca_nonna(petto + Vector2(misura.x * 0.4, 0)), "lontano da lei no")
	for i in 40:
		var rotella := InputEventMouseButton.new()
		rotella.button_index = MOUSE_BUTTON_WHEEL_DOWN
		rotella.pressed = true
		camera._unhandled_input(rotella)
	assert_almost_eq(camera.zoom, CameraNonna.ZOOM.y, 0.001)
	camera.free()


func test_giro_quotidiano_e_riposo() -> void:
	seed(20261222)  # sceglie lei luoghi e soste: con lo stesso seme la prova è sempre la stessa
	nonna.giro(true)
	Eventi.mondo_pronto.emit()
	var visti: Array[StringName] = []
	var riposata := false
	for i in int(230.0 / (DT * 3.0)):
		nonna.passo_mondo(DT * 3.0)
		if not visti.has(nonna.luogo):
			visti.append(nonna.luogo)
		riposata = riposata or nonna.stato == &"Riposo"
	gut.p("    giro: %s" % [visti])
	assert_gt(visti.size(), 2, "dopo il lavoro cambia posto da sé, almeno due volte in tre minuti")
	assert_true(riposata, "dopo 180 s senza un tocco riposa")
	assert_eq(nonna.luogo, &"belvedere")


func test_guarda_mani_si_fa_di_lato_e_torna() -> void:
	nonna.salta(&"tavola", &"knead")
	var posto := nonna.position
	var mani := posto + Vector3(0, 0.95, -0.45)
	nonna.guarda_mani(mani)
	for i in 300:
		nonna.passo_mondo(DT)
	var qui := Vector2(nonna.position.x, nonna.position.z)
	assert_gt(qui.distance_to(Vector2(posto.x, posto.z)), 0.4, "si è fatta da parte")
	assert_eq(nonna.clip_corrente() in [&"Idle", &"Parla"], true, "non lavora")
	var avanti := Vector2(sin(nonna.direzione()), cos(nonna.direzione()))
	assert_lt(absf(avanti.angle_to(Vector2(mani.x, mani.z) - qui)), 0.6, "è voltata verso le mani")
	nonna.lascia_mani()
	for i in 400:
		nonna.passo_mondo(DT)
	assert_almost_eq(nonna.position.distance_to(posto), 0.0, 0.05, "torna al posto")
	assert_eq(nonna.clip_corrente(), &"Tavola", "riprende il lavoro")


func test_serve_il_piatto_in_sala() -> void:
	nonna.salta(&"tavola", &"knead")
	nonna.servi(&"sala")
	var fasi: Array[StringName] = []
	for i in 60 * 40:
		nonna.passo_mondo(DT)
		var f: StringName = nonna._piatto.fase
		if fasi.is_empty() or fasi.back() != f:
			fasi.append(f)
		if f == &"servito":
			break
	assert_eq(fasi, [&"porta", &"serve", &"servito"] as Array[StringName])
	var tavola: Node3D = nonna._oggetti.nodo("og_piatto")
	var posto: Vector3 = tavola.global_position + nonna._piatto.SERVITO_SPOSTA
	assert_almost_eq(nonna._piatto.piatto.global_position.distance_to(posto), 0.0, 0.03, "il piatto è in tavola")
	nonna.vai_a(&"tavola", &"knead")
	for i in 60 * 40:
		nonna.passo_mondo(DT)
		if not nonna.in_cammino:
			break
	assert_false(nonna._piatto.piatto.visible, "arrivata altrove il piatto non c'è più (si sparecchia fuori vista)")


func test_gesti_nuovi() -> void:
	for c: Array in [[&"dispensa", &"touch", &"Dispensa"], [&"uliveto", &"pick", &"Uliveto"]]:
		nonna.salta(c[0], c[1])
		for i in 60:
			nonna.passo_mondo(DT)
		assert_eq(nonna.clip_corrente(), c[2])


func test_lascia_il_pozzo_in_fretta() -> void:
	for istante: float in [3.0, 7.0, 10.0, 14.0]:
		nonna.salta(&"pozzo", &"water")
		for i in int(istante / DT):
			nonna.passo_mondo(DT)
		nonna.vai_a(&"orto")
		var s := 0.0
		while not nonna.in_cammino and s < 20.0:
			nonna.passo_mondo(DT)
			s += DT
		gut.p("    pozzo a %.0f s: parte dopo %.1f s" % [istante, s])
		assert_lt(s, 4.3)


func test_camera_pizzico_doppio_tocco_e_mani() -> void:
	var camera: CameraNonna = (load("res://camera/camera.tscn") as PackedScene).instantiate()
	add_child_autofree(camera)
	camera.set_process(false)
	var tocco := func(dito: int, dove: Vector2, giu: bool) -> void:
		var e := InputEventScreenTouch.new()
		e.index = dito
		e.position = dove
		e.pressed = giu
		camera._unhandled_input(e)
	tocco.call(0, Vector2(100, 200), true)
	tocco.call(1, Vector2(200, 200), true)
	var muovi := InputEventScreenDrag.new()
	muovi.index = 1
	muovi.position = Vector2(300, 200)
	camera._unhandled_input(muovi)
	assert_almost_eq(camera.zoom, 0.55, 0.01, "le dita si allargano: si avvicina fino al limite")
	tocco.call(1, muovi.position, false)
	tocco.call(0, Vector2(100, 200), false)
	for i in 2:
		tocco.call(0, Vector2(20, 20), true)
		tocco.call(0, Vector2(20, 20), false)
	assert_eq(camera.zoom, 1.0, "il doppio tocco rimette la vista")
	var meta := Transform3D(Basis.IDENTITY, Vector3(1, 2, 3))
	camera.mani(meta, 35.0, 0.5)
	for i in 60:
		camera.passo_camera(DT)
	assert_almost_eq(camera.global_position.distance_to(meta.origin), 0.0, 0.001)
	tocco.call(0, Vector2(100, 100), true)
	assert_true(camera._tocchi.is_empty(), "sulle mani l'orbita è ferma")
	camera.lascia_mani()
	assert_false(camera.sulle_mani())


func test_nascondi_oggetti_del_luogo_e_opzione_ia() -> void:
	nonna.salta(&"tavola")
	var g := nonna.find_child("og_tavola", true, false) as Node3D
	nonna.nascondi_oggetti(true)
	assert_false(g.visible, "tolti")
	nonna.nascondi_oggetti(false)
	assert_eq(g.visible, nonna.dentro, "rimessi")
	nonna.di("Prova.", {"ia": true})
	assert_true(nonna.risposta_ia)
	nonna.di("Prova.")
	assert_false(nonna.risposta_ia)


## «Lo faccio io» e subito «Avanti»: era ancora di lato e tirava dritto verso la nuova meta, attraverso tavolo e muri
func test_dopo_le_mani_riparte_dai_sentieri() -> void:
	var c: RefCounted = nonna._cammino
	for meta: StringName in [&"orto", &"sala", &"forno"]:
		nonna.salta(&"tavola", &"knead")
		nonna.guarda_mani(nonna.position + Vector3(0, 0.95, -0.45))
		for i in 300:
			nonna.passo_mondo(DT)
		assert_false(is_nan(c.faccia_fine), "si è fatta da parte")
		nonna.lascia_mani()
		nonna.vai_a(meta, &"")
		var passati: Array[StringName] = []
		for i in 60 * 40:
			nonna.passo_mondo(DT)
			if passati.is_empty() or passati.back() != c.nodo:
				passati.append(c.nodo)
			if c.luogo == meta and not c.occupata() and is_nan(c.faccia_fine):
				break
		var attesi: Array = load("res://nonna/luoghi.gd").percorso(&"tavola", meta)
		assert_eq(passati.filter(func(n: StringName) -> bool: return n != &"tavola"), attesi, "%s: passa da tutti i nodi della strada" % meta)
		assert_eq(c.dentro, meta != &"orto", "%s: dentro o fuori al posto giusto" % meta)
		assert_gt(nonna.position.y if meta == &"orto" else 0.0, -50.0, "non resta nel vuoto")


## La casa non è ancora arrivata: aspetta alla luce davanti alla porta, può cambiare idea, e un salto rimanda
func test_casa_non_ancora_arrivata() -> void:
	var c: RefCounted = load("res://nonna/cammino.gd").new()
	var pronta := [false]
	c.casa_pronta = func() -> bool: return pronta[0]
	c.salta(&"tavola", &"knead")
	assert_eq(c.luogo, &"pozzo", "non salta nel vuoto")
	pronta[0] = true
	c.avanza(DT)
	assert_eq(c.luogo, &"tavola", "ci va appena arriva")
	c.salta(&"pozzo", &"water")
	pronta[0] = false
	c.vai(&"focolare", &"stir")
	for i in 60 * 20:
		c.avanza(DT)
	assert_false(c.porta_attiva, "il velo resta aperto finché non può entrare")
	assert_false(c.dentro)
	c.vai(&"orto", &"pick")
	for i in 60 * 60:
		c.avanza(DT)
	assert_eq(c.luogo, &"orto")
	assert_false(c.in_moto)
	assert_false(c.dentro)
