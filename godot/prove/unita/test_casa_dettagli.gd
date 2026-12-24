extends GutTest
## I dettagli di casa rifatti a mano: i pezzi rovinati del guscio si tolgono, quelli nuovi stanno nelle stanze,
## poggiano a terra o al muro e restano leggeri; l'orologio segna l'ora; con le nuvole entra meno luce.

const TERRA := ["zerbino", "scopa", "legna", "secchio", "sacco", "orcio", "cassette", "tappeto", "cesto", "tino",
	"aglio", "capase", "orcio2", "capasone", "capasa_cantina", "damigiana"]
## appesi: la scatola e quale faccia tocca il muro [asse, quota del muro]
const AL_MURO := {"quadro": [0, 3.6], "collane": [0, 3.6], "croce": [2, 2.8], "orologio": [2, 2.8],
	"soffietto": [2, -2.8], "mestoli": [2, -2.8], "mensola": [2, 2.8], "fiaschi": [2, -2.8]}

var radice: Node3D
var dettagli: DettagliCasa
var punti := PackedVector3Array()


func before_all() -> void:
	radice = Node3D.new()
	add_child(radice)
	dettagli = DettagliCasa.new()
	radice.add_child(dettagli)
	dettagli.costruisci(radice)
	for d in dettagli.pezzi:
		var n := d.nodo as MeshInstance3D
		punti.append_array(n.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array)


func after_all() -> void:
	radice.free()


func test_i_pezzi_rovinati_si_tolgono_dal_guscio() -> void:
	for nome: String in ["interni", "interni-leggera"]:
		var modello := (load("res://modelli/%s.glb" % nome) as PackedScene).instantiate() as Node3D
		var casa := modello.find_child("casa", true, false) as MeshInstance3D
		var a := casa.mesh.surface_get_arrays(0)
		var ind: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var via := PuliziaCasa.da_togliere(a[Mesh.ARRAY_VERTEX], ind, casa.transform)
		var trovate := {}
		for k: String in via.values():
			trovate[k] = trovate.get(k, 0) + 1
		for k: String in ["erbe", "collane", "scopa", "secchio", "sacco", "tappeto", "cesto"]:
			assert_gt(trovate.get(k, 0), 0, "%s: trovato «%s»" % [nome, k])
		# si tolgono oggetti, non muri: ciò che resta copre ancora tutta la casa, fino al colmo delle volte
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var resta := AABB(casa.transform * v[ind[0]], Vector3.ZERO)
		for i in ind.size():
			@warning_ignore("integer_division")
			if not via.has(i / 3):
				resta = resta.expand(casa.transform * v[ind[i]])
		assert_lt(resta.position.x, -8.55, nome + ": muro di ponente")
		assert_gt(resta.end.x, 9.35, nome + ": muro di levante")
		assert_gt(resta.end.y, 4.1, nome + ": volta della cucina")
		modello.free()


func test_due_maglie_per_stanza_e_leggere() -> void:
	assert_eq(dettagli.pezzi.size(), 6, "opaca e lucida in cucina, sala e cantina")
	var triangoli := 0
	for d in dettagli.pezzi:
		var n := d.nodo as MeshInstance3D
		@warning_ignore("integer_division")
		triangoli += (n.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
		var volume := StanzeCasa.volume(d.stanza).grow(0.05)
		volume.size.y += 0.4  # lo spago delle erbe arriva al colmo
		assert_true(volume.encloses(n.mesh.get_aabb()), "%s dentro la stanza: %s" % [n.name, n.mesh.get_aabb()])
	# Erano 45000. Il tetto è salito a 57000: 7,7 mila triangoli sono pezzi usciti dal modello e rifatti a mano qui,
	# 3,8 mila sono geometria nuova (salumi, lavello, damigiana). Da 57000 a 66000 con la porta a tavole smussate,
	# bandelle e scrostature e la pila di pietra leccese con la tendina
	assert_lt(triangoli, 66000, "tutti i dettagli insieme")
	gut.p("triangoli dei dettagli: %d" % triangoli)


func test_niente_oggetti_sospesi() -> void:
	for nome: String in TERRA:
		var cassa := PuliziaCasa.scatola(nome)
		var basso := 99.0
		for p in punti:
			if p.x >= cassa.position.x and p.x <= cassa.end.x and p.z >= cassa.position.z and p.z <= cassa.end.z:
				basso = minf(basso, p.y)
		assert_between(basso, -0.012, 0.02, "«%s» poggia a terra" % nome)


func test_le_cose_appese_toccano_il_muro() -> void:
	for nome: String in AL_MURO:
		var asse: int = AL_MURO[nome][0]
		var muro: float = AL_MURO[nome][1]
		var cassa := PuliziaCasa.scatola(nome).grow(0.06)
		var vicino := 99.0
		for p in punti:
			if cassa.has_point(p):
				vicino = minf(vicino, absf(p[asse] - muro))
		assert_lt(vicino, 0.035, "«%s» sta attaccato al muro" % nome)


func test_l_orologio_segna_l_ora() -> void:
	assert_almost_eq(DettagliCasa.angoli(0.25).x, PI, 0.001, "le sei: la lancetta corta in basso")
	assert_almost_eq(DettagliCasa.angoli(0.25).y, 0.0, 0.001)
	assert_almost_eq(DettagliCasa.angoli(0.5 + 0.25 / 12.0).y, PI, 0.001, "e mezza: la lunga in basso")


func test_con_le_nuvole_entra_meno_luce() -> void:
	assert_eq(LuciCasa.limpido(&"sereno"), 1.0)
	assert_lt(LuciCasa.limpido(&"nuvoloso"), 1.0, "il nome del tempo è quello del calendario")
	assert_lt(LuciCasa.limpido(&"pioggia"), LuciCasa.limpido(&"nuvoloso"))


func test_la_vista_dalle_finestre_conosce_le_stagioni_del_calendario() -> void:
	for mese in range(1, 13):
		assert_has(Casa.STAGIONI, Calendario.stagione({"month": mese}), "mese %d" % mese)
	assert_gt(LuciCasa.tinta_stagione(&"inverno").b, LuciCasa.tinta_stagione(&"inverno").r, "d'inverno la luce è fredda")
	assert_gt(LuciCasa.tinta_stagione(&"estate").r, LuciCasa.tinta_stagione(&"estate").b, "d'estate è dorata")


func test_la_notte_di_pioggia_non_e_buia_pesta() -> void:
	var serena := LuciCasa.diffusa(0.0, 0.0, LuciCasa.limpido(&"sereno"))
	var piovosa := LuciCasa.diffusa(0.0, 0.0, LuciCasa.limpido(&"pioggia"))
	assert_almost_eq(piovosa.get_luminance(), serena.get_luminance(), 0.01)
	assert_gt(serena.get_luminance(), 0.3, "di notte le pareti si leggono")
	assert_lt(LuciCasa.diffusa(1.0, 0.0, LuciCasa.limpido(&"pioggia")).get_luminance(), LuciCasa.diffusa(1.0, 0.0, 1.0).get_luminance(),
		"di giorno la pioggia la abbassa")


func test_i_pezzi_rifatti_non_stanno_piu_nei_modelli() -> void:
	for nome: String in ["interni", "interni-leggera"]:
		var modello := (load("res://modelli/%s.glb" % nome) as PackedScene).instantiate() as Node3D
		for pezzo: String in ["botte_agrumi_rifatto", "wicker_basket_01", "rame", "ricordo_piazza-vizinada_rifatto"]:
			assert_null(modello.find_child(pezzo, true, false), "%s: «%s» si toglie con casa/strumenti/togli.py" % [nome, pezzo])
		modello.free()


func test_i_ricordi_hanno_la_versione_leggera() -> void:
	var pieni := _triangoli_per_nome("res://modelli/interni-ricordi.glb")
	var leggeri := _triangoli_per_nome("res://modelli/interni-ricordi-leggera.glb")
	assert_eq(leggeri.keys(), pieni.keys(), "gli stessi oggetti (casa/strumenti/ricordi.py)")
	var tutti := 0
	for nome: String in leggeri:
		tutti += leggeri[nome]
	assert_lt(tutti, 9000, "sui telefoni deboli")


func _triangoli_per_nome(percorso: String) -> Dictionary:
	var modello := (load(percorso) as PackedScene).instantiate() as Node3D
	var r := {}
	for n: MeshInstance3D in modello.find_children("*", "MeshInstance3D", true, false):
		r[str(n.name)] = (n.mesh as ArrayMesh).surface_get_array_index_len(0) / 3
	modello.free()
	return r
