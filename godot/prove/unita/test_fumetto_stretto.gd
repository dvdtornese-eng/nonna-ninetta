extends GutTest
## Il fumetto sui telefoni piccoli: stretto quando coprirebbe la nonna, a bocconi, con tutta la frase leggibile.

const FRASE := "Ecco la cucina, figlio mio: qui si impasta piano, con la pazienza che ci vuole. Siediti e guarda."

var _finestra: SubViewport
var _ui: Control
var _movimento: String


func before_all() -> void:
	_movimento = str(Preferenze.scelte.movimento)
	Preferenze.scelte.movimento = "ridotto"


func after_all() -> void:
	Preferenze.scelte.movimento = _movimento
	Memoria.togli(Pannello.CHIAVE_STATO)


func _apri_a(misura: Vector2i) -> void:
	Memoria.togli(Pannello.CHIAVE_STATO)
	_finestra = SubViewport.new()
	_finestra.size = misura
	add_child_autofree(_finestra)
	_ui = (load("res://ui/interfaccia.tscn") as PackedScene).instantiate()
	_finestra.add_child(_ui)
	await wait_process_frames(6)


func test_spezza_non_perde_parole() -> void:
	var f := (load("res://ui/tema.tres") as Theme).get_font(&"font", &"Mano")
	var pezzi := Fumetto.spezza(FRASE, f, 15, 190.0, 2)
	assert_gt(pezzi.size(), 1, "una frase lunga su poche righe va a bocconi")
	assert_eq(" ".join(pezzi), FRASE, "rimessi insieme fanno la frase")
	for p in pezzi:
		assert_lt(f.get_multiline_string_size(p, HORIZONTAL_ALIGNMENT_LEFT, 190.0, 15).y, f.get_height(15) * 2.5, "due righe: %s" % p)
	assert_eq(Fumetto.spezza("Eccomi!", f, 15, 190.0, 2), PackedStringArray(["Eccomi!"]))


func test_viso_e_busto() -> void:
	var r := Fumetto.persona(Vector2(160, 100), 102.0, 32.0)
	assert_eq(r.position.y, 102.0, "comincia dai capelli")
	assert_gt(r.end.y, 102.0 + 32.0 * 2.0, "e scende sul busto")
	assert_true(r.has_point(Vector2(160, 150)))


func test_stretto_basso_e_a_bocconi() -> void:
	await _apri_a(Vector2i(320, 568))
	Eventi.battuta.emit(FRASE, 1, 1)
	await wait_process_frames(2)
	var intero: float = _ui.fumetto.size.y
	_ui.fumetto._stretto = true
	_ui.fumetto._misura()
	await wait_process_frames(3)
	var f: Fumetto = _ui.fumetto
	assert_lt(f.size.y, intero, "più basso di quello intero")
	assert_lte(f.size.y, 66.0, "tre righe al massimo")
	assert_false(f._nome.visible)
	assert_gte(f._avanti.size.x, 44.0, "«avanti» resta da 44 punti")
	assert_gte(f._avanti.size.y, 44.0)
	assert_true(Rect2(0, 0, 320, 568).encloses(f.get_global_rect()), "dentro lo schermo %s" % f.get_global_rect())
	assert_eq(f.testo_intero(), FRASE)
	var letti: PackedStringArray = [f._testo.text]
	while f._pezzo < f._pezzi.size() - 1:
		f.avanti()
		if not f._scrive:
			letti.append(f._testo.text) if letti[-1] != f._testo.text else null
		else:
			f.avanti()  # la prima volta finisce di scrivere
	if letti[-1] != f._testo.text:
		letti.append(f._testo.text)
	assert_eq(" ".join(letti), FRASE, "con «avanti» si legge tutta")

