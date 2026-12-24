extends GutTest
## La cucina a mani con le ricette vere (prove/dati): ogni passo sceglie il gesto e il cibo giusti e si compie.

const PASSO_S := 0.05
const Cibo := preload("res://cucina/cibo.gd")

var _mani: CucinaMani


func before_each() -> void:
	_mani = (load("res://cucina/cucina.tscn") as PackedScene).instantiate()
	add_child_autofree(_mani)


func _ricette() -> Array:
	return (JSON.parse_string(FileAccess.get_file_as_string("res://prove/dati/ricettario.json")) as Dictionary).ricette


func _passo(slug: String, i: int) -> Dictionary:
	return (load("res://cucina/prova_dito.gd") as GDScript).call(&"passo_di", "%s#%d" % [slug, i])


func _gesto(slug: String, i: int) -> GestoMani:
	_mani.comincia(_passo(slug, i), Callable())
	return _mani.gesto


func _nome(g: GestoMani) -> String:
	return (g.get_script() as GDScript).resource_path.get_file().get_basename()


func test_le_parole_si_cercano_da_inizio_parola() -> void:
	assert_eq(Cibo.quali("Taglia i pomodorini"), [&"pomodoro"] as Array[StringName], "«taglia» non è aglio")
	assert_eq(Cibo.quali("con un peperoncino"), [] as Array[StringName], "il peperoncino non è un peperone")
	assert_eq(Cibo.quali("Panetto in fresco"), [] as Array[StringName], "il panetto non è pane")
	assert_eq(Cibo.quali("aglio, alloro e sedano"), [&"aglio", &"alloro", &"sedano"] as Array[StringName])


func test_il_passo_trova_la_sua_ricetta() -> void:
	var r: Dictionary = _ricette()[0]
	var contesto := Cibo.contesto(r.passi[0], [r])
	assert_eq(contesto[0], str(r.titolo).to_lower())
	assert_string_contains(contesto[1], "farina")


func test_il_gesto_segue_le_parole() -> void:
	var attesi := [["pasticciotto", 4, "stampini"], ["pittule", 4, "cucchiaio"], ["agnello-patate-forno", 0, "rigira"],
		["sagne-ncannulate", 2, "forma"], ["gnocchi-salentina", 2, "forma"], ["pasticciotto", 0, "impasta"], ["gnocchi-salentina", 1, "impasta"]]
	for a: Array in attesi:
		var g := _gesto(a[0], a[1])
		assert_eq(_nome(g), a[2], "%s passo %d" % [a[0], a[1]])
		_mani.lascia()
		await get_tree().process_frame


func test_il_cibo_giusto_al_posto_della_forma_generica() -> void:
	# [ricetta, passo, proprietà del gesto, valore]
	var attesi := [["sagne-ncannulate", 2, &"tipo", &"sagne"], ["gnocchi-salentina", 2, &"tipo", &"gnocchi"],
		["caviale-dei-poveri", 1, &"quale", &"melanzana"], ["frisa", 3, &"quale", &"pomodoro"],
		["ciceri-e-tria", 5, &"quale", &"tria"], ["coniglio-alla-genovese", 3, &"quale", &"patata"], ["pittule", 5, &"quale", &"pittula"],
		["frisa", 2, &"cosa", &"pomodoro"], ["carciofi-agrodolce-casarano", 0, &"cosa", &"carciofo"], ["grano-ceci-peperoni", 1, &"cosa", &"peperone"],
		["ciceri-e-tria", 1, &"cosa", &"odori"], ["sagne-ncannulate", 4, &"cosa", &"foglia"],
		["frisa", 0, &"_dentro", &"frisa"], ["ciceri-e-tria", 0, &"_dentro", &"ceci"], ["fave-e-cicorie", 1, &"_dentro", &"fave"],
		["pittule", 0, &"_dentro", &"lievito"]]
	for a: Array in attesi:
		var g := _gesto(a[0], a[1])
		assert_eq(g.get(a[2]), a[3], "%s passo %d" % [a[0], a[1]])
		_mani.lascia()
		await get_tree().process_frame


func test_nel_tegame_ci_sono_i_pezzi_del_passo() -> void:
	var mescola := load("res://cucina/gesti/mescola.gd")
	var g := _gesto("ciceri-e-tria", 2)
	assert_eq(mescola.pezzi(g), [&"ceci", &"aglio", &"alloro", &"sedano"] as Array[StringName])
	_mani.lascia()
	g = _gesto("sagne-ncannulate", 5)
	assert_false(&"pomodoro" in mescola.pezzi(g), "con la passata non ci sono pomodori interi")
	_mani.lascia()
	g = _gesto("pasticciotto", 1)
	assert_eq(mescola.pezzi(g).size(), 0, "nella crema niente pezzi")
	assert_eq(mescola.colori(g)[0], Color("fbf7ea"), "i tuorli sono «a parte»: in pentola c'è solo latte, bianco")
	_mani.lascia()
	g = _gesto("pasticciotto", 2)
	assert_eq(mescola.colori(g)[0], Color("f8e496"), "latte e uova insieme: crema chiara")
	_mani.lascia()
	g = _gesto("fave-e-cicorie", 3)
	assert_eq(mescola.colori(g)[0], Color("d8bd6a"), "«riduci in crema»: è la crema di fave, lo dice la ricetta")


func test_ogni_passo_vero_si_compie() -> void:
	var fatti := 0
	for r: Dictionary in _ricette():
		for i in (r.passi as Array).size():
			if not CucinaMani.si_puo(r.passi[i]):
				continue
			var g := _gesto(r.slug, i)
			_mani.tasto(true)
			var t := 0.0
			while _mani.gesto == g and g.fatto < 1.0 and t < 40.0:
				_mani._process(PASSO_S)
				if g.has_method(&"_process"):
					g.call(&"_process", PASSO_S)
				t += PASSO_S
			assert_gte(g.fatto, 1.0, "%s passo %d (%s) resta a %.2f" % [r.slug, i, _nome(g), g.fatto])
			assert_lt(t, 30.0, "%s passo %d dura %.1f s" % [r.slug, i, t])
			_mani.lascia()
			fatti += 1
			await get_tree().process_frame
	assert_gt(fatti, 60, "passi provati")


## Telefono sdraiato: scritta e tasto ai lati, il lavoro in mezzo resta libero
func test_sdraiato_i_comandi_stanno_ai_lati() -> void:
	assert_true(CucinaMani.di_lato(Vector2(844, 390)))
	for misura: Vector2 in [Vector2(390, 700), Vector2(1280, 750), Vector2(820, 1100)]:
		assert_false(CucinaMani.di_lato(misura), str(misura))


## Il fumetto si riaccende con un'animazione: la si zittisce anche subito prima di disegnare, solo durante il gesto
func test_il_fumetto_zittito_solo_durante_il_gesto() -> void:
	_mani.comincia({"azione": "stir", "testo": "Gira"}, Callable())
	assert_true(RenderingServer.frame_pre_draw.is_connected(_mani._zittisci_disegno))
	_mani.lascia()
	assert_false(RenderingServer.frame_pre_draw.is_connected(_mani._zittisci_disegno))
