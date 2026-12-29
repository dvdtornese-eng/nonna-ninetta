extends GutTest
## La camera senza schermo: ferma e in cammino non entra in muri, terreno, chiome o teste e tiene il viso nella
## parte libera; il dito scorre e due dita avvicinano; toccando un animale lo si va a guardare e poi si torna.

const Luoghi := preload("res://nonna/luoghi.gd")
const DT := 1.0 / 30.0
## m: col piano vicino a 0,08 gli angoli dello schermo arrivano a meno di 10 cm; più in là un muro non si taglia
const TAGLIO := 0.1
const GIRO := [&"orto", &"uliveto", &"belvedere", &"pozzo", &"tavola", &"cantina", &"sala", &"forno", &"focolare", &"pozzo"]

var nonna: Nonna
var camera: CameraNonna
var schermo: Vector2
var libero: Rect2
var _ora_prima: float
var _tempo_prima: StringName
var _misura_prima: Vector2i


func before_all() -> void:
	# senza schermo la finestra è minuscola: si prova con quella di un telefono
	_misura_prima = get_tree().root.size
	get_tree().root.size = Vector2i(390, 844)
	_ora_prima = Ambiente.ora
	Ambiente.fermo = true
	Ambiente.imposta_ora(0.45)
	# il tempo del giorno cambia dove va la nonna (sotto la pioggia rientra): qui il giro si prova col sereno
	_tempo_prima = Ambiente.tempo
	Ambiente.imposta(Ambiente.stagione, &"sereno", Ambiente.festa)


func after_all() -> void:
	get_tree().root.size = _misura_prima
	Ambiente.fermo = false
	Ambiente.imposta_ora(_ora_prima)
	Ambiente.imposta(Ambiente.stagione, _tempo_prima, Ambiente.festa)


func before_each() -> void:
	seed(3)
	Gioco.in_cucina = false
	nonna = (load("res://nonna/nonna.tscn") as PackedScene).instantiate()
	add_child_autofree(nonna)
	nonna.set_process(false)
	nonna.giro(false)
	camera = (load("res://camera/camera.tscn") as PackedScene).instantiate()
	add_child_autofree(camera)
	camera.set_process(false)
	camera.ostacoli.prepara()
	camera.ostacoli.prepara_chiome()
	# il pannello: in basso sullo schermo in piedi, di lato su quello largo
	schermo = camera.get_viewport().get_visible_rect().size
	libero = Rect2(0, 60, schermo.x, schermo.y * 0.55 - 60) if schermo.x < schermo.y else Rect2(0, 60, schermo.x * 0.65, schermo.y - 60)
	camera.inquadra_libero(libero)
	gut.p("    schermo %s" % schermo)


func _avanti(s: float) -> void:
	for i in roundi(s / DT):
		nonna.passo_mondo(DT)
		camera.passo_camera(DT)


func _difetti() -> Array[String]:
	var out: Array[String] = []
	var dentro := nonna.dentro
	var q := camera.global_position
	var testa := nonna.testa()
	var o := camera.ostacoli
	var maglie: Array = o.maglie_casa() if dentro else o._maglie
	if o.tocca(q, maglie, TAGLIO) or o.colpisce(testa, q, maglie):
		out.append("muro")
	if not dentro and q.y < Quote.altezza(q.x, q.z) + 0.25:
		out.append("terreno")
	if not dentro and (o.in_chioma(q, 0.0) or o.chioma_in_mezzo(testa, q)):
		out.append("chioma")
	if q.distance_to(testa) < 0.68:
		out.append("testa a %.2f m" % q.distance_to(testa))
	var p := camera.unproject_position(testa)
	if camera.is_position_behind(testa) or not libero.grow(-8.0).has_point(p):
		out.append("viso coperto %s" % p.round())
	return out


func test_ferma_non_entra_in_niente() -> void:
	var guasti: Array[String] = []
	for k: StringName in Luoghi.stazioni():
		nonna.salta(k)
		_avanti(1.0)
		for im: float in [0.0, 1.0, -1.0, 2.2, -2.2, 3.14]:
			for al: float in [0.0, -0.6, 0.9]:
				for z: float in [1.0, CameraNonna.ZOOM.x, CameraNonna.ZOOM.y]:
					camera.imbardata = im
					camera.alzo = al
					camera.zoom = z
					camera.salta_dietro()
					for i in 45:
						camera.passo_camera(DT)
					for d in _difetti():
						guasti.append("%s %s (%.1f %.1f %.2f)" % [k, d, im, al, z])
	assert_eq(guasti.slice(0, 6), [] as Array[String], "%d viste guaste" % guasti.size())


func test_in_cammino_non_entra_in_niente_e_non_scatta() -> void:
	var guasti: Array[String] = []
	var massimo := [0.0, 0.0]  # m per fotogramma: fuori, dentro
	var in_casa := 0
	var addosso := 0  # fotogrammi in cui la camera le sta sulle spalle (meno di 1,4 m dalla testa)
	nonna.salta(&"pozzo")
	camera.salta_dietro()
	for meta: StringName in GIRO:
		nonna.vai_a(meta)
		for i in 30 * 60:
			var era_dentro := nonna.dentro
			var prima := camera.global_position
			nonna.passo_mondo(DT)
			camera.passo_camera(DT)
			if era_dentro == nonna.dentro:  # la porta è dietro il velo nero
				var j := int(nonna.dentro)
				massimo[j] = maxf(massimo[j], camera.global_position.distance_to(prima))
				if nonna.dentro and nonna.in_cammino:
					in_casa += 1
					addosso += int(camera.global_position.distance_to(nonna.testa()) < 1.4)
				for d in _difetti():
					guasti.append("verso %s: %s, lei a %s" % [meta, d, nonna.position.snappedf(0.1)])
			if nonna.luogo == meta and not nonna.in_cammino and i > 60:
				break
	assert_eq(guasti.slice(0, 6), [] as Array[String], "%d fotogrammi guasti" % guasti.size())
	gut.p("    in casa camminando: %d fotogrammi, sulle spalle %d" % [in_casa, addosso])
	assert_lt(float(addosso) / in_casa, 0.08, "in casa non le sta sulle spalle")
	gut.p("    passo massimo della camera, m a fotogramma: fuori %.2f dentro %.2f" % massimo)
	assert_lt(massimo[0], 0.2, "fuori non fa scatti")
	assert_lt(massimo[1], 0.35, "in casa non fa scatti")


func _dito(numero: int, dove: Vector2, giu: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = numero
	e.position = dove
	e.pressed = giu
	camera._unhandled_input(e)


func _muovi(numero: int, dove: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = numero
	e.position = dove
	camera._unhandled_input(e)


func _scorri(fermo_s: float = 0.0) -> void:
	_dito(0, Vector2(300, 200), true)
	for i in 8:
		_muovi(0, Vector2(300 - 15 * (i + 1), 200))
		camera.passo_camera(DT)
	_avanti(fermo_s)
	_dito(0, Vector2(180, 200), false)


func test_il_dito_scorre_e_si_ferma() -> void:
	nonna.salta(&"orto")
	_scorri()
	var al_distacco := camera.imbardata
	_avanti(0.3)
	var poco_dopo := camera.imbardata
	assert_gt(poco_dopo - al_distacco, 0.1, "staccato il dito la vista scorre ancora")
	_avanti(2.0)
	var fine := camera.imbardata
	_avanti(0.5)
	assert_almost_eq(camera.imbardata, fine, 0.001, "poi si ferma")
	assert_lt(fine - al_distacco, 1.2, "senza fare mezzo giro da sola")
	camera.imbardata = 0.0
	_scorri(0.5)
	var fermato := camera.imbardata
	_avanti(0.5)
	assert_almost_eq(camera.imbardata, fermato, 0.02, "chi si ferma prima di staccare non lancia la vista")


func test_un_tocco_che_trema_non_gira() -> void:
	_dito(0, Vector2(200, 200), true)
	_muovi(0, Vector2(203, 201))
	_dito(0, Vector2(203, 201), false)
	assert_eq(camera.imbardata, 0.0)


func test_dopo_due_dita_quella_rimasta_non_gira() -> void:
	_dito(0, Vector2(150, 200), true)
	_dito(1, Vector2(250, 200), true)
	_muovi(1, Vector2(200, 200))
	assert_almost_eq(camera.zoom, 2.0, 0.01, "dita che si stringono allontanano")
	_dito(1, Vector2(200, 200), false)
	_muovi(0, Vector2(60, 260))
	_dito(0, Vector2(60, 260), false)
	assert_eq(camera.imbardata, 0.0)
	assert_eq(camera.alzo, 0.0)


# --- il primo piano sugli animali

func _animali() -> Node3D:
	var a: Node3D = (load("res://animali/animali.tscn") as PackedScene).instantiate()
	add_child_autofree(a)
	a.set_process(false)
	return a


## come il tocco vero: l'animale reagisce e annuncia il gesto mentre la camera ascolta
func _guarda(b: Bestia) -> void:
	camera._toccando = true
	b.reagisci()
	camera._toccando = false


func test_ogni_animale_si_vede_da_vicino_e_poi_si_torna() -> void:
	var animali := _animali()
	var fatti := {}
	for b: Bestia in animali.bestie:
		var chiave := "%s %s" % [b.specie, b.nel_mondo]
		if fatti.has(chiave):
			continue
		fatti[chiave] = true
		nonna.salta(&"pozzo" if b.nel_mondo else &"tavola")
		camera.salta_dietro()
		_avanti(1.0)
		var prima := camera.global_position
		_guarda(b)
		assert_true(camera.guarda_animale(), "%s: la camera va da lui" % chiave)
		_avanti(2.0)
		var punto: Vector3 = b.global_position + Vector3.UP * float(camera._primo.MISURE[b.specie][1])
		var q := camera.global_position
		assert_true(libero.has_point(camera.unproject_position(punto)), "%s: sta nella parte libera" % chiave)
		# quanto è grande sullo schermo rispetto al lato corto della parte libera
		var ingombro: float = camera._primo.MISURE[b.specie][0]
		var alto := camera.unproject_position(punto).distance_to(camera.unproject_position(punto + camera.global_basis.x * ingombro))
		var quota := alto / minf(libero.size.x, libero.size.y)
		gut.p("    %s: camera a %.2f m, l'ingombro prende %.2f del riquadro" % [chiave, q.distance_to(punto), quota])
		assert_between(quota, 0.55, 1.0, "%s: da vicino e tutto intero" % chiave)
		var maglie: Array = camera.ostacoli._maglie if b.nel_mondo else camera.ostacoli.maglie_casa()
		assert_false(camera.ostacoli.tocca(q, maglie) or camera.ostacoli.colpisce(punto, q, maglie), "%s: senza muri in mezzo" % chiave)
		assert_gt(q.distance_to(nonna.testa()), 0.5, "%s: non dentro di lei" % chiave)
		_avanti(5.0)
		assert_false(camera.guarda_animale(), "%s: poi torna" % chiave)
		assert_lt(camera.global_position.distance_to(prima), 0.3, "%s: torna dov'era" % chiave)
	assert_eq(fatti.size(), 7, "asino, cane, due gatti, gallina, gallo, pulcino")


func test_il_tocco_vero_il_dito_e_il_ritorno() -> void:
	var animali := _animali()
	nonna.salta(&"pozzo")
	camera.salta_dietro()
	_avanti(0.5)
	# la prima gallina che si vede
	var gallina: Bestia
	var dove := Vector2.ZERO
	for b: Bestia in animali.bestie:
		if b.specie == &"gallina":
			camera.fissa(true, b.global_position + Vector3(2.5, 1.5, 2.5), b.global_position)
			camera.fissa(false)
			camera.global_transform = Transform3D(Basis.IDENTITY, b.global_position + Vector3(2.5, 1.5, 2.5)).looking_at(b.global_position + Vector3.UP * 0.2)
			gallina = b
			dove = camera.unproject_position(b.global_position + Vector3.UP * 0.2)
			break
	_dito(0, dove, true)
	_dito(0, dove, false)
	assert_true(camera.guarda_animale(), "toccata la gallina")
	for i in 90:
		animali.passo(DT)
		camera.passo_camera(DT)
	var punto := gallina.global_position + Vector3.UP * 0.2
	assert_true(libero.has_point(camera.unproject_position(punto)), "la segue mentre scappa")
	assert_lt(camera.global_position.distance_to(punto), 2.5)
	var prima := camera.global_position
	_scorri()
	_avanti(0.5)
	assert_gt(camera.global_position.distance_to(prima), 0.3, "il dito le gira intorno")
	assert_eq(camera.imbardata, 0.0, "senza toccare la vista sulla nonna")
	# «altrove» è dove non c'è nessuno: girando a caso, ogni tanto un'altra gallina passava proprio in quell'angolo
	for b: Bestia in animali.bestie:
		b.visible = b == gallina
	_dito(0, Vector2(4, libero.position.y + 4), true)
	_dito(0, Vector2(4, libero.position.y + 4), false)
	assert_false(camera.guarda_animale(), "un tocco altrove richiude")
	_avanti(1.5)
	camera._primo.durata = 30.0  # così non scade da sé
	_guarda(gallina)
	nonna.vai_a(&"orto")
	_avanti(6.0)  # al pozzo prima finisce il suo gesto
	assert_false(camera.guarda_animale(), "se lei parte si torna da lei")


func test_il_gallo_all_alba_non_sposta_la_camera() -> void:
	var animali := _animali()
	nonna.salta(&"pozzo")
	for b: Bestia in animali.bestie:
		if b.specie == &"gallo":
			Eventi.gesto.emit(&"gallo", b.global_position)
	assert_false(camera.guarda_animale())


# --- quanto si vede di lei nella parte libera (telefono, iPad in piedi)

func _sta_in(p: Vector3, riquadro: Rect2) -> bool:
	return not camera.is_position_behind(p) and riquadro.has_point(camera.unproject_position(p))


## il telefono col foglio a metà: fra la barra e il foglio restano 328 punti
func _striscia() -> void:
	libero = Rect2(0, 52, 390, 328)
	camera.inquadra_libero(libero)


func test_sulla_striscia_del_telefono_si_vedono_viso_e_mani_con_posto_per_il_fumetto() -> void:
	_striscia()
	var guasti: Array[String] = []
	for k: StringName in Luoghi.stazioni():
		if k == &"porta_fuori" or k == &"porta_dentro":
			continue
		nonna.salta(k)
		camera.salta_dietro()
		_avanti(1.0)
		var testa := nonna.testa()
		var p := camera.unproject_position(testa)
		if not _sta_in(testa, libero.grow(-30.0)):
			guasti.append("%s viso %s" % [k, p.round()])
		if not _sta_in(testa - Vector3.UP * 0.6, libero):
			guasti.append("%s mani fuori" % k)
		var sopra := camera.punto_fumetto().y - libero.position.y
		if sopra < 70.0:
			guasti.append("%s sopra il viso %d punti" % [k, sopra])
	assert_eq(guasti, [] as Array[String])


func test_al_pozzo_la_conca_sta_sopra_il_foglio() -> void:
	_striscia()
	nonna.salta(&"pozzo", &"water")
	camera.salta_dietro()
	_avanti(1.0)
	var conca := nonna.find_child("og_conca_acqua", true, false) as Node3D
	assert_true(_sta_in(conca.global_position, libero.grow(-10.0)), "conca a %s" % camera.unproject_position(conca.global_position))


func _arriva() -> void:
	nonna.salta(&"pozzo", &"water")
	camera._arrivo = CameraNonna.Arrivo.new()
	camera._entra()


func test_scendendo_non_esce_mai_dall_inquadratura_e_alla_fine_e_intera() -> void:
	var casi := [[Vector2i(390, 844), Rect2(0, 52, 390, 328)], [Vector2i(844, 390), Rect2(0, 52, 436, 338)],
		[Vector2i(820, 1180), Rect2(0, 52, 408, 1128)], [Vector2i(1280, 800), Rect2(0, 52, 730, 748)],
		[Vector2i(390, 461), Rect2(0, 58, 390, 131)]]  # nel sito con le barre del Portale
	for caso: Array in casi:
		get_tree().root.size = caso[0]
		libero = caso[1]
		camera.inquadra_libero(libero)
		_arriva()
		if caso[0].x == 390:  # il primo schermo del telefono: non un puntino già alla partenza
			camera.passo_camera(DT)
			var giu := camera.unproject_position(nonna.global_position).y
			assert_gt(giu - camera.unproject_position(nonna.global_position + Vector3.UP * 1.6).y,
				70.0 if caso[0].y == 461 else 80.0, "si riconosce da subito")
		var fuori := 0
		for i in 6 * 30:
			camera.passo_camera(DT)
			fuori += int(not _sta_in(nonna.testa(), libero.grow(-8.0)))
		assert_eq(fuori, 0, "%s: in vista per tutta la discesa" % caso[0])
		var piedi := nonna.global_position
		assert_true(_sta_in(piedi, libero), "%s: intera" % caso[0])
		var alta := camera.unproject_position(piedi).y - camera.unproject_position(piedi + Vector3.UP * 1.6).y
		if minf(libero.size.x, libero.size.y) < 500.0:
			assert_gt(alta, 0.18 * minf(libero.size.x, libero.size.y) * 1.5, "%s: non è un puntino" % caso[0])
		if caso[0].y == 461:
			assert_gt(alta, 90.0, "schermo basso: erano 60 punti")
	get_tree().root.size = Vector2i(390, 844)


func test_sulle_mani_un_pezzo_di_lei_non_resta_in_scena() -> void:
	nonna.salta(&"tavola")
	camera.salta_dietro()
	var lei := nonna.testa()
	# sul piano, di fianco a lei, guardando in basso: la testa resta fuori
	var piano := nonna.global_position + Vector3(1.4, 0.9, 0.0)
	camera.mani(Transform3D(Basis.IDENTITY, piano + Vector3(0, 0.6, 0.3)).looking_at(piano), 40.0, 0.0)
	_avanti(0.2)
	assert_false(nonna.visible, "tolta")
	camera.lascia_mani()
	assert_true(nonna.visible, "poi torna")
	# se invece ci sta col viso, resta
	camera.mani(Transform3D(Basis.IDENTITY, lei + Vector3(0, 0.2, 2.0)).looking_at(lei), 44.0, 0.0)
	_avanti(0.2)
	assert_true(nonna.visible)
	camera.lascia_mani()


func test_col_primo_piano_il_fumetto_si_fa_da_parte() -> void:
	var animali := _animali()
	var fumetto := Fumetto.new()
	add_child_autofree(fumetto)
	fumetto.limiti(Rect2(8, 58, 374, 298))
	nonna.salta(&"pozzo")
	camera.salta_dietro()
	fumetto._battuta("La pazienza è il primo ingrediente.", 1, 1)
	fumetto._process(DT)
	assert_true(fumetto._carta.visible)
	for b: Bestia in animali.bestie:
		if b.specie == &"gallina":
			_guarda(b)
			break
	fumetto._process(DT)
	assert_false(fumetto._carta.visible, "l'animale si vede tutto")
	assert_true(fumetto.attivo(), "ma il discorso non si perde")
	camera._primo.chiudi(true)
	fumetto._process(DT)
	assert_true(fumetto._carta.visible, "poi torna")


func test_il_fumetto_scansa_il_punto_interrogativo_invece_di_scendere() -> void:
	var limiti := Rect2(8, 58, 374, 298)
	var aiuto: Array[Rect2] = [Rect2(8, 58, 44, 44)]
	var testa := Vector2(190, 166)
	var p := Fumetto.posizione(limiti, Vector2(322, 100), testa, Rect2(), aiuto, 182.0)
	assert_lt(p.y + 90.0, testa.y, "sta sopra la testa")
	assert_false(Rect2(p, Vector2(322, 100)).intersects(aiuto[0]), "senza coprire il «?»")


## iPad in piedi: accanto alla colonna restano 408 punti di larghezza e lei non deve riempirli (collaudo IPAD-06)
func test_accanto_alla_colonna_si_vede_anche_il_posto() -> void:
	get_tree().root.size = Vector2i(820, 1180)
	libero = Rect2(0, 52, 408, 1128)
	camera.inquadra_libero(libero)
	var guasti: Array[String] = []
	for k: StringName in Luoghi.stazioni():
		nonna.salta(k)
		camera.salta_dietro()
		_avanti(1.0)
		var testa := nonna.testa()
		# metri che stanno nella larghezza libera, alla distanza della testa
		var lato := camera.global_basis.x * 0.1
		var punti := camera.unproject_position(testa).distance_to(camera.unproject_position(testa + lato))
		var metri := 0.1 * libero.size.x / punti
		if metri < 0.9:
			guasti.append("%s solo %.2f m" % [k, metri])
		if not _sta_in(testa, libero.grow(-20.0)):
			guasti.append("%s viso %s" % [k, camera.unproject_position(testa).round()])
	get_tree().root.size = Vector2i(390, 844)
	assert_eq(guasti, [] as Array[String])


## Al focolare lo stipite del camino non copre la pentola (collaudo MAC-26)
func test_al_focolare_la_pentola_si_vede() -> void:
	var pentola := Vector3(0.1, Quote.INTERNI_Y + 0.85, -2.25)
	for caso: Array in [[Vector2i(1440, 900), Rect2(0, 60, 860, 840)], [Vector2i(390, 844), Rect2(0, 52, 390, 328)], [Vector2i(820, 1180), Rect2(0, 52, 408, 1128)]]:
		get_tree().root.size = caso[0]
		libero = caso[1]
		camera.inquadra_libero(libero)
		nonna.salta(&"focolare", &"stir")
		camera.salta_dietro()
		_avanti(1.0)
		# anche i due lati della pentola, sennò basta un filo di stipite a coprirne metà
		for x: float in [-0.14, 0.0, 0.14]:
			var p := pentola + Vector3(x, 0, 0)
			assert_false(camera.ostacoli.colpisce(camera.global_position, p, camera.ostacoli.maglie_casa()), "%s: muro davanti a %s" % [caso[0], p])
			assert_true(_sta_in(p, libero), "%s: nella parte libera" % [caso[0]])
	get_tree().root.size = Vector2i(390, 844)


## Finito un gesto al focolare lei torna al suo posto a passi: la camera non deve prenderlo per un cammino e
## andarle davanti, cioè dietro lo stipite del camino (collaudo iphone2 P2)
func test_dopo_il_gesto_al_focolare_non_finisce_dietro_il_camino() -> void:
	var pentola := Vector3(0.1, Quote.INTERNI_Y + 0.85, -2.25)
	libero = Rect2(0, 52, 390, 328)
	camera.inquadra_libero(libero)
	nonna.salta(&"focolare", &"stir")
	camera.salta_dietro()
	_avanti(1.0)
	var mani := Vector3(0.1, Quote.INTERNI_Y + 0.9, -1.9)
	camera.mani(Transform3D(Basis.IDENTITY, mani + Vector3(0, 0.6, 0.4)).looking_at(mani), 60.0, 0.0)
	nonna.guarda_mani(mani)
	_avanti(3.0)
	camera.lascia_mani()
	var passi := 0
	var coperta := 0
	for i in roundi(4.0 / DT):
		nonna.passo_mondo(DT)
		camera.passo_camera(DT)
		passi += int(nonna.in_cammino)
		if i * DT > 1.0:  # il primo secondo serve a venire via da sopra la pentola
			coperta += int(camera.ostacoli.colpisce(camera.global_position, pentola, camera.ostacoli.maglie_casa()))
	assert_gt(passi, 0, "la prova vale solo se lei torna al posto camminando")
	assert_eq(coperta, 0, "fotogrammi col muro fra la camera e il focolare")


## L'ulivo sotto cui raccoglie è un oggetto della nonna, non del verde: la camera deve contarlo come una chioma
## (collaudo iphone2 P3: partendo dall'uliveto ci finiva dietro e lei spariva fra le foglie)
func test_partendo_dall_uliveto_il_suo_ulivo_non_la_copre() -> void:
	var albero := nonna.find_child("og_tronco", true, false) as MeshInstance3D
	var ulivo := albero.global_transform * albero.mesh.get_aabb()
	var centro := ulivo.get_center()
	var raggi := ulivo.size * 0.5 * 0.7  # il cuore dell'albero: ai bordi fra le foglie si vede
	libero = Rect2(0, 52, 390, 650)
	camera.inquadra_libero(libero)
	nonna.salta(&"uliveto")
	camera.inquadra()
	camera.salta_dietro()
	_avanti(1.0)
	nonna.vai_a(&"pozzo")
	var coperta := 0
	for i in 6 * 30:
		nonna.passo_mondo(DT)
		camera.passo_camera(DT)
		var p := (nonna.testa() - centro) / raggi
		var u := (camera.global_position - centro) / raggi - p
		var t := clampf(-p.dot(u) / maxf(0.0001, u.length_squared()), 0.0, 1.0)
		coperta += int((p + u * t).length_squared() < 1.0)
	assert_eq(coperta, 0, "fotogrammi con l'ulivo fra la camera e il suo viso")


## Telefono girato: la parte libera è bassa ma larga e lei ci sta dalla testa ai piedi (collaudo iphone2 P8)
func test_col_telefono_girato_si_vede_intera() -> void:
	get_tree().root.size = Vector2i(844, 390)
	libero = Rect2(0, 52, 389, 338)
	camera.inquadra_libero(libero)
	for k: StringName in [&"orto", &"uliveto", &"belvedere", &"pozzo", &"focolare"]:
		nonna.salta(k)
		camera.salta_dietro()
		_avanti(2.0)
		var piedi := camera.unproject_position(nonna.global_position)
		assert_true(libero.has_point(piedi), "%s: i piedi a %s" % [k, piedi.round()])
		assert_true(libero.has_point(camera.unproject_position(nonna.testa() + Vector3.UP * 0.15)), "%s: la testa intera" % k)
	get_tree().root.size = Vector2i(390, 844)


## iPad in piedi, «In tavola»: in sala non c'è una sedia che riempie il primo piano (collaudo largo LG-05)
func test_in_sala_accanto_alla_colonna_nessuna_sedia_enorme() -> void:
	get_tree().root.size = Vector2i(820, 1180)
	libero = Rect2(0, 52, 408, 1128)
	camera.inquadra_libero(libero)
	nonna.salta(&"sala", &"plate")
	camera.salta_dietro()
	_avanti(2.0)
	camera.ostacoli.maglie_casa()
	var sedie := 0
	for m: Array in camera.ostacoli._arredo:
		var b: AABB = m[0]
		if b.size.y < 0.9 or b.size.y > 1.1 or maxf(b.size.x, b.size.z) > 0.7 or b.get_center().distance_to(nonna.global_position) > 3.0:
			continue
		sedie += 1
		var r := Rect2(camera.unproject_position(b.get_endpoint(0)), Vector2.ZERO)
		for i in 8:
			r = r.expand(camera.unproject_position(b.get_endpoint(i)))
		var parte := r.intersection(libero).get_area() / libero.get_area()
		assert_lt(parte, 0.2, "la sedia a %s prende %.2f dello schermo libero" % [(b.get_center() - nonna.global_position).snappedf(0.1), parte])
	assert_gt(sedie, 0, "in sala le sedie ci sono")
	assert_true(_sta_in(nonna.testa(), libero.grow(-8.0)), "lei si vede")
	get_tree().root.size = Vector2i(390, 844)


## Telefono col foglio giù: in dispensa la camera le stava addosso, testa sotto i tasti (collaudo giro 12)
func test_in_dispensa_col_foglio_giu_non_le_sta_addosso() -> void:
	libero = Rect2(0, 60, schermo.x, schermo.y - 165)
	camera.inquadra_libero(libero)
	nonna.salta(&"dispensa")
	camera.salta_dietro()
	_avanti(2.0)
	assert_gt(camera.global_position.distance_to(nonna.testa()), 1.6, "da lontano abbastanza")
	assert_true(_sta_in(nonna.testa() + Vector3(0, 0.14, 0), libero), "la testa sta sotto i tasti, tutta")


## «In tavola» col telefono con la tacca: sopra la testa non c'è posto e il fumetto le finiva su fronte e occhi,
## perché il riquadro del viso cominciava dagli occhi in giù (collaudo iphone2 P5)
func test_il_fumetto_non_copre_fronte_e_occhi() -> void:
	var fumetto := Fumetto.new()
	fumetto.theme = load("res://ui/tema.tres")
	add_child_autofree(fumetto)
	libero = Rect2(0, 99, 390, 281)
	camera.inquadra_libero(libero)
	for k: StringName in [&"sala", &"pozzo", &"focolare"]:
		nonna.salta(k)
		camera.salta_dietro()
		_avanti(1.0)
		fumetto.limiti(Rect2(8, 106, 374, 268))
		fumetto._battuta("Ciceri e tria è il piatto più salentino che c'è.", 1, 1)
		await wait_process_frames(3)  # il testo va a capo quando ha la sua larghezza
		# il posto sopra finisce proprio a mezza fronte: il fumetto lì arriverebbe sugli occhi
		var fronte := camera.unproject_position(nonna.testa() + Vector3.UP * 0.14).y
		var su := fronte - fumetto.get_combined_minimum_size().y
		fumetto.limiti(Rect2(8, su, 374, 374.0 - su))
		for i in 30:
			fumetto._process(DT)
		var carta := Rect2(fumetto.position, fumetto.size)
		for alto: float in [0.11, 0.17]:  # occhi e fronte
			var p := camera.unproject_position(nonna.testa() + Vector3.UP * alto)
			assert_false(carta.has_point(p), "%s: il fumetto %s copre il viso a %s" % [k, carta, p.round()])


## La rotella sull'interfaccia scorre o non fa niente: lo zoom della scena lo muove solo sulla scena (MAC-04)
func test_la_rotella_sull_interfaccia_non_ingrandisce() -> void:
	get_tree().root.size = Vector2i(1280, 800)
	var ui: Control = (load("res://ui/interfaccia.tscn") as PackedScene).instantiate()
	add_child_autofree(ui)
	await wait_process_frames(6)
	var punti: Array[Vector2] = []
	for c: Node in ui.find_children("*", "BaseButton", true, false):
		var b := c as BaseButton
		if b.is_visible_in_tree() and Rect2(0, 0, 1280, 800).encloses(b.get_global_rect()):
			punti.append(b.get_global_rect().get_center())
	var col: Rect2 = (ui.get(&"pannello") as Control).get_global_rect()
	for y: float in [6.0, col.size.y / 2.0, col.size.y - 6.0]:
		punti.append(col.position + Vector2(col.size.x / 2.0, y))
	assert_gt(punti.size(), 8, "tasti trovati")
	var mossi: Array[Vector2] = []
	for p in punti:
		camera.zoom = 1.0
		_rotella(p)
		if camera.zoom != 1.0:
			mossi.append(p.round())
	assert_eq(mossi, [] as Array[Vector2], "rotella passata sotto l'interfaccia")
	# anche in fondo alla lista, dove non c'è più niente da scorrere
	var lista: ScrollContainer = ui.get(&"pannello").scorri
	lista.scroll_vertical = 100000
	await wait_process_frames(2)
	camera.zoom = 1.0
	for i in 3:
		_rotella(lista.get_global_rect().get_center())
	assert_eq(camera.zoom, 1.0, "in fondo alla lista")
	_rotella(Vector2(250, 400))
	assert_gt(camera.zoom, 1.0, "sulla scena invece ingrandisce")
	Memoria.togli(Pannello.CHIAVE_STATO)
	get_tree().root.size = Vector2i(390, 844)


func _rotella(dove: Vector2) -> void:
	var muovi := InputEventMouseMotion.new()
	muovi.position = dove
	muovi.global_position = dove
	get_tree().root.push_input(muovi, true)
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_WHEEL_DOWN
	e.pressed = true
	e.factor = 1.0
	e.position = dove
	e.global_position = dove
	get_tree().root.push_input(e, true)


## finita la discesa d'arrivo, aprendo una ricetta la camera va al posto del passo senza passare dietro l'arco
func test_dall_arrivo_alla_ricetta_l_arco_non_le_copre_il_viso() -> void:
	libero = Rect2(0, 52, 390, 248)
	camera.inquadra_libero(libero)
	_arriva()
	_avanti(CameraNonna.Arrivo.DURA_S + 1.0)
	Eventi.vista_cambiata.emit(&"cucina", "prova")
	var coperta := 0
	for i in 90:
		nonna.passo_mondo(DT)
		camera.passo_camera(DT)
		coperta += int(camera.ostacoli.arco_in_mezzo(nonna.testa(), camera.global_position))
	assert_eq(coperta, 0, "fotogrammi col ferro davanti")


## aprendo una ricetta al pozzo lei parte, e il ferro del pozzo non le passa sul viso (MAC-11)
func test_partendo_dal_pozzo_l_arco_non_le_copre_il_viso() -> void:
	get_tree().root.size = Vector2i(1440, 900)
	libero = Rect2(0, 60, 860, 840)
	camera.inquadra_libero(libero)
	nonna.salta(&"pozzo", &"water")
	camera.salta_dietro()
	_avanti(1.0)
	nonna.vai_a(&"tavola", &"knead")
	var coperta := 0
	for i in 3 * 30:
		nonna.passo_mondo(DT)
		camera.passo_camera(DT)
		coperta += int(nonna.in_cammino and camera.ostacoli.arco_in_mezzo(nonna.testa(), camera.global_position))
	get_tree().root.size = Vector2i(390, 844)
	gut.p("    fotogrammi col ferro davanti: %d" % coperta)
	assert_lt(coperta, 8, "al più un passaggio di un quarto di secondo")


## Con la pioggia, sulla strada del pozzo, scansare la chioma di un albero muoveva la camera di 1,5 m in un fotogramma
func test_scansando_una_chioma_la_camera_non_salta() -> void:
	nonna.salta(&"pozzo")
	camera.salta_dietro()
	var testa := nonna.testa()
	# un posto da cui la chioma la farebbe correre via di almeno mezzo metro
	var dentro := Vector3.INF
	for x in range(-16, 17):
		for z in range(-16, 17):
			var q := testa + Vector3(x * 0.5, 0.2, z * 0.5)
			if dentro == Vector3.INF and camera.ostacoli.fuori_dalle_chiome(testa, q).distance_to(q) > 0.5:
				dentro = q
	assert_ne(dentro, Vector3.INF, "intorno al pozzo c'è un albero da scansare")
	camera.set("_pos", dentro)
	camera.call(&"_verso", dentro, 0.1, DT)
	var passo: float = (camera.get("_pos") as Vector3).distance_to(dentro)
	assert_lt(passo, CameraNonna.PASSO_MAX * DT + 0.001, "un poco per fotogramma, non tutto insieme: %.2f m" % passo)
