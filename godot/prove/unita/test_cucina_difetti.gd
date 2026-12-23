extends GutTest
## I difetti del collaudo nella cucina a mani: il tasto fuori dalla lineetta e dalla barra di casa, le parole per il
## mouse, l'acqua al pozzo, il chiusino tutto in vista e il pannello riaperto a metà gesto.

var _mani: CucinaMani
var _ui: Control
var _misura_prima: Vector2i


func before_all() -> void:
	_misura_prima = get_tree().root.size


func after_all() -> void:
	get_tree().root.size = _misura_prima
	Memoria.togli(Pannello.CHIAVE_STATO)


func _apri(misura: Vector2i, con_interfaccia: bool = false) -> void:
	get_tree().root.size = misura
	if con_interfaccia:
		Memoria.togli(Pannello.CHIAVE_STATO)
		_ui = (load("res://ui/interfaccia.tscn") as PackedScene).instantiate()
		add_child_autofree(_ui)
		await wait_process_frames(4)
	_mani = (load("res://cucina/cucina.tscn") as PackedScene).instantiate()
	add_child_autofree(_mani)


## sul telefono la lineetta del foglio sta a cavallo del bordo: il tasto le sta sopra (IM-I10)
func test_il_tasto_non_tocca_la_lineetta_del_foglio() -> void:
	await _apri(Vector2i(390, 844), true)
	_mani.prova_gesto("knead")
	await wait_seconds(0.6)
	var tasto: Button = _mani._esci
	var lineetta: Control = _ui.get(&"pannello").maniglia
	assert_true(tasto.is_visible_in_tree() and lineetta.is_visible_in_tree())
	assert_false(tasto.get_global_rect().intersects(lineetta.get_global_rect()),
		"tasto %s lineetta %s" % [tasto.get_global_rect(), lineetta.get_global_rect()])
	_mani.lascia()


## girato o su iPad la barra di casa è alta circa 21 punti (IM-I11)
func test_il_tasto_sta_sopra_la_barra_di_casa() -> void:
	assert_gte(CucinaMani.margine_sotto(Vector4(47, 0, 47, 21), false), 25.0)
	assert_gte(CucinaMani.margine_sotto(Vector4(0, 24, 0, 20), false), 24.0)
	assert_eq(CucinaMani.margine_sotto(Vector4.ZERO, false), 12.0, "senza barra resta dov'era")


## sul computer nessuna istruzione parla di dita, e lo Spazio è scritto (MAC-18)
func test_col_mouse_non_si_parla_di_dita() -> void:
	var cerca := RegEx.create_from_string("istruzione = \"([^\"]+)\"(?: if [^\\n]+ else \"([^\"]+)\")?")
	var frasi: Array[String] = []
	for nome: String in DirAccess.get_files_at("res://cucina/gesti"):
		if nome.ends_with(".gd"):
			for m: RegExMatch in cerca.search_all(FileAccess.get_file_as_string("res://cucina/gesti/" + nome)):
				for i in [1, 2]:
					if m.get_string(i) != "":
						frasi.append(m.get_string(i))
	assert_gt(frasi.size(), 15, "frasi trovate")
	var guaste: Array[String] = []
	for f in frasi:
		var col_mouse := CucinaMani.parole(f, false)
		for parola: String in ["dito", "dita", "pollice", "Tocca", "tocco"]:
			if col_mouse.contains(parola):
				guaste.append(col_mouse)
		assert_string_contains(col_mouse, "Spazio")
		assert_eq(CucinaMani.parole(f, true), f, "sul telefono resta com'è")
	assert_eq(guaste, [] as Array[String])


## le fave «al pozzo» si mettono a bagno al pozzo, e lei dopo è ancora lì (BR-10)
func test_l_acqua_del_pozzo_si_fa_al_pozzo() -> void:
	var nonna: Nonna = (load("res://nonna/nonna.tscn") as PackedScene).instantiate()
	add_child_autofree(nonna)
	nonna.giro(false)
	var camera: CameraNonna = (load("res://camera/camera.tscn") as PackedScene).instantiate()
	add_child_autofree(camera)
	nonna.salta(&"pozzo", &"water")
	await _apri(Vector2i(390, 844))
	_mani.comincia({"azione": "water", "luogo": "pozzo", "testo": "Metti le fave in ammollo"}, Callable())
	var g: GestoMani = _mani.gesto
	assert_false(g.in_casa, "non in cucina")
	assert_eq(nonna.luogo, &"pozzo")
	assert_lt(Vector2(g.global_position.x - nonna.global_position.x, g.global_position.z - nonna.global_position.z).length(), 2.0)
	assert_between(g.global_position.y - Quote.altezza(g.global_position.x, g.global_position.z), 0.6, 0.9, "su un piano, non per terra")
	assert_true(camera.sulle_mani())
	_mani.lascia()
	assert_false(camera.sulle_mani())
	assert_eq(nonna.luogo, &"pozzo")
	assert_true(nonna.visible)


func _punto(cam: Camera3D, p: Vector3) -> Vector2:
	return cam.unproject_position(_mani.gesto.to_global(p))


## sull'iPad in piedi il chiusino si vede tutto, e i puntini ci passano sopra (IPAD-13)
func test_il_chiusino_sta_nello_schermo() -> void:
	await _apri(Vector2i(820, 1180))
	_mani.prova_gesto("oven", "Inforna la teglia")
	var g: GestoMani = _mani.gesto
	g.premi(Vector3(0, g.piano, 0.3))
	for i in 6:
		g.muovi(g.dito + Vector3(0, 0, -0.2))
	for i in 6:
		g.muovi(g.dito + Vector3(0, 0, 0.2))
	g.rilascia()
	assert_eq(g.get(&"_fase"), 2, "tocca al chiusino")
	await wait_process_frames(3)
	var cam := get_viewport().get_camera_3d()
	var chiusino: Node3D = g.get(&"_chiusino")
	var schermo := get_viewport().get_visible_rect()
	for x: float in [-0.22, 0.22]:
		var p := _punto(cam, chiusino.position + Vector3(x, 0, 0))
		assert_true(schermo.grow(-4.0).has_point(p), "bordo del chiusino in %s" % p.round())
	assert_true(schermo.has_point(_punto(cam, Vector3(-0.22, 0.1, 0))), "e la bocca resta in vista")
	assert_almost_eq(g.accenno(0.0).x, chiusino.position.x, 0.05, "i puntini partono da lì")
	_mani.lascia()


## col pannello riaperto il lavoro sta nella parte libera e di «Fai tu, nonna» ce n'è uno solo (IPAD-18)
func test_col_pannello_riaperto() -> void:
	await _apri(Vector2i(820, 1180), true)
	_mani.prova_gesto("stir", "Mescola nel tegame")
	await wait_seconds(0.3)
	assert_true(_mani._esci.visible)
	var pannello: Pannello = _ui.get(&"pannello")
	var suo := Button.new()
	suo.text = "Fai tu, nonna"
	pannello.contenuto.add_child(suo)
	pannello.metti_stato(&"ridotto", true, false)
	await wait_seconds(0.8)
	assert_false(_mani._esci.visible, "basta quello del pannello")
	var cam := get_viewport().get_camera_3d()
	var g: GestoMani = _mani.gesto
	var largo := _punto(cam, g.centro + Vector3(g.raggio, 0, 0)).x - _punto(cam, g.centro - Vector3(g.raggio, 0, 0)).x
	assert_lte(largo, (_ui.call(&"libero") as Rect2).size.x, "la pentola ci sta tutta")
	_mani.lascia()


## serve il piatto tenendo il dito fermo sul centro: rende il gesto a porzione finita, col dito ancora giù
func _servi(testo: String) -> GestoMani:
	_apri(Vector2i(390, 844))
	_mani.prova_gesto("plate", testo)
	var g := _mani.gesto
	g.premi(Vector3(0, g.piano, 0))
	for i in 80:
		g.call(&"_process", 0.05)
	return g


## il pasticciotto si posa con la paletta (col mestolo pareva un uovo) e uno è spezzato, con la crema (collaudo P1)
func test_il_pasticciotto_si_posa_con_la_paletta() -> void:
	var g := _servi("Impiatta il pasticciotto")
	assert_true(g.get(&"_paletta"), "paletta, non mestolo")
	var nomi: Array = []
	for n: MultiMeshInstance3D in g.get(&"_pezzi"):
		nomi.append(String(n.name))
		assert_eq(n.multimesh.visible_instance_count, n.multimesh.instance_count, "%s: tutti nel piatto" % n.name)
	assert_eq(nomi, ["pasticciotto", "pasticciotto_aperto"])
	_mani.lascia()


## un piatto senza condimento, col dito ancora giù: niente errore, e il mestolo non resta appeso in aria (P11, LG-03)
func test_senza_condimento_nessun_errore_e_l_attrezzo_se_ne_va() -> void:
	for testo: String in ["Impiatta il pasticciotto", "Servi le pittule"]:
		var g := _servi(testo)
		assert_eq(g.fatto, 1.0, testo)
		g.muovi(Vector3(0.03, g.piano, 0.02))
		assert_false((g.get(&"_mestolo") as Node3D).visible, "%s: attrezzo ancora in scena" % testo)
		_mani.lascia()
		_mani.queue_free()


## il piatto col sugo e l'olio: finita la porzione il mestolo esce anche qui
func test_il_mestolo_esce_prima_del_filo_d_olio() -> void:
	var g := _servi("Impiatta le fave")
	assert_false((g.get(&"_mestolo") as Node3D).visible)
	g.muovi(Vector3(0.06, g.piano, 0.0))
	g.muovi(Vector3(0.0, g.piano, 0.06))
	assert_gt((g.get(&"_olio") as MultiMeshInstance3D).multimesh.visible_instance_count, 0, "l'olio scende")
	_mani.lascia()


## la pasta impastata non si buca (LG-01): l'altezza si schiaccia in proporzione, sopra e sotto insieme; togliendo
## dei metri il sopra passava sotto la pancia e da lì si vedeva il tavolo
func test_la_pasta_non_si_buca() -> void:
	var shader := FileAccess.get_file_as_string("res://cucina/pasta.gdshader")
	assert_false(shader.contains("p.y -="), "nessuna sottrazione dall'altezza")


## il primo «Lo faccio io» andava a scatto: grane, maglie e script si preparano prima, un poco a fotogramma (AP-2)
func test_la_cucina_si_scalda_prima() -> void:
	_apri(Vector2i(390, 844))
	var scalda := _mani.get_node(^"Scalda")
	assert_false(scalda.is_processing(), "senza niente da preparare sta spento")
	var dati: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://prove/dati/ricettario.json"))
	for r: Dictionary in dati.ricette:
		if r.slug == "pasticciotto":
			scalda.ricetta(r)
	var giri := 0
	while not scalda.coda.is_empty() and giri < 2000:
		scalda._process(0.016)
		giri += 1
	assert_true(scalda.coda.is_empty(), "la coda si svuota")
	assert_false(scalda.is_processing(), "e poi si spegne")
	for chiave: String in Forme.GRANE:
		assert_true(Forme._tessiture.has(chiave), "grana %s" % chiave)


## la grana fatta a fette è la stessa di quella fatta in una volta
func test_la_grana_a_fette_e_la_stessa() -> void:
	var colori := [Color("8f6338"), Color("b98d58")]
	Forme._tessiture.erase("ulivo")
	var fette := 0
	while not Forme.tessitura_a_fette("ulivo", colori[0], colori[1], Vector2(0.12, 1.6), 0.09, 256, 200):
		fette += 1
	assert_gt(fette, 2, "in più volte")
	var a := Forme.grana("ulivo").get_image().get_data()
	Forme._tessiture.erase("ulivo")
	assert_eq(Forme.grana("ulivo").get_image().get_data(), a)
