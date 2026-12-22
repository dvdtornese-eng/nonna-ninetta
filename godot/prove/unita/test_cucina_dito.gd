extends GutTest
## Senza trascinare: dito fermo e tocco ripetuto fanno avanzare il gesto, anche con un poco di tremito.

var _mani: CucinaMani


func before_each() -> void:
	_mani = (load("res://cucina/cucina.tscn") as PackedScene).instantiate()
	add_child_autofree(_mani)
	_mani.comincia({"azione": "stir", "testo": "Prova"}, Callable())


func after_each() -> void:
	_mani.lascia()


func _bottone(giu: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = giu
	e.position = Vector2(100, 100)
	_mani._su_area(e)


func _scorri(secondi: float) -> void:
	for i in int(secondi / 0.05):
		_mani._process(0.05)
		_mani.gesto.call(&"_process", 0.05)


func test_dito_fermo_che_trema_fa_il_gesto() -> void:
	_bottone(true)
	var m := InputEventMouseMotion.new()
	m.position = Vector2(108, 94)
	_mani._su_area(m)
	_scorri(3.0)
	assert_gt(_mani.gesto.fatto, 0.1)
	_bottone(false)
	var qui := _mani.gesto.fatto
	_scorri(1.0)
	assert_eq(_mani.gesto.fatto, qui, "alzato il dito si ferma")


func test_un_tocco_fa_un_pezzo_e_si_ferma() -> void:
	_bottone(true)
	_bottone(false)
	_scorri(1.5)
	var dopo_uno := _mani.gesto.fatto
	assert_gt(dopo_uno, 0.01)
	_scorri(1.0)
	assert_eq(_mani.gesto.fatto, dopo_uno)
	_bottone(true)
	_bottone(false)
	_scorri(1.5)
	assert_gt(_mani.gesto.fatto, dopo_uno)
