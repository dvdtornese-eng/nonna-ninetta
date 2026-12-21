class_name Risposte
extends RefCounted
## La nonna senza IA: risponde solo con quello che c'è nel ricettario, altrimenti dice che non lo sa.
## Nessuna frase qui aggiunge fatti: tutto viene dalle schede.

const NON_VERIFICATO := "Questo non lo trovo nel mio ricettario, e non voglio inventare. Chiedi alla redazione di controllare."
const SENZA_RETE := "Senza la rete posso dirti solo quello che c'è nel ricettario."
## Parole che da sole non dicono di quale piatto si parla
const VUOTE := ["come", "cosa", "quali", "quando", "quanto", "della", "delle", "dello", "degli", "alla", "allo", "alle", "nella",
	"ricetta", "ricette", "piatto", "nonna", "faccio", "fare", "fanno", "preparo", "prepara", "cucina", "cucino", "serve", "servono",
	"ingredienti", "tempo", "storia", "origine", "fonte", "fonti", "festa", "questo", "questa", "dimmi", "vorrei", "sono", "senza"]


## {testo, ricette: [slug]}. `aperta` è la ricetta sullo schermo (o {}), `passo` l'indice se si sta cucinando (o −1)
static func rispondi(domanda: String, ricette: Array, aperta: Dictionary, passo: int) -> Dictionary:
	var q := Ricerca.piano(domanda).strip_edges()
	var parole := Ricerca.parole(domanda)
	if not parole.is_empty() and parole[0] in ["ciao", "buongiorno", "buonasera", "salve"]:
		return _esito("Ciao! Siediti, scegli una ricetta e cuciniamo.")
	var r := _ricetta_detta(q, parole, ricette)
	if r.is_empty():
		r = aperta
	if not r.is_empty():
		var t := _sulla_ricetta(q, r, passo if r == aperta else -1)
		if t != "":
			return _esito(t, [str(r.slug)])
	var altre := _cerca(parole, ricette)
	if not altre.is_empty():
		var titoli := altre.map(func(x: Dictionary) -> String: return str(x.titolo))
		return _esito("Nel ricettario trovo: %s." % ", ".join(titoli), altre.map(func(x: Dictionary) -> String: return str(x.slug)))
	return _esito(NON_VERIFICATO)


static func _esito(testo: String, ricette: Array = []) -> Dictionary:
	return {"testo": testo, "ricette": ricette}


## La ricetta nominata nella domanda: il titolo intero, il nome dialettale o una parola del nome che sia solo sua
static func _ricetta_detta(q: String, parole: PackedStringArray, ricette: Array) -> Dictionary:
	for r: Dictionary in ricette:
		var dialetto := str(r.get("titolo_dialetto", "")) if r.get("titolo_dialetto") != null else ""
		if q.contains(Ricerca.piano(str(r.titolo))) or (dialetto != "" and q.contains(Ricerca.piano(dialetto))):
			return r
	for p in parole:
		if p.length() < 4 or p in VUOTE:
			continue
		var trovate := ricette.filter(func(r: Dictionary) -> bool: return Ricerca.parole(str(r.titolo)).has(p))
		if trovate.size() == 1:
			return trovate[0]
	return {}


static func _sulla_ricetta(q: String, r: Dictionary, passo: int) -> String:
	if _ha(q, "ingredient|serve|servono|spesa|comprare"):
		var nomi := (r.get("ingredienti", []) as Array).map(func(i: Dictionary) -> String: return str(i.nome).to_lower())
		return "Per %s servono: %s. Le dosi sono nella scheda." % [r.titolo, ", ".join(nomi)]
	if _ha(q, "tempo|quanto ci|ore\\b|minuti|durata"):
		var t := Formati.tempo(Formati.minuti(r))
		var att := Formati.attesa(r)
		return "%s: %s%s." % [r.titolo, t if t != "" else "il tempo non è indicato", ", più " + Formati.tempo(att) + " di attesa" if att > 0 else ""]
	if _ha(q, "storia|origine|tradizion|quando|festa"):
		var s := str(r.get("storia", "")) if r.get("storia") != null else ""
		if s == "":
			s = str(r.get("origine", "")) if r.get("origine") != null else ""
		return s if s != "" else NON_VERIFICATO
	if _ha(q, "fonte|fonti|dove l'hai|chi lo dice|verific"):
		var v := str(r.get("verifica", "")) if r.get("verifica") != null else ""
		return "Per %s ho %d fonti, sono in fondo alla scheda. %s" % [r.titolo, (r.get("fonti", []) as Array).size(), v]
	var passi: Array = r.get("passi", [])
	if passo >= 0 and passo < passi.size():
		var nota := str(passi[passo].get("nota", ""))
		return nota if nota != "" else str(passi[passo].testo)
	return ""


static func _ha(testo: String, modello: String) -> bool:
	return RegEx.create_from_string(modello).search(testo) != null


## Cercando per ingrediente, festa o stagione: al massimo tre ricette
static func _cerca(parole: PackedStringArray, ricette: Array) -> Array:
	var utili: Array = []
	for p in parole:
		if p.length() > 3 and not p in VUOTE:
			utili.append(p)
	if utili.is_empty():
		return []
	var punti: Array = []
	for i in ricette.size():
		var r: Dictionary = ricette[i]
		var h := Ricerca.paglia(r)
		for f: Dictionary in r.get("festivita", []):
			h += " " + Ricerca.piano(str(f.nome))
		h += " " + " ".join(PackedStringArray(r.get("stagioni", [])))
		var n := 0
		for p: String in utili:
			if h.contains(p.left(maxi(4, p.length() - 1))):
				n += 1
		if n > 0:
			punti.append([n, i])
	punti.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0] if a[0] != b[0] else a[1] < b[1])
	return punti.slice(0, 3).map(func(x: Array) -> Dictionary: return ricette[x[1]])
