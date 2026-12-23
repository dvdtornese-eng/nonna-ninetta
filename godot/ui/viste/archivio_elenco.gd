class_name ElencoRicette
extends Control
## Una lista lunga di carte che si apre subito: esistono solo le carte delle righe in vista (più una sopra e una
## sotto), si creano scorrendo e le lontane si buttano; la foto la chiede la carta quando compare.

const SPAZIO := 10.0
const LARGHEZZA_MINIMA := 130.0  ## sotto questa misura si passa a una colonna in meno
const COLONNE_MASSIME := 4
const RIGHE_DI_SCORTA := 1
const ALTEZZA_PRIMA := 190.0  ## stima finché non si è misurata una carta

var _ricette: Array = []
var _carte: Dictionary = {}  ## indice → carta
var _colonne := 2
var _larga := 0.0
var _riga := ALTEZZA_PRIMA
var _da_rimisurare := true  ## la prossima misura vale anche se è più bassa (larghezza o ricette cambiate)
var _scorre: ScrollContainer
var _entra := true  ## le prime carte entrano in cascata; quelle che si creano scorrendo o filtrando no


func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_PASS


func _ready() -> void:
	_scorre = ViaRicette.scorrimento(self)
	if _scorre:
		_scorre.get_v_scroll_bar().value_changed.connect(func(_v: float) -> void: _aggiorna.call_deferred())
		_scorre.resized.connect(_aggiorna)
	resized.connect(_aggiorna)
	item_rect_changed.connect(_aggiorna)
	visibility_changed.connect(_aggiorna)
	_aggiorna.call_deferred()


func imposta(ricette: Array) -> void:
	_ricette = ricette
	for c: Control in _carte.values():
		remove_child(c)
		c.queue_free()
	_carte.clear()
	_riga = ALTEZZA_PRIMA
	_larga = 0.0
	_da_rimisurare = true
	_aggiorna.call_deferred()


func _righe() -> int:
	return int(ceilf(float(_ricette.size()) / _colonne))


func _altezza() -> float:
	return maxf(0.0, _righe() * (_riga + SPAZIO) - SPAZIO)


func _aggiorna() -> void:
	if not is_inside_tree() or not is_visible_in_tree() or size.x < 1.0:
		return
	var colonne := clampi(int((size.x + SPAZIO) / (LARGHEZZA_MINIMA + SPAZIO)), 1, COLONNE_MASSIME)
	var w := floorf((size.x - SPAZIO * (colonne - 1)) / colonne)
	if colonne != _colonne or not is_equal_approx(w, _larga):
		_colonne = colonne
		_larga = w
		# la riga resta com'era finché non si è rimisurata: tornare alla stima farebbe saltare l'altezza della lista
		_da_rimisurare = true
		for c: Control in _carte.values():
			c.size = Vector2(w, 0)
		_misura.call_deferred()
	if not is_equal_approx(custom_minimum_size.y, _altezza()):
		custom_minimum_size.y = _altezza()
	var su := 0.0
	var alto := get_viewport_rect().size.y
	if _scorre:
		su = _scorre.global_position.y - global_position.y
		alto = _scorre.size.y
	var prima := maxi(0, int(su / (_riga + SPAZIO)) - RIGHE_DI_SCORTA)
	var ultima := mini(_righe() - 1, int((su + alto) / (_riga + SPAZIO)) + RIGHE_DI_SCORTA)
	var da := prima * _colonne
	var a := mini(_ricette.size(), (ultima + 1) * _colonne)
	for i: int in _carte.keys():
		if i < da or i >= a:
			var via: Control = _carte[i]
			# la carta col fuoco della tastiera resta finché il fuoco è lì
			if not via.is_ancestor_of(get_viewport().gui_get_focus_owner()) if get_viewport().gui_get_focus_owner() else true:
				_carte.erase(i)
				remove_child(via)
				via.queue_free()
	for i in range(da, a):
		if not _carte.has(i):
			var c := ViaRicette.carta(_ricette[i])
			_carte[i] = c
			c.size = Vector2(_larga, 0)
			add_child(c)
			c.minimum_size_changed.connect(_misura, CONNECT_DEFERRED)
			_misura.call_deferred()
	_disponi()
	if _entra and not _carte.is_empty():
		_entra = false
		Moto.cascata(_carte.values())


## Tutte le righe alte uguali: quanto la carta più alta che si è vista
func _misura() -> void:
	var alta := 0.0
	for c: Control in _carte.values():
		alta = maxf(alta, c.get_combined_minimum_size().y)
	var vale := alta > 1.0 and (alta > _riga + 0.5 or (_da_rimisurare and alta < _riga - 0.5))
	if alta > 1.0:
		_da_rimisurare = false
	if vale:
		_riga = alta
		custom_minimum_size.y = _altezza()
		_aggiorna()
	else:
		_disponi()


func _disponi() -> void:
	for i: int in _carte:
		var c: Control = _carte[i]
		@warning_ignore("integer_division")
		c.position = Vector2((i % _colonne) * (_larga + SPAZIO), (i / _colonne) * (_riga + SPAZIO))
		c.size = Vector2(_larga, _riga)


## Quante carte esistono adesso (per le prove)
func carte_vive() -> int:
	return _carte.size()
