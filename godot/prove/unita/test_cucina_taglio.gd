extends GutTest
## Sul tagliere c'è quello che il passo dice di tagliare: non più zucchina o aglio al posto di baccalà,
## sfoglia, carne, frutta, funghi, ricci e biscotti. I testi sono quelli del ricettario.

const Scelta := preload("res://cucina/taglio_scelta.gd")
const Cose := preload("res://cucina/taglio_forme.gd")

## [testo del passo, titolo, ingredienti, che cosa si deve vedere]
const CASI := [
	["Tagliate il baccalà a pezzi larghi come la palma della mano e infarinateli.", "Baccalà alla fiorentina", "baccalà, farina, aglio", &"baccala"],
	["Affetta i filetti sottilissimi con un coltello ben tagliente.", "Carpaccio di baccalà al morsello", "baccalà, limoni", &"baccala"],
	["Pulite i funghi, lavateli e tagliateli a fette sottili.", "Funghi in umido", "funghi, olio, aglio", &"fungo"],
	["Sbuccia le mele e tagliale in otto spicchi.", "Torta di mele", "mele, farina", &"mela"],
	["Sbuccia le mele cotogne e tagliale a spicchi non troppo grossi.", "Composta di cotogne", "cotogne, zucchero", &"cotogna"],
	["Avvolgi la sfoglia in un canovaccio. Quando è asciutta, tagliala.", "Tagliatelle verdi", "farina, uova, spinaci", &"sfoglia_verde"],
	["Il giorno dopo taglia i biscotti larghi un centimetro e mezzo.", "Biscotti teneri", "farina, mandorle", &"biscotto"],
	["Taglia i biscotti nella forma che preferisci.", "Biscotti da famiglia", "farina, latte", &"pasta_cruda"],
	["Spezza i biscotti grossolanamente.", "Salame di Nutella", "biscotti, nutella", &"biscotti_secchi"],
	["Sbuccia le mandorle, tagliale a metà per traverso e asciugale. Taglia il candito a dadini.", "Biscotti teneri", "farina", &"mandorle"],
	["Togliete il collo e le zampe al pollo e tagliatelo a pezzi grossi.", "Pollo alla marengo", "pollo, aglio", &"pollo"],
	["Sciogliete la carne dallo spago e lasciatela raffreddare. Tagliatela a fette.", "Vitello tonnato", "vitello, tonno", &"carne_cotta"],
	["Apri i ricci e raccogli le lingue arancioni.", "Gnocchetti ai ricci di mare", "ricci, aglio", &"ricci"],
	["Togliete ai carciofi le foglie dure e tagliateli in due.", "Carciofi fritti", "carciofi, uovo", &"carciofo"],
	["Quando è asciutta di sopra, tagliala in tavolette.", "Cotognata", "mele, zucchero", &"cotognata"],
	["Quando è ben fredda, tagliala a mandorla, con la sua pasta matta sotto.", "Torta di ricotta", "ricotta, mandorle", &"torta"],
	["Strofinate il pesce da crudo con le fettine di limone.", "Pesce lesso", "pesce, limone", &"limone"],
	["Lava le acciughe e puliscile bene da spine e lische. Tritale un poco.", "Spaghetti colle acciughe", "acciughe, pomodoro", &"acciughe"],
	["Lasciate interi i capperi. Tagliate i cetriolini della stessa grossezza.", "Insalata russa", "patate, capperi", &"cetriolo"],
	["Trita le noci grossolane. Taglia l'arancio candito a dadini.", "Cavallucci di Siena", "noci", &"noci"],
	["Taglia le noci in quattro spicchi e mettile in infusione.", "Nocino", "noci, alcool", &"noce_verde"],
	["Aggiungi una buona dose di prezzemolo tritato con qualche foglia di basilico.", "Salsa verde", "capperi", &"prezzemolo"],
	["Pulisci le cime di rapa. Affetta le patate sottili.", "Rivoltata", "rape, patate", &"patata"],
	["Trita finissimi un quarto di cipolla e uno spicchio d'aglio.", "Zuppa di fagiuoli", "fagioli", &"cipolla"],
	["Tagliale per il lungo e raccogli la polpa.", "Caviale dei poveri", "melanzane, cipolla", &"melanzana"],
]


func test_sul_tagliere_c_e_quello_che_dice_il_passo() -> void:
	for c: Array in CASI:
		assert_eq(Scelta.di_che_cosa(c[0], c[1], c[2]), c[3], "%s: %s" % [c[1], c[0]])


func test_ogni_parola_ha_la_sua_forma() -> void:
	for nome: StringName in Scelta.PAROLE:
		assert_true(Cose.COSE.has(nome), "%s non ha una forma" % nome)


## Ogni cosa si costruisce, con gli indici (senza, nel disegno unico spariva) e della misura di un tagliere
func test_ogni_forma_si_costruisce_e_sta_sul_tagliere() -> void:
	for nome: StringName in Cose.COSE:
		var forma := Cose.forma(nome)
		var quante := 2 if forma == Cose.RICCI else Cose.FETTE
		for i in quante:
			var trite := [false, true] if forma == Cose.MUCCHIO else [false]
			for trito: bool in trite:
				var m: ArrayMesh = Cose.fetta(nome, i, trito)
				assert_eq(m.get_surface_count(), 1, "%s %d" % [nome, i])
				if m.get_surface_count() != 1:
					continue
				assert_gt(m.surface_get_array_index_len(0), 0, "%s %d senza indici" % [nome, i])
				var misura := m.get_aabb().size
				assert_true(misura.x < 0.14 and misura.y < 0.2 and misura.z < 0.24, "%s %d è grande %s" % [nome, i, misura])


func test_il_riccio_aperto_ha_guscio_e_lingue() -> void:
	var chiuso := Cose.riccio(false)
	var aperto := Cose.riccio(true)
	# il guscio resta largo quanto prima, e dentro c'è l'arancione
	assert_almost_eq(aperto.get_aabb().size.x, chiuso.get_aabb().size.x, 0.04)
	var arancio := 0
	for c: Color in aperto.surface_get_arrays(0)[Mesh.ARRAY_COLOR] as PackedColorArray:
		if c.r > 0.8 and c.g > 0.4 and c.b < 0.4:
			arancio += 1
	assert_gt(arancio, 20)


## Il trito si fa davvero: dopo tutti i colpi non resta una mandorla intera al suo posto
func test_il_mucchio_diventa_trito_e_i_ricci_si_aprono() -> void:
	for caso: Array in [["Pestale le mandorle nel mortaio.", &"mandorle"], ["Apri i ricci e raccogli le lingue.", &"ricci"]]:
		var g: GestoMani = (load("res://cucina/gesti/taglia.gd") as GDScript).new()
		g.passo = {"azione": "cut", "testo": caso[0]}
		g.calmo = true
		add_child_autofree(g)
		g.prepara()
		assert_eq(g.quale, caso[1])
		for k in Cose.FETTE:
			g.taglia()
		assert_eq(g.fatto, 1.0, "%s" % caso[1])
		if caso[1] == &"mandorle":
			for i in Cose.FETTE:
				assert_eq(g._fette[i].mesh, Cose.fetta(&"mandorle", i, true), "striscia %d intera" % i)
		else:
			for f: MeshInstance3D in g._fette:
				assert_eq(f.mesh, Cose.riccio(true))
