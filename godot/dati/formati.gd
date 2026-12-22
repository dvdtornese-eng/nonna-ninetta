class_name Formati
extends RefCounted
## Come si scrivono quantità, tempi e nomi: stesse regole di gioco.js. Solo conti, si prova senza schermo.
## I numeri del JSON arrivano come float (3.0): qui si trasformano sempre in interi prima di scriverli.

const NOMI_CLASSE := {"tradizionale": "Tradizionale", "variante": "Variante", "moderna": "Moderna"}
const NOMI_DIFF := {1: "Facile", 2: "Media", 3: "Impegnativa"}
const NOMI_TEMPI := {"30": "Fino a 30 minuti", "60": "Fino a un'ora", "lungo": "Più di un'ora"}
## Dove la nonna fa il passo, detto come si dice in cucina; la tavola è il posto di sempre e non si scrive
const DOVE := {"focolare": "al focolare", "forno": "al forno", "orto": "nell'orto", "pozzo": "al pozzo",
	"belvedere": "al belvedere", "sala": "in sala", "cantina": "in cantina", "uliveto": "nell'uliveto"}


## Quantità di un ingrediente moltiplicata per il fattore delle porzioni; senza numero «q.b.»
static func quantita(q: Variant, unita: String, fattore: float) -> String:
	if q == null:
		return "q.b."
	var v := float(q) * fattore
	if unita == "g" or unita == "ml":
		v = roundf(v / 5.0) * 5.0 if v >= 50.0 else roundf(v)
	elif unita == "kg" or unita == "l":
		var fine := ("%.2f" % v).rstrip("0").rstrip(".") if v >= 0.01 else "0.01"
		return fine.replace(".", ",") + " " + unita
	else:
		v = maxf(0.5, roundf(v * 2.0) / 2.0) if v > 0.0 else 0.0  # mezzo spicchio, mai «0 spicchio»
	var s: String
	if is_equal_approx(fposmod(v, 1.0), 0.5):
		s = "½" if is_equal_approx(v, 0.5) else str(int(v)) + "½"
	else:
		s = str(int(v))
	return s + (" " + unita if unita != "" else "")


static func minuti(r: Dictionary) -> int:
	return int(_numero(r.get("tempo_preparazione"))) + int(_numero(r.get("tempo_cottura")))


static func attesa(r: Dictionary) -> int:
	return int(_numero(r.get("tempo_attesa")))


static func tempo(m: int) -> String:
	if m <= 0:
		return ""
	if m < 60:
		return "%d min" % m
	@warning_ignore("integer_division")
	var h := m / 60
	var resto := m % 60
	return "%d h" % h + (" %d" % resto if resto > 0 else "")


## Durata di un timer in parole: 90 → «1 min 30 s», 1800 → «30 min»
static func secondi(s: int) -> String:
	if s < 60:
		return "%d s" % s
	@warning_ignore("integer_division")
	var m := s / 60
	var resto := s % 60
	return ("%d min" % m if m < 60 else tempo(m)) + (" %d s" % resto if resto > 0 else "")


## Il tempo che resta: «12:30»; da un'ora in su «2 h 00 min» (i secondi su una cottura lunga sono rumore)
static func orologio(s: float) -> String:
	var n := maxi(0, int(ceilf(s)))
	@warning_ignore("integer_division")
	if n >= 3600:
		var m := int(ceilf(n / 60.0))
		return "%d h %02d min" % [m / 60, m % 60]
	@warning_ignore("integer_division")
	return "%d:%02d" % [n / 60, n % 60]


## La riga sotto il nome nelle liste: «2 h 45 · Media · Tradizionale»
static func riassunto(r: Dictionary) -> String:
	var pezzi: Array[String] = [tempo(minuti(r)), str(NOMI_DIFF.get(int(_numero(r.get("difficolta", 1))), "")), str(NOMI_CLASSE.get(r.get("classificazione", ""), ""))]
	return " · ".join(pezzi.filter(func(p: String) -> bool: return p != ""))


static func territorio(t: Dictionary) -> String:
	for k: String in ["comune", "localita", "provincia"]:
		if str(t.get(k, "")) != "" and t.get(k) != null:
			return str(t[k])
	return str(t.get("slug", ""))


static func _numero(v: Variant) -> float:
	return 0.0 if v == null else float(v)
