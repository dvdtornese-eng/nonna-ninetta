class_name Ponte
extends RefCounted
## Ciò che il browser sa fare e Godot no: annunci per i lettori di schermo, schermo acceso in cucina, condivisione,
## voce del browser, indirizzo della pagina. Dall'altra parte c'è web/ponte.js (niente codice scritto al volo: la CSP lo vieta).
## Fuori dal browser ogni funzione ha un ripiego innocuo, così le prove native non cambiano strada.

static var _js: JavaScriptObject
static var _tenuti: Array[JavaScriptObject] = []  ## le richiamate vanno tenute vive, sennò il browser le perde


static func _ponte() -> JavaScriptObject:
	if _js == null and OS.has_feature("web"):
		_js = JavaScriptBridge.get_interface("NinettaPonte")
	return _js


## Come sta disegnando il gioco: va nel diario delle aperture
static func stato(testo: String) -> void:
	if _ponte():
		_js.stato(testo)


## Fa leggere una frase al lettore di schermo (il disegno di Godot per lui è muto)
static func annuncia(testo: String, subito: bool = false) -> void:
	if _ponte():
		_js.annuncia(testo, subito)


## Tiene acceso lo schermo mentre si cucina
static func sveglio(si: bool) -> void:
	if _ponte():
		_js.sveglio(si)


static func vibra(millisecondi: int) -> void:
	if _ponte():
		_js.vibra(millisecondi)
	else:
		Input.vibrate_handheld(millisecondi)


## Condivide o, se il dispositivo non sa condividere, copia l'indirizzo. `dopo` riceve «condiviso», «copiato» o «annullato»
static func condividi(titolo: String, testo: String, indirizzo: String, dopo: Callable = Callable()) -> void:
	if _ponte():
		_js.condividi(titolo, testo, indirizzo, _richiamata(dopo))
	else:
		DisplayServer.clipboard_set(indirizzo)
		if dopo.is_valid():
			dopo.call("copiato")


static func schermo_intero() -> void:
	if _ponte():
		_js.schermoIntero()
	else:
		var w := DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(w)


static func si_puo_intero() -> bool:
	return bool(_js.puoIntero()) if _ponte() else not OS.has_feature("web")


## Vero quando il sito ha tolto le sue barre: in alto a destra c'è la sua ✕ (44 punti), lì il gioco non mette niente.
## `?immersa=1` lo finge per le prove
static func immersa() -> bool:
	return bool(_js.immersa()) if _ponte() else Avvio.parametro("immersa") == "1"


## Apre un indirizzo in una scheda nuova (le fonti delle ricette)
static func apri(indirizzo: String) -> void:
	if _ponte():
		_js.apri(indirizzo)
	else:
		OS.shell_open(indirizzo)


## La parte dopo # dell'indirizzo: «ricetta/fave-e-cicorie». Il tasto Indietro del telefono passa da qui.
static func ancora() -> String:
	return str(_js.ancora()) if _ponte() else Avvio.parametro("vista")


static func imposta_ancora(testo: String) -> void:
	if _ponte():
		_js.impostaAncora(testo)


static func quando_cambia_ancora(funzione: Callable) -> void:
	if _ponte():
		_js.quandoCambiaAncora(_richiamata(funzione))


## La voce del browser, per i testi che non hanno una registrazione (le risposte della chat).
## `stato` riceve «inizio», «fine» o «errore»
static func parla(testo: String, velocita: float, volume: float, stato: Callable = Callable()) -> void:
	if _ponte():
		_js.parla(testo, velocita, volume, _richiamata(stato))
	elif stato.is_valid():
		stato.call("errore")


static func zitta() -> void:
	if _ponte():
		_js.zitta()


## Tacca e barra del telefono in punti dell'interfaccia: sinistra, sopra, destra, sotto (come Misure.sicuri)
static func margini() -> Vector4:
	if _ponte() == null:
		return Vector4.ZERO
	var m := str(_js.margini()).split_floats(",")
	return Vector4(m[3], m[0], m[1], m[2]) if m.size() == 4 else Vector4.ZERO


static func ricarica() -> void:
	if _ponte():
		_js.ricarica()


## Quanti shader mancano ancora: il motore ridotto li compila in sottofondo (strumenti/motore/). Col motore ufficiale è 0
static func da_preparare() -> int:
	return int(_js.daPreparare()) if _ponte() else 0


## La schermata d'attesa della pagina: quota 0…1; 1 la toglie
static func attesa(quota: float, testo: String = "") -> void:
	if _ponte():
		_js.attesa(quota, testo)


## La masseria è aperta, o si è rinunciato: la pagina non tiene più vivo il gioco in secondo piano (web/avvio.js)
static func aperto() -> void:
	if _ponte():
		_js.aperto()


static func _richiamata(funzione: Callable) -> JavaScriptObject:
	var r := JavaScriptBridge.create_callback(func(argomenti: Array) -> void:
		if funzione.is_valid():
			funzione.call(argomenti[0] if not argomenti.is_empty() else null))
	_tenuti.append(r)
	if _tenuti.size() > 64:
		_tenuti.remove_at(8)  # le prime sono gli ascoltatori fissi, quelle di mezzo sono già servite
	return r
