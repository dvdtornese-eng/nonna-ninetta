class_name Misure
extends RefCounted
## Le soglie dello schermo e i margini della tacca, in punti dell'interfaccia.

const LARGO := 600.0  ## da qui il pannello sta a destra (stessa soglia di stile.css)
const CORTO := 500.0  ## sotto questa altezza, se largo, il telefono è girato
const IN_PIEDI := 0.85  ## larghezza su altezza: sotto, uno schermo largo è un tablet in piedi


static func largo(schermo: Vector2) -> bool:
	return schermo.x >= LARGO


## Il pannello sta di lato? Sul tablet in piedi no: la colonna copriva mezza scena restando mezza vuota
static func colonna(schermo: Vector2) -> bool:
	return largo(schermo) and schermo.x >= schermo.y * IN_PIEDI


## Il foglio in basso di un tablet in piedi
static func foglio_largo(schermo: Vector2) -> bool:
	return largo(schermo) and not colonna(schermo)


static func corto(schermo: Vector2) -> bool:
	return largo(schermo) and schermo.y < CORTO


## Sotto questa misura non è una tastiera (è la barra degli indirizzi che va e viene)
const TASTIERA_MINIMA := 100.0

static var tastiera_finta := -1.0  ## per le prove


## Punti in basso coperti dalla tastiera a schermo. Nel browser la pagina non si accorcia: lo dice la «vista visibile»
static func tastiera() -> float:
	var alta := 0.0
	if tastiera_finta >= 0.0:
		alta = tastiera_finta
	elif OS.has_feature("web"):
		var finestra := JavaScriptBridge.get_interface("window")
		var vista: Variant = finestra.visualViewport if finestra else null
		if vista:
			alta = float(finestra.innerHeight) - float(vista.height) - float(vista.offsetTop)
	elif OS.has_feature("mobile"):
		alta = DisplayServer.virtual_keyboard_get_height() / Preferenze.densita
	return alta if alta >= TASTIERA_MINIMA else 0.0


## Margini (sinistra, sopra, destra, sotto) lasciati alla tacca e alla barra di casa.
## `?tacca=sopra,sotto,sinistra,destra` li finge per le prove.
static func sicuri() -> Vector4:
	var finti := Avvio.parametro("tacca").split(",", false)
	if finti.size() == 4:
		return Vector4(float(finti[2]), float(finti[0]), float(finti[3]), float(finti[1]))
	if OS.has_feature("web"):
		return Ponte.margini()
	if not OS.has_feature("mobile"):
		return Vector4.ZERO
	var area := DisplayServer.get_display_safe_area()
	var finestra := Rect2i(DisplayServer.window_get_position(), DisplayServer.window_get_size())
	if area.size.x <= 0 or not finestra.intersects(area):
		return Vector4.ZERO
	var d := Preferenze.densita
	return Vector4(
		maxf(0.0, area.position.x - finestra.position.x), maxf(0.0, area.position.y - finestra.position.y),
		maxf(0.0, finestra.end.x - area.end.x), maxf(0.0, finestra.end.y - area.end.y)) / d


## Come `sicuri()`, ma tutto sotto la ✕ del sito quando c'è (in alto a destra, a 8 punti dal bordo, 44 di lato):
## per ciò che arriva in cima allo schermo coi suoi tasti
static func sotto_la_croce() -> Vector4:
	var s := sicuri()
	if Ponte.immersa():
		s.y = maxf(8.0, s.y) + 44.0 + 4.0
	return s
