extends GutTest
## Le mani in cucina senza schermo: ogni gesto finisce (col dito finto della tastiera), si può lasciare e
## `finito` si chiama una volta sola.

const AZIONI := ["knead", "cut", "stir", "pour", "water", "sprinkle", "roll", "shape", "plate"]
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
	_mani.comincia({"azione": azione, "testo": "Prova"}, _chiuso)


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
	for a: String in ["wait", "oven", "pick", "fry", "taste", ""]:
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
