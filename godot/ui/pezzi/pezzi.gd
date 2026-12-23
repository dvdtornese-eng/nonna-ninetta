class_name Pezzi
extends RefCounted
## I mattoni dell'interfaccia: chi scrive una vista usa questi e non sceglie mai un colore o un carattere.
## L'aspetto sta tutto in res://ui/tema.tres, nelle varianti elencate qui (theme_type_variation).

const BERSAGLIO := 44.0  ## lato minimo di ciò che si tocca, in punti

## Varianti di testo: Titolo, Sottotitolo, Testo, Muto, Mano (scritto a mano), Piccolo, Numero, Forte
static func testo(contenuto: String, variante: StringName = &"Testo") -> Label:
	var l := Label.new()
	l.text = contenuto
	l.theme_type_variation = variante
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


static func titolo(contenuto: String) -> Label:
	return testo(contenuto, &"Titolo")


## Varianti di bottone: Pieno (l'azione principale, una per vista), Velato, Link, Chip, Icona
static func bottone(contenuto: String, azione: Callable, variante: StringName = &"Velato", icona: StringName = &"") -> Button:
	var b := Button.new()
	b.text = contenuto
	b.theme_type_variation = variante
	b.custom_minimum_size = Vector2(BERSAGLIO, BERSAGLIO)
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.mouse_filter = Control.MOUSE_FILTER_PASS  # il dito che parte da un tasto può ancora far scorrere la lista
	if variante == &"Link":
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN  # un collegamento è largo quanto le sue parole
	if icona != &"":
		b.icon = Pezzi.icona(icona)
		b.expand_icon = false
	b.pressed.connect(func() -> void:
		Suoni.effetto(&"tocco")
		azione.call())
	Moto.tasto(b)
	return b


## Un bottone largo quanto lo spazio che ha, con il testo che va a capo invece di uscire
static func largo(b: Button) -> Button:
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return b


## Solo un'icona (44×44) con il nome per il lettore di schermo e il suggerimento
static func bottone_icona(icona_nome: StringName, nome: String, azione: Callable, variante: StringName = &"Icona") -> Button:
	var b := bottone("", azione, variante, icona_nome)
	b.tooltip_text = nome
	b.accessibility_name = nome
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return b


## Una scelta accesa o spenta (filtri, preferita, salva)
static func chip(contenuto: String, acceso: bool, azione: Callable, icona: StringName = &"") -> Button:
	var b := bottone(contenuto, func() -> void: pass, &"Chip", icona)
	b.toggle_mode = true
	b.set_pressed_no_signal(acceso)
	b.toggled.connect(azione)
	return b


## Un'icona di res://ui/icone/<nome>.svg, presa dall'atlante (di fila non costa una chiamata di disegno a testa)
static func icona(nome: StringName) -> Texture2D:
	return Atlante.icona(nome)


## L'icona come figura ferma (per titoli e righe di dati)
static func figura(nome: StringName, lato: float = 20.0, colore: Color = Color("62523a")) -> TextureRect:
	var r := TextureRect.new()
	r.texture = icona(nome)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2(lato, lato)
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.modulate = colore
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## Un riquadro con dentro una colonna. Varianti: Riquadro, Carta (la scheda di ricetta), Avviso, Festa. Si riempie `colonna(riquadro)`
static func riquadro(variante: StringName = &"Riquadro") -> PanelContainer:
	var p := PanelContainer.new()
	p.theme_type_variation = variante
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	var c := VBoxContainer.new()
	c.name = "Colonna"
	c.add_theme_constant_override(&"separation", 10)
	p.add_child(c)
	return p


static func colonna(dentro: PanelContainer) -> VBoxContainer:
	return dentro.get_node(^"Colonna")


## Una riga che va a capo da sola (chip, bottoni)
static func riga(figli: Array[Control] = []) -> HFlowContainer:
	var r := HFlowContainer.new()
	r.add_theme_constant_override(&"h_separation", 8)
	r.add_theme_constant_override(&"v_separation", 8)
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for f in figli:
		r.add_child(f)
	return r


## Carte in colonne uguali: 2 nel telefono, 3 o 4 quando il pannello è largo (si misura da sé)
static func griglia(figli: Array[Control] = [], minima: float = 140.0) -> Griglia:
	var g := Griglia.new()
	g.larghezza_minima = minima
	for f in figli:
		g.add_child(f)
	return g


## Il titolo di una sezione: scritta a mano in terracotta con un filo che la accompagna
static func sezione(contenuto: String) -> Control:
	var r := HBoxContainer.new()
	r.add_theme_constant_override(&"separation", 10)
	var l := testo(contenuto, &"Sottotitolo")
	l.size_flags_horizontal = Control.SIZE_FILL
	l.size_flags_stretch_ratio = 1.0
	l.autowrap_mode = TextServer.AUTOWRAP_OFF if contenuto.length() < 22 else TextServer.AUTOWRAP_WORD_SMART
	if l.autowrap_mode != TextServer.AUTOWRAP_OFF:
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(l)
	var filo := Fregio.new()
	filo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(filo)
	return r


## Il filo con il rombo di maiolica
static func fregio() -> Control:
	return Fregio.new()


## Una targhetta ferma («Tradizionale», «Da verificare»)
static func etichetta(contenuto: String) -> PanelContainer:
	var p := PanelContainer.new()
	p.theme_type_variation = &"Etichetta"
	var l := Label.new()
	l.text = contenuto
	l.theme_type_variation = &"Piccolo"
	p.add_child(l)
	return p


## Un campo di testo con la sua etichetta letta anche dal lettore di schermo
static func campo(segnaposto: String, valore: String = "", cambia: Callable = Callable()) -> LineEdit:
	var c := LineEdit.new()
	c.placeholder_text = segnaposto
	c.accessibility_name = segnaposto
	c.text = valore
	c.custom_minimum_size.y = 48
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_PASS
	if cambia.is_valid():
		c.text_changed.connect(cambia)
	return c


## Acceso o spento; `azione` riceve il nuovo valore
static func interruttore(nome: String, acceso: bool, azione: Callable) -> Interruttore:
	var i := Interruttore.new()
	i.accessibility_name = nome
	i.tooltip_text = nome
	i.set_pressed_no_signal(acceso)
	i.toggled.connect(func(si: bool) -> void:
		Suoni.effetto(&"tocco")
		azione.call(si))
	return i


## Un cursore da 0 a 1; `cambia` riceve il valore
static func cursore(nome: String, valore: float, cambia: Callable, minimo: float = 0.0, massimo: float = 1.0, passo: float = 0.05) -> HSlider:
	var s := HSlider.new()
	s.min_value = minimo
	s.max_value = massimo
	s.step = passo
	s.value = valore
	s.accessibility_name = nome
	s.custom_minimum_size = Vector2(120, BERSAGLIO)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.focus_mode = Control.FOCUS_ALL
	s.scrollable = false  # la rotella scorre la pagina, non cambia il volume
	# il cursore del motore non disegna l'anello del fuoco: senza, da tastiera non si capisce dove si è
	s.draw.connect(func() -> void:
		if s.has_focus(true):
			s.draw_style_box(s.get_theme_stylebox(&"focus"), Rect2(Vector2.ZERO, s.size)))
	s.focus_entered.connect(s.queue_redraw)
	s.focus_exited.connect(s.queue_redraw)
	s.value_changed.connect(cambia)
	return s


## Una domanda con due risposte, sopra tutto. `azione` parte solo se si conferma
static func conferma(domanda: String, si: String, azione: Callable, no: String = "Annulla") -> Conferma:
	var c := Conferma.new()
	c.prepara(domanda, si, azione, no)
	if Gioco.interfaccia:
		Gioco.interfaccia.add_child(c)
	return c


## Il tasto che apre leggi.html: il ricettario in una pagina semplice (con lo slug, quella ricetta)
static func versione_da_leggere(slug: String = "") -> Button:
	return bottone("Versione da leggere", func() -> void: apri_da_leggere(slug), &"Velato", &"libro")


static func apri_da_leggere(slug: String = "") -> void:
	var coda := "leggi.html" + ("#" + slug if slug != "" else "")
	if not OS.has_feature("web"):
		OS.shell_open(Rete.gioco("godot/" + coda))
		return
	# accanto al gioco; il ponte apre solo indirizzi interi
	var qui := str(JavaScriptBridge.get_interface("location").href).get_slice("#", 0).get_slice("?", 0)
	Ponte.apri(qui.left(qui.rfind("/") + 1) + coda)


## La scheda di una ricetta in una lista: foto, titolo, categoria, tempo. La disegna res://ui/pezzi/scheda_ricetta.tscn
static func scheda_ricetta(r: Dictionary, apri: Callable) -> Control:
	const SCENA := "res://ui/pezzi/scheda_ricetta.tscn"
	if ResourceLoader.exists(SCENA):
		var s: Control = (load(SCENA) as PackedScene).instantiate()
		s.call(&"riempi", r, apri)
		return s
	return bottone(str(r.titolo), apri)


## «2 h 45», «35 min» (come fmtT di gioco.js)
static func durata(minuti: int) -> String:
	if minuti <= 0:
		return ""
	if minuti < 60:
		return "%d min" % minuti
	var resto := minuti % 60
	return "%d h%s" % [minuti / 60, " %d" % resto if resto > 0 else ""]
