extends GutTest
## Il fumetto sui telefoni piccoli: stretto quando coprirebbe la nonna (a bocconi, tutta la frase leggibile) e mai a
## ripetere la nota del passo che il foglio aperto ha già scritta.

const FRASE := "Ecco la cucina, figlio mio: qui si impasta piano, con la pazienza che ci vuole. Siediti e guarda."
const NOTA := "Non smettere mai di girare, sennò fa i grumi."
const RICETTA := {"slug": "crema-di-prova", "titolo": "Crema di prova", "categoria": "dolci", "porzioni": 4, "ingredienti": [],
	"passi": [{"testo": "Monta i tuorli."}, {"testo": "Gira sul fuoco.", "nota": NOTA}], "fonti": []}

var _finestra: SubViewport
var _ui: Control
var _movimento: String


func before_all() -> void:
	_movimento = str(Preferenze.scelte.movimento)
	Preferenze.scelte.movimento = "ridotto"
	Ricettario.usa({"ricette": [RICETTA.duplicate(true)]})
	Ricettario.rete = &"ok"


func after_all() -> void:
	Preferenze.scelte.movimento = _movimento
	Ricettario.usa({})
	Ricettario.rete = &"attesa"
	Ricettario.aperta = ""
	for k: String in [Pannello.CHIAVE_STATO, Pannello.CHIAVE_LARGHEZZA, "nn-cucina-crema-di-prova"]:
		Memoria.togli(k)


func _apri_a(misura: Vector2i) -> void:
	Memoria.togli(Pannello.CHIAVE_STATO)
	Memoria.togli("nn-cucina-crema-di-prova")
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


func test_nota_del_passo_non_ripetuta() -> void:
	await _apri_a(Vector2i(390, 844))
	_ui.apri(&"cucina", "crema-di-prova")
	await wait_process_frames(4)
	_ui.nodo_vista().vai_al_passo(1)
	await wait_process_frames(4)
	Eventi.battuta.emit(NOTA, 1, 1)
	assert_false(_ui.fumetto.visible, "col foglio aperto la nota si legge lì")
	_ui.pannello.metti_stato(&"linea", true)
	await wait_process_frames(2)
	Eventi.battuta.emit(NOTA, 1, 1)
	assert_true(_ui.fumetto.visible, "a foglio chiuso la dice la nonna")
	_ui.pannello.metti_stato(&"ridotto", true)
	await wait_process_frames(2)
	assert_false(_ui.fumetto.visible, "riaperto il foglio non si legge due volte")
