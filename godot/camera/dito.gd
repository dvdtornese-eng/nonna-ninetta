extends RefCounted
## Il dito e il mouse sulla scena: uno solo gira la vista (e quando si stacca la lascia scorrere ancora un poco),
## due la avvicinano, un colpo breve è un tocco. La camera gli passa gli eventi e decide che cosa muovere:
## la vista intorno alla nonna o quella del primo piano su un animale.

const TOCCO_S := 0.3
const TOCCO_PUNTI := 10.0
const DOPPIO_S := 0.32
const SOGLIA_PUNTI := 6.0  ## sotto, il dito sta solo tremando: un tocco non deve girare la vista
const FRENATA_S := 0.28  ## costante di tempo dello scorrimento dopo il distacco
const SCORRE_DA := 60.0  ## punti/s: più piano di così ci si è fermati prima di staccare
const SCORRE_MAX := 2200.0  ## punti/s
const ROTELLA := 0.1  ## zoom per scatto
const FRESCO_S := 0.4  ## per tanto dopo un comando la camera risponde svelta

var tocchi: Dictionary = {}  ## indice del dito (o −1 per il mouse) → posizione
var su_gira := Callable()  ## (punti: Vector2)
var su_ingrandisci := Callable()  ## (fattore sulla distanza: float)
var su_tocco := Callable()  ## (dove: Vector2, doppio: bool)

var _giu_ms := 0
var _giu_dove := Vector2.INF
var _ultimo_tocco_ms := -1000
var _raccolto := Vector2.ZERO  ## spostamento non ancora oltre la soglia
var _gira := false  ## il dito ha passato la soglia
var _due := false  ## si è pizzicato: finché non si alzano tutte, il dito rimasto non gira
var _mosso := Vector2.ZERO  ## punti di questo fotogramma
var _velocita := Vector2.ZERO  ## punti/s
var _fresco := 0.0


func evento(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_giu(event.index, event.position)
		else:
			_su(event.index, event.position, event.canceled)
	elif event is InputEventScreenDrag:
		_muove(event.index, event.position)
	elif event is InputEventMagnifyGesture:
		_ingrandisci(1.0 / maxf(0.2, event.factor))
	elif event is InputEventMouse and event.device != InputEvent.DEVICE_ID_EMULATION:
		if event is InputEventMouseButton:
			if event.button_index == MOUSE_BUTTON_LEFT:
				if event.pressed:
					_giu(-1, event.position)
				else:
					_su(-1, event.position, false)
			elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
				var passo: float = ROTELLA * (event.factor if event.factor > 0.0 else 1.0)
				_ingrandisci(1.0 + passo * (-1.0 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0))
		elif event is InputEventMouseMotion:
			_muove(-1, event.position)


## Un fotogramma: misura la velocità del dito e, staccato, rende di quanti punti scorre ancora la vista
func passo(dt: float, calmo: bool) -> Vector2:
	_fresco = maxf(0.0, _fresco - dt)
	if not tocchi.is_empty():
		_velocita = _velocita.lerp((_mosso / maxf(0.001, dt)).limit_length(SCORRE_MAX), 1.0 - exp(-dt * 18.0))
		_mosso = Vector2.ZERO
		return Vector2.ZERO
	if calmo or _velocita.length() < 8.0:
		_velocita = Vector2.ZERO
		return Vector2.ZERO
	var d := _velocita * dt
	_velocita *= exp(-dt / FRENATA_S)
	return d


## Si sta comandando la vista adesso (o la si è appena mossa)
func attivo() -> bool:
	return _fresco > 0.0 or _velocita != Vector2.ZERO or not tocchi.is_empty()


func lascia() -> void:
	tocchi.clear()
	_velocita = Vector2.ZERO
	_fresco = 0.0


func _ingrandisci(fattore: float) -> void:
	_fresco = FRESCO_S
	su_ingrandisci.call(fattore)


func _distanza_dita() -> float:
	var v := tocchi.values()
	return (v[0] as Vector2).distance_to(v[1])


func _giu(dito: int, dove: Vector2) -> void:
	tocchi[dito] = dove
	_velocita = Vector2.ZERO  # un dito appoggiato ferma lo scorrimento
	_mosso = Vector2.ZERO
	if tocchi.size() == 1:
		_giu_ms = Time.get_ticks_msec()
		_giu_dove = dove
		_raccolto = Vector2.ZERO
		_gira = false
		_due = false
	else:
		_giu_dove = Vector2.INF  # due dita: non è un tocco
		_due = true


func _muove(dito: int, dove: Vector2) -> void:
	if not tocchi.has(dito):
		return
	var d: Vector2 = dove - tocchi[dito]
	if tocchi.size() == 2:
		var prima := _distanza_dita()
		tocchi[dito] = dove
		_ingrandisci(maxf(20.0, prima) / maxf(20.0, _distanza_dita()))
		return
	tocchi[dito] = dove
	if tocchi.size() != 1 or _due:
		return
	if not _gira:
		_raccolto += d
		if _raccolto.length() < SOGLIA_PUNTI:
			return
		_gira = true
		d = _raccolto
	_mosso += d
	_fresco = FRESCO_S
	su_gira.call(d)


func _su(dito: int, dove: Vector2, annullato: bool) -> void:
	if not tocchi.erase(dito) or not tocchi.is_empty():
		return
	if annullato or _due or not _gira or _velocita.length() < SCORRE_DA:
		_velocita = Vector2.ZERO
	if annullato or _giu_dove == Vector2.INF:
		return
	var ms := Time.get_ticks_msec()
	if ms - _giu_ms >= TOCCO_S * 1000.0 or dove.distance_to(_giu_dove) >= TOCCO_PUNTI:
		return
	_velocita = Vector2.ZERO
	var doppio := ms - _ultimo_tocco_ms < DOPPIO_S * 1000.0
	_ultimo_tocco_ms = ms
	su_tocco.call(dove, doppio)
