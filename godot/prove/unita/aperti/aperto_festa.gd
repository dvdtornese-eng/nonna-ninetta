extends "res://prove/unita/aperti/aperto_schermi.gd"
## Difetto aperto (interfaccia): nei giorni di festa, su un telefono basso, il riquadro della festa spinge
## «Nonna, cosa preparo?» sotto il bordo. Verde quando il tasto si vede tutto senza scorrere.


func before_all() -> void:
	Avvio.parametro("tacca")
	_prima = {"scelte": Preferenze.scelte.duplicate(), "tocco": Preferenze.tocco, "densita": Preferenze.densita,
		"parametri": Avvio._letti.duplicate(), "pagina": Rete._pagina, "data": Ambiente.data.duplicate(), "fermo": Ambiente.fermo,
		"redazione": Ricettario.redazione}
	_dati()
	Preferenze.scelte.movimento = "ridotto"
	Preferenze.scelte.testo = "normale"
	Rete._pagina = "http://127.0.0.1:9/apps/nonna-ninetta/godot/"
	Ambiente.fermo = true


func after_all() -> void:
	Preferenze.scelte = _prima.scelte
	Preferenze.tocco = _prima.tocco
	Preferenze.densita = _prima.densita
	Avvio._letti = _prima.parametri
	Rete._pagina = _prima.pagina
	Ambiente.data = _prima.data
	Ambiente.fermo = _prima.fermo
	Ricettario.redazione = _prima.redazione
	Ricettario.usa({})
	Ricettario.rete = &"attesa"
	Gioco.interfaccia = null


# le prove ereditate non si ripetono qui
func test_niente_fuori_dallo_schermo() -> void: pass_test("in aperto_schermi")
func test_niente_comandi_sovrapposti() -> void: pass_test("in aperto_schermi")
func test_bersagli_da_44_punti() -> void: pass_test("in aperto_schermi")
func test_nessun_testo_tagliato() -> void: pass_test("in aperto_schermi")
func test_margini_della_tacca() -> void: pass_test("in aperto_schermi")


func test_cosa_preparo_resta_in_vista_nei_giorni_di_festa() -> void:
	Ambiente.data = {"year": 2026, "month": 12, "day": 24, "weekday": 4}
	await _apri_a(MISURE[2])  # 390x664
	await _stato(&"ridotto")
	await _apri_vista(&"casa")
	_ui.nodo_vista().mostra("")
	await wait_process_frames(4)
	assert_false(Calendario.festa(Ambiente.data, Ricettario.ricette).is_empty(), "le ricette di prova hanno la festa di oggi")
	var tasti := _tutti(_ui, [] as Array[Control]).filter(func(c: Control) -> bool: return c is Button and c.is_visible_in_tree() and str(c.text).contains("cosa preparo"))
	assert_eq(tasti.size(), 1, "c'è il tasto «Nonna, cosa preparo?»")
	if tasti.size() == 1:
		var t: Control = tasti[0]
		assert_almost_eq(_ritaglio(t).size.y, t.size.y, 1.0, "il tasto si vede tutto senza scorrere")
	await _chiudi()
