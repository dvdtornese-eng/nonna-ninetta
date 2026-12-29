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


## In ricettario.php l'unità si ferma a 20 caratteri: da qui in su la frase è probabilmente tagliata a metà
const UNITA_TAGLIATA := 20
## Unità scritte al posto della quantità («una» cipolla, «mezza»): sono numeri e seguono le porzioni
const NUMERI_A_PAROLE := {"1": 1.0, "una": 1.0, "mezza": 0.5}
## Misure di una parola sola che cambiano tra uno e tanti (singolare → plurale)
const PLURALI := {"spicchio": "spicchi", "cucchiaio": "cucchiai", "cucchiaino": "cucchiaini", "cucchiaiata": "cucchiaiate",
	"bicchiere": "bicchieri", "bicchierino": "bicchierini", "bustina": "bustine", "uovo": "uova", "tuorlo": "tuorli",
	"chiara": "chiare", "rosso": "rossi", "costa": "coste", "foglia": "foglie", "limone": "limoni", "cipolla": "cipolle",
	"carota": "carote", "patata": "patate", "zucchino": "zucchini", "acciuga": "acciughe", "arancia": "arance",
	"litro": "litri", "decilitro": "decilitri", "mestolo": "mestoli", "rametto": "rametti", "ciuffo": "ciuffi",
	"pizzico": "pizzichi", "pezzo": "pezzi", "cubetto": "cubetti", "foglio": "fogli", "pugno": "pugni"}
## Le frazioni di cucina: sotto il 4 si arrotonda alla più vicina. I terzi si scrivono «1/3»: i caratteri del gioco
## hanno ¼ ½ ¾ ma non ⅓ e ⅔
const FRAZIONI := [[0.0, ""], [0.25, "¼"], [1.0 / 3.0, "1/3"], [0.5, "½"], [2.0 / 3.0, "2/3"], [0.75, "¾"], [1.0, ""]]


## Quantità di un ingrediente moltiplicata per il fattore delle porzioni. Senza numero si legge ciò che dice la scheda
## («un pizzico», «per profumo»), e «q.b.» se non dice niente
static func quantita(q: Variant, unita: String, fattore: float) -> String:
	var u := unita.strip_edges()
	if q == null:
		if NUMERI_A_PAROLE.has(u):
			q = NUMERI_A_PAROLE[u]
			u = ""
		else:
			return "q.b." if u == "" or unita.length() >= UNITA_TAGLIATA else u
	elif unita.length() >= UNITA_TAGLIATA:
		u = _senza_coda(u)
	var v := float(q) * fattore
	var misura := u.get_slice(" ", 0)
	if misura == "g" or misura == "ml":
		v = roundf(v / 5.0) * 5.0 if v >= 50.0 else maxf(1.0, roundf(v))
		return "%d %s" % [int(v), u]
	if u == "kg" or u == "l":
		var fine := ("%.2f" % v).rstrip("0").rstrip(".") if v >= 0.01 else "0.01"
		return fine.replace(".", ",") + " " + u
	var scritto := _frazione(v)
	if u == "":
		return scritto
	var uovo := RegEx.create_from_string("^(\\p{L}+) e (\\d+) (\\p{L}+)$").search(u)  # «uovo e 1 tuorlo»
	if uovo:
		var secondi_v := float(uovo.get_string(2)) * fattore
		return "%s %s e %s %s" % [scritto, _accorda(uovo.get_string(1), v), _frazione(secondi_v), _accorda(uovo.get_string(3), secondi_v)]
	return scritto + " " + _accorda(u, v)


## «3», «1½», «¼»: mai «0 spicchi»
static func _frazione(v: float) -> String:
	if v <= 0.0:
		return "0"
	if v >= 4.0:
		var mezzi := roundf(v * 2.0) / 2.0
		return str(int(mezzi)) + ("½" if fposmod(mezzi, 1.0) > 0.25 else "")
	var intero := floorf(v)
	var meglio: Array = FRAZIONI[0]
	for f: Array in FRAZIONI:
		if absf(v - intero - float(f[0])) < absf(v - intero - float(meglio[0])):
			meglio = f
	if is_equal_approx(float(meglio[0]), 1.0):
		intero += 1.0
	var segno: String = meglio[1]
	if intero < 1.0:
		return segno if segno != "" else "¼"
	return str(int(intero)) + (" " + segno if segno.contains("/") else segno)


static func _accorda(misura: String, v: float) -> String:
	if v > 1.0:
		return PLURALI.get(misura, misura)
	var uno: Variant = PLURALI.find_key(misura)
	return misura if uno == null else str(uno)


## Di una frase tagliata si tiene ciò che ha senso: fino alla virgola, o senza le ultime parole monche
static func _senza_coda(u: String) -> String:
	if u.contains(","):
		return u.get_slice(",", 0)
	var parole := u.split(" ", false)
	parole.remove_at(parole.size() - 1)
	while parole.size() > 1 and parole[parole.size() - 1] in ["un", "una", "di", "come", "il", "la", "o", "più", "del", "dei", "degli"]:
		parole.remove_at(parole.size() - 1)
	return " ".join(parole)


## «1 persona», «4 persone», «1 pezzo»
static func porzioni(n: int, unita: Variant) -> String:
	var u := "persone" if unita == null or str(unita) == "" else str(unita)
	if n == 1:
		u = {"persone": "persona", "pezzi": "pezzo"}.get(u, u)
	return "%d %s" % [n, u]


static func minuti(r: Dictionary) -> int:
	return int(_numero(r.get("tempo_preparazione"))) + int(_numero(r.get("tempo_cottura")))


static func attesa(r: Dictionary) -> int:
	return int(_numero(r.get("tempo_attesa")))


## «2 h 45 + 10 h di attesa»; solo l'attesa se la scheda dà solo quella; "" se non dice niente
static func tempi(r: Dictionary) -> String:
	var m := minuti(r)
	var a := attesa(r)
	if m <= 0:
		return "" if a <= 0 else tempo(a) + " di attesa"
	return tempo(m) + ("" if a <= 0 else " + " + tempo(a) + " di attesa")


static func tempo(m: int) -> String:
	if m <= 0:
		return ""
	if m >= 2880:  # da due giorni in su le ore non dicono più niente: un nocino riposa 40 giorni, non 960 ore
		return "%d giorni" % roundi(m / 1440.0)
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
	return str(t.get("slug", "")).capitalize()


static func _numero(v: Variant) -> float:
	return 0.0 if v == null else float(v)
