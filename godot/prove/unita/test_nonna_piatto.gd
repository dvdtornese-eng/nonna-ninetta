extends GutTest
## Il piatto servito è quello della ricetta finita (IPAD-05, IP-N2): forme diverse, dentro il piatto, leggere.

const Pietanza := preload("res://nonna/pietanza.gd")
const TRIANGOLI := 2600
const DENTRO_M := 0.105  ## m dal centro: il piatto ha raggio 0,126

var _ricette: Array = []


func before_all() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://prove/dati/ricettario.json"))
	_ricette = d.ricette
	# generi e nomi che nel ricettario di prova non ci sono
	for x: Array in [["pizza-margherita", "pane"], ["pagnotta", "pane"], ["taralli", "pane"], ["focaccia", "pane"],
			["scapece-di-pesce", "secondi"], ["cozze-ripiene", "secondi"], ["polpo-in-pignata", "secondi"], ["polpette", "secondi"],
			["frittata", "secondi"], ["uova-al-sugo", "secondi"], ["marmellata", "conserve"], ["nocino", "bevande"], ["salsa", "salse"],
			["riso-al-forno", "risotti"], ["torta", "dolci"], ["ciambella", "dolci"], ["amaretti", "dolci"], ["purceddhruzzi", "feste"],
			["lasagne", "pasta"], ["orecchiette", "pasta"], ["minestra-di-lenticchie", "minestre"], ["pasta-e-fagioli", "pasta"]]:
		_ricette.append({"slug": x[0], "categoria": x[1]})


func _maglia(r: Dictionary) -> ArrayMesh:
	return Pietanza.new().maglia(r)


func test_ogni_ricetta_ha_un_piatto_leggero_che_ci_sta() -> void:
	var piu := 0
	var quale := ""
	for r: Dictionary in _ricette + [{}]:
		var m := _maglia(r)
		var nome := str(r.get("slug", "(nessuna)"))
		assert_eq(m.get_surface_count(), 1, nome + ": un disegno solo")
		var tri: int = m.get_faces().size() / 3
		assert_between(tri, 40, TRIANGOLI, nome + ": triangoli")
		if tri > piu:
			piu = tri
			quale = nome
		var lontano := 0.0
		var alto := 0.0
		for v: Vector3 in m.get_faces():
			lontano = maxf(lontano, Vector2(v.x, v.z).length())
			alto = maxf(alto, v.y)
			assert_gt(v.y, -0.005, nome + ": non buca il piatto")
			if v.y <= -0.005:
				break
		assert_lte(lontano, DENTRO_M, nome + ": sta nel piatto")
		assert_lte(alto, 0.11, nome + ": non è una torre")
	gut.p("    %d ricette; la più pesante %d triangoli (%s)" % [_ricette.size(), piu, quale])


## la tinta media: se due ricette avessero la stessa maglia o quasi, si vedrebbe qui
func _impronta(m: ArrayMesh) -> Vector4:
	var colori: PackedColorArray = m.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	var somma := Color(0, 0, 0)
	for c: Color in colori:
		somma += c
	return Vector4(somma.r / colori.size(), somma.g / colori.size(), somma.b / colori.size(), m.get_aabb().size.y)


func test_ricette_diverse_piatti_diversi() -> void:
	var viste: Dictionary = {}
	for slug: String in ["pasticciotto", "ciceri-e-tria", "frisa", "pittule", "agnello-patate-forno", "fave-e-cicorie", "pizza-margherita", "marmellata"]:
		var r: Dictionary = _ricette.filter(func(x: Dictionary) -> bool: return x.slug == slug)[0]
		var i := _impronta(_maglia(r))
		for altro: String in viste:
			assert_gt(i.distance_to(viste[altro]), 0.01, "%s non è %s" % [slug, altro])
		assert_gt(i.distance_to(_impronta(_maglia({}))), 0.01, slug + " non è il piatto di orecchiette")
		viste[slug] = i


func test_a_fine_ricetta_serve_quella() -> void:
	var nonna: Nonna = (load("res://nonna/nonna.tscn") as PackedScene).instantiate()
	add_child_autofree(nonna)
	nonna.set_process(false)
	var cibo := nonna._piatto.piatto.get_node("Cibo") as MeshInstance3D
	var di_casa := _impronta(cibo.mesh)
	var r: Dictionary = _ricette.filter(func(x: Dictionary) -> bool: return x.slug == "pasticciotto")[0]
	var prima: Dictionary = Ricettario._per_slug
	Ricettario._per_slug = {"pasticciotto": r}
	nonna._su_ricetta_finita("pasticciotto")
	Ricettario._per_slug = prima
	assert_almost_eq(_impronta(cibo.mesh).distance_to(_impronta(_maglia(r))), 0.0, 0.001, "i pasticciotti")
	assert_gt(_impronta(cibo.mesh).distance_to(di_casa), 0.01)


## Tutto il giro: dal focolare va in sala, il piatto parte fra le mani e finisce in tavola al posto di quello vuoto
func test_dal_focolare_lo_porta_in_tavola() -> void:
	var nonna: Nonna = (load("res://nonna/nonna.tscn") as PackedScene).instantiate()
	add_child_autofree(nonna)
	nonna.set_process(false)
	nonna.giro(false)
	nonna.salta(&"focolare")
	nonna.servi()
	var passato := 0.0
	while passato < 40.0 and nonna._piatto.fase != &"servito":
		nonna.passo_mondo(1.0 / 30.0)
		passato += 1.0 / 30.0
	assert_eq(nonna._piatto.fase, &"servito", "in tavola entro 40 s")
	var vuoto: Node3D = nonna._oggetti.nodo("og_piatto")
	assert_false(vuoto.visible, "il piatto vuoto lascia il posto")
	for i in 30:
		nonna.passo_mondo(1.0 / 30.0)
	var posto: Vector3 = vuoto.global_position + nonna._piatto.SERVITO_SPOSTA
	assert_lt(nonna._piatto.piatto.global_position.distance_to(posto), 0.01, "posato al suo posto")
	assert_almost_eq(nonna._piatto.piatto.global_basis.get_scale().x, nonna._piatto.SERVITO_GRANDE, 0.01, "in tavola si vede bene")
	gut.p("    in tavola dopo %.1f s" % passato)
