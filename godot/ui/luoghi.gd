class_name Luoghi
extends RefCounted
## I nomi dei luoghi della masseria e il «vai lì» (menu della barra e Casa).

const NOMI := {&"tavola": "Tavola", &"focolare": "Focolare", &"forno": "Forno", &"dispensa": "Dispensa", &"sala": "Sala", &"cantina": "Cantina", &"pozzo": "Pozzo", &"orto": "Orto", &"uliveto": "Uliveto", &"belvedere": "Belvedere"}

static var _frasi: Dictionary = {}


## Quelli in cui si può mandare la nonna, nell'ordine di NOMI (come nel gioco di prima). Il tagliere non c'è: è al
## tavolo, ci va da sola quando cucina
static func disponibili() -> Array[StringName]:
	var l: Array[StringName] = []
	if Gioco.nonna:
		var suoi := Gioco.nonna.luoghi()
		for k: StringName in NOMI:
			if k in suoi:
				l.append(k)
	return l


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
