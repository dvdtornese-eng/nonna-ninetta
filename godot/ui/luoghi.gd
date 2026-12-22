class_name Luoghi
extends RefCounted
## I nomi dei luoghi della masseria e il «vai lì» (menu della barra e Casa).

## l'ordine del gioco di prima: prima la casa, poi fuori. Il tagliere non c'è: è la tavola stessa, ci va quando taglia
const ORDINE: Array[StringName] = [&"tavola", &"focolare", &"forno", &"dispensa", &"sala", &"cantina", &"pozzo", &"orto", &"uliveto", &"belvedere"]
## come si dice «è …» e «va …» di un luogo
const DOVE := {&"tavola": "alla tavola", &"tagliere": "al tagliere", &"focolare": "al focolare", &"forno": "al forno", &"dispensa": "alla dispensa", &"sala": "in sala", &"cantina": "in cantina", &"pozzo": "al pozzo", &"orto": "nell'orto", &"uliveto": "fra gli ulivi", &"belvedere": "al belvedere"}
const NOMI := {&"tagliere": "Tagliere", &"tavola": "Tavola", &"focolare": "Focolare", &"forno": "Forno", &"dispensa": "Dispensa", &"sala": "Sala", &"cantina": "Cantina", &"pozzo": "Pozzo", &"orto": "Orto", &"uliveto": "Uliveto", &"belvedere": "Belvedere"}

static var _frasi: Dictionary = {}


## Quelli in cui si può mandare la nonna, nell'ordine di NOMI (come nel gioco di prima). Il tagliere non c'è: è al
## tavolo, ci va da sola quando cucina
static func disponibili() -> Array[StringName]:
	var l: Array[StringName] = []
	if Gioco.nonna:
		var suoi := Gioco.nonna.luoghi()
		l.assign(ORDINE.filter(func(k: StringName) -> bool: return k in suoi))
	return l


## Dov'è adesso la nonna, a parole: «La nonna è al pozzo.», «La nonna va nell'orto.»
static func frase(luogo: StringName, in_cammino: bool) -> String:
	if not DOVE.has(luogo):
		return "La nonna è alla masseria."
	return "La nonna %s %s." % ["va" if in_cammino else "è", DOVE[luogo]]


## Il posto da accendere per un luogo (il tagliere è sulla tavola)
static func tasto_di(luogo: StringName) -> StringName:
	return &"tavola" if luogo == &"tagliere" else luogo


static func nome(chiave: StringName) -> String:
	return NOMI.get(chiave, String(chiave).capitalize())


## L'icona disegnata del luogo (res://ui/icone/luogo-<nome>.svg), o il segnaposto
static func icona(chiave: StringName) -> StringName:
	var sua := "luogo-%s" % chiave
	return StringName(sua) if ResourceLoader.exists("res://ui/icone/%s.svg" % sua) else &"luoghi"


## Manda la nonna, la inquadra e le fa dire due parole sul posto
static func vai(chiave: StringName) -> void:
	if Gioco.nonna == null:
		return
	Gioco.nonna.attivita()
	Gioco.nonna.vai_a(chiave)
	if Gioco.camera:
		Gioco.camera.inquadra()
	if _frasi.is_empty() and FileAccess.file_exists("res://dati/dialoghi.json"):
		_frasi = JSON.parse_string(FileAccess.get_file_as_string("res://dati/dialoghi.json"))
	var frasi: Array = _frasi.get("giro", {}).get(String(chiave), [])
	if not frasi.is_empty():
		Gioco.nonna.di(frasi.pick_random(), {"stato": &"Interazione", "perche": "va a %s" % chiave})
	# nel telefono a foglio pieno non si vedrebbe niente
	if Gioco.interfaccia and Gioco.interfaccia.has_method(&"scopri_scena"):
		Gioco.interfaccia.scopri_scena()
