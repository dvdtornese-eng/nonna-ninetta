class_name Schede
extends HBoxContainer
## La riga delle schede del pannello. Il riquadro della scheda accesa lo disegna lei e non il bottone, così può
## scorrere da una scheda all'altra. A riposo si disegna quanto prima.

const SCORRE := 0.2  ## secondi

var _accesa: Button
var _posto := Rect2()  ## dov'è adesso l'indicatore
var _corsa: Tween


func _init() -> void:
	sort_children.connect(func() -> void: _vai(_corsa != null and _corsa.is_running()))


## Aggiunge una scheda togliendole il riquadro «acceso» (i margini restano, sennò la riga si stringe)
func aggiungi(b: Button) -> void:
	add_child(b)
	for quale: StringName in [&"pressed", &"hover_pressed"]:
		var pieno := b.get_theme_stylebox(quale)
		var vuoto := StyleBoxEmpty.new()
		for lato in 4:
			vuoto.set_content_margin(lato, pieno.get_margin(lato))
		b.add_theme_stylebox_override(quale, vuoto)


func accendi(b: Button) -> void:
	if b == _accesa:
		return
	var c_era := _accesa != null
	_accesa = b
	_vai(c_era)


## Il rettangolo dell'indicatore (per le prove)
func indicatore() -> Rect2:
	return _posto


func _vai(anima: bool) -> void:
	if not _accesa:
		return
	if _corsa:
		_corsa.kill()
	var meta := Rect2(_accesa.position, _accesa.size)
	if anima and _posto.has_area() and is_visible_in_tree() and not Preferenze.calmo():
		_corsa = create_tween()
		_corsa.tween_method(_metti, _posto, meta, SCORRE).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else:
		_metti(meta)


func _metti(r: Rect2) -> void:
	_posto = r
	queue_redraw()


func _draw() -> void:
	if _accesa and _posto.has_area():
		draw_style_box(get_theme_stylebox(&"pressed", &"Scheda"), _posto)
