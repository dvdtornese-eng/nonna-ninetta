class_name MenuLuoghi
extends Control
## «Dove va la nonna»: un cartoncino sotto la barra. Si chiude scegliendo, toccando fuori o con Esc.

var _carta: PanelContainer
var _da: Control
var _con_tastiera := false  ## l'anello del fuoco si mostra solo a chi usa la tastiera


func apri(da: Control) -> void:
	_da = da
	_con_tastiera = da.has_focus(true)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_to_group(&"sopra_tutto")
	_carta = Pezzi.riquadro(&"Menu")
	var c := Pezzi.colonna(_carta)
	var t := Pezzi.testo("Dove va la nonna", &"Sottotitolo")
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c.add_child(t)
	var g := GridContainer.new()
	g.columns = 2
	for l in Luoghi.disponibili():
		var b := Pezzi.bottone(Luoghi.nome(l), func() -> void:
			chiudi()
			Luoghi.vai(l), &"Voce", Luoghi.icona(l))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g.add_child(b)
	c.add_child(g)
	add_child(_carta)


func _ready() -> void:
	_carta.minimum_size_changed.connect(_posa)
	_posa()
	_posa.call_deferred()  # le scritte sanno la loro altezza solo dopo il primo giro
	if not Preferenze.calmo():
		_carta.modulate.a = 0.0
		create_tween().tween_property(_carta, ^"modulate:a", 1.0, 0.14)
	var primo := _carta.find_next_valid_focus()
	if primo:
		primo.grab_focus.call_deferred(not _con_tastiera)


func _posa() -> void:
	var w := minf(300.0, size.x - 16.0)
	_carta.size = Vector2(w, 0)  # 0: il riquadro prende la sua altezza minima
	var r := _da.get_global_rect()
	_carta.position = Vector2(clampf(r.get_center().x - w / 2.0, 8.0, size.x - w - 8.0), maxf(8.0, minf(r.end.y + 6.0, size.y - _carta.size.y - 8.0))).round()


func _gui_input(evento: InputEvent) -> void:
	if evento is InputEventMouseButton and evento.pressed:
		accept_event()
		chiudi()


func _input(evento: InputEvent) -> void:
	if evento.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		chiudi()


func chiudi() -> void:
	remove_from_group(&"sopra_tutto")
	if is_instance_valid(_da) and _da.is_visible_in_tree():
		_da.grab_focus(not _con_tastiera)
	queue_free()
