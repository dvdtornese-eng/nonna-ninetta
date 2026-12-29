extends GutTest
## L'interfaccia a tutte le misure: niente fuori dallo schermo, niente testo tagliato, bersagli da 44, giro col Tab.

const MISURE: Array[Vector2i] = [Vector2i(320, 640), Vector2i(390, 844), Vector2i(844, 390), Vector2i(768, 1024), Vector2i(1280, 800)]
const DATI := "res://prove/dati/ricette-interfaccia.json"

var _finestra: SubViewport
var _ui: Control
var _movimento: String
var _ricette: Array
var _categorie_di_prima: Array


func before_all() -> void:
	_movimento = str(Preferenze.scelte.movimento)
	Preferenze.scelte.movimento = "ridotto"  # niente animazioni: le misure sono subito quelle vere
	_ricette = JSON.parse_string(FileAccess.get_file_as_string(DATI)).ricette
	# il ricettario è di tutte le prove: qui si parte sempre uguale, qualunque prova sia girata prima
	_categorie_di_prima = Ricettario.categorie
	Ricettario.categorie = []
	Ricettario.ricette = _ricette
	Ricettario.rete = &"ok"


func after_all() -> void:
	Preferenze.scelte.movimento = _movimento
	Ricettario.ricette = []
	Ricettario.categorie = _categorie_di_prima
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
		if scorri and scorri.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED:
			pass  # una riga che scorre di lato (luoghi, categorie): ciò che sta fuori si raggiunge col dito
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
			# i puntini sono voluti (il titolo del brano sul tasto dei suoni: intero sta nel suo nome)
			if b.autowrap_mode == TextServer.AUTOWRAP_OFF and b.text_overrun_behavior == TextServer.OVERRUN_NO_TRIMMING and b.size.x < serve:
				tagliati.append(_nome(c))
		if (c is BaseButton or c is LineEdit or c is Range or c is Maniglia or c is Bordo) and c.mouse_filter != Control.MOUSE_FILTER_IGNORE:
			if r.size.x < 43.5 or r.size.y < 43.5:
				piccoli.append(_nome(c))
	assert_eq(fuori, [] as Array[String], "%s %s: fuori dallo schermo" % [dove, _finestra.size])
	assert_eq(tagliati, [] as Array[String], "%s %s: testo tagliato" % [dove, _finestra.size])
	assert_eq(piccoli, [] as Array[String], "%s %s: bersagli sotto i 44" % [dove, _finestra.size])


func test_le_viste_sono_lette_prima_del_primo_tocco() -> void:
	await _apri_a(Vector2i(390, 844))
	await wait_process_frames(6)
	var interfaccia := _ui.get_script() as GDScript
	for v: StringName in interfaccia.get_script_constant_map().DA_SCALDARE:
		assert_true(ResourceLoader.has_cached(str(interfaccia.get_script_constant_map().VISTE) % v), str(v))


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


# --- i comandi: niente passa alla scena attraverso l'interfaccia

## Ascolta come la camera: ciò che arriva qui muoverebbe la vista
class Spia extends Node:
	var visti := 0
	var cosa: Array[String] = []
	func _unhandled_input(e: InputEvent) -> void:
		if (e is InputEventMouseButton and e.pressed) or (e is InputEventScreenTouch and e.pressed) or e is InputEventScreenDrag:
			visti += 1
			cosa.append(e.as_text() + str(e.position))


func _tocco_dito(p: Vector2, trascina: Vector2 = Vector2.ZERO) -> void:
	var giu := InputEventScreenTouch.new()
	giu.position = p
	giu.pressed = true
	_finestra.push_input(giu, true)
	if trascina != Vector2.ZERO:
		var d := InputEventScreenDrag.new()
		d.position = p + trascina
		d.relative = trascina
		_finestra.push_input(d, true)
	var su := InputEventScreenTouch.new()
	su.position = p + trascina
	_finestra.push_input(su, true)


func _rotella(p: Vector2) -> void:
	for tasto: MouseButton in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		for giu: bool in [true, false]:
			var e := InputEventMouseButton.new()
			e.button_index = tasto
			e.pressed = giu
			e.position = p
			e.global_position = p
			_finestra.push_input(e, true)


func test_rotella_e_dito_sull_interfaccia_non_muovono_la_scena() -> void:
	for m: Vector2i in [Vector2i(390, 844), Vector2i(1280, 800)]:
		await _apri_a(m)
		var spia := Spia.new()
		_finestra.add_child(spia)
		Eventi.battuta.emit("Eccomi qui da te.", 1, 1)
		await wait_process_frames(6)
		var p: Pannello = _ui.pannello
		var punti := {"schede": p.scheda(&"casa"), "titolo": p.testata, "lista": p.scorri, "barra": _ui.barra.ora,
			"fumetto": _ui.fumetto, "lineetta": p.maniglia if not p.largo() else p.bordo}
		for nome: String in punti:
			var centro: Vector2 = (punti[nome] as Control).get_global_rect().get_center()
			spia.visti = 0
			_rotella(centro)
			assert_eq(spia.visti, 0, "%s: la rotella su %s non ingrandisce la scena" % [m, nome])
			Eventi.battuta.emit("Eccomi qui da te.", 1, 1)
			await wait_process_frames(2)
			spia.visti = 0
			spia.cosa.clear()
			_tocco_dito(centro, Vector2(0, 2))
			assert_eq(spia.visti, 0, "%s: il dito su %s non arriva alla scena %s %s" % [m, nome, centro, spia.cosa])
		spia.visti = 0
		spia.cosa.clear()
		_tocco_dito((p.scheda(&"casa") as Control).get_global_rect().get_center(), Vector2(20, 200) - p.scheda(&"casa").get_global_rect().get_center())
		assert_eq(spia.visti, 0, "%s: partito dal pannello e portato sulla scena, il dito non la gira %s" % [m, spia.cosa])
		spia.visti = 0
		_rotella(Vector2(20, 200))
		_tocco_dito(Vector2(20, 200), Vector2(40, 0))
		assert_eq(spia.visti, 4, "%s: sulla scena invece sì (due scatti, il tocco, il trascinamento)" % m)
		_finestra.queue_free()
		await wait_process_frames(2)


func _tasto(codice: Key, unicode: int = 0) -> void:
	var e := InputEventKey.new()
	e.keycode = codice
	e.physical_keycode = codice
	e.unicode = unicode
	e.pressed = true
	_finestra.push_input(e, true)


func _guida() -> Comandi:
	for n in _ui.get_children():
		if n is Comandi and not n.is_queued_for_deletion():
			return n
	return null


func test_la_guida_dei_comandi_a_tutte_le_misure() -> void:
	var tocco := Preferenze.tocco
	var testo: Variant = Preferenze.scelte.get("testo", "normale")
	for grande: String in ["normale", "molto"]:
		Preferenze.scelte.testo = grande
		for m: Vector2i in MISURE:
			Preferenze.tocco = m.x < 1000
			await _apri_a(m)
			assert_true(_ui.barra.aiuto.is_visible_in_tree(), "il «?» si vede %s" % m)
			_ui.barra.aiuto.pressed.emit()
			await wait_process_frames(6)
			var g := _guida()
			assert_not_null(g, "il «?» apre la guida %s" % m)
			assert_true(Rect2(Vector2.ZERO, m).encloses(g._carta.get_global_rect()), "la guida sta nello schermo %s %s: %s" % [m, grande, g._carta.get_global_rect()])
			_controlla("guida " + grande)
			assert_eq(g._chiudi.find_next_valid_focus(), g._chiudi as Control, "il fuoco non esce dalla guida")
			var prima_di_esc: StringName = _ui.pannello.stato
			_tasto(KEY_ESCAPE)
			await wait_process_frames(3)
			assert_null(_guida(), "Esc la chiude")
			assert_eq(_ui.pannello.stato, prima_di_esc, "Esc chiude solo la guida, non il pannello %s %s" % [m, grande])
			_finestra.queue_free()
			await wait_process_frames(2)
	Preferenze.scelte.testo = testo
	Preferenze.tocco = tocco


func test_la_guida_parla_il_linguaggio_del_dispositivo() -> void:
	var dito := str(Comandi.gesti(true, false))
	assert_true(dito.contains("due dita") and dito.contains("Tocca la nonna"))
	assert_false(dito.contains("Clic") or dito.contains("Rotella"), "col dito non si parla di mouse")
	var mouse := str(Comandi.gesti(false, true))
	assert_true(mouse.contains("Rotella") and mouse.contains("Doppio clic"))
	assert_true(str(Comandi.tasti(true)).contains("Schermo intero"))
	assert_false(str(Comandi.tasti(true)).contains("↑ ↓"), "di lato non c'è la lineetta")


func test_tasto_punto_interrogativo_e_indietro_chiudono_e_aprono() -> void:
	await _apri_a(Vector2i(1280, 800))
	_tasto(KEY_SLASH, 63)
	await wait_process_frames(3)
	assert_not_null(_guida(), "«?» apre la guida")
	_ui._da_indirizzo("impostazioni")  # il tasto Indietro del telefono o del browser passa da qui
	await wait_process_frames(3)
	assert_null(_guida(), "cambiando pagina la guida si chiude")
	assert_eq(_ui.vista(), &"impostazioni")


## Il «?» sta nella riga; solo se non c'è posto (320 punti con tutti i tasti) va sotto. Fumetto e scritta non lo coprono
func test_il_punto_interrogativo_non_copre_e_non_e_coperto() -> void:
	for m: Vector2i in [Vector2i(320, 640), Vector2i(390, 844)]:
		await _apri_a(m)
		_ui.barra.casa.visible = true  # dentro il sito c'è anche «Torna a tornil»
		_ui.barra.aggiorna()
		await wait_process_frames(2)
		var aiuto: Button = _ui.barra.aiuto
		if m.x >= 390:
			assert_eq(aiuto.get_parent(), _ui.barra._riga, "%s: tutto su una riga" % m)
		assert_false(aiuto.get_global_rect().intersects(_ui.barra.ora.get_global_rect()))
		assert_lte(_ui.barra.schermo.get_global_rect().end.x, m.x - 7.0, "%s: l'ultimo tasto non esce" % m)
		Eventi.battuta.emit("Buonasera! Si cena tardi qui, abbiamo tutto il tempo di fare le cose per bene.", 1, 2)
		Eventi.avviso.emit("Il tempo della masseria è inventato dal gioco: non è il meteo vero.")
		await wait_process_frames(8)
		var f: Rect2 = _ui.fumetto.get_global_rect()
		assert_false(f.intersects(aiuto.get_global_rect()), "%s: il fumetto non copre il «?»: %s" % [m, f])
		if m.x >= 390:  # a 320 con la frase lunga non c'è posto per tutti e due: la scritta se ne va da sola
			assert_false(f.intersects(_ui.avvisi.ingombro()), "%s: il fumetto sta fuori dalla scritta: %s / %s" % [m, f, _ui.avvisi.ingombro()])
		_finestra.queue_free()
		await wait_process_frames(2)


## Nel browser con l'accesso c'è anche «Torna a tornil»: a 320 punti la riga deve starci lo stesso
func test_la_barra_con_torna_al_sito_sta_nello_schermo() -> void:
	for m: Vector2i in [Vector2i(320, 640), Vector2i(390, 844), Vector2i(844, 390)]:
		await _apri_a(m)
		_ui.barra.casa.visible = true
		_ui.barra.aggiorna()
		await wait_process_frames(4)
		assert_lte(_ui.barra.schermo.get_global_rect().end.x, m.x - 7.0, "%s: l'ultimo tasto non esce" % m)
		_controlla("barra con casa")
		_finestra.queue_free()
		await wait_process_frames(2)


## In Casa, sul telefono in piedi, il foglio sta basso: la masseria si vede
func test_in_casa_il_foglio_sta_basso() -> void:
	await _apri_a(Vector2i(390, 844))
	_ui.pannello.metti_stato(&"ridotto", true, false)
	_ui.apri(&"casa")
	await wait_process_frames(4)
	assert_lt(_ui.pannello.size.y, 844.0 * 0.42, "basso: %s" % _ui.pannello.size.y)
	_ui.apri(&"archivio")
	await wait_process_frames(4)
	assert_gt(_ui.pannello.size.y, 844.0 * 0.65, "nel ricettario si alza: %s" % _ui.pannello.size.y)


func test_la_scritta_breve_non_copre_il_pannello() -> void:
	var lunga := "Senza rete: uso il ricettario salvato su questo dispositivo."
	await _apri_a(Vector2i(1180, 820))
	Eventi.avviso.emit(lunga)
	await wait_process_frames(4)
	assert_false(_ui.avvisi.ingombro().intersects(_ui.pannello.get_global_rect()), "di lato: sta sopra la scena %s %s" % [_ui.avvisi.ingombro(), _ui.pannello.get_global_rect()])
	_finestra.queue_free()
	await wait_process_frames(2)
	await _apri_a(Vector2i(390, 844))
	Eventi.avviso.emit(lunga)
	await wait_process_frames(4)
	var a: Rect2 = _ui.avvisi.ingombro()
	assert_false(a.intersects(_ui.barra.aiuto.get_global_rect()), "sul telefono non copre il «?»: %s" % a)
	assert_lt(a.end.y, _ui.pannello.position.y, "né il foglio")
	_finestra.queue_free()
	await wait_process_frames(2)
	await _apri_a(Vector2i(390, 844))
	_ui.pannello.metti_stato(&"pieno", true)
	Eventi.avviso.emit(lunga)
	await wait_process_frames(4)
	assert_gt(_ui.avvisi.ingombro().position.y, 600.0, "a foglio pieno va in basso, le schede restano libere")


## iPhone: a foglio pieno niente striscia vuota sopra, e la lineetta resta sotto la tacca
func test_foglio_pieno_con_la_tacca() -> void:
	await _apri_a(Vector2i(390, 844))
	var p: Pannello = _ui.pannello
	p.disponi(_ui.size, Vector4(0, 47, 0, 34))
	p.metti_stato(&"pieno", true)
	await wait_process_frames(4)
	assert_eq(p.position.y, 0.0, "il foglio arriva in cima")
	assert_gte(p.scheda(&"casa").get_global_rect().position.y, 47.0, "le schede stanno sotto la tacca")
	assert_gte(p.maniglia.get_global_rect().position.y, 47.0, "la lineetta pure")


func test_telefono_girato_e_rigirato() -> void:
	await _apri_a(Vector2i(390, 844))
	_ui.pannello.metti_stato(&"pieno", true)
	for m: Vector2i in [Vector2i(844, 390), Vector2i(390, 844), Vector2i(844, 390)]:
		_finestra.size = m
		await wait_process_frames(6)
		_controlla("girato")
		assert_eq(_finestra.disable_3d, not _ui.pannello.largo(), "%s: il 3D si ferma solo se è coperto" % m)


func test_fumetto_gira_intorno_a_cio_che_e_occupato() -> void:
	var limiti := Rect2(8, 60, 374, 340)
	var m := Vector2(240, 100)
	var occupato := Rect2(8, 60, 374, 100)
	var r := Rect2(Fumetto.posizione(limiti, m, Vector2(195, 200), Rect2(), [occupato] as Array[Rect2]), m)
	assert_false(r.intersects(occupato), "%s" % r)
	# telefono basso (390×664): né sopra né sotto c'è posto. Si copre il collo, mai la fronte né il «?»
	var bassi := Rect2(8, 58, 374, 214)
	var aiuto := Rect2(8, 60, 44, 44)
	var testa := Vector2(193.7, 135.5)
	var fumetto := Rect2(Fumetto.posizione(bassi, Vector2(322, 90), testa, Rect2(), [aiuto] as Array[Rect2], 137.0, 27.3), Vector2(322, 90))
	assert_false(fumetto.intersects(Rect2(testa.x - 26.0, 137.0, 52.0, 27.3)), "il viso vero resta libero: %s" % fumetto)
	assert_false(fumetto.intersects(aiuto), "e anche il «?»: %s" % fumetto)
	# la nonna lontana: le mani non salgono sopra la testa
	var mani := Fumetto.zona_mani(Vector2(200, 610), 195.0, 600.0)
	assert_gte(mani.position.y, 606.0)


func test_luoghi_come_nel_gioco_di_prima_e_menu_chiuso_in_se() -> void:
	var prima := Gioco.nonna
	var finta := NonnaFinta.new()
	Gioco.nonna = finta
	assert_eq(Luoghi.disponibili(), Luoghi.ORDINE, "nell'ordine di sempre, senza il tagliere")
	await _apri_a(Vector2i(390, 844))
	_ui.barra.luoghi.pressed.emit()
	await wait_process_frames(4)
	var menu: MenuLuoghi = get_tree().get_first_node_in_group(&"sopra_tutto")
	var primo: Control = menu._carta.find_next_valid_focus()
	var c := primo
	for i in Luoghi.disponibili().size() + 1:  # i posti più «La mappa»
		c = c.find_next_valid_focus()
		assert_true(menu.is_ancestor_of(c), "col Tab si resta nel menu")
	assert_eq(c, primo, "e il giro si richiude")
	Gioco.nonna = prima
	finta.free()


func test_la_mappa_dal_menu_dei_luoghi() -> void:
	var prima := Gioco.nonna
	var finta := NonnaFinta.new()
	Gioco.nonna = finta
	await _apri_a(Vector2i(390, 844))
	_ui.barra.luoghi.pressed.emit()
	await wait_process_frames(4)
	var menu: MenuLuoghi = get_tree().get_first_node_in_group(&"sopra_tutto")
	var trovati := menu.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == "La mappa")
	assert_eq(trovati.size(), 1, "c'è la voce La mappa")
	(trovati[0] as Button).pressed.emit()
	await wait_process_frames(4)
	assert_eq(_ui._vista, &"mappa", "apre la pianta")
	Gioco.nonna = prima
	finta.free()


func test_telefono_girato_in_cucina_senza_schede() -> void:
	await _apri_a(Vector2i(844, 390))
	var schede: Control = _ui.pannello.scheda(&"casa").get_parent().get_parent().get_parent()
	_ui.pannello.segna_scheda(&"cucina")
	assert_false(schede.visible, "in cucina il passo ha tutto il posto")
	_ui.pannello.segna_scheda(&"archivio")
	assert_true(schede.visible, "fuori dalla cucina tornano")
	_ui.pannello.segna_scheda(&"casa")


## Sul telefono in piedi il foglio della cucina è del passo: le schede tornano a foglio chiuso e fuori dalla cucina
func test_telefono_in_piedi_in_cucina_senza_schede() -> void:
	await _apri_a(Vector2i(390, 844))
	var p: Pannello = _ui.pannello
	var riga: Control = p.scheda(&"casa").get_parent().get_parent().get_parent()
	p.segna_scheda(&"cucina")
	assert_false(riga.visible, "cucinando, il posto va a timer e ingredienti")
	p.metti_stato(&"linea", true, false)
	assert_true(riga.visible, "a foglio chiuso ci sono le schede")
	p.metti_stato(&"ridotto", true, false)
	assert_false(riga.visible)
	p.segna_scheda(&"casa")
	assert_true(riga.visible, "fuori dalla cucina tornano")
	await _apri_a(Vector2i(1180, 820))
	_ui.pannello.segna_scheda(&"cucina")
	assert_true((_ui.pannello.scheda(&"casa").get_parent().get_parent().get_parent() as Control).visible, "nella colonna c'è posto")
	_ui.pannello.segna_scheda(&"casa")


func test_impostazioni_ha_come_si_gioca_anche_col_dito() -> void:
	await _apri_a(Vector2i(390, 844))
	var tocco := Preferenze.tocco
	Preferenze.tocco = true
	_ui.apri(&"impostazioni")
	await wait_process_frames(4)
	var trovati := _ui.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == "Come si gioca")
	assert_eq(trovati.size(), 1, "il tasto c'è anche sul telefono")
	Preferenze.tocco = tocco


# --- il piatto disegnato delle schede senza foto

func _ricette_complete() -> Array:
	return JSON.parse_string(FileAccess.get_file_as_string("res://prove/dati/ricettario.json")).ricette


func test_ogni_ricetta_ha_il_suo_disegno() -> void:
	var viste := {}
	for r: Dictionary in _ricette_complete():
		var cose := DisegnoCose.di(r)
		var firma := "%s %s" % [DisegnoPiatto.genere(r), cose]
		# le pittule sono solo farina e acqua: le riconosce il cesto di palline fritte
		assert_true(not cose.is_empty() or DisegnoPiatto.genere(r) == &"fritto", "%s: senza ingredienti da disegnare" % r.slug)
		assert_false(viste.has(firma), "%s si disegna come %s: %s" % [r.slug, viste.get(firma, ""), firma])
		viste[firma] = r.slug


func test_il_disegno_viene_dagli_ingredienti_e_dal_nome() -> void:
	var per_slug := {}
	for r: Dictionary in _ricette_complete():
		per_slug[r.slug] = r
	assert_eq(DisegnoPiatto.genere(per_slug["frisa"]), &"frisa")
	assert_eq(DisegnoPiatto.genere(per_slug["fave-e-cicorie"]), &"pure")
	assert_eq(DisegnoCose.di(per_slug["fave-e-cicorie"]).slice(0, 2), [&"fave", &"verdura"] as Array[StringName])
	assert_false(DisegnoCose.di(per_slug["sagne-ncannulate"]).has(&"olive"), "l'olio d'oliva non è un'oliva")
	for caso: Array in [["Pignata di piselli secchi con pane fritto", &"zuppa", &"piselli"], ["Frittata di zucchine", &"frittata", &"zucchina"],
			["Cozze arraganate", &"teglia", &"cozze"], ["Polpo alla pignata", &"zuppa", &"polpo"], ["Alici marinate", &"pesce", &"pesce"],
			["Orecchiette alle cime di rapa", &"pasta", &"verdura"], ["Peperonata", &"verdura", &"peperone"], ["Marmellata di fichi", &"conserva", &"fico"],
			["Conserva di peperoncini", &"conserva", &"peperoncino"], ["Zeppole di san Giuseppe", &"dolce", &""], ["Pitta di patate", &"pitta", &"patata"]]:
		var r := {"titolo": caso[0]}
		assert_eq(DisegnoPiatto.genere(r), caso[1], caso[0])
		if caso[2] != &"":
			assert_true(DisegnoCose.di(r).has(caso[2]), "%s: %s" % [caso[0], DisegnoCose.di(r)])
	assert_false(DisegnoCose.di({"titolo": "Gnocchi"}).has(&"noce"), "«gnocchi» non sono noci")


## Ogni ingrediente conosciuto e ogni forma di piatto si disegnano senza maglie rotte, anche nella misura più piccola
func test_la_maglia_del_disegno_e_sana() -> void:
	var titoli: Array[String] = ["Frisa", "Marmellata", "Frittata", "Pasticciotto", "Purceddhruzzi", "Cartellate", "Mustaccioli",
		"Zeppole", "Cotognata", "Torta", "Pitta", "Puccia", "Pittule", "Fave e cicorie", "Zuppa", "Ciceri e tria", "Orecchiette",
		"Gnocchi", "Sagne", "Teglia al forno", "Alici", "Cozze", "Polpo", "Seppie", "Gamberi", "Piatto"]
	for voce: Array in DisegnoCose.PAROLE:
		titoli.append(str(voce[1][0]))
	for titolo in titoli:
		for misura: Vector2 in [Vector2(116, 92), Vector2(356, 235)]:
			var d := DisegnoPiatto.new()
			var bordo := PackedVector2Array([Vector2.ZERO, Vector2(misura.x, 0), misura, Vector2(0, misura.y)])
			d.componi(misura, bordo, {"titolo": titolo, "slug": titolo}, [])
			assert_eq(d.facce.size() % 3, 0, titolo)
			assert_eq(d.punti.size(), d.tinte.size(), titolo)
			var massimo := 0
			var finiti := true
			for i in d.facce:
				massimo = maxi(massimo, i)
			for p in d.punti:
				finiti = finiti and p.is_finite()
			assert_lt(massimo, d.punti.size(), titolo)
			assert_true(finiti, "%s: punti non finiti" % titolo)


func test_l_invito_alla_voce_non_finisce_sotto_il_menu_dei_luoghi() -> void:
	var prima := Gioco.nonna
	var finta := NonnaFinta.new()
	Gioco.nonna = finta
	await _apri_a(Vector2i(390, 844))
	var invito := InvitoVoce.new()
	_ui._scena.add_child(invito)
	_ui.barra.luoghi.pressed.emit()
	await wait_process_frames(4)
	assert_false(invito.visible, "col menu aperto l'invito aspetta")
	(get_tree().get_first_node_in_group(&"sopra_tutto") as MenuLuoghi).chiudi()
	await wait_process_frames(2)
	assert_true(invito.visible, "chiuso il menu si rivede")
	Gioco.nonna = prima
	finta.free()


func test_la_barra_scrive_il_vento_da_600_e_il_brano_che_suona() -> void:
	var musica: Dictionary = Suoni.canali.musica.duplicate()
	for m: Vector2i in [Vector2i(390, 844), Vector2i(600, 900), Vector2i(844, 390), Vector2i(1280, 800)]:
		await _apri_a(m)
		_ui.barra.casa.visible = true
		Suoni.canali.musica.on = true
		Suoni.musica.corrente = "calabrese"
		_ui.barra.aggiorna()
		await wait_process_frames(4)
		var audio: Button = _ui.barra.audio
		assert_eq(_ui.barra.ora.text.contains(Ambiente.vento_nome), m.x >= 600, "%s: vento «%s»" % [m, _ui.barra.ora.text])
		assert_string_contains(audio.accessibility_name, "Tarantella calabrese")
		if m.x >= 800:
			assert_string_contains(audio.text, "Tarantella", "%s" % m)
		assert_lte(_ui.barra.schermo.get_global_rect().end.x, m.x - 7.0, "%s: l'ultimo tasto non esce" % m)
		_controlla("barra col brano")
		Suoni.canali.musica.on = false
		Suoni.musica.corrente = ""
		_ui.barra.aggiorna()
		await wait_process_frames(2)
		assert_false(audio.text.contains("Tarantella"), "spenta la musica il titolo se ne va")
		_finestra.queue_free()
		await wait_process_frames(2)
	Suoni.canali.musica = musica


func test_il_testo_della_ricetta_si_copia_tutto() -> void:
	var r: Dictionary = _ricette_complete().filter(func(x: Dictionary) -> bool: return x.slug == "frisa")[0]
	var testo := ParteRicetta.testo_da_copiare(r, int(r.porzioni) * 3)
	assert_string_contains(testo, str(r.titolo))
	assert_string_contains(testo, "Per %d persone" % (int(r.porzioni) * 3))
	assert_string_contains(testo, "Pomodorini: 900 g")
	assert_string_contains(testo, "1. " + str(r.passi[0].testo))
	assert_false(testo.contains(str(r.fonti[0].titolo)), "le fonti restano nei dati, non si incollano")
	assert_false(testo.contains("verific"), "le note di lavoro non si incollano")
	assert_false(testo.contains("<null>"))


## Con le ricette vere le categorie sono tante: la riga si trascina col dito (anche partendo da una di loro) e gira con Maiusc e rotella
func test_riga_delle_categorie_con_i_dati_veri() -> void:
	var prima := {"ricette": Ricettario.ricette, "categorie": Ricettario.categorie}
	var tocco := Preferenze.tocco
	var testo: Variant = Preferenze.scelte.get("testo", "normale")
	Ricettario.usa(JSON.parse_string(FileAccess.get_file_as_string("res://prove/dati/ricettario.json")))
	Preferenze.tocco = true
	Preferenze.scelte.testo = "molto"
	await _apri_a(Vector2i(390, 844))
	_ui.apri(&"archivio")
	_ui.pannello.metti_stato(&"pieno", true, false)
	await wait_process_frames(6)
	_controlla("archivio con le categorie vere")
	var riga: Scorri = null
	for s: Node in _ui.find_children("*", "ScrollContainer", true, false):
		if s is Scorri and (s as Scorri).orizzontale and (s as Scorri).is_visible_in_tree():
			riga = s
	assert_not_null(riga, "la riga delle categorie")
	if riga:
		assert_gt((riga.get_child(0) as Control).size.x, riga.size.x, "le categorie non ci stanno tutte")
		var r := riga.get_global_rect()
		await _trascina(Vector2(r.end.x - 30.0, r.get_center().y), Vector2(r.position.x + 30.0, r.get_center().y))
		assert_gt(riga.scroll_horizontal, 0, "col dito la riga scorre")
		riga._ferma()
		riga.scroll_horizontal = 0
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_WHEEL_DOWN
		e.pressed = true
		e.shift_pressed = true
		e.position = r.get_center()
		e.global_position = e.position
		_finestra.push_input(e, true)
		await wait_process_frames(2)
		assert_gt(riga.scroll_horizontal, 0, "con Maiusc e rotella la riga scorre")
	Preferenze.tocco = tocco
	Preferenze.scelte.testo = testo
	Ricettario.usa(prima)


func _rotella_giu(dove: Vector2) -> void:
	for giu: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_WHEEL_DOWN
		e.pressed = giu
		e.position = dove
		e.global_position = dove
		e.factor = 1.0
		_finestra.push_input(e, true)


func test_al_computer_la_rotella_sulle_categorie_fa_scendere_la_lista() -> void:
	var tocco := Preferenze.tocco
	Preferenze.tocco = false
	var categorie: Array = []
	for r: Dictionary in _ricette:
		if not categorie.any(func(c: Dictionary) -> bool: return c.slug == r.categoria):
			categorie.append({"slug": r.categoria, "nome": String(r.categoria).capitalize()})
	Ricettario.categorie = categorie
	await _apri_a(Vector2i(1280, 640))
	_ui.apri(&"archivio")
	await wait_process_frames(8)
	var lista: ScrollContainer = _ui.pannello.scorri
	# a filtri chiusi: anche loro sono righe di lato
	var righe := _tutti(lista, []).filter(func(c: Control) -> bool: return c is Scorri and c.orizzontale and c.is_visible_in_tree())
	assert_eq(righe.size(), 1, "la riga delle categorie")
	var riga: Scorri = righe[0]
	var r := riga.get_global_rect()
	_rotella_giu(r.get_center())
	await wait_process_frames(2)
	assert_gt(lista.scroll_vertical, 0, "la lista scende anche col puntatore sulle categorie")
	assert_eq(riga.scroll_horizontal, 0, "la riga resta dov'è")
	lista.scroll_vertical = 0
	riga.scroll_horizontal = 0
	await wait_process_frames(2)
	r = riga.get_global_rect()
	await _trascina(Vector2(r.end.x - 30.0, r.get_center().y), Vector2(r.position.x + 30.0, r.get_center().y))
	assert_gt(riga.scroll_horizontal, 0, "col mouse la riga si trascina")
	assert_eq(str(Ricettario.filtri.categoria), "", "trascinando non si sceglie una categoria")
	riga._ferma()
	Preferenze.tocco = tocco
	Ricettario.categorie = []


func test_la_rotella_non_chiude_il_menu_dei_luoghi() -> void:
	var prima := Gioco.nonna
	var finta := NonnaFinta.new()
	Gioco.nonna = finta
	await _apri_a(Vector2i(1280, 800))
	_ui.barra.luoghi.pressed.emit()
	await wait_process_frames(4)
	var menu: MenuLuoghi = get_tree().get_first_node_in_group(&"sopra_tutto")
	_rotella_giu(menu._carta.get_global_rect().get_center())
	await wait_process_frames(2)
	assert_true(get_tree().has_group(&"sopra_tutto"), "il menu resta aperto")
	if is_instance_valid(menu):
		menu.chiudi()
	await wait_process_frames(2)
	Gioco.nonna = prima
	finta.free()


## Collaudo G3: nei giorni di festa, sul telefono basso, «Nonna, cosa preparo?» si vede senza scorrere
func test_nei_giorni_di_festa_cosa_preparo_resta_in_vista() -> void:
	var prima := {"data": Ambiente.data, "fermo": Ambiente.fermo}
	Ambiente.fermo = true
	Ambiente.data = {"year": 2026, "month": 12, "day": 24, "weekday": 4}
	for r: Dictionary in _ricette:
		CucinaSalvata.togli(str(r.slug))
	await _apri_a(Vector2i(390, 664))
	_ui.nodo_vista().mostra("")
	await wait_process_frames(4)
	assert_false(Calendario.festa(Ambiente.data, _ricette).is_empty(), "è festa")
	var tasti: Array = _ui.nodo_vista().find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == "Nonna, cosa preparo?")
	assert_eq(tasti.size(), 1)
	var lista: Rect2 = _ui.pannello.scorri.get_global_rect()
	assert_true(lista.encloses((tasti[0] as Control).get_global_rect()), "%s dentro %s" % [(tasti[0] as Control).get_global_rect(), lista])
	Ambiente.data = prima.data
	Ambiente.fermo = prima.fermo


## Collaudo M3: il saluto non segue la nonna in un altro luogo, né resta lì se lei non va avanti
func test_il_saluto_se_ne_va_cambiando_luogo_e_da_solo() -> void:
	var di_prima := Gioco.nonna
	var nonna := Nonna.new()
	Gioco.nonna = nonna
	var cammino: RefCounted = nonna.get(&"_cammino")
	cammino.luogo = &"pozzo"
	await _apri_a(Vector2i(390, 844))
	var f: Fumetto = _ui.fumetto
	Eventi.battuta.emit("Buongiorno!", 1, 3)
	await wait_process_frames(3)
	assert_true(f.attivo())
	cammino.luogo = &"orto"
	await wait_process_frames(3)
	assert_false(f.attivo(), "andata all'orto il saluto del pozzo non resta")
	Eventi.battuta.emit("Il caffè è sul fuoco.", 2, 3)
	assert_false(f.attivo(), "né torna con la pagina dopo")
	Eventi.battuta.emit("Ecco l'orto.", 1, 1)
	await wait_process_frames(3)
	assert_true(f.attivo(), "ciò che dice sul posto si legge")
	# con le mani occupate la meta aspetta: la frase detta intanto vale già per là
	cammino.voluto = {"luogo": &"forno", "atto": &"oven"}
	Eventi.battuta.emit("Al forno!", 1, 1)
	cammino.voluto = {}
	cammino.luogo = &"forno"
	await wait_process_frames(3)
	assert_true(f.attivo(), "partendo la frase resta")
	# pagina mai chiusa (il gioco rallentato): scade sull'orologio vero
	Eventi.battuta.emit("Buongiorno!", 1, 3)
	var manca := f._scade - Time.get_ticks_msec()
	assert_between(manca, 8000, 12000, "il tempo di leggerla e il silenzio")
	f._scade = Time.get_ticks_msec() - 1
	await wait_process_frames(3)
	assert_false(f.attivo(), "scaduta se ne va")
	Gioco.nonna = di_prima
	nonna.free()


## Collaudo M4: foglio tirato su e poi «Cuciniamola»: scende a metà e la cucina si vede
func test_cucinando_il_foglio_non_resta_a_tutto_schermo() -> void:
	await _apri_a(Vector2i(390, 844))
	_ui.apri(&"ricetta", str(_ricette[0].slug))
	_ui.pannello.metti_stato(&"pieno", true)
	await wait_process_frames(3)
	_ui.apri(&"cucina", str(_ricette[0].slug))
	await wait_process_frames(6)
	assert_eq(_ui.pannello.stato, &"ridotto")
	assert_false(_finestra.disable_3d, "la scena si ridisegna")
	_ui.pannello.metti_stato(&"pieno", true)
	_ui.pannello.segna_scheda(&"cucina")
	assert_eq(_ui.pannello.stato, &"pieno", "cucinando lo si può ancora aprire tutto")
	CucinaSalvata.togli(str(_ricette[0].slug))


## Collaudo M2: sul tablet in piedi il foglio sta in basso e lascia più di metà schermo alla scena; girato, è di lato
func test_tablet_in_piedi_col_foglio_in_basso() -> void:
	for m: Vector2i in [Vector2i(820, 1180), Vector2i(1024, 1366), Vector2i(744, 1133)]:
		await _apri_a(m)
		var p: Pannello = _ui.pannello
		assert_false(p.largo(), "%s: foglio" % m)
		assert_eq(p.size.x, float(m.x), "%s: largo quanto lo schermo" % m)
		assert_between(p.position.y / m.y, 0.55, 0.62, "%s: la scena ha più di metà" % m)
		assert_lte(p.contenuto.size.x, Pannello.DENTRO_TABLET, "%s: righe non tirate" % m)
		_controlla("tablet in piedi")
		_finestra.queue_free()
		await wait_process_frames(2)
	for m: Vector2i in [Vector2i(1180, 820), Vector2i(1280, 800), Vector2i(844, 390)]:
		assert_true(Misure.colonna(Vector2(m)), "%s: di lato" % m)


## Ricettario, ricetta e quaderno si leggono: sul telefono il foglio a metà sale, a casa torna giù
func test_le_pagine_da_leggere_hanno_piu_foglio() -> void:
	await _apri_a(Vector2i(390, 844))
	var p: Pannello = _ui.pannello
	for vista: StringName in Pannello.PAGINE_DA_LEGGERE:
		_ui.apri(vista, str(_ricette[0].slug) if vista == &"ricetta" else "")
		await wait_process_frames(6)
		assert_eq(p.stato, &"ridotto", vista)
		assert_almost_eq(p.size.y, roundf(844 * Pannello.QUOTA_LETTURA), 1.0, str(vista))
	_ui.apri(&"casa")
	await wait_process_frames(6)
	assert_between(p.size.y, Pannello.MINIMO_CASA, 290.0, "a casa la scena torna grande")
	var cosa: Array = p.contenuto.find_children("*", "Button", true, false).filter(
		func(b: Button) -> bool: return b.text == "Nonna, cosa preparo?")
	assert_eq(cosa.size(), 1)
	assert_lte((cosa[0] as Button).get_global_rect().end.y, p.get_global_rect().end.y, "il tasto si vede intero")


## «Nonna, cosa preparo?» si usa anche senza scrivere: un tocco su un'idea la chiede
func test_le_idee_di_proponi_si_toccano() -> void:
	load("res://ui/viste/proponi.gd").set(&"_ultima", {})
	await _apri_a(Vector2i(390, 844))
	_ui.apri(&"proponi")
	await wait_process_frames(6)
	var idee: Array = _ui.pannello.contenuto.find_children("*", "Button", true, false).filter(
		func(b: Button) -> bool: return b.theme_type_variation == &"Chip")
	assert_eq(idee.size(), 5)
	for b: Button in idee:
		assert_gte(b.size.y, 44.0, b.text)
	(idee[1] as Button).pressed.emit()
	await wait_process_frames(3)
	var campo: LineEdit = _ui.pannello.contenuto.find_children("*", "LineEdit", true, false)[0]
	assert_eq(campo.text, "Un dolce")
	assert_false((idee[1] as Button).is_visible_in_tree(), "con le proposte in arrivo le idee lasciano posto")


## I cinque tasti minori della scheda stanno in una riga, col dito da 44 punti: su due righe spingevano giù gli ingredienti
func test_scheda_tasti_minori_in_una_riga() -> void:
	for m: Vector2i in [Vector2i(320, 640), Vector2i(390, 844)]:
		await _apri_a(m)
		_ui.apri(&"ricetta", str(_ricette[0].slug))
		_ui.pannello.metti_stato(&"pieno", true)
		await wait_process_frames(4)
		var tasti: Array = _ui.nodo_vista().find_children("*", "Button", true, false).filter(
			func(b: Button) -> bool: return b.theme_type_variation == &"Tessera")
		assert_eq(tasti.size(), 5)
		for b: Button in tasti:
			assert_eq(b.global_position.y, (tasti[0] as Button).global_position.y, "una riga sola a %s: %s" % [m, b.accessibility_name])
			assert_gte(b.size.x, 44.0, b.accessibility_name)
			assert_gte(b.size.y, 44.0, b.accessibility_name)
			assert_ne(b.accessibility_name, "", "ha un nome per chi non vede la figura")


## I filtri stanno in cinque righe basse e il tasto in fondo dice quante ricette restano: aperti, prima, non si vedeva
func test_filtri_dicono_quante_restano() -> void:
	await _apri_a(Vector2i(390, 844))
	Ricettario.filtri = Ricerca.filtri_vuoti()
	Ricettario.filtri_aperti = true
	_ui.apri(&"archivio")
	_ui.pannello.metti_stato(&"pieno", true)
	await wait_process_frames(4)
	var vista: Node = _ui.nodo_vista()
	var riquadro: Control = vista._pannello_filtri
	assert_lt(riquadro.size.y, 480.0, "con la ricerca e le categorie stanno in uno schermo di telefono")
	assert_eq(vista._mostra_tasto.text, "Mostra %d ricette" % _ricette.size())
	vista._mostra_tasto.pressed.emit()
	assert_false(riquadro.visible, "il tasto li chiude")
	assert_false(Ricettario.filtri_aperti)


## Telefono basso: «Leggimi» e «Fammi vedere» stanno nella testa del passo, interi senza scorrere
func test_aiuti_del_passo_interi_sul_telefono_basso() -> void:
	for m: Vector2i in [Vector2i(390, 664), Vector2i(320, 568), Vector2i(390, 844)]:
		await _apri_a(m)
		_ui.apri(&"cucina", str(_ricette[0].slug))
		await wait_process_frames(10)
		var zona: Rect2 = _ui.pannello.scorri.get_global_rect()
		var trovati := 0
		for b: Button in _ui.pannello.find_children("*", "Button", true, false):
			var nome := b.accessibility_name if b.accessibility_name != "" else b.text
			if nome == "Leggimi il passo" or nome.begins_with("Fammi vedere"):
				trovati += 1
				if m.y < 720:
					assert_true(zona.encloses(b.get_global_rect()), "%s: %s intero: %s in %s" % [m, nome, b.get_global_rect(), zona])
		var con_voce := not VoceNonna.cerca(str(_ricette[0].passi[0].testo), str(_ricette[0].slug)).is_empty()
		assert_eq(trovati, 2 if con_voce else 1, "%s: una volta sola, «Leggimi» solo se c'è la registrazione" % m)
		_finestra.queue_free()
		await wait_process_frames(2)


## La mappa sul telefono si apre tutta; scoperta la scena o cambiata pagina, il foglio torna com'era
func test_la_mappa_si_apre_alta() -> void:
	await _apri_a(Vector2i(390, 664))
	_ui.apri(&"mappa")
	await wait_process_frames(6)
	assert_eq(_ui.pannello.stato, &"pieno", "aperta tutta")
	_ui.apri(&"casa")
	await wait_process_frames(6)
	assert_eq(_ui.pannello.stato, &"ridotto", "a casa torna basso")


## Fuori elenco e senza cibi che si possano disegnare, in tavola si porta la foto e non un disco di sugo
func test_in_tavola_la_foto_se_non_c_e_il_piatto() -> void:
	var portata: GDScript = load("res://cucina/portata.gd")
	assert_false(portata.call(&"ha_il_suo_piatto", {"titolo": "Puddhiche cu l'oe", "categoria": "pane", "ingredienti": [{"nome": "farina"}]}))
	assert_false(portata.call(&"ha_il_suo_piatto", {"titolo": "Torta di mele", "categoria": "dolci", "ingredienti": [{"nome": "mele"}]}))
	assert_true(portata.call(&"ha_il_suo_piatto", {"titolo": "Ciceri e tria", "ingredienti": []}))
	assert_true(portata.call(&"ha_il_suo_piatto", {"titolo": "Polpette di carne al sugo"}))
	# giro 12: piatti che erano minestre di ceci, sughi senza pesce o dischi rossi
	for titolo: String in ["Pesce lesso", "Zuppa inglese", "Zuppa di pesce alla gallipolina", "Gnocchetti ai ricci di mare",
			"Orecchiette con il polpo", "Riso con le fave fresche", "Pappardelle col sugo di coniglio", "Vitello tonnato", "Frittata di spinaci"]:
		assert_false(portata.call(&"ha_il_suo_piatto", {"titolo": titolo, "ingredienti": [{"nome": "cipolla"}]}), titolo)


## Dentro il sito, sul telefono, in alto a destra c'è la ✕ del Portale: lì sotto non deve finire nessun tasto del gioco
func test_posto_per_la_croce_del_sito() -> void:
	Avvio._letti["immersa"] = "1"
	for m: Vector2i in [Vector2i(390, 664), Vector2i(360, 640), Vector2i(320, 568), Vector2i(844, 390)]:
		await _apri_a(m)
		var croce := Rect2(m.x - 52, 8, 44, 44)
		for stato: StringName in [&"ridotto", &"pieno"]:
			_ui.pannello.metti_stato(stato, true)
			await wait_process_frames(6)
			for b: Node in _ui.find_children("*", "BaseButton", true, false):
				if b.is_visible_in_tree():
					assert_false(b.get_global_rect().intersects(croce), "%s %s: %s sotto la croce, %s" % [m, stato, b.accessibility_name if b.accessibility_name else b.name, b.get_global_rect()])
		_ui.comandi()
		await wait_process_frames(6)
		for guida: Node in get_tree().get_nodes_in_group(&"sopra_tutto"):
			for b: Node in guida.find_children("*", "BaseButton", true, false):
				if b.is_visible_in_tree():
					assert_false(b.get_global_rect().intersects(croce), "%s guida: %s" % [m, b.get_global_rect()])
			guida.queue_free()
		await wait_process_frames(2)
	Avvio._letti.erase("immersa")


## Giro 15: col testo molto grande «In tavola» si apre tutta (il piatto era una striscia), poi torna a metà
func test_in_tavola_col_testo_molto_grande() -> void:
	var prima: Variant = Preferenze.scelte.get("testo", "normale")
	Preferenze.scelte.testo = "molto"
	await _apri_a(Vector2i(390, 664))
	_ui.apri(&"fine", "")  # senza ricetta: il piatto in 3D qui, fuori da un riquadro, darebbe solo un avviso del motore
	await wait_process_frames(5)
	assert_eq(_ui.pannello.stato, &"pieno")
	_ui.apri(&"casa")
	await wait_process_frames(5)
	assert_eq(_ui.pannello.stato, &"ridotto")
	Preferenze.scelte.testo = prima
