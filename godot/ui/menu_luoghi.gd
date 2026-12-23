class_name MenuLuoghi
extends Control
## «Dove va la nonna»: un cartoncino sotto la barra. Si chiude scegliendo, toccando fuori o con Esc.

var _carta: PanelContainer
var _da: Control
var _con_tastiera := false  ## l'anello del fuoco si mostra solo a chi usa la tastiera
var _messi_da_parte: Array[InvitoVoce] = []


func apri(da: Control) -> void:
	_da = da
	_con_tastiera = da.has_focus(true)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_force_pass_scroll_events = false  # la rotella sul menu non deve ingrandire la scena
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
	# la pianta della masseria, per chi vuole vedere dove sono i posti
	var carta := Pezzi.bottone("La mappa", func() -> void:
		chiudi()
		if Gioco.interfaccia and Gioco.interfaccia.has_method(&"apri"):
			Gioco.interfaccia.apri(&"mappa"), &"Voce", &"luoghi")
	carta.alignment = HORIZONTAL_ALIGNMENT_LEFT
	carta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_child(carta)
	_chiudi_il_giro(g)
	c.add_child(g)
	add_child(_carta)


## L'invito alla voce (spesso nasce proprio dal tocco che apre il menu) finirebbe sotto: aspetta che il menu si chiuda
func _scosta_invito() -> void:
	for n in get_tree().get_nodes_in_group(&"invito_voce"):
		if n is InvitoVoce and n.visible:
			_messi_da_parte.append(n)
			n.hide()


## Tab e frecce restano fra le voci: sotto il menu non si va
func _chiudi_il_giro(g: GridContainer) -> void:
	var voci := g.get_children()
	var n := voci.size()
	for i in n:
		var b := voci[i] as Button
		var dopo := b.get_path_to(voci[(i + 1) % n])
		var prima := b.get_path_to(voci[(i - 1 + n) % n])
		b.focus_next = dopo
		b.focus_neighbor_right = dopo
		b.focus_previous = prima
		b.focus_neighbor_left = prima
		b.focus_neighbor_bottom = b.get_path_to(voci[(i + g.columns) % n])
		b.focus_neighbor_top = b.get_path_to(voci[(i - g.columns + n) % n])


func _ready() -> void:
	resized.connect(_posa)  # telefono girato col menu aperto
	_carta.minimum_size_changed.connect(_posa)
	_posa()
	_posa.call_deferred()  # le scritte sanno la loro altezza solo dopo il primo giro
	_scosta_invito()
	if not Preferenze.calmo():
		_carta.modulate.a = 0.0
		create_tween().tween_property(_carta, ^"modulate:a", 1.0, 0.14)
	var primo := _carta.find_next_valid_focus()
	if primo:
		primo.grab_focus.call_deferred(not _con_tastiera)


func _posa() -> void:
	var s := Misure.sicuri()  # fuori dalla tacca e dalla barra di casa
	var area := Rect2(s.x, s.y, size.x - s.x - s.z, size.y - s.y - s.w).grow(-8.0)
	var w := minf(300.0, area.size.x)
	_carta.size = Vector2(w, 0)  # 0: il riquadro prende la sua altezza minima
	var r := _da.get_global_rect()
	_carta.position = Vector2(clampf(r.get_center().x - w / 2.0, area.position.x, area.end.x - w), maxf(area.position.y, minf(r.end.y + 6.0, area.end.y - _carta.size.y))).round()


func _gui_input(evento: InputEvent) -> void:
	# un clic fuori chiude; la rotella no: scorrendo sul menu spariva
	if evento is InputEventMouseButton and evento.pressed and evento.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		accept_event()
		chiudi()


func _input(evento: InputEvent) -> void:
	if evento.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		chiudi()


func chiudi() -> void:
	remove_from_group(&"sopra_tutto")
	for n in _messi_da_parte:
		if is_instance_valid(n):
			n.show()
	_messi_da_parte.clear()
	if is_instance_valid(_da) and _da.is_visible_in_tree():
		_da.grab_focus(not _con_tastiera)
	queue_free()
