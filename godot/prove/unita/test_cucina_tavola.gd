extends GutTest
## La tavola della fine ricetta, la mano che fa vedere il gesto, il filo di quanto manca, il cibo tutto diverso
## e «Fammi vedere».

const Cibo := preload("res://cucina/cibo.gd")
const Portata := preload("res://cucina/portata.gd")
const Tavola := preload("res://cucina/piatto_finale.gd")
const Mano := preload("res://cucina/ombra_dito.gd")

var _mani: CucinaMani


func _ricette() -> Array:
	return (JSON.parse_string(FileAccess.get_file_as_string("res://prove/dati/ricettario.json")) as Dictionary).ricette


func _comincia(azione: String, testo: String = "Prova", ricetta: String = "") -> GestoMani:
	_mani = (load("res://cucina/cucina.tscn") as PackedScene).instantiate()
	add_child_autofree(_mani)
	_mani.prova_gesto(azione, testo, ricetta)
	return _mani.gesto


func test_ogni_ricetta_vera_ha_il_suo_piatto() -> void:
	for r: Dictionary in _ricette():
		var t: Control = Tavola.new(r, false)
		add_child_autofree(t)
		assert_ne(t.riga[0], "", "%s: piatto generico" % r.slug)
		var mucchi: Array = t.piatto.find_children("*", "MultiMeshInstance3D", true, false)
		assert_gt(mucchi.size(), 0, "%s: nel piatto non c'è niente" % r.slug)
		for n: MultiMeshInstance3D in mucchi:
			assert_gt(n.multimesh.instance_count, 0, r.slug)


## In tavola e dal forno con le patate la carne è quella cotta (cruda, lucida e rossa, pareva prosciutto)
func test_la_carne_servita_e_cotta() -> void:
	for slug: String in ["coniglio-alla-genovese", "agnello-patate-forno"]:
		var r: Dictionary = _ricette().filter(func(v: Dictionary) -> bool: return v.slug == slug)[0]
		var t: Control = Tavola.new(r, false)
		add_child_autofree(t)
		assert_eq(t.piatto.find_children("carne_cotta", "MultiMeshInstance3D", true, false).size(), 1, slug)
		assert_eq(t.piatto.find_children("carne", "MultiMeshInstance3D", true, false).size(), 0, slug)
	var forno := _comincia("oven", "Unisci le patate a spicchi e torna in forno.", "agnello-patate-forno")
	assert_eq(forno.find_children("carne_cotta", "MultiMeshInstance3D", true, false).size(), 1)
	assert_eq(forno.find_children("patata", "MultiMeshInstance3D", true, false).size(), 1, "le patate entrano ora: ancora crude")


func test_il_piatto_di_una_ricetta_sconosciuta_ha_quello_che_nomina() -> void:
	var riga := Portata.riga_di("teglia della domenica", "", "patate, pomodori, olio")
	assert_eq(riga[0], "")
	assert_eq((riga[2] as Array).map(func(c: Array) -> StringName: return c[0]), [&"patata", &"pomodoro"])


func test_la_carne_macinata_arriva_in_polpette_non_in_cosce() -> void:
	for nome: String in ["polpette di carne al sugo", "brodo ripieno"]:
		var riga := Portata.riga_di(nome, "", "carne trita, uova, pomodoro")
		assert_eq(riga[2][0][0], &"polpetta", nome)


func test_la_festa_solo_a_ricetta_appena_finita_e_poi_si_ferma() -> void:
	var ferma: Control = Tavola.new(_ricette()[0], false)
	add_child_autofree(ferma)
	assert_eq(ferma.faville.size(), 0)
	assert_false(ferma.is_processing())
	var festa: Control = Tavola.new(_ricette()[0], true)
	add_child_autofree(festa)
	assert_gt(festa.faville.size(), 0, "le faville")
	for i in 200:
		festa.call(&"_process", 0.05)
	assert_eq(festa.faville.size(), 0, "a pagina ferma niente resta acceso")
	assert_false(festa.is_processing())


func test_la_tavola_della_fine_sta_in_pochi_disegni() -> void:
	for r: Dictionary in _ricette():
		var t: Control = Tavola.new(r, false)
		add_child_autofree(t)
		var scena: Node = t.piatto.get_parent()
		var disegni := scena.find_children("*", "MeshInstance3D", true, false).size() + scena.find_children("*", "MultiMeshInstance3D", true, false).size()
		assert_lte(disegni, 12, "%s: troppi disegni in tavola" % r.slug)
		for c: Node in t.find_children("*", "CanvasItem", true, false):
			assert_eq((c as CanvasItem).clip_children, CanvasItem.CLIP_CHILDREN_DISABLED, "ritagliare costa un buffer in più")


func test_la_vista_fine_apparecchia_in_3d() -> void:
	# il ricettario è di tutte le prove: si rimette com'era
	var prima := {"ricette": Ricettario.ricette.duplicate(), "categorie": Ricettario.categorie.duplicate()}
	var copia: Variant = Memoria.leggi(Ricettario.CACHE)
	Ricettario.usa(JSON.parse_string(FileAccess.get_file_as_string("res://prove/dati/ricettario.json")))
	var vista: Vista = (load("res://ui/viste/fine.tscn") as PackedScene).instantiate()
	add_child_autofree(vista)
	vista.mostra("frisa")
	assert_eq(vista.find_children("Tavola", "Control", true, false).size(), 1)
	Ricettario.usa(prima)
	if copia == null:
		Memoria.togli(Ricettario.CACHE)
	else:
		Memoria.scrivi(Ricettario.CACHE, copia)


func test_le_foglie_non_sono_tutte_uguali() -> void:
	var a := Cibo.maglia(&"cicoria").surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array
	var b := Cibo.maglia(&"cicoria", 1).surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array
	assert_ne(a, b)
	var g := _comincia("pick", "Monda le cicorie")
	var strati: Array = g.get(&"_strati")
	assert_eq(strati.size(), 3, "tre forme di foglia")
	var misure := {}
	for i in 12:
		misure[(g.call(&"_sul_tavolo", i) as Transform3D).basis.get_scale().snappedf(0.001)] = true
	assert_gt(misure.size(), 8, "ognuna della sua misura")
	_mani.lascia()


## Gnocchi e sagne: ogni pezzo ha la sua misura e la sua forma (i MultiMesh senza schermo non si rileggono)
func test_gli_impasti_non_sono_clonati() -> void:
	for testo: String in ["Forma gli gnocchi sulla forchetta", "Attorciglia i nastri"]:
		var g := _comincia("shape", testo)
		var nodi: Array = g.get(&"_nodi")
		var misure := {}
		var forme := {}
		for n: MeshInstance3D in nodi:
			misure[n.scale.snappedf(0.001)] = true
			forme[hash(n.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX])] = true
		assert_eq(misure.size(), nodi.size(), testo)
		assert_eq(forme.size(), nodi.size(), testo)
		_mani.lascia()


func test_il_segno_della_mano() -> void:
	assert_eq(Mano.segno(PackedVector2Array()), &"premi")
	assert_eq(Mano.segno(PackedVector2Array([Vector2(5, 5), Vector2(9, 8), Vector2(6, 6)])), &"premi")
	assert_eq(Mano.segno(PackedVector2Array([Vector2(0, 0), Vector2(0, 60), Vector2(2, -60)])), &"linea")
	var tondo := PackedVector2Array()
	for i in 21:
		tondo.append(Vector2.from_angle(TAU * i / 20.0) * 50.0)
	assert_eq(Mano.segno(tondo), &"giro")


## Spargendo il dito gira (non sta fermo) e la scritta lo dice; far vedere non muove niente
func test_lo_spargere_fa_vedere_il_giro() -> void:
	var g := _comincia("sprinkle", "Spolvera con la farina")
	assert_true(g.tieni_fermo)
	assert_gt(g.accenno(0.0).distance_to(g.accenno(0.7)), 0.05)
	assert_eq(g.fatto, 0.0)
	assert_string_contains(g.istruzione, "gira")
	_mani.lascia()


## Friggendo la scritta dice «tocca»: la mano fa vedere un tocco (non un giro), ogni volta in un posto libero
func test_friggendo_la_mano_fa_vedere_il_tocco() -> void:
	for testo: String in ["Friggi le patate a tocchetti", "Con un cucchiaio prendi l'impasto delle pittule e lascialo cadere nell'olio caldo."]:
		var g := _comincia("fry" if "patate" in testo else "shape", testo)
		var primo := g.accenno(0.0)
		assert_eq(g.accenno(1.0), primo, testo)
		g.premi(primo)
		g.rilascia()
		assert_gt(g.accenno(0.0).distance_to(primo), 0.04, testo + ": il secondo accanto")
		assert_gt(g.fatto, 0.0, testo)
		_mani.lascia()


func test_il_filo_non_e_un_cerchio() -> void:
	_comincia("stir")
	var filo: Control = _mani.get(&"_anello")
	assert_gt(filo.size.x, filo.size.y * 4.0, "una barra, non un tasto tondo")
	_mani.lascia()


func test_durante_il_gesto_la_nonna_non_taglia_la_scena() -> void:
	var casa: Node = (load("res://casa/casa.tscn") as PackedScene).instantiate()
	add_child_autofree(casa)
	var nonna: Nonna = (load("res://nonna/nonna.tscn") as PackedScene).instantiate()
	add_child_autofree(nonna)
	nonna.set_process(false)
	nonna.giro(false)
	_comincia("knead")
	assert_false(nonna.visible)
	_mani.lascia()
	assert_true(nonna.visible, "finito il gesto torna")


func test_fammi_vedere_sbuffa_farina() -> void:
	var nonna: Nonna = (load("res://nonna/nonna.tscn") as PackedScene).instantiate()
	add_child_autofree(nonna)
	nonna.set_process(false)
	nonna.giro(false)
	var vista: Vista = (load("res://ui/viste/cucina.tscn") as PackedScene).instantiate()
	add_child_autofree(vista)
	watch_signals(Eventi)
	vista.call(&"_con_lena")
	assert_signal_emitted(Eventi, "gesto")
	var con_farina := false
	for i in get_signal_emit_count(Eventi, "gesto"):
		con_farina = con_farina or get_signal_parameters(Eventi, "gesto", i)[0] == &"farina"
	assert_true(con_farina)
