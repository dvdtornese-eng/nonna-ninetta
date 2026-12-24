extends GutTest
## La fine della ricetta: il piatto che scende, il titolo, i petali, il giro col dito, il movimento ridotto
## e la nonna che festeggia anche se era ancora per strada.

const Tavola := preload("res://cucina/piatto_finale.gd")
const Petali := preload("res://cucina/finale_petali.gd")

var _movimento: String


func before_each() -> void:
	_movimento = Preferenze.scelte.movimento
	Preferenze.scelte.movimento = "pieno"


func after_each() -> void:
	Preferenze.scelte.movimento = _movimento
	for p: Node in _petali():
		p.queue_free()


func _ricette() -> Array:
	return (JSON.parse_string(FileAccess.get_file_as_string("res://prove/dati/ricettario.json")) as Dictionary).ricette


func _tavola(festa: bool) -> Control:
	var t: Control = Tavola.new(_ricette()[0], festa)
	add_child_autofree(t)
	t.size = Vector2(350, 300)
	t.set_process(festa and not Preferenze.calmo())
	return t


func _avanti(t: Control, secondi: float) -> void:
	for i in ceili(secondi / 0.05):
		if t.is_processing():
			t.call(&"_process", 0.05)


## I livelli dei petali ancora vivi (si riconoscono dallo script: il nome, se ce n'è già uno, lo cambia il motore)
func _petali() -> Array:
	return get_viewport().get_children().filter(func(n: Node) -> bool: return n is CanvasLayer and not n.is_queued_for_deletion() and n.get_child_count() > 0 and n.get_child(0).get_script() == Petali)


func _dito(t: Control, giu: bool, dove: Vector2) -> void:
	var b := InputEventMouseButton.new()
	b.button_index = MOUSE_BUTTON_LEFT
	b.pressed = giu
	b.position = dove
	t.call(&"_gui_input", b)


func _muovi(t: Control, dove: Vector2, passo: Vector2) -> void:
	var m := InputEventMouseMotion.new()
	m.position = dove
	m.relative = passo
	m.button_mask = MOUSE_BUTTON_MASK_LEFT
	t.call(&"_gui_input", m)


func test_il_piatto_scende_si_posa_e_arrivano_titolo_e_petali() -> void:
	for p: Node in _petali():
		p.free()
	var t := _tavola(true)
	var titolo: Label = t.get(&"_titolo")
	assert_gt(t.piatto.position.y, 0.1, "parte dall'alto")
	assert_eq(titolo.modulate.a, 0.0, "il titolo entra dopo")
	assert_string_contains(titolo.text, str(_ricette()[0].titolo))
	assert_eq(_petali().size(), 0)
	t.call(&"_process", 3.0)
	assert_gt(t.piatto.position.y, 0.1, "un fotogramma lungo (il primo disegno) non salta la discesa")
	_avanti(t, 1.5)
	await get_tree().process_frame
	assert_lt(t.piatto.position.y, 0.01, "è sulla tavola")
	assert_eq(titolo.modulate.a, 1.0)
	assert_eq(_petali().size(), 1, "piovono i petali")
	_avanti(t, 8.0)
	assert_false(t.is_processing(), "poi tutto fermo")
	assert_eq(t.piatto.scale, Vector3.ONE)


func test_andando_via_i_petali_se_ne_vanno() -> void:
	for p: Node in _petali():
		p.free()
	var t: Control = Tavola.new(_ricette()[0], true)
	add_child(t)
	_avanti(t, 1.0)
	await get_tree().process_frame
	var petali := _petali()
	assert_eq(petali.size(), 1)
	t.free()
	assert_true((petali[0] as Node).is_queued_for_deletion())


func test_si_gira_di_lato_col_dito_ma_non_in_su_e_in_giu() -> void:
	var t := _tavola(false)
	var prima: float = t.piatto.rotation.y
	_dito(t, true, Vector2(100, 150))
	_muovi(t, Vector2(102, 190), Vector2(2, 40))
	_dito(t, false, Vector2(102, 190))
	assert_eq(t.piatto.rotation.y, prima, "in verticale scorre la pagina")
	_dito(t, true, Vector2(100, 150))
	_muovi(t, Vector2(160, 152), Vector2(60, 2))
	assert_almost_eq(t.piatto.rotation.y - prima, 60 * 0.012, 0.001)
	_dito(t, false, Vector2(160, 152))
	assert_true(t.is_processing(), "lo slancio")
	_avanti(t, 4.0)
	assert_false(t.is_processing(), "e poi si ferma")
	assert_gt(t.piatto.rotation.y, prima + 0.7, "resta girato come lo si è lasciato")


func test_col_movimento_ridotto_e_una_fotografia_che_si_puo_girare() -> void:
	Preferenze.scelte.movimento = "ridotto"
	var t := _tavola(true)
	assert_eq(t.faville.size(), 0)
	assert_false(t.is_processing())
	assert_eq(t.piatto.position.y, 0.0)
	assert_eq((t.get(&"_titolo") as Label).modulate.a, 1.0, "il titolo c'è subito")
	assert_eq(t.piatto.find_children("*", "CPUParticles3D", true, false).size(), 0, "niente vapore")
	_dito(t, true, Vector2(100, 150))
	_muovi(t, Vector2(150, 150), Vector2(50, 0))
	_dito(t, false, Vector2(150, 150))
	assert_gt(t.piatto.rotation.y, 0.4)
	assert_false(t.is_processing(), "senza slancio")
	await get_tree().process_frame
	assert_eq(_petali().size(), 0)


func test_la_nonna_ancora_per_strada_arriva_e_festeggia_di_fronte() -> void:
	var prima := {"ricette": Ricettario.ricette.duplicate(), "categorie": Ricettario.categorie.duplicate()}
	var copia: Variant = Memoria.leggi(Ricettario.CACHE)
	var mio: Dictionary = Ricettario.mio.duplicate(true)
	var rete := Ricettario.rete
	Ricettario.rete = &"ok"  # la vista chiama assicura(): senza, parte un caricamento vero che fallisce durante le prove dopo
	Ricettario.usa(JSON.parse_string(FileAccess.get_file_as_string("res://prove/dati/ricettario.json")))
	var nonna: Nonna = (load("res://nonna/nonna.tscn") as PackedScene).instantiate()
	add_child_autofree(nonna)
	nonna.set_process(false)
	nonna.giro(false)
	nonna.salta(&"belvedere", &"wait")
	nonna.vai_a(&"sala", &"plate")
	assert_true(nonna.in_cammino, "la cucina l'ha appena mandata in sala")
	Ricettario.da_registrare = {"slug": "frisa", "porzioni": 4}
	var vista: Vista = (load("res://ui/viste/fine.tscn") as PackedScene).instantiate()
	add_child_autofree(vista)
	vista.mostra("frisa")
	assert_eq(nonna._saluto.in_corso.get("nome", &""), &"FestaT", "batte le mani a tutto corpo")
	assert_eq(Ricettario.da_registrare, {}, "segnata una volta sola")
	Ricettario.usa(prima)
	Ricettario.rete = rete
	Ricettario.mio = mio
	StatoPersonale.salva_locale(mio)
	if copia == null:
		Memoria.togli(Ricettario.CACHE)
	else:
		Memoria.scrivi(Ricettario.CACHE, copia)
