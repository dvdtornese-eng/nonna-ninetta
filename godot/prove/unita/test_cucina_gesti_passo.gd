extends GutTest
## Il gesto è quello che dice il passo: scaldare l'olio non è girare il mestolo, tuffare non è versare da una
## brocca, tagliare non è mescolare, e ogni formato di pasta si fa con la sua forma. I testi sono del ricettario.

const Lessa := preload("res://cucina/gesti/lessa.gd")
const Forma := preload("res://cucina/gesti/forma.gd")

## [titolo, azione, testo, gesto, azione che sceglie il posto]
const CASI := [
	["pittule", "stir", "Scalda almeno due litri d'olio in una pentola alta.", "riscalda", &"fry"],
	["taralli al finocchio", "water", "Tuffali nell'acqua bollente e tirali su appena vengono a galla; falli asciugare.", "lessa", &"fry"],
	["frisa", "water", "Passa le frise nell'acqua fresca, da trenta secondi a un minuto.", "versa", &"water"],
	["fave e cicorie", "pick", "Lessa le cicorie o le bietole in acqua salata e tienile al caldo.", "lessa", &"fry"],
	["brodo", "pour", "Metti la carne in acqua fredda. Se invece vuoi un buon lesso, mettila in acqua bollente.", "lessa", &"fry"],
	["ciceri e tria", "water", "La sera prima metti i ceci in ammollo per otto-dieci ore.", "versa", &"water"],
	["minestra di fave", "water", "Lascia le fave a bagno tutta la notte; al mattino sciacquale e rimettile in acqua fresca.", "versa", &"water"],
	["pesce al forno", "stir", "Tagliate la cipolla a fette e mettetela in padella.", "taglia", &"cut"],
	["crostate", "shape", "Con la pasta rimasta e il matterello rigato fai strisce larghe un dito scarso. Mettile sopra.", "stendi", &"roll"],
	["tiella", "shape", "Nella tajèddha fai uno strato di verdure, uno di cozze e una spolverata di pecorino.", "rigira", &"knead"],
	["polpette", "knead", "Impasta energicamente carne, uova, pecorino e pangrattato.", "impasta", &"knead"],
	["agnello", "knead", "Metti nella teglia l'agnello con aglio e cipolla. Rigira con le mani.", "rigira", &"knead"],
	["sagne", "shape", "Taglia nastri larghi due centimetri e attorciglia ciascuno a mano, come un ricciolo.", "forma", &"shape"],
]

## [testo, forma]
const FORME := [
	["Forma palline piccole e sode.", &"pallina"],
	["Forma i taralli.", &"tarallo"],
	["Prendi le due estremità della mezzaluna e uniscile insieme: il cappelletto è fatto.", &"cappelletto"],
	["Forma un salame sulla stagnola e chiudilo ben stretto.", &"salame"],
	["Fai bastoncini, taglia pezzi di due centimetri e rigali sulla forchetta.", &"gnocchi"],
	["Taglia gnocchetti di un centimetro e mezzo e incavali sulla grattugia.", &"gnocchi"],
	["Fai le orecchiette e i maccheroncini e lasciali asciugare.", &"orecchietta"],
	["Taglia nastri larghi due centimetri e attorciglia ciascuno a mano, come un ricciolo.", &"sagne"],
]

## nessun gesto li racconta: niente «Lo faccio io»
const SENZA := [
	["shape", "Tura le bottiglie con tappi di sughero messi a mano e legali con lo spago."],
	["shape", "Battete bene le bracioline per renderle tenere."],
	["shape", "Legate la carne non troppo stretta."],
	["pick", "Passa il sugo al setaccio."],
]

var _mani: CucinaMani


func _comincia(azione: String, testo: String, titolo: String = "") -> GestoMani:
	_mani = (load("res://cucina/cucina.tscn") as PackedScene).instantiate()
	add_child_autofree(_mani)
	_mani.prova_gesto(azione, testo, titolo)
	return _mani.gesto


## il dito della tastiera porta il gesto fino in fondo
func _gioca(g: GestoMani) -> void:
	g.premi(g.guida(0.0))
	for i in 900:
		g.muovi(g.guida(i * 0.05))
		g.call(&"_process", 0.05)
		if g.fatto >= 1.0:
			return


func test_ogni_passo_ha_il_suo_gesto() -> void:
	for c: Array in CASI:
		var quale := CucinaMani.quale({"azione": c[1], "testo": c[2]}, [c[0], ""])
		assert_eq(quale, [c[3], c[4]], "%s: %s" % [c[0], c[2]])


func test_ogni_formato_ha_la_sua_forma() -> void:
	for c: Array in FORME:
		assert_eq(Forma.quale_forma(str(c[0]).to_lower()), c[1], c[0])


func test_dove_nessun_gesto_racconta_non_c_e_il_tasto() -> void:
	for c: Array in SENZA:
		assert_false(CucinaMani.si_puo({"azione": c[0], "testo": c[1]}), c[1])
	assert_true(CucinaMani.si_puo({"azione": "shape", "testo": "Forma i taralli."}))


func test_si_cala_la_cosa_del_passo() -> void:
	assert_eq(Lessa.che_cosa("tuffali nell'acqua bollente", "taralli al finocchio", ""), &"tarallo")
	assert_eq(Lessa.che_cosa("cuoci gli spaghetti in acqua poco salata", "spaghetti colle acciughe", ""), &"spaghetti")
	assert_eq(Lessa.che_cosa("dategli metà cottura in acqua salata", "cardoni in teglia", ""), &"cardo")
	assert_true(Lessa.acqua_fredda("passa le frise nell'acqua fresca"))
	assert_false(Lessa.acqua_fredda("mettila in acqua fredda e porta a bollore"))


## Tuffare, schiumare e scaldare l'olio si finiscono davvero
func test_i_gesti_nuovi_arrivano_in_fondo() -> void:
	for c: Array in [["water", "Tuffali nell'acqua bollente e tirali su.", "Taralli"], ["water", "Lessate gli spinaci e tritateli fini.", "Spinaci"],
			["pour", "Metti la carne in acqua fredda con cipolla. Porta a bollore.", "Brodo"], ["stir", "Scalda l'olio in una pentola alta.", "Pittule"]]:
		var g := _comincia(c[0], c[1], c[2])
		_gioca(g)
		assert_eq(g.fatto, 1.0, c[1])
		_mani.lascia()


func test_ogni_forma_si_finisce() -> void:
	for c: Array in FORME:
		var g := _comincia("shape", c[0])
		_gioca(g)
		assert_eq(g.fatto, 1.0, c[0])
		_mani.lascia()


## La pasta con gli spinaci nell'impasto resta verde, anche tirata; la semola resta del suo colore
func test_la_pasta_verde_e_verde() -> void:
	var tinte := load("res://cucina/gesti/impasta.gd") as GDScript
	var verde := _comincia("roll", "Tira a sfoglia la pasta impastata con gli spinaci.")
	var c: Color = tinte.call(&"tinte_pasta", verde)[1]
	assert_gt(c.g, c.r)
	_mani.lascia()
	var gialla := _comincia("roll", "Stendi la sfoglia sottile.")
	c = tinte.call(&"tinte_pasta", gialla)[1]
	assert_lt(c.g, c.r)
	_mani.lascia()


func test_con_tutti_gli_ingredienti_la_fontana_li_prende_dalla_lista() -> void:
	var g := _comincia("knead", "Fai un mucchio di farina. Metti dentro tutti gli ingredienti, tranne il latte.", "biscotti da famiglia")
	g.ingredienti = "farina, burro, zucchero a velo, latte tiepido"
	var detto := str(g.call(&"_nella_fontana"))
	assert_string_contains(detto, "burro")
	assert_false(detto.contains("latte"), "il latte si aggiunge dopo")


func test_la_lunetta_al_posto_del_coltello_quando_il_passo_la_dice() -> void:
	var g := _comincia("cut", "Spella le mandorle e tritale finissime con la lunetta.", "amaretti")
	assert_true(g.get(&"_lunetta"))
	assert_string_contains(g.istruzione, "lunetta")


func test_quello_che_non_si_impiatta_ha_il_suo_gesto() -> void:
	for c: Array in [["Distendi sopra la conserva, o la crema.", "spalma"], ["Ungi abbondantemente una teglia con il lardo.", "spalma"],
			["Cuoci le orecchiette, scolale al dente nella padella e saltale.", "lessa"], ["Versa le olive nella pignata, mescola e servi.", "mescola"],
			["Spegni e lasciala addensare un poco. Olio crudo e in tavola.", "impiatta"], ["Servile calde.", "impiatta"]]:
		var g := CucinaMani.quale({"azione": "plate", "testo": c[0]}, ["", ""])
		assert_eq(g[0], c[1], c[0])


func test_si_versa_dove_dice_il_passo() -> void:
	var versa: GDScript = load("res://cucina/gesti/versa.gd")
	assert_eq(versa.call(&"dove_finisce", "aggiungi il rum e versala nei vasi.", "tavola"), &"vaso")
	assert_eq(versa.call(&"dove_finisce", "filtra e imbottiglia.", "cantina"), &"bottiglia")
	assert_eq(versa.call(&"dove_finisce", "versa nello stampo da plum cake.", "tavola"), &"cassetta")
	assert_eq(versa.call(&"dove_finisce", "versa nello stampo.", "tavola"), &"stampo")
	assert_eq(versa.call(&"dove_finisce", "sfuma col vino bianco.", "focolare"), &"pentola")
	assert_eq(versa.call(&"dove_finisce", "copri con olio a filo.", "tavola"), &"ciotola")


func test_in_forno_ogni_cosa_ha_la_sua_forma() -> void:
	var forno: GDScript = load("res://cucina/gesti/forno.gd")
	for c: Array in [["crostate", "crostata"], ["puddhiche cu l'oe", "taralli"], ["torta di mele", "torta"], ["ciambella al cacao", "ciambella"],
			["plum cake", "plum"], ["mustaccioli", "biscotti"], ["triglie al cartoccio", "cartocci"], ["polpette di carne", "polpette"],
			["pasticciotto leccese", "stampini"], ["agnello e patate al forno", "teglia"]]:
		assert_eq(forno.call(&"che_cosa", "cuoci in forno.", c[0]), StringName(c[1]), c[0])



func test_i_difetti_del_giro_10() -> void:
	assert_eq(load("res://cucina/taglio_scelta.gd").call(&"scegli", "taglia a strisce sottili cavolo verzotto, spinaci."), &"verza")
	assert_eq(load("res://cucina/gesti/forno.gd").call(&"che_cosa", "bucherella le melanzane e cuocile in forno.", "caviale dei poveri"), &"melanzane")
	var versa: Node3D = load("res://cucina/gesti/versa.gd").new()
	versa.set("ricetta_nome", "pollo alla cacciatora")
	versa.set("passo", {"testo": "Bagnate con vino rosso e sugo di pomodoro.", "azione": "pour", "luogo": "focolare"})
	add_child_autofree(versa)
	versa.call(&"prepara")
	assert_true(versa.has_node("carne"), "nella pentola del pollo c'è il pollo")


## Giro 12: il pesce non si vedeva mai, né in pentola né nel piatto
func test_il_pesce_si_vede() -> void:
	var cibo: GDScript = load("res://cucina/cibo.gd")
	assert_eq(cibo.call(&"quali", "polpette, pesche sciroppate e polpa di pomodoro", cibo.get("PESCI")), [] as Array[StringName], "né polpo né pesce")
	for nome: StringName in cibo.get("PESCI"):
		assert_gt((cibo.call(&"maglia", nome) as ArrayMesh).get_surface_count(), 0, nome)
	var versa: Node3D = load("res://cucina/gesti/versa.gd").new()
	versa.set("ricetta_nome", "zuppa di pesce alla gallipolina")
	versa.set("passo", {"testo": "Versa nella pentola di creta con un po' d'acqua.", "azione": "pour", "luogo": "focolare"})
	add_child_autofree(versa)
	versa.call(&"prepara")
	assert_true(versa.has_node("pesce"), "nella zuppa di pesce c'è il pesce")
	var riga: Array = load("res://cucina/portata.gd").call(&"riga_di", "triglie al cartoccio", "servile calde dentro il cartoccio.", "triglie, olio")
	assert_eq(riga[1], "", "al cartoccio niente sugo sotto")
	assert_eq(riga[2][0][0], &"triglia")
	assert_eq(load("res://cucina/gesti/lessa.gd").call(&"che_cosa", "portatelo in tavola caldo.", "pesce lesso", ""), &"pesce")


## Giro 13: niente mattarello per arrotolare, e in tavola si monta in ciotola, non sul fuoco
func test_i_difetti_del_giro_13() -> void:
	assert_false(CucinaMani.si_puo({"azione": "roll", "testo": "Rovescia su un canovaccio umido, arrotola e mettilo in frigorifero."}))
	assert_true(CucinaMani.si_puo({"azione": "roll", "testo": "Stendi la sfoglia e arrotola."}))
	assert_true(CucinaMani.si_puo({"azione": "roll", "testo": "Stendi la pasta col mattarello."}))
	var mescola: Node3D = load("res://cucina/gesti/mescola.gd").new()
	mescola.set("ricetta_nome", "bûche de noël")
	mescola.set("passo", {"testo": "Monta la panna.", "azione": "stir", "luogo": "tavola"})
	add_child_autofree(mescola)
	mescola.call(&"prepara")
	assert_eq(mescola.find_children("*", "MeshInstance3D", true, false).filter(func(n: Node) -> bool: return (n as MeshInstance3D).mesh is TorusMesh).size(), 0, "la ciotola non ha i manici del tegame")


## Giro 14: a freddo niente fuoco sotto, il pesce nell'assaggio del cacciucco, le bottiglie nella caldaia
func test_i_difetti_del_giro_14() -> void:
	assert_eq(CucinaMani.quale({"azione": "stir", "testo": "Mescolate ogni cosa insieme.", "luogo": "tavola"}, ["", ""]), ["mescola", &"knead"])
	var versa: GDScript = load("res://cucina/gesti/versa.gd")
	assert_eq(versa.call(&"dove_finisce", "metti le bottiglie in una caldaia e versa acqua fino al collo.", "focolare"), &"pentola")
	var cibo: GDScript = load("res://cucina/cibo.gd")
	assert_eq(cibo.call(&"quali", "tenete in molle la colla di pesce", cibo.get("PESCI")), [] as Array[StringName])
	var frigge: Node3D = load("res://cucina/gesti/friggi.gd").new()
	frigge.set("ricetta_nome", "cacciucco")
	frigge.set("passo", {"testo": "Tritate fine mezza cipolla e mettetela a soffriggere.", "azione": "fry", "luogo": "focolare"})
	add_child_autofree(frigge)
	frigge.call(&"prepara")
	assert_eq(frigge.get("quale"), &"cipolla", "non una pittula")


## Giro 15: col telefono coricato il pugno sul manico cadeva fuori dallo schermo (restava la manica sospesa)
func test_friggere_col_telefono_coricato() -> void:
	for caso: Array in [[Vector2i(750, 342), true], [Vector2i(390, 844), false], [Vector2i(1280, 800), false]]:
		var finestra := SubViewport.new()
		finestra.size = caso[0]
		add_child_autofree(finestra)
		for percorso: String in ["res://cucina/gesti/friggi.gd", "res://cucina/gesti/cucchiaio.gd"]:
			var g: Node3D = load(percorso).new()
			finestra.add_child(g)
			g.prepara()
			assert_eq(g.alto > 0.2, caso[1], "%s %s" % [percorso, caso[0]])


## Giro 16: ai purceddhruzzi e al caffè in ghiaccio compariva un disco di sugo rosso con «un filo d'olio»
func test_niente_sugo_ne_olio_dove_non_c_entrano() -> void:
	var portata: GDScript = load("res://cucina/portata.gd")
	for nome: String in ["purceddhruzzi", "budino di riso", "latte brûlé", "composta di cotogne", "zuppa di acetosa",
			"uova stracciate", "pasta e fagioli alla leccese", "bistecca alla fiorentina", "un piatto nuovo della nonna"]:
		var riga: Array = portata.call(&"riga_di", nome, "servite.", "zucchero, uova")
		assert_ne(str(riga[1]), "b9522a", nome)
		assert_ne(str(riga[3]), "olio", nome)
		assert_false(str(riga[1]) == "" and (riga[2] as Array).is_empty(), nome + ": il piatto non resta vuoto")
	var pasta: Array = portata.call(&"riga_di", "pasta e fagioli alla leccese", "", "")
	assert_eq((pasta[2] as Array).map(func(c: Array) -> StringName: return c[0]), [&"fagiolo", &"ditalino"], "fagioli e pasta corta")
	# nessun pezzo perso nell'unione: l'osso della fiorentina e le code dei pesci non si disegnavano
	for n: StringName in [&"fagiolo", &"ditalino", &"bistecca", &"pesce", &"triglia", &"sedano"]:
		var a: Array = load("res://cucina/cibo.gd").call(&"maglia", n).surface_get_arrays(0)
		var usati := {}
		for i: int in a[Mesh.ARRAY_INDEX]:
			usati[i] = true
		assert_eq(usati.size(), (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size(), n)
	assert_false(portata.call(&"ha_il_suo_piatto", {"titolo": "Budino di riso"}), "in tavola resta la foto")
	assert_true(portata.call(&"ha_il_suo_piatto", {"titolo": "Purceddhruzzi"}))
	assert_false(CucinaMani.si_puo({"azione": "plate", "testo": "Servi subito.", "ricetta": "Caffè in ghiaccio"}))
	assert_true(CucinaMani.si_puo({"azione": "plate", "testo": "Servi subito.", "ricetta": "Pittule"}))


## Il dito che va e viene in mezzo alla teglia, fra le due file, deve finire il lavoro come quello sui pezzi
func test_si_rigira_anche_passando_fra_le_due_file() -> void:
	var g := _comincia("knead", "Metti nella teglia l'agnello con aglio e cipolla. Rigira con le mani.", "agnello")
	g.premi(Vector3(-0.17, g.piano, 0.0))
	var passate := 0
	while g.fatto < 1.0 and passate < 12:
		for i in 35:
			g.muovi(Vector3((-0.17 + 0.01 * i) * (1.0 if passate % 2 == 0 else -1.0), g.piano, 0.0))
			g.call(&"_process", 0.05)
		passate += 1
	assert_eq(g.fatto, 1.0, "dopo %d passate nel mezzo" % passate)
	assert_lt(passate, 9, "bastano poche passate")
