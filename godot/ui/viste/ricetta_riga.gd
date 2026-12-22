class_name RigaIngrediente
extends Button
## Un ingrediente della scheda: tutta la riga è un tasto (si spunta col pollice anche toccando la dose), con il nome
## a sinistra, la nota sotto e la quantità a destra. I colori sono quelli del tema per il tasto, spento o acceso.

var quantita: Label
var _scritte: Array[Label] = []
var _spunta: TextureRect
var _dentro: MarginContainer


func _init(nome: String, nota: String, acceso: bool) -> void:
	theme_type_variation = &"Chip"
	toggle_mode = true
	set_pressed_no_signal(acceso)
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mouse_filter = Control.MOUSE_FILTER_PASS
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dentro = MarginContainer.new()
	_dentro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for lato: String in ["left", "right"]:
		_dentro.add_theme_constant_override("margin_" + lato, 14)
	for lato: String in ["top", "bottom"]:
		_dentro.add_theme_constant_override("margin_" + lato, 8)
	add_child(_dentro)
	var riga := HBoxContainer.new()
	riga.add_theme_constant_override(&"separation", 8)
	riga.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dentro.add_child(riga)
	_spunta = Pezzi.figura(&"spunta", 18.0)
	riga.add_child(_spunta)
	var testi := VBoxContainer.new()
	testi.add_theme_constant_override(&"separation", 0)
	testi.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	testi.alignment = BoxContainer.ALIGNMENT_CENTER
	testi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	riga.add_child(testi)
	_scritte.append(Pezzi.testo(nome, &"Testo"))
	testi.add_child(_scritte[0])
	if nota != "":
		_scritte.append(Pezzi.testo(nota, &"Piccolo"))
		testi.add_child(_scritte[1])
	quantita = Pezzi.testo("", &"Forte")
	quantita.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	quantita.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	quantita.size_flags_horizontal = Control.SIZE_SHRINK_END
	quantita.custom_minimum_size.x = 92
	riga.add_child(quantita)
	_scritte.append(quantita)
	_dentro.minimum_size_changed.connect(_alta)
	resized.connect(_disponi)
	toggled.connect(func(_si: bool) -> void:
		Suoni.effetto(&"tocco")
		_colora())


func _ready() -> void:
	_colora()
	_disponi()


func scrivi_quantita(testo: String) -> void:
	quantita.text = testo
	var nome := _scritte[0].text
	if _scritte.size() > 2:
		nome += ", " + _scritte[1].text
	accessibility_name = "%s: %s" % [nome, testo]


func _disponi() -> void:
	_dentro.position = Vector2.ZERO
	_dentro.size.x = size.x
	_alta()


## Alta quanto ciò che contiene: un Button non lo fa da solo
func _alta() -> void:
	var h := maxf(Pezzi.BERSAGLIO, _dentro.get_combined_minimum_size().y)
	if not is_equal_approx(custom_minimum_size.y, h):
		custom_minimum_size.y = h
	_dentro.size = Vector2(size.x, maxf(h, size.y))


func _colora() -> void:
	var tinta := get_theme_color(&"font_pressed_color") if button_pressed else get_theme_color(&"font_color")
	for l in _scritte:
		l.add_theme_color_override(&"font_color", tinta)
	_spunta.modulate = Color(tinta, 1.0 if button_pressed else 0.0)
