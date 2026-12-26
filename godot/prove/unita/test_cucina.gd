extends GutTest
## Le mani in cucina senza schermo: ogni gesto finisce (col dito finto della tastiera), si può lasciare e
## `finito` si chiama una volta sola.

const AZIONI := ["knead", "cut", "stir", "pour", "water", "sprinkle", "roll", "shape", "plate", "oven", "fry", "pick", "taste"]
const PASSO_S := 0.05

var _mani: CucinaMani
var _chiusi := 0


func before_each() -> void:
	_chiusi = 0
	_mani = (load("res://cucina/cucina.tscn") as PackedScene).instantiate()
	add_child_autofree(_mani)


func _chiuso() -> void:
	_chiusi += 1


func _comincia(azione: String) -> void:
	# impiattando, il filo d'olio si disegna solo se il passo lo nomina
	_mani.comincia({"azione": azione, "testo": "Prova con un filo d'olio" if azione == "plate" else "Prova"}, _chiuso)


## Fa girare a mano i fotogrammi finché il gesto si chiude, per al massimo `secondi`
func _fino_alla_fine(secondi: float) -> float:
	var t := 0.0
	while _mani.gesto and t < secondi:
		var g := _mani.gesto
		_mani._process(PASSO_S)
		if _mani.gesto == g and g.has_method(&"_process"):
			g.call(&"_process", PASSO_S)
		t += PASSO_S
	return t


func test_si_puo_solo_nei_passi_adatti() -> void:
	for a: String in AZIONI + ["stir"]:
		assert_true(CucinaMani.si_puo({"azione": a}), a)
	for a: String in ["wait", ""]:
		assert_false(CucinaMani.si_puo({"azione": a}), a)
	assert_false(CucinaMani.si_puo({}))


func test_ogni_gesto_finisce_da_tastiera() -> void:
	for azione: String in AZIONI:
		var prima := _chiusi
		_comincia(azione)
		assert_not_null(_mani.gesto, azione)
		_mani.tasto(true)
		var t := _fino_alla_fine(60.0)
		assert_null(_mani.gesto, "%s non finisce" % azione)
		assert_eq(_chiusi, prima + 1, "%s: finito una volta" % azione)
		assert_lt(t, 30.0, "%s: con il tasto tenuto giù dura %.1f s" % [azione, t])
		await get_tree().process_frame


func test_si_lascia_quando_si_vuole() -> void:
	for azione: String in AZIONI:
		var prima := _chiusi
		_comincia(azione)
		_mani.tasto(true)
		_mani._process(PASSO_S)
		_mani.lascia()
		_mani.lascia()
		assert_null(_mani.gesto, azione)
		assert_eq(_chiusi, prima + 1, "%s: finito una volta" % azione)
		await get_tree().process_frame


func test_senza_tasto_non_avanza_da_solo() -> void:
	for azione: String in AZIONI:
		_comincia(azione)
		for i in 40:
			_mani.gesto.call(&"_process", PASSO_S)
		assert_eq(_mani.gesto.fatto, 0.0, azione)
		_mani.lascia()
		await get_tree().process_frame


func test_passo_non_adatto_torna_subito() -> void:
	_mani.comincia({"azione": "wait"}, _chiuso)
	assert_null(_mani.gesto)
	assert_eq(_chiusi, 1)


func test_ortaggio_dalle_parole_del_passo() -> void:
	var taglia := load("res://cucina/gesti/taglia.gd")
	assert_eq(taglia.scegli("Affetta la cipolla sottile"), &"cipolla")
	assert_eq(taglia.scegli("Taglia le zucchine a rondelle"), &"zucchina")
	assert_eq(taglia.scegli("Taglia tutto a pezzi"), &"ortaggio")


## In cucina il lavoro è girato verso la camera: il dito deve cadere dove si tocca, non altrove
func test_il_dito_cade_dove_si_tocca_anche_col_lavoro_girato() -> void:
	_comincia("knead")
	var g := _mani.gesto
	g.rotation.y = 2.1
	var cam := Camera3D.new()
	add_child_autofree(cam)
	cam.look_at_from_position(g.global_position + Vector3(0.5, 0.7, 0.4), g.global_position)
	cam.make_current()
	var punto := Vector3(0.05, g.piano, -0.03)
	assert_almost_eq(_mani._sul_piano(cam.unproject_position(g.to_global(punto))), punto, Vector3.ONE * 0.002)
	# la camera del gioco sposta la lente per stare nella parte libera dello schermo: il dito deve cadere giusto lo stesso
	cam.set_frustum(2.0 * 0.05 * tan(deg_to_rad(30.0)), Vector2(0.004, -0.006), 0.05, 20.0)
	assert_almost_eq(_mani._sul_piano(cam.unproject_position(g.to_global(punto))), punto, Vector3.ONE * 0.002)


## Quanto dito serve col movimento normale (circa 0,2 m al secondo): né un lampo né una noia
func test_ogni_gesto_ha_la_sua_durata() -> void:
	for azione: String in AZIONI:
		if azione in ["pour", "water", "sprinkle"]:
			continue  # si tiene premuto: conta il tempo, non la strada
		_comincia(azione)
		var g := _mani.gesto
		var strada := 0.0
		var t := 0.0
		_mani.tasto(true)
		var prima := g.dito
		while _mani.gesto == g and g.fatto < 1.0 and t < 60.0:
			_mani._process(PASSO_S)
			g.call(&"_process", PASSO_S)
			strada += Vector2(g.dito.x - prima.x, g.dito.z - prima.z).length()
			prima = g.dito
			t += PASSO_S
		print("GESTO %s: %.2f m di dito finto, %.1f s col tasto" % [azione, strada, t])
		assert_between(strada, 1.0, 5.0, "%s: metri di dito" % azione)
		_mani.lascia()
		await get_tree().process_frame


## Il gesto la porta al piano di lavoro: finito o lasciato, torna dove il passo la voleva (l'ammollo è al pozzo)
func test_finito_il_gesto_la_nonna_torna_al_posto_del_passo() -> void:
	var casa: Node = (load("res://casa/casa.tscn") as PackedScene).instantiate()
	add_child_autofree(casa)
	var nonna: Nonna = (load("res://nonna/nonna.tscn") as PackedScene).instantiate()
	add_child_autofree(nonna)
	nonna.set_process(false)
	nonna.giro(false)
	nonna.salta(&"pozzo", &"water")
	_comincia("water")
	assert_eq(nonna.luogo, &"tavola", "per il gesto va al piano di lavoro")
	_mani.lascia()
	assert_eq(nonna.luogo, &"pozzo", "poi torna al pozzo")


## Giro 19: finito un gesto servivano «Avanti» e di nuovo «Lo faccio io»
func test_con_un_passo_dopo_il_tasto_dice_avanti() -> void:
	var avanti := [0]
	_comincia("pour")
	_mani.poi(func() -> void: avanti[0] += 1)
	_mani.tasto(true)
	var t := 0.0
	while _mani.gesto.fatto < 1.0 and t < 30.0:
		_mani._process(PASSO_S)
		_mani.gesto.call(&"_process", PASSO_S)
		t += PASSO_S
	_fino_alla_fine(5.0)
	assert_not_null(_mani.gesto, "non se ne va da solo: aspetta chi gioca")
	var tasti: Dictionary = {}
	for b: Button in _mani.find_children("*", "Button", true, false):
		tasti[b.text] = b
	assert_true(tasti.has("Avanti") and tasti.has("Torna alla ricetta"), str(tasti.keys()))
	(tasti["Avanti"] as Button).pressed.emit()
	assert_null(_mani.gesto)
	assert_eq(avanti[0], 1)
	assert_eq(_chiusi, 1)


## Il pomodoro tagliato ha le logge coi semi, non gli anelli della cipolla
func test_il_pomodoro_tagliato_non_sembra_una_cipolla() -> void:
	var taglia := load("res://cucina/taglio_forme.gd")
	var polpa := Color("e0553a")
	var cuore := Color("f2a04a")
	var buccia := Color("b3261a")
	for corona in [1, 2, 3]:
		assert_eq(taglia.colore_pomodoro(corona, 0, polpa, cuore, buccia), cuore, "dentro la loggia")
		assert_eq(taglia.colore_pomodoro(corona, 8, polpa, cuore, buccia), polpa, "la parete fra le logge")
	assert_eq(taglia.colore_pomodoro(2, 2, polpa, cuore, buccia), taglia.SEME)
	assert_eq(taglia.colore_pomodoro(5, 2, polpa, cuore, buccia), polpa, "la parete di fuori è intera")
