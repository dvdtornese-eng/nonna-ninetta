extends GutTest
## L'interfaccia a tutte le misure: niente fuori dallo schermo, niente testo tagliato, bersagli da 44, giro col Tab.

const MISURE: Array[Vector2i] = [Vector2i(320, 640), Vector2i(390, 844), Vector2i(844, 390), Vector2i(768, 1024), Vector2i(1280, 800)]
const DATI := "res://prove/dati/ricette-interfaccia.json"

var _finestra: SubViewport
var _ui: Control
var _movimento: String
var _ricette: Array


func before_all() -> void:
	_movimento = str(Preferenze.scelte.movimento)
	Preferenze.scelte.movimento = "ridotto"  # niente animazioni: le misure sono subito quelle vere
	_ricette = JSON.parse_string(FileAccess.get_file_as_string(DATI)).ricette
	Ricettario.ricette = _ricette
	Ricettario.rete = &"ok"


func after_all() -> void:
	Preferenze.scelte.movimento = _movimento
	Ricettario.ricette = []
	Ricettario.rete = &"attesa"
	for k: String in [Pannello.CHIAVE_STATO, Pannello.CHIAVE_LARGHEZZA]:
		Memoria.togli(k)


func _apri_a(misura: Vector2i) -> void:
	Memoria.togli(Pannello.CHIAVE_STATO)
	Memoria.togli(Pannello.CHIAVE_LARGHEZZA)
	_finestra = SubViewport.new()
	_finestra.size = misura
	_finestra.gui_embed_subwindows = true
	add_child_autofree(_finestra)
	_ui = (load("res://ui/interfaccia.tscn") as PackedScene).instantiate()
	_finestra.add_child(_ui)
	await wait_process_frames(6)


func _tutti(n: Node, l: Array[Control]) -> Array[Control]:
	for f in n.get_children(true):
		if f is Control and not f.is_queued_for_deletion():
			l.append(f)
		_tutti(f, l)
	return l


func _scorrimento_di(c: Control) -> ScrollContainer:
	var p := c.get_parent()
	while p:
		if p is ScrollContainer:
			return p
		p = p.get_parent()
	return null


func _nome(c: Control) -> String:
	var t := str(c.get("text")) if c.get("text") != null else ""
	return "%s «%s» %s" % [c.get_class() if c.get_script() == null else str((c.get_script() as Script).resource_path.get_file()), t.left(30), c.get_global_rect()]


## Le tre regole, su tutto ciò che si vede adesso
func _controlla(dove: String) -> void:
	var schermo := Rect2(Vector2.ZERO, _finestra.size).grow(0.5)
	var fuori: Array[String] = []
	var tagliati: Array[String] = []
	var piccoli: Array[String] = []
	for c in _tutti(_ui, []):
		if not c.is_visible_in_tree() or c is ScrollBar or not c.get_global_rect().has_area():
			continue
		var r := c.get_global_rect()
		var scorri := _scorrimento_di(c)
		if scorri is Scorri and scorri.orizzontale:
			pass  # la riga dei luoghi scorre di lato: ciò che sta fuori si raggiunge col dito
		elif scorri:
			var s := scorri.get_global_rect()
			if r.position.x < s.position.x - 0.5 or r.end.x > s.end.x + 0.5:
				fuori.append(_nome(c))
		elif not schermo.encloses(r):
			fuori.append(_nome(c))
		if c is Label and c.text != "":
			var l := c as Label
			if l.autowrap_mode == TextServer.AUTOWRAP_OFF:
				var w := l.get_theme_font(&"font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size(&"font_size")).x
				if l.size.x < w - 1.0:
					tagliati.append(_nome(c))
			elif l.max_lines_visible >= 0 and l.get_line_count() > l.max_lines_visible:
				tagliati.append(_nome(c))
			elif l.max_lines_visible < 0 and l.get_visible_line_count() < l.get_line_count():
				tagliati.append(_nome(c))
		if c is Button and c.text != "":
			var b := c as Button
			var serve := b.get_theme_font(&"font").get_multiline_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, b.get_theme_font_size(&"font_size")).x  # la riga più lunga
			if b.autowrap_mode == TextServer.AUTOWRAP_OFF and b.size.x < serve:
				tagliati.append(_nome(c))
		if (c is BaseButton or c is LineEdit or c is Range or c is Maniglia or c is Bordo) and c.mouse_filter != Control.MOUSE_FILTER_IGNORE:
			if r.size.x < 43.5 or r.size.y < 43.5:
				piccoli.append(_nome(c))
	assert_eq(fuori, [] as Array[String], "%s %s: fuori dallo schermo" % [dove, _finestra.size])
	assert_eq(tagliati, [] as Array[String], "%s %s: testo tagliato" % [dove, _finestra.size])
	assert_eq(piccoli, [] as Array[String], "%s %s: bersagli sotto i 44" % [dove, _finestra.size])


func test_misure_di_tutte_le_viste() -> void:
	for m in MISURE:
		await _apri_a(m)
		for vista: StringName in [&"casa", &"mappa", &"impostazioni", &"inesistente"]:
			_ui.apri(vista)
			await wait_process_frames(4)
			_controlla(vista)
		_ui.apri(&"casa")
		for stato: StringName in [&"pieno", &"linea", &"ridotto"]:
			_ui.pannello.metti_stato(stato, true)
			await wait_process_frames(4)
			_controlla("casa " + stato)
		_finestra.queue_free()
		await wait_process_frames(2)


func test_fumetto_dentro_lo_schermo_e_fuori_dal_pannello() -> void:
	var lungo := "Buonasera! Si cena tardi qui, abbiamo tutto il tempo di fare le cose per bene, senza fretta."
	for m in MISURE:
		await _apri_a(m)
		for stato: StringName in [&"ridotto", &"linea", &"pieno"]:
			_ui.pannello.metti_stato(stato, true)
			Eventi.battuta.emit(lungo, 1, 3)
			await wait_process_frames(5)
			var f: Fumetto = _ui.fumetto
			assert_true(f.visible, "si vede %s %s" % [m, stato])
			assert_true(Rect2(Vector2.ZERO, m).grow(0.5).encloses(f.get_global_rect()), "fumetto nello schermo %s %s %s" % [m, stato, f.get_global_rect()])
			var p: Pannello = _ui.pannello
			if p.visible and not (stato == &"pieno" and not p.largo()):
				assert_false(f.get_global_rect().intersects(p.get_global_rect()), "non sotto il pannello %s %s: %s / %s" % [m, stato, f.get_global_rect(), p.get_global_rect()])
		_finestra.queue_free()
		await wait_process_frames(2)


func test_fumetto_sopra_la_testa_o_in_basso() -> void:
	var limiti := Rect2(8, 60, 374, 340)
	var m := Vector2(240, 100)
	assert_eq(Fumetto.posizione(limiti, m, Vector2(200, 300)), Vector2(80, 196))
	assert_eq(Fumetto.posizione(limiti, m, Vector2.INF).y, limiti.end.y - m.y, "senza testa sta in basso")
	for testa: Vector2 in [Vector2(5, 100), Vector2(200, 90), Vector2(370, 70)]:
		var r := Rect2(Fumetto.posizione(limiti, m, testa), m)
		assert_true(limiti.encloses(r), "mai fuori %s" % testa)
		assert_false(r.intersects(Fumetto.viso(testa)), "non copre il viso %s" % testa)


func test_fumetto_corto_e_piccolo() -> void:
	await _apri_a(Vector2i(390, 844))
	Eventi.battuta.emit("Eccomi!", 1, 1)
	await wait_process_frames(4)
	assert_lt(_ui.fumetto.size.x, 220.0, "una frase corta sta in un fumetto piccolo")
	assert_lt(_ui.fumetto.size.y, 110.0)


func test_fumetto_pagine_e_avanti() -> void:
	await _apri_a(Vector2i(390, 844))
	Eventi.battuta.emit("Prima pagina.", 1, 2)
	await wait_process_frames(2)
	assert_eq(_ui.fumetto.testo_intero(), "Prima pagina.")
	assert_eq(_ui.fumetto._pagina.text, "1/2")
	Eventi.pensa.emit("Fammi pensare")
	await wait_process_frames(2)
	assert_eq(_ui.fumetto.testo_intero(), "Fammi pensare")
	assert_false(_ui.fumetto._avanti.visible)


func test_giro_col_tab() -> void:
	for m: Vector2i in [Vector2i(320, 640), Vector2i(1280, 800)]:
		await _apri_a(m)
		Eventi.battuta.emit("Eccoti!", 1, 1)
		await wait_process_frames(4)
		var tutti: Array[Control] = []
		for c in _tutti(_ui, []):
			if c.is_visible_in_tree() and c.focus_mode == Control.FOCUS_ALL and not c is ScrollBar:
				tutti.append(c)
		assert_gt(tutti.size(), 8)
		var visti: Array[Control] = []
		var c: Control = tutti[0]
		for i in tutti.size() + 5:
			visti.append(c)
			c = c.find_next_valid_focus()
			if c == null or c in visti:
				break
		var mancanti := tutti.filter(func(x: Control) -> bool: return not x in visti).map(_nome)
		assert_eq(mancanti, [], "%s: tutto si raggiunge col Tab" % m)
		assert_eq(c, tutti[0], "%s: il giro si richiude" % m)
		_finestra.queue_free()
		await wait_process_frames(2)


func test_navigazione_e_indietro() -> void:
	await _apri_a(Vector2i(390, 844))
	assert_eq(_ui.vista(), &"casa")
	_ui.apri(&"mappa")
	_ui.apri(&"ricetta", "frisa")
	assert_eq(_ui.vista(), &"ricetta")
	_ui.indietro()
	assert_eq(_ui.vista(), &"mappa")
	_ui.indietro()
	assert_eq(_ui.vista(), &"casa")
	assert_eq(_ui._ancora_di(&"ricetta", "frisa"), "ricetta/frisa")
	assert_eq(_ui._ancora_di(&"casa", ""), "")


func test_altezze_del_foglio() -> void:
	var punti := [80.0, 420.0, 800.0]
	assert_eq(Pannello.scegli_stato(430.0, 0.0, punti), &"ridotto")
	assert_eq(Pannello.scegli_stato(430.0, 1.2, punti), &"pieno", "uno scatto in su")
	assert_eq(Pannello.scegli_stato(430.0, -1.2, punti), &"ridotto", "scatto in giù da poco sopra la metà")
	assert_eq(Pannello.scegli_stato(380.0, -1.2, punti), &"linea")


func test_luoghi_delle_ricette() -> void:
	var l: Array = (load("res://ui/viste/mappa.gd") as GDScript).luoghi_di(_ricette)
	assert_gt(l.size(), 0)
	for p: Dictionary in l:
		assert_ne(str(p.nome), "true")
		assert_gt(int(p.quante), 0)


func test_cucina_lasciata_a_meta() -> void:
	var casa := load("res://ui/viste/casa.gd") as GDScript
	var r := [{"slug": "prova-unita", "titolo": "Prova", "passi": [{}, {}, {}]}]
	Memoria.scrivi("nn-cucina-prova-unita", {"t": 1000000.0 * 1000.0, "cucina": true, "passo": 1})
	assert_eq(int(casa.in_sospeso(r, 1000100.0).get("passo", -1)), 1)
	assert_eq(casa.in_sospeso(r, 1000000.0 + 3 * 86400.0), {}, "dopo due giorni si dimentica")
	Memoria.togli("nn-cucina-prova-unita")


func test_durate() -> void:
	assert_eq(Pezzi.durata(35), "35 min")
	assert_eq(Pezzi.durata(165), "2 h 45")
	assert_eq(Pezzi.durata(0), "")


class NonnaFinta extends Nonna:
	func luoghi() -> Array[StringName]:
		return [&"tavola", &"focolare", &"forno", &"dispensa", &"sala", &"cantina", &"pozzo", &"orto", &"uliveto", &"belvedere"]


func test_menu_dei_luoghi_e_conferma() -> void:
	var prima := Gioco.nonna
	var finta := NonnaFinta.new()
	Gioco.nonna = finta
	for m: Vector2i in [Vector2i(320, 640), Vector2i(844, 390), Vector2i(1280, 800)]:
		await _apri_a(m)
		assert_true(_ui.barra.luoghi.visible)
		_controlla("barra con i luoghi")
		_ui.barra.luoghi.pressed.emit()
		await wait_process_frames(4)
		var menu: MenuLuoghi = get_tree().get_first_node_in_group(&"sopra_tutto")
		assert_lt(menu._carta.size.y, m.y - 8.0, "il menu non è più alto dello schermo %s" % m)
		assert_lt(menu._carta.size.y, 360.0, "il menu è alto quanto serve %s" % m)
		_controlla("menu dei luoghi")
		menu.chiudi()
		var c := Pezzi.conferma("Vuoi lasciare la ricetta a metà?", "Lascia", func() -> void: pass, "Resta")
		await wait_process_frames(4)
		assert_lt(c._carta.size.y, 220.0, "la conferma è alta quanto serve %s" % m)
		_controlla("conferma")
		c.chiudi()
		_finestra.queue_free()
		await wait_process_frames(2)
	Gioco.nonna = prima
	finta.free()


# --- il dito

func _evento_tasto(p: Vector2, giu: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = giu
	e.position = p
	e.global_position = p
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if giu else 0
	_finestra.push_input(e, true)


func _trascina(da: Vector2, a: Vector2, passi: int = 8) -> void:
	_evento_tasto(da, true)
	await wait_process_frames(1)
	for i in passi:
		var e := InputEventMouseMotion.new()
		e.position = da.lerp(a, (i + 1.0) / passi)
		e.global_position = e.position
		e.relative = (a - da) / passi
		e.button_mask = MOUSE_BUTTON_MASK_LEFT
		_finestra.push_input(e, true)
		await wait_process_frames(1)
	_evento_tasto(a, false)
	await wait_process_frames(2)


func _prima_carta() -> Control:
	for c in _tutti(_ui.nodo_vista(), []):
		if c is PanelContainer and c.theme_type_variation == &"Carta":
			return c
	return null


func test_la_lista_scorre_col_dito_senza_rubare_il_tocco() -> void:
	var tocco := Preferenze.tocco
	Preferenze.tocco = true
	await _apri_a(Vector2i(390, 844))
	_ui.pannello.metti_stato(&"pieno", true)
	_ui.pannello.metti_stato(&"linea", true, false)  # il gesto con le mani lo abbassa, ma al riavvio torna quello scelto
	assert_eq(str(Memoria.leggi(_ui.pannello.CHIAVE_STATO)), "pieno")
	_ui.pannello.metti_stato(&"pieno", true)
	await wait_process_frames(4)
	var carta := _prima_carta()
	var scorri: Scorri = _ui.pannello.scorri
	scorri.ensure_control_visible(carta)
	await wait_process_frames(3)
	var prima := scorri.scroll_vertical
	var centro := carta.get_global_rect().get_center()
	await _trascina(centro, centro - Vector2(0, 160))
	assert_gt(scorri.scroll_vertical, prima + 100, "la lista segue il dito")
	assert_eq(_ui.vista(), &"casa", "trascinare non apre la ricetta")
	# un tocco fermo invece apre (dopo aver fermato lo slancio)
	scorri._ferma()
	scorri.ensure_control_visible(carta)
	await wait_process_frames(3)
	centro = carta.get_global_rect().get_center()
	_evento_tasto(centro, true)
	await wait_process_frames(1)
	_evento_tasto(centro, false)
	await wait_process_frames(3)
	assert_eq(_ui.vista(), &"ricetta", "il tocco apre")
	Preferenze.tocco = tocco


func test_il_foglio_si_trascina_fra_le_altezze() -> void:
	await _apri_a(Vector2i(390, 844))
	var p: Pannello = _ui.pannello
	var da := p.scheda(&"archivio").get_global_rect().get_center()
	await _trascina(da, Vector2(da.x, 40))
	assert_eq(p.stato, &"pieno")
	assert_eq(_ui.vista(), &"casa", "trascinare da una scheda non la sceglie")
	da = p.scheda(&"archivio").get_global_rect().get_center()
	await _trascina(da, Vector2(da.x, 830), 6)
	assert_eq(p.stato, &"linea")
	# un tocco sulla lineetta riapre a metà
	var m := p.maniglia.get_global_rect().get_center()
	_evento_tasto(m, true)
	await wait_process_frames(1)
	_evento_tasto(m, false)
	await wait_process_frames(3)
	assert_eq(p.stato, &"ridotto")


func test_larghezza_della_colonna_ricordata() -> void:
	await _apri_a(Vector2i(1280, 800))
	var p: Pannello = _ui.pannello
	p.imposta_larghezza(520, true)
	assert_eq(int(p.size.x), 520)
	assert_eq(int(Memoria.leggi(Pannello.CHIAVE_LARGHEZZA, 0)), 520)
	p.imposta_larghezza(5000, false)
	assert_lte(p.size.x, 1280 * 0.65 + 1)
	assert_eq(_ui.libero().size.x, p.position.x)


func test_esc_chiude_il_pannello() -> void:
	await _apri_a(Vector2i(1280, 800))
	var e := InputEventKey.new()
	e.keycode = KEY_ESCAPE
	e.physical_keycode = KEY_ESCAPE
	e.pressed = true
	_finestra.push_input(e, true)
	await wait_process_frames(2)
	assert_eq(_ui.pannello.stato, &"linea")
	assert_false(_ui.pannello.visible)
	assert_eq(_ui.libero().size, Vector2(1280, 800))


## Col tasto «Chiedi alla nonna» in vista (quando c'è la chat) le schede a 320 punti restano intere
func test_a_320_le_schede_restano_intere_anche_col_tasto_della_chat() -> void:
	await _apri_a(Vector2i(320, 640))
	_ui.pannello._chiedi.visible = true
	_ui.pannello.testata.visible = true
	await wait_process_frames(4)
	_controlla("con la chat")


func test_ingresso_si_salta_e_mai_se_calmo() -> void:
	assert_false(Ingresso.serve(true, &"casa", "", ""), "movimento ridotto")
	assert_false(Ingresso.serve(false, &"ricetta", "", ""), "arrivando da un collegamento")
	assert_false(Ingresso.serve(false, &"casa", "1", ""), "nelle prove")
	assert_true(Ingresso.serve(false, &"casa", "", ""))
	await _apri_a(Vector2i(320, 640))
	var velati: Array[CanvasItem] = [_ui.pannello]
	var i := Ingresso.new(velati)
	_ui.add_child(i)
	await wait_process_frames(3)
	assert_eq(_ui.pannello.modulate.a, 0.0)
	_evento_tasto(Vector2(160, 300), true)
	await wait_seconds(Ingresso.SFUMA + 0.2)
	assert_false(is_instance_valid(i), "un tocco lo salta")
	assert_eq(_ui.pannello.modulate.a, 1.0)


func test_testo_molto_grande_senza_tagli() -> void:
	var prima: Variant = Preferenze.scelte.get("testo", "normale")
	Preferenze.scelte.testo = "molto"
	var redazione := Ricettario.redazione
	Ricettario.redazione = true  # il tasto in più che vede chi cura le ricette
	for m: Vector2i in [Vector2i(320, 640), Vector2i(390, 844), Vector2i(768, 1024), Vector2i(1280, 800)]:
		await _apri_a(m)
		assert_not_null(_ui.pannello.theme, "il pannello ha il tema ingrandito")
		for vista: StringName in [&"casa", &"archivio", &"quaderno", &"impostazioni"]:
			_ui.apri(vista)
			await wait_process_frames(5)
			_controlla(vista + " molto grande")
		Eventi.battuta.emit("Buonasera! Si cena tardi qui, abbiamo tutto il tempo.", 1, 2)
		await wait_process_frames(5)
		assert_true(Rect2(Vector2.ZERO, m).grow(0.5).encloses(_ui.fumetto.get_global_rect()), "fumetto grande nello schermo %s" % m)
		_finestra.queue_free()
		await wait_process_frames(2)
	Preferenze.scelte.testo = prima
	Ricettario.redazione = redazione


func test_fumetto_non_copre_le_mani() -> void:
	var limiti := Rect2(8, 60, 374, 440)
	var m := Vector2(240, 100)
	for testa: Vector2 in [Vector2(195, 110), Vector2(195, 90), Vector2(60, 120)]:
		var mani := Fumetto.zona_mani(testa + Vector2(30, 110), testa.x)
		var r := Rect2(Fumetto.posizione(limiti, m, testa, mani), m)
		assert_false(r.intersects(mani), "non copre le mani, testa %s: %s" % [testa, r])
		assert_false(r.intersects(Fumetto.viso(testa)), "né il viso, testa %s" % testa)


func test_segno_ia_stato_vecchio_e_tasti_del_bordo() -> void:
	assert_eq(Pannello.stato_da_testo("linea"), "linea", "testo semplice del gioco di prima")
	assert_eq(Pannello.stato_da_testo("\"linea\""), "linea")
	await _apri_a(Vector2i(1280, 800))
	Eventi.battuta.emit("Ecco.", 1, 1)
	_ui.fumetto.segna_ia(true)
	await wait_process_frames(2)
	assert_true(_ui.fumetto._ia.visible)
	var p: Pannello = _ui.pannello
	for caso: Array in [[KEY_END, 832.0], [KEY_HOME, 320.0]]:
		var e := InputEventKey.new()
		e.keycode = caso[0]
		e.physical_keycode = caso[0]
		e.pressed = true
		p.bordo.grab_focus()
		_finestra.push_input(e, true)
		await wait_process_frames(2)
		assert_eq(p.size.x, caso[1], "Home e Fine sul bordo")


func test_la_stagione_viene_dalla_data() -> void:
	var casa := load("res://ui/viste/casa.gd") as GDScript
	var prima := Ambiente.stagione
	Ambiente.stagione = &"estate"  # come arriverebbe da un ricettario salvato mesi fa
	assert_eq(casa.stagione_di({"year": 2026, "month": 12, "day": 22}), &"inverno")
	Ambiente.stagione = prima
