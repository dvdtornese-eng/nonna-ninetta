extends GutTest
## «Lo faccio io»: barra e foglio escono di scena, il gesto ha tutto lo schermo, e alla fine tornano com'erano.


class ManiFinte extends Node:
	var gesto: Node

	func comincia() -> void:
		gesto = Node.new()
		add_child(gesto)

	func lascia() -> void:
		gesto.queue_free()
		gesto = null


var _movimento: String
var _finestra: SubViewport
var _ui: Control
var _mani: ManiFinte


func before_all() -> void:
	_movimento = str(Preferenze.scelte.movimento)
	Preferenze.scelte.movimento = "ridotto"


func after_all() -> void:
	Preferenze.scelte.movimento = _movimento
	for k: String in [Pannello.CHIAVE_STATO, Pannello.CHIAVE_LARGHEZZA]:
		Memoria.togli(k)


func _apri_a(misura: Vector2i) -> void:
	Memoria.togli(Pannello.CHIAVE_STATO)
	_mani = ManiFinte.new()
	_mani.add_to_group(&"cucina_mani")
	add_child_autofree(_mani)
	_finestra = SubViewport.new()
	_finestra.size = misura
	add_child_autofree(_finestra)
	_ui = (load("res://ui/interfaccia.tscn") as PackedScene).instantiate()
	_finestra.add_child(_ui)
	await wait_process_frames(4)


func _prova_a(misura: Vector2i) -> void:
	await _apri_a(misura)
	var prima: Rect2 = _ui.libero()
	var stato: StringName = _ui.pannello.stato
	_mani.comincia()
	_ui.pannello.metti_stato(&"linea", false, false)  # come fa la cucina delle mani
	await wait_process_frames(3)
	assert_false(_ui.barra.visible, "la barra esce di scena")
	assert_false(_ui.pannello.visible, "il foglio esce di scena")
	assert_false(_ui.pannello.maniglia.visible)
	assert_false(_ui.pannello.bordo.visible)
	assert_eq(_ui.libero(), Rect2(Vector2.ZERO, Vector2(misura)), "il gesto ha tutto lo schermo")
	assert_lt(_ui.barra.fondo(), 44.0)
	_mani.lascia()
	_ui.pannello.metti_stato(stato)
	await wait_process_frames(4)
	assert_true(_ui.barra.visible, "la barra torna")
	assert_eq(_ui.barra.modulate.a, 1.0)
	assert_true(_ui.pannello.visible, "il foglio torna")
	assert_eq(_ui.pannello.modulate.a, 1.0)
	assert_eq(_ui.libero(), prima)


func test_sul_telefono() -> void:
	await _prova_a(Vector2i(390, 844))


func test_nel_computer() -> void:
	await _prova_a(Vector2i(1280, 800))


## Cambiata pagina a metà gesto il pannello non viene rimesso dalla cucina: deve tornare lo stesso
func test_torna_anche_senza_rimettere_il_pannello() -> void:
	await _apri_a(Vector2i(390, 844))
	_mani.comincia()
	await wait_process_frames(2)
	assert_false(_ui.barra.visible)
	_mani.lascia()
	await wait_process_frames(3)
	assert_true(_ui.barra.visible)
	assert_true(_ui.pannello.visible)


## Con le animazioni: esce in un quarto di secondo e torna
func test_con_la_dissolvenza() -> void:
	Preferenze.scelte.movimento = "pieno"
	await _apri_a(Vector2i(1280, 800))
	assert_false(Preferenze.calmo())
	_mani.comincia()
	_ui.pannello.metti_stato(&"linea", false, false)
	await wait_process_frames(1)
	assert_true(_ui.barra.visible, "intanto si sta dissolvendo")
	assert_true(_ui.pannello.visible)
	await wait_seconds(0.4)
	assert_false(_ui.barra.visible)
	assert_false(_ui.pannello.visible)
	_mani.lascia()
	_ui.pannello.metti_stato(&"ridotto")
	await wait_seconds(0.4)
	assert_true(_ui.pannello.visible)
	assert_eq(_ui.pannello.modulate.a, 1.0)
	assert_eq(_ui.barra.position.y, 0.0)
	Preferenze.scelte.movimento = "ridotto"
