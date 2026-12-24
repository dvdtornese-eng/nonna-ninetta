class_name Calendario
extends RefCounted
## Stagione, feste e tempo della masseria (stesse regole di gioco.js: D-08…D-11). Solo conti: si prova senza schermo.

const NOMI_STAGIONE := {"primavera": "Primavera", "estate": "Estate", "autunno": "Autunno", "inverno": "Inverno"}


## La data di oggi come dizionario {year, month, day, hour, minute}; `?giorno=AAAA-MM-GG` ne finge un'altra
static func oggi() -> Dictionary:
	var d := Time.get_datetime_dict_from_system()
	var finto := Avvio.parametro("giorno").split("-")
	if finto.size() == 3:
		d.year = int(finto[0])
		d.month = int(finto[1])
		d.day = int(finto[2])
	return d


static func mese_giorno(d: Dictionary) -> String:
	return "%02d-%02d" % [d.month, d.day]


static func stagione(d: Dictionary) -> StringName:
	var m: int = d.month
	if m <= 2 or m == 12:
		return &"inverno"
	return &"primavera" if m <= 5 else (&"estate" if m <= 8 else &"autunno")


## Inventato ma fermo per tutto il giorno, con probabilità diverse per stagione
static func tempo(d: Dictionary) -> StringName:
	var seme: int = ((int(d.year) * 372 + (int(d.month) - 1) * 31 + int(d.day)) * 16807) % 2147483647
	var x := float(seme % 1000) / 1000.0
	var p: Array = {&"inverno": [0.25, 0.35], &"autunno": [0.2, 0.35], &"primavera": [0.12, 0.3], &"estate": [0.03, 0.15]}[stagione(d)]
	return &"pioggia" if x < p[0] else (&"nuvoloso" if x < p[0] + p[1] else &"sereno")


## La festa del giorno, dalle ricette pubblicate: {chiave, nome, oggi, ricette:[{slug, titolo}]} oppure {}; `oggi` è la frase intera
static func festa(d: Dictionary, ricette: Array) -> Dictionary:
	var k := mese_giorno(d)
	var trovate := {}
	for r: Dictionary in ricette:
		for f: Dictionary in r.get("festivita", []):
			var vale: bool = f.get("data") == k or (f.chiave == "immacolata" and k == "12-08") or (f.chiave == "natale" and (k >= "12-24" or k <= "01-06"))
			if vale:
				if not trovate.has(f.chiave):
					trovate[f.chiave] = {"chiave": f.chiave, "nome": f.nome, "oggi": _frase(k, f), "ricette": []}
				trovate[f.chiave].ricette.append({"slug": r.slug, "titolo": r.titolo})
	return trovate.values()[0] if not trovate.is_empty() else {}


## Le ricette di Natale valgono dalla vigilia all'Epifania, ma Natale è un giorno solo
static func _frase(k: String, f: Dictionary) -> String:
	if f.chiave == "natale" and k != "12-25":
		return "Oggi è la vigilia di Natale" if k == "12-24" else "Sono le feste di Natale"
	return "Oggi è %s" % f.nome


## Che festa si vede nel mondo: le lucine stanno dall'8 dicembre al 6 gennaio
static func festa_mondo(d: Dictionary, festa_oggi: Dictionary) -> StringName:
	if not festa_oggi.is_empty():
		return StringName(festa_oggi.chiave)
	var k := mese_giorno(d)
	return &"natale" if k >= "12-08" or k <= "01-06" else &""
