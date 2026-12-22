class_name Conferma
extends Control
## La finestrella di conferma: velo scuro, carta al centro, fuoco sulla risposta che non fa danni. Esc annulla.

var _carta: PanelContainer
var _no: Button
var _prima: Control
var _con_tastiera := false


func prepara(domanda: String, si: String, azione: Callable, no: String) -> void:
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
	var c := Pezzi.colonna(_carta)
	c.add_theme_constant_override(&"separation", 14)
	c.add_child(Pezzi.testo(domanda, &"Sottotitolo"))
	_no = Pezzi.largo(Pezzi.bottone(no, chiudi))
	var ok := Pezzi.largo(Pezzi.bottone(si, func() -> void:
		chiudi()
		azione.call(), &"Pieno"))
	var riga := HBoxContainer.new()
	riga.add_theme_constant_override(&"separation", 10)
	riga.add_child(_no)
	riga.add_child(ok)
	c.add_child(riga)
	add_child(_carta)
	# il fuoco resta fra le due risposte
	for coppia: Array in [[_no, ok], [ok, _no]]:
		var a: Button = coppia[0]
		var b: Button = coppia[1]
		a.ready.connect(func() -> void:
			a.focus_next = a.get_path_to(b)
			a.focus_previous = a.get_path_to(b)
			a.focus_neighbor_left = a.get_path_to(b)
			a.focus_neighbor_right = a.get_path_to(b))


func _ready() -> void:
	_prima = get_viewport().gui_get_focus_owner()
	_con_tastiera = _prima != null and _prima.has_focus(true)
	resized.connect(_al_centro)
	_carta.minimum_size_changed.connect(_al_centro)
	_al_centro()
	_al_centro.call_deferred()
	_no.grab_focus.call_deferred(not _con_tastiera)
	Ponte.annuncia((Pezzi.colonna(_carta).get_child(0) as Label).text, true)


func _al_centro() -> void:
	_carta.size = Vector2(minf(360.0, size.x - 32.0), 0)  # 0: il riquadro prende la sua altezza minima
	_carta.position = ((size - _carta.size) / 2.0).round()


func _input(evento: InputEvent) -> void:
	if evento.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		chiudi()


func chiudi() -> void:
	remove_from_group(&"sopra_tutto")
	if is_instance_valid(_prima) and _prima.is_inside_tree():
		_prima.grab_focus(not _con_tastiera)
	queue_free()
