class_name Comandi
extends Control
## «Come si gioca»: che cosa fa il dito (o il mouse e la tastiera) e a che cosa servono i tasti in alto.
## Si apre col «?» della barra, o con i tasti ? e F1. Si chiude con la X, con Esc o toccando fuori.

const LARGA := 420.0
const PASSO_TASTIERA := 80  ## punti di scorrimento per ogni freccia

var _carta: PanelContainer
var _lista: VBoxContainer
var _scorri: Scorri
var _testa: HBoxContainer
var _chiudi: Button
var _prima: Control
var _con_tastiera := false
var _sicuri := Vector4.ZERO


## Le righe di una sezione: [che cosa si fa, che cosa succede]. `largo`: il pannello sta di lato
static func gesti(tocco: bool, largo: bool) -> Array:
	var righe := [
		["Trascina sulla masseria", "Giri la vista intorno alla nonna, anche dall'alto e dal basso."],
		["Allarga o stringi due dita" if tocco else "Rotella", "Ti avvicini o ti allontani."],
		["Due tocchi" if tocco else "Doppio clic", "La vista torna com'era."],
		["Tocca la nonna" if tocco else "Clic sulla nonna", "Ti saluta e ti parla. Ancora una volta, poco dopo, e cambia posto."],
		["Tocca un animale" if tocco else "Clic su un animale", "Ti risponde a modo suo."],
		["Tocca il fumetto" if tocco else "Clic sul fumetto", "La nonna va avanti."],
	]
	if largo:
		righe.append(["Trascina il bordo del pannello", "Lo allarghi o lo stringi."])
	else:
		righe.append(["Trascina la lineetta del pannello", "Su per aprirlo, giù per chiuderlo."])
	if tocco:
		righe.append(["In cucina scorri di lato", "Passo successivo o precedente."])
	return righe


static func tasti(largo: bool) -> Array:
	return [
		["Tab e Maiusc+Tab", "Passi da un comando all'altro."],
		["Invio o Spazio", "Premi il comando scelto."],
		["Esc", "Chiude ciò che è aperto, poi il pannello."],
		["← →", "In cucina: passo prima e dopo. Sul bordo del pannello: lo stringi o allarghi." if largo else "In cucina: passo prima e dopo."],
		["↑ ↓", "Sulla lineetta del pannello: lo apri o chiudi."],
		["F", "Schermo intero."],
		["? o F1", "Questa guida."],
	].filter(func(r: Array) -> bool: return not (largo and r[0] == "↑ ↓"))


func apri(largo: bool, sicuri: Vector4) -> void:
	_sicuri = sicuri
	_prima = get_viewport().gui_get_focus_owner()
	_con_tastiera = _prima != null and _prima.has_focus(true)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_force_pass_scroll_events = false
	z_index = 20
	add_to_group(&"sopra_tutto")
	var velo := ColorRect.new()
	velo.color = Color(0.06, 0.1, 0.12, 0.55)
	velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(velo)
	_carta = Pezzi.riquadro(&"Conferma")
	_carta.mouse_filter = Control.MOUSE_FILTER_STOP
	_carta.mouse_force_pass_scroll_events = false
	var c := Pezzi.colonna(_carta)
	c.add_theme_constant_override(&"separation", 8)
	_testa = HBoxContainer.new()
	var titolo := Pezzi.testo("Come si gioca", &"Titolo")
	titolo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_testa.add_child(titolo)
	_chiudi = Pezzi.bottone_icona(&"chiudi", "Chiudi la guida", chiudi)
	_testa.add_child(_chiudi)
	c.add_child(_testa)
	_scorri = Scorri.new()
	_scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.add_child(_scorri)
	_lista = VBoxContainer.new()
	_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lista.mouse_filter = Control.MOUSE_FILTER_PASS
	_lista.add_theme_constant_override(&"separation", 10)
	_scorri.add_child(_lista)
	if Preferenze.tocco:
		_sezione("Con il dito", gesti(true, largo))
	else:
		_sezione("Con il mouse", gesti(false, largo))
		_sezione("Con la tastiera", tasti(largo))
	_tasti_in_alto()
	add_child(_carta)
	# la X è l'unico comando: il fuoco non esce dalla guida
	for lato: StringName in [&"focus_next", &"focus_previous", &"focus_neighbor_left", &"focus_neighbor_right", &"focus_neighbor_top", &"focus_neighbor_bottom"]:
		_chiudi.set(lato, NodePath("."))
	resized.connect(_posa)
	_lista.minimum_size_changed.connect(_posa)
	_posa()
	_posa.call_deferred()  # le scritte sanno la loro altezza solo dopo il primo giro
	_chiudi.grab_focus.call_deferred(not _con_tastiera)
	Ponte.annuncia("Come si gioca. %s" % _tutto_il_testo(), true)


func _sezione(nome: String, righe: Array) -> void:
	_lista.add_child(Pezzi.testo(nome, &"Sottotitolo"))
	for r: Array in righe:
		var voce := VBoxContainer.new()
		voce.add_theme_constant_override(&"separation", 0)
		voce.mouse_filter = Control.MOUSE_FILTER_PASS
		voce.add_child(Pezzi.testo(r[0], &"Forte"))
		voce.add_child(Pezzi.testo(r[1], &"Muto"))
		_lista.add_child(voce)


## Sul telefono i tasti in alto hanno solo l'icona: qui c'è il loro nome
func _tasti_in_alto() -> void:
	_lista.add_child(Pezzi.testo("I tasti in alto", &"Sottotitolo"))
	var voci := [[&"sole", "Ora della masseria: tocca e passa il tempo."], [&"occhio", "Solo nonna: chiude il pannello."],
		[&"libro", "Apri ricette: lo riapre."], [&"luoghi", "Dove va la nonna."], [&"suono", "Suoni e voce."]]
	if Barra.si_puo_intero():
		voci.append([&"espandi", "Schermo intero."])
	if OS.has_feature("web") and not Rete.pubblico():
		voci.append([&"indietro", "Torna a tornil."])
	for v: Array in voci:
		var riga := HBoxContainer.new()
		riga.add_theme_constant_override(&"separation", 10)
		riga.mouse_filter = Control.MOUSE_FILTER_PASS
		riga.add_child(Pezzi.figura(v[0]))
		var t := Pezzi.testo(v[1], &"Muto")
		t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		riga.add_child(t)
		_lista.add_child(riga)


func _tutto_il_testo() -> String:
	var parti: PackedStringArray = []
	for l: Label in _lista.find_children("*", "Label", true, false):
		parti.append(l.text)
	return " ".join(parti)


## Al centro, alta quanto serve e non più dello schermo (tacca compresa): il resto scorre
func _posa() -> void:
	var area := Rect2(_sicuri.x, _sicuri.y, size.x - _sicuri.x - _sicuri.z, size.y - _sicuri.y - _sicuri.w).grow(-12.0)
	var w := minf(LARGA * Grandezza.fattore(), area.size.x)
	_carta.size = Vector2(w, 0)
	var intorno := _carta.get_combined_minimum_size().y - _scorri.get_combined_minimum_size().y
	var h := minf(area.size.y, intorno + _lista.get_combined_minimum_size().y)
	_carta.size = Vector2(w, h)
	_carta.position = (area.position + (area.size - _carta.size) / 2.0).round()


func _gui_input(evento: InputEvent) -> void:
	if evento is InputEventMouseButton and evento.pressed and evento.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		chiudi()


func _input(evento: InputEvent) -> void:
	if evento.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		chiudi()
	elif evento.is_action_pressed(&"ui_down", true) or evento.is_action_pressed(&"ui_up", true):
		get_viewport().set_input_as_handled()
		_scorri.scroll_vertical += PASSO_TASTIERA if evento.is_action_pressed(&"ui_down", true) else -PASSO_TASTIERA


func chiudi() -> void:
	remove_from_group(&"sopra_tutto")
	if is_instance_valid(_prima) and _prima.is_visible_in_tree():
		_prima.grab_focus(not _con_tastiera)
	queue_free()
