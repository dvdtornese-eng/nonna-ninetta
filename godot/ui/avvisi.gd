class_name Avvisi
extends Control
## Le scritte brevi che compaiono e se ne vanno da sole, sempre fuori da barra e schede: di lato in cima alla scena;
## sul telefono in fondo alla scena (in cima ci sono il «?» e il fumetto), e col foglio pieno in fondo al foglio.

signal cambiato()  ## è comparsa o sparita: il fumetto le fa posto

const SOPRA_IL_CAMPO := 80.0  ## col foglio pieno: sopra «Chiedi alla nonna»
const SOPRA_IL_FOGLIO := 24.0  ## sulla scena del telefono: non sulla lineetta

var _carta: PanelContainer
var _scritta: Label
var _tween: Tween
var _cima := 60.0
var _area := Rect2()  ## la parte di scena libera dal pannello; vuota = il pannello copre tutto
var _in_basso := false  ## sul telefono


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


func disponi(cima: float, area: Rect2 = Rect2(), in_basso: bool = false) -> void:
	_cima = cima + 8.0
	_area = area
	_in_basso = in_basso
	if _carta.visible:
		_misura()


## Dove sta adesso (vuoto se non c'è)
func ingombro() -> Rect2:
	return _carta.get_rect() if _carta.visible else Rect2()


func _misura() -> void:
	var libera := _area if _area.has_area() else Rect2(Vector2.ZERO, size)
	var massimo := minf(380.0, libera.size.x - 24.0)
	var font := _scritta.get_theme_font(&"font")
	var una_riga := font.get_string_size(_scritta.text, HORIZONTAL_ALIGNMENT_LEFT, -1, _scritta.get_theme_font_size(&"font_size")).x + 38.0
	var w := minf(massimo, ceilf(una_riga))
	_carta.size = Vector2(w, 0)
	_scritta.size.x = w - 36.0
	_carta.size = Vector2(w, _carta.get_combined_minimum_size().y)
	var y := _cima
	if not _area.has_area():
		y = size.y - _carta.size.y - SOPRA_IL_CAMPO
	elif _in_basso:
		y = maxf(_cima, _area.end.y - _carta.size.y - SOPRA_IL_FOGLIO)
	_carta.position = Vector2(roundf(libera.position.x + (libera.size.x - w) / 2.0), roundf(y))


func mostra(testo: String) -> void:
	if testo == "":
		return
	_scritta.text = testo
	_carta.visible = true
	_misura()
	_misura.call_deferred()
	cambiato.emit.call_deferred()
	Ponte.annuncia(testo)
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_carta.modulate.a = 1.0 if Preferenze.calmo() else 0.0
	_tween.tween_property(_carta, ^"modulate:a", 1.0, 0.16)
	_tween.tween_interval(clampf(testo.length() * 0.06, 2.8, 7.0))
	_tween.tween_property(_carta, ^"modulate:a", 0.0, 0.2)
	_tween.tween_callback(func() -> void:
		_carta.visible = false
		cambiato.emit())


func testo_mostrato() -> String:
	return _scritta.text if _carta.visible else ""
