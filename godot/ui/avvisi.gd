class_name Avvisi
extends Control
## Le scritte brevi che compaiono sotto la barra e se ne vanno da sole.

var _carta: PanelContainer
var _scritta: Label
var _tween: Tween
var _cima := 60.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_carta = PanelContainer.new()
	_carta.theme_type_variation = &"Brindisi"
	_carta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_carta.visible = false
	_scritta = Pezzi.testo("", &"Chiaro")
	_scritta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_carta.add_child(_scritta)
	add_child(_carta)


func disponi(cima: float) -> void:
	_cima = cima + 8.0
	if _carta.visible:
		_misura()


func _misura() -> void:
	var massimo := minf(380.0, size.x - 24.0)
	var font := _scritta.get_theme_font(&"font")
	var una_riga := font.get_string_size(_scritta.text, HORIZONTAL_ALIGNMENT_LEFT, -1, _scritta.get_theme_font_size(&"font_size")).x + 38.0
	var w := minf(massimo, ceilf(una_riga))
	_carta.size = Vector2(w, 0)
	_scritta.size.x = w - 36.0
	_carta.size = Vector2(w, _carta.get_combined_minimum_size().y)
	_carta.position = Vector2(roundf((size.x - w) / 2.0), _cima)


func mostra(testo: String) -> void:
	if testo == "":
		return
	_scritta.text = testo
	_carta.visible = true
	_misura()
	_misura.call_deferred()
	Ponte.annuncia(testo)
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_carta.modulate.a = 1.0 if Preferenze.calmo() else 0.0
	_tween.tween_property(_carta, ^"modulate:a", 1.0, 0.16)
	_tween.tween_interval(clampf(testo.length() * 0.06, 2.8, 7.0))
	_tween.tween_property(_carta, ^"modulate:a", 0.0, 0.2)
	_tween.tween_callback(func() -> void: _carta.visible = false)


func testo_mostrato() -> String:
	return _scritta.text if _carta.visible else ""
