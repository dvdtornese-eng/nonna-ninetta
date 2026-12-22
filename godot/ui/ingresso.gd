class_name Ingresso
extends Control
## L'ingresso: mentre la camera scende sulla masseria compare «Nonna Ninetta» e poi si dissolve nel gioco.
## Un tocco o un tasto lo saltano; con il movimento ridotto non c'è.

const DURA := 3.0  ## secondi di titolo (la discesa della camera ne dura cinque)
const ATTESA_MASSIMA := 9.0  ## se la nonna non arriva, il gioco non resta velato
const SFUMA := 0.45  ## secondi per lasciare il posto al gioco

var _velati: Array[CanvasItem]
var _scritte: VBoxContainer
var _uscita := false
var _da := 0.0  ## da quanto si vede, contato a fotogrammi
var _saltati := 3  ## i primi fotogrammi della masseria sono lenti: non contano
var _scende := false  ## il mondo è pronto: la camera scende e il titolo si avvia a sparire
var _attesa := 0.0
var _tween: Tween
var velo_tolto := _velo_della_pagina_tolto  ## sostituibile nelle prove


func _init(velati: Array[CanvasItem] = []) -> void:
	_velati = velati


## Solo entrando dalla Casa, non col movimento ridotto e non nelle prove automatiche (a meno di `?intro=1`)
static func serve(calmo: bool, vista: StringName, prova: String, intro: String) -> bool:
	return not calmo and vista == &"casa" and (prova == "" or intro == "1")


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_force_pass_scroll_events = false
	z_index = 40
	add_to_group(&"sopra_tutto")
	accessibility_name = "Nonna Ninetta. Tocca per entrare"
	for c in _velati:
		c.modulate.a = 0.0
	_scritte = VBoxContainer.new()
	_scritte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scritte.add_theme_constant_override(&"separation", 4)
	for voce: Array in [["Nonna Ninetta", &"Ingresso"], ["La cucina di casa, nel Salento", &"IngressoSotto"]]:
		var l := Pezzi.testo(voce[0], voce[1])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_scritte.add_child(l)
	var fregio := Pezzi.fregio()
	fregio.custom_minimum_size = Vector2(0, 14)
	_scritte.add_child(fregio)
	add_child(_scritte)
	resized.connect(_posa)
	_posa()
	_posa.call_deferred()
	_scritte.modulate.a = 0.0
	Eventi.mondo_pronto.connect(func() -> void:
		_scende = true
		_saltati = 3)


## Il tempo si conta qui: un fotogramma lentissimo (la prima volta nel browser) non si mangia il titolo
func _process(delta: float) -> void:
	# «Intanto leggo le ricette»: tolto il velo della pagina prima che ci sia la masseria, restava solo il titolo
	if not _scende and velo_tolto.call():
		esci()
		return
	if _saltati > 0:
		_saltati -= 1
		return
	if _scende or _da < 1.0:
		_da += minf(delta, 0.1)
	_scritte.modulate.a = clampf(_da / 0.7, 0.0, 1.0)
	_attesa += minf(delta, 0.1)
	if (_scende and _da >= DURA) or _attesa >= ATTESA_MASSIMA:
		esci()


static func _velo_della_pagina_tolto() -> bool:
	if not OS.has_feature("web"):
		return false
	var pagina := JavaScriptBridge.get_interface("document")
	var velo: Variant = pagina.getElementById("attesa") if pagina else null
	return velo == null or bool(velo.classList.contains("via"))


func _posa() -> void:
	var w := minf(size.x - 24.0, 420.0)
	_scritte.size = Vector2(w, 0)
	_scritte.position = Vector2(roundf((size.x - w) / 2.0), roundf(size.y * 0.18))


func _input(evento: InputEvent) -> void:
	var toccato: bool = (evento is InputEventMouseButton and evento.pressed) or (evento is InputEventKey and evento.pressed)
	if toccato and not _uscita:
		get_viewport().set_input_as_handled()
		esci()


func esci() -> void:
	if _uscita:
		return
	_uscita = true
	set_process(false)
	remove_from_group(&"sopra_tutto")
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tween = create_tween().set_parallel()
	_tween.tween_property(self, ^"modulate:a", 0.0, SFUMA)
	for c in _velati:
		_tween.tween_property(c, ^"modulate:a", 1.0, SFUMA)
	_tween.chain().tween_callback(queue_free)
