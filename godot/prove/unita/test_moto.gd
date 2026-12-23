extends GutTest
## I movimenti dell'interfaccia: tasto premuto, pagina che entra, carte in cascata, indicatore delle schede.
## Muovono solo il disegno, finiscono da sé e con «calmo» non partono.

var _movimento: String
var _finestra: SubViewport
var _ui: Control


func before_all() -> void:
	_movimento = str(Preferenze.scelte.movimento)


func before_each() -> void:
	Preferenze.scelte.movimento = "pieno"


func after_all() -> void:
	Preferenze.scelte.movimento = _movimento
	for k: String in [Pannello.CHIAVE_STATO, Pannello.CHIAVE_LARGHEZZA]:
		Memoria.togli(k)


func _tasto(variante: StringName = &"Velato") -> Button:
	var b := Pezzi.bottone("Prova", func() -> void: pass, variante)
	add_child_autofree(b)
	return b


func _apri() -> void:
	Memoria.togli(Pannello.CHIAVE_STATO)
	_finestra = SubViewport.new()
	_finestra.size = Vector2i(390, 844)
	add_child_autofree(_finestra)
	_ui = (load("res://ui/interfaccia.tscn") as PackedScene).instantiate()
	_finestra.add_child(_ui)
	await wait_process_frames(4)
	_ui.apri(&"casa")
	await wait_seconds(0.4)


func test_il_tasto_si_schiaccia_e_torna() -> void:
	var b := _tasto()
	b.button_down.emit()
	await wait_seconds(0.25)
	assert_almost_eq(b.offset_transform_scale.x, Moto.PREMUTO, 0.001)
	assert_eq(b.scale, Vector2.ONE, "le misure non si toccano")
	b.button_up.emit()
	await wait_seconds(0.3)
	assert_false(b.offset_transform_enabled, "a riposo non resta niente")
	assert_eq(b.offset_transform_scale, Vector2.ONE)


func test_il_tasto_sopra_la_carta_muove_la_carta() -> void:
	var carta := PanelContainer.new()
	add_child_autofree(carta)
	var b := Pezzi.bottone("", func() -> void: pass, &"SopraCarta")
	carta.add_child(b)
	b.button_down.emit()
	await wait_seconds(0.25)
	assert_almost_eq(carta.offset_transform_scale.x, Moto.PREMUTO, 0.001)
	assert_false(b.offset_transform_enabled)


func test_le_carte_entrano_in_cascata() -> void:
	var carte: Array = []
	for i in 3:
		var c := Control.new()
		add_child_autofree(c)
		carte.append(c)
	Moto.cascata(carte)
	assert_eq((carte[2] as Control).modulate.a, 0.0)
	await wait_seconds(0.6)
	for c: Control in carte:
		assert_eq(c.modulate.a, 1.0)
		assert_false(c.offset_transform_enabled)


func test_calmo_sta_tutto_fermo() -> void:
	Preferenze.scelte.movimento = "ridotto"
	var b := _tasto()
	b.button_down.emit()
	assert_false(b.offset_transform_enabled)
	Moto.cascata([b])
	assert_eq(b.modulate.a, 1.0)
	Moto.scivola(b, 1.0)
	assert_eq(b.modulate.a, 1.0)
	assert_false(b.offset_transform_enabled)


func test_da_che_parte_entra_la_pagina() -> void:
	var verso: Callable = _apri_verso()
	assert_eq(verso.call(&"casa", &"archivio", &"tocco"), 1.0, "scheda a destra")
	assert_eq(verso.call(&"impostazioni", &"quaderno", &"tocco"), -1.0, "scheda a sinistra")
	assert_eq(verso.call(&"archivio", &"ricetta", &"tocco"), 1.0, "a fondo")
	assert_eq(verso.call(&"ricetta", &"archivio", &"indietro"), -1.0, "indietro")


func _apri_verso() -> Callable:
	var s: GDScript = load("res://ui/interfaccia.gd")
	return Callable(s, &"verso_di")


func test_la_pagina_scivola_e_l_indicatore_la_segue() -> void:
	await _apri()
	var fila: Schede = _ui.pannello.scheda(&"casa").get_parent()
	var casa: Button = _ui.pannello.scheda(&"casa")
	var quaderno: Button = _ui.pannello.scheda(&"quaderno")
	assert_eq(fila.indicatore(), casa.get_rect())
	assert_true(quaderno.get_theme_stylebox(&"pressed") is StyleBoxEmpty, "il riquadro lo disegna la riga")
	_ui.apri(&"quaderno")
	var pagina: Control = _ui.nodo_vista()
	assert_gt(pagina.offset_transform_position.x, 0.0, "entra da destra")
	await wait_seconds(0.08)
	assert_between(fila.indicatore().position.x, casa.position.x + 1.0, quaderno.position.x - 1.0, "è per strada")
	await wait_seconds(0.4)
	assert_eq(fila.indicatore(), quaderno.get_rect())
	assert_false(pagina.offset_transform_enabled)
	assert_eq(pagina.modulate.a, 1.0)


func test_calmo_l_indicatore_salta() -> void:
	Preferenze.scelte.movimento = "ridotto"
	await _apri()
	var quaderno: Button = _ui.pannello.scheda(&"quaderno")
	var fila: Schede = quaderno.get_parent()
	_ui.apri(&"quaderno")
	assert_eq(fila.indicatore(), quaderno.get_rect())
	assert_false(_ui.nodo_vista().offset_transform_enabled)
