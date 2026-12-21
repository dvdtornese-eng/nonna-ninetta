class_name Pezzi
extends RefCounted
## I mattoni dell'interfaccia: chi scrive una vista usa questi e non sceglie mai un colore o un carattere.
## L'aspetto sta tutto in res://ui/tema.tres, nelle varianti elencate qui (theme_type_variation).

## Varianti di testo: Titolo, Sottotitolo, Testo, Muto, Mano (scritto a mano), Piccolo, Numero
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
	b.custom_minimum_size = Vector2(44, 44)
	b.focus_mode = Control.FOCUS_ALL
	if icona != &"":
		b.icon = Pezzi.icona(icona)
	b.pressed.connect(func() -> void:
		Suoni.effetto(&"tocco")
		azione.call())
	return b


## Una scelta accesa o spenta (filtri, preferita, salva)
static func chip(contenuto: String, acceso: bool, azione: Callable, icona: StringName = &"") -> Button:
	var b := bottone(contenuto, func() -> void: pass, &"Chip", icona)
	b.toggle_mode = true
	b.set_pressed_no_signal(acceso)
	b.toggled.connect(azione)
	return b


## Un'icona di res://ui/icone/<nome>.svg
static func icona(nome: StringName) -> Texture2D:
	var p := "res://ui/icone/%s.svg" % nome
	return load(p) if ResourceLoader.exists(p) else null


## Un riquadro con dentro una colonna. Varianti: Riquadro, Carta (la scheda di ricetta), Avviso, Festa. Si riempie `colonna(riquadro)`
static func riquadro(variante: StringName = &"Riquadro") -> PanelContainer:
	var p := PanelContainer.new()
	p.theme_type_variation = variante
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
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


## Un campo di testo con la sua etichetta letta anche dal lettore di schermo
static func campo(segnaposto: String, valore: String = "", cambia: Callable = Callable()) -> LineEdit:
	var c := LineEdit.new()
	c.placeholder_text = segnaposto
	c.text = valore
	c.custom_minimum_size.y = 48
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if cambia.is_valid():
		c.text_changed.connect(cambia)
	return c


## La scheda di una ricetta in una lista: foto, titolo, categoria, tempo. La disegna res://ui/pezzi/scheda_ricetta.tscn
static func scheda_ricetta(r: Dictionary, apri: Callable) -> Control:
	const SCENA := "res://ui/pezzi/scheda_ricetta.tscn"
	if ResourceLoader.exists(SCENA):
		var s: Control = (load(SCENA) as PackedScene).instantiate()
		s.call(&"riempi", r, apri)
		return s
	return bottone(str(r.titolo), apri)
