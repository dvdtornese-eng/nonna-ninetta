extends Node
## Le scelte di chi gioca su questo dispositivo, con le chiavi del gioco di prima.
## qualita: auto, leggera, piena · movimento: auto, ridotto, pieno. L'audio sta in `Suoni`.

signal cambiate()

const CHIAVE := "ninetta-pref"

var scelte: Dictionary = {"qualita": "auto", "movimento": "auto"}
var telefono := false  ## si usa col dito e lo schermo è piccolo
var tocco := false
var densita := 1.0  ## punti veri per ogni punto dell'interfaccia (devicePixelRatio)


func _enter_tree() -> void:
	scelte.merge(Memoria.leggi(CHIAVE, {}), true)
	tocco = DisplayServer.is_touchscreen_available()
	if OS.has_feature("web"):
		densita = maxf(1.0, float(JavaScriptBridge.get_interface("window").devicePixelRatio))
	densita = float(Avvio.parametro("densita", str(densita)))
	if Avvio.parametro("tocco") != "":
		tocco = Avvio.parametro("tocco") == "1"
	var lato := mini(DisplayServer.screen_get_size().x, DisplayServer.screen_get_size().y) / densita
	telefono = tocco and lato < 700.0


## La qualità di questa visita: «piena» o «leggera»
func qualita() -> StringName:
	var chiesta := Avvio.parametro("qualita")
	if chiesta in ["piena", "leggera"]:
		return StringName(chiesta)
	if scelte.qualita in ["piena", "leggera"]:
		return StringName(scelte.qualita)
	return &"leggera" if _debole() else &"piena"


func leggera() -> bool:
	return qualita() == &"leggera"


## Movimento ridotto: camera ferma, niente entrate animate, la nonna non gira da sola
func calmo() -> bool:
	if Avvio.parametro("calmo") == "1" or scelte.movimento == "ridotto":
		return true
	if scelte.movimento != "auto" or not OS.has_feature("web"):
		return false
	return bool(JavaScriptBridge.get_interface("window").matchMedia("(prefers-reduced-motion: reduce)").matches)


func scegli(chiave: String, valore: Variant) -> void:
	scelte[chiave] = valore
	Memoria.scrivi(CHIAVE, scelte)
	cambiate.emit()


## Lo decide web/ponte.js, che lo dice anche a chi scarica i pacchi. Il movimento ridotto non c'entra: chi non vuole la
## camera che si muove vuole lo stesso una masseria ben disegnata
func _debole() -> bool:
	return OS.has_feature("web") and bool(JavaScriptBridge.get_interface("NinettaPonte").debole())
