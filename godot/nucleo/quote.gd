class_name Quote
extends RefCounted
## Le altezze del terreno della masseria ogni 50 cm (dati/altezze.json) e le misure comuni del mondo.
## Coordinate del gioco: metri, origine al pozzo, y in su, mare a sud (z positiva). Gli interni stanno a INTERNI_Y.

const INTERNI_Y := -200.0
const PLASTICO := Rect2(-31.75, -50.5, 71.5, 96.0)  ## x, z della masseria di Davide
const COSTA_Z := 35.0
const TERRA_Y := 0.12
const MARE_Y := -2.85

static var _d: Dictionary = {}


## Altezza del terreno in (x, z), interpolata; fuori dalla mappa TERRA_Y
static func altezza(x: float, z: float) -> float:
	if _d.is_empty():
		_d = JSON.parse_string(FileAccess.get_file_as_string("res://dati/altezze.json"))
	if not PLASTICO.has_point(Vector2(x, z)):
		return TERRA_Y if z < COSTA_Z else MARE_Y
	var fx: float = (x - _d.x0) / _d.passo
	var fz: float = (z - _d.z0) / _d.passo
	var i := clampi(floori(fx), 0, int(_d.nx) - 2)
	var k := clampi(floori(fz), 0, int(_d.nz) - 2)
	var tx := clampf(fx - i, 0.0, 1.0)
	var tz := clampf(fz - k, 0.0, 1.0)
	return lerpf(lerpf(_nodo(i, k), _nodo(i + 1, k), tx), lerpf(_nodo(i, k + 1), _nodo(i + 1, k + 1), tx), tz) / 100.0


static func _nodo(i: int, k: int) -> float:
	var v: Variant = _d.h[k * int(_d.nx) + i]
	return MARE_Y * 100.0 if v == null else float(v)
