class_name Misure
extends RefCounted
## Le soglie dello schermo e i margini della tacca, in punti dell'interfaccia.

const LARGO := 600.0  ## da qui il pannello sta a destra (stessa soglia di stile.css)
const CORTO := 500.0  ## sotto questa altezza, se largo, il telefono è girato


static func largo(schermo: Vector2) -> bool:
	return schermo.x >= LARGO


static func corto(schermo: Vector2) -> bool:
	return largo(schermo) and schermo.y < CORTO


## Margini (sinistra, sopra, destra, sotto) lasciati alla tacca e alla barra di casa.
## `?tacca=sopra,sotto,sinistra,destra` li finge per le prove.
static func sicuri() -> Vector4:
	var finti := Avvio.parametro("tacca").split(",", false)
	if finti.size() == 4:
		return Vector4(float(finti[2]), float(finti[0]), float(finti[3]), float(finti[1]))
	if not (OS.has_feature("mobile") or OS.has_feature("web_ios") or OS.has_feature("web_android")):
		return Vector4.ZERO
	var area := DisplayServer.get_display_safe_area()
	var finestra := Rect2i(DisplayServer.window_get_position(), DisplayServer.window_get_size())
	if area.size.x <= 0 or not finestra.intersects(area):
		return Vector4.ZERO
	var d := Preferenze.densita
	return Vector4(
		maxf(0.0, area.position.x - finestra.position.x), maxf(0.0, area.position.y - finestra.position.y),
		maxf(0.0, finestra.end.x - area.end.x), maxf(0.0, finestra.end.y - area.end.y)) / d
