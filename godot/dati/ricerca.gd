class_name Ricerca
extends RefCounted
## Ricerca e filtri del ricettario: senza accenti, per nome, dialetto, descrizione e ingredienti (come gioco.js).

const FILTRI := ["q", "categoria", "classificazione", "stagione", "festivita", "tempo", "difficolta"]
const ACCENTI := {"à": "a", "á": "a", "â": "a", "ä": "a", "è": "e", "é": "e", "ê": "e", "ë": "e",
	"ì": "i", "í": "i", "î": "i", "ï": "i", "ò": "o", "ó": "o", "ô": "o", "ö": "o",
	"ù": "u", "ú": "u", "û": "u", "ü": "u", "ç": "c", "ñ": "n"}
## Parole di chi chiede, capite allo stesso modo da «Proponi» e dalla nonna senza IA
const VELOCE := "\\b(veloce|veloci|fretta|presto|subito|rapid[oaie]|poco tempo)\\b"
const STAGIONI := ["primavera", "estate", "autunno", "inverno"]
const FESTE := ["natale", "immacolata", "martino", "giuseppe", "pasqua", "carnevale"]
const DOLCE := ["dolce", "dolci", "colazione", "merenda"]
const UOVA := ["uovo", "uova", "tuorlo", "tuorli", "albume", "albumi"]
const SEPARATORI := [" ", "\t", "\n", ",", ".", ";", ":", "!", "?", "'", "’", "(", ")", "«", "»", "\"", "/", "-"]


static func filtri_vuoti() -> Dictionary:
	var f := {}
	for k: String in FILTRI:
		f[k] = ""
	return f


## Minuscolo e senza accenti: «Cèci» e «ceci» per chi cerca sono la stessa cosa
static func piano(testo: String) -> String:
	var s := testo.to_lower()
	for k: String in ACCENTI:
		if s.contains(k):
			s = s.replace(k, ACCENTI[k])
	return s


## Le parole di una frase, già senza accenti
static func parole(testo: String) -> PackedStringArray:
	var s := piano(testo)
	for c: String in SEPARATORI:
		s = s.replace(c, " ")
	return s.split(" ", false)


## Il testo in cui si cerca, calcolato una volta per ricetta e tenuto dentro la scheda
static func paglia(r: Dictionary) -> String:
	if not r.has("_paglia"):
		var pezzi: Array[String] = []
		for k: String in ["titolo", "titolo_dialetto", "descrizione"]:
			if r.get(k) != null:
				pezzi.append(str(r.get(k, "")))
		for i: Dictionary in r.get("ingredienti", []):
			pezzi.append(str(i.get("nome", "")))
		r["_paglia"] = piano(" ".join(pezzi))
	return r["_paglia"]


## Chi ha le parole cercate nel nome viene prima; se non si trova niente si riprova senza l'ultima vocale
## («cece» trova i ceci, «melanzana» le melanzane)
static func filtra(ricette: Array, f: Dictionary) -> Array:
	var cercate := parole(str(f.get("q", "")))
	var trovate := ricette.filter(func(r: Dictionary) -> bool: return _passa(r, f, cercate))
	if cercate.is_empty():
		return trovate
	if trovate.is_empty():
		var radici := PackedStringArray()
		for p in cercate:
			radici.append(p.left(p.length() - 1) if p.length() > 3 and "aeio".contains(p.right(1)) else p)
		cercate = radici
		trovate = ricette.filter(func(r: Dictionary) -> bool: return _passa(r, f, cercate))
	var nel_nome := func(r: Dictionary) -> bool:
		var nome := piano(str(r.get("titolo", "")))
		return Array(cercate).all(func(p: String) -> bool: return nome.contains(p))
	return trovate.filter(nel_nome) + trovate.filter(func(r: Dictionary) -> bool: return not nel_nome.call(r))


## Quanti filtri (oltre a ricerca e categoria) sono accesi: si scrive sul tasto «Filtri · 2»
static func quanti_altri(f: Dictionary) -> int:
	var n := 0
	for k: String in ["classificazione", "stagione", "festivita", "tempo", "difficolta"]:
		if str(f.get(k, "")) != "":
			n += 1
	return n


static func _passa(r: Dictionary, f: Dictionary, cercate: PackedStringArray) -> bool:
	if not cercate.is_empty():
		var h := paglia(r)
		for p in cercate:
			if not h.contains(p):
				return false
	if f.get("categoria", "") != "" and r.get("categoria") != f.categoria:
		return false
	if f.get("classificazione", "") != "" and r.get("classificazione") != f.classificazione:
		return false
	if f.get("stagione", "") != "" and not (r.get("stagioni", []) as Array).has(f.stagione):
		return false
	if f.get("festivita", "") != "" and not (r.get("festivita", []) as Array).any(func(x: Dictionary) -> bool: return x.chiave == f.festivita):
		return false
	if f.get("difficolta", "") != "" and str(int(float(r.get("difficolta", 0)))) != str(f.difficolta):
		return false
	var t := str(f.get("tempo", ""))
	if t != "":
		var m := Formati.minuti(r) + Formati.attesa(r)
		# senza il tempo di lavoro non si promette «in 30 minuti»: resta solo «più di un'ora», se lo dice già l'attesa
		if Formati.minuti(r) <= 0 and (t != "lungo" or m <= 60):
			return false
		if (t == "30" and m > 30) or (t == "60" and m > 60) or (t == "lungo" and m <= 60):
			return false
	return true


## L'acqua per ammollare, lessare o sciacquare non è quella dell'elenco: lì sta la dose dell'impasto o dello sciroppo
const ACQUA_DI_SERVIZIO := "(ammollo (in |nell.)acqua|a bagno[^.]*?acqua|cambiando l.acqua|secondi nell.acqua|acqua (salata|nuova|fresca|bollente|di mare|di cottura|raccolta|delle cozze|in ammollo))"


## Gli ingredienti nominati in un passo (solo quelli che la scheda elenca): il passo non li dichiara, si riconoscono
## dal nome. Si confronta la radice della prima parola utile («ceci» vale «cece») per non confondere «olio» e «olive».
## Se la scheda ha due volte la stessa cosa (lo zucchero della frolla e quello della crema) resta quella della parte
## di cui parla il passo: la parte è la prima parola della nota, e la dicono gli altri ingredienti nominati.
static func ingredienti_del_passo(r: Dictionary, testo: String) -> Array:
	var dette := parole(testo)
	var di_servizio := RegEx.create_from_string(ACQUA_DI_SERVIZIO)
	var senza := parole(di_servizio.sub(testo.to_lower(), " ", true))  # ciò che resta tolta l'acqua di servizio
	var ingredienti: Array = r.get("ingredienti", [])
	var trovati: Array = []
	var chi: Array[String] = []  ## prima parola del nome di ognuno
	var parte: Array[String] = []  ## «frolla», «crema»… o ""
	for k in ingredienti.size():
		var nome := parole(str(ingredienti[k].get("nome", "")))
		var nota: Variant = ingredienti[k].get("nota")
		var sua := parole("" if nota == null else str(nota).get_slice(";", 0))
		chi.append("" if nome.is_empty() else nome[0])
		parte.append(sua[0] if sua.size() == 1 else "")  # «frolla» è una parte, «per il ripieno» no
		if not nome.is_empty() and _nominato(nome[0], senza if nome[0] == "acqua" else dette):
			trovati.append(k)
	# quanto il passo parla di ogni parte: il suo nome detto, più gli ingredienti che stanno solo lì
	var voti := {}
	for k in parte.size():
		if parte[k] != "" and not voti.has(parte[k]):
			voti[parte[k]] = 1 if parte[k] in dette else 0
	for k: int in trovati:
		if parte[k] != "" and chi.count(chi[k]) == 1:
			voti[parte[k]] += 1
	return trovati.filter(func(k: int) -> bool:
		var meglio := 0
		for altro: int in trovati:
			if chi[altro] == chi[k]:
				meglio = maxi(meglio, int(voti.get(parte[altro], 0)))
		return meglio == 0 or int(voti.get(parte[k], 0)) == meglio)


## «tuorli» e «albumi» sono le uova della scheda; il resto si riconosce dalla parola, al singolare o al plurale
static func _nominato(prima: String, dette: PackedStringArray) -> bool:
	if prima in ["uova", "uovo"] and Array(dette).any(func(p: String) -> bool: return p in UOVA):
		return true
	var radice := prima.left(prima.length() - 1) if prima.length() > 3 else prima
	for p in dette:
		if p == prima or (p.begins_with(radice) and p.length() == radice.length() + 1 and "aeiou".contains(p.right(1))):
			return true
	return false


## Pronta in mezz'ora, attese comprese: senza il tempo di lavoro non si promette
static func veloce(r: Dictionary) -> bool:
	return Formati.minuti(r) > 0 and Formati.minuti(r) + Formati.attesa(r) <= 30


static func della_festa(r: Dictionary, festa: String) -> bool:
	return (r.get("festivita", []) as Array).any(func(f: Dictionary) -> bool:
		return piano("%s %s" % [f.get("nome", ""), f.get("chiave", "")]).contains(festa))


## «Nonna, cosa preparo?» senza rete: le tre ricette che rispondono meglio (parole in comune, veloce, dolce,
## stagione, festa; i pesi sono quelli di ricettario.php), se no le prime tre
static func proponi(ricette: Array, richiesta: String) -> Dictionary:
	var cercate := parole(richiesta)
	var presto := RegEx.create_from_string(VELOCE).search(" ".join(cercate)) != null
	var dolce := false
	var festa := false  # «per una festa», senza dire quale
	var stagioni: Array[String] = []
	var feste: Array[String] = []
	var resto: Array[String] = []  # le parole da cercare nelle schede
	for p in cercate:
		if p in DOLCE:
			dolce = true
		elif p in STAGIONI:
			stagioni.append(p)
		elif p == "stagione":
			stagioni.append(String(Ricettario.stagione))
		elif p in FESTE:
			feste.append(p)
		elif p in ["festa", "feste"]:
			festa = true
		elif p.length() > 3 and RegEx.create_from_string(VELOCE).search(p) == null:
			resto.append(p)
	var punti: Array = []
	for i in ricette.size():
		var r: Dictionary = ricette[i]
		var h := paglia(r)
		var n := 0
		for p in resto:
			if h.contains(p.left(maxi(4, p.length() - 2))):
				n += 2
		if presto and veloce(r):
			n += 3
		if dolce and r.get("categoria") == "dolci":
			n += 3
		if stagioni.any(func(s: String) -> bool: return (r.get("stagioni", []) as Array).has(s)):
			n += 3
		if feste.any(func(x: String) -> bool: return della_festa(r, x)) or (festa and not (r.get("festivita", []) as Array).is_empty()):
			n += 3
		punti.append([n, i])
	punti.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0] if a[0] != b[0] else a[1] < b[1])
	var trovate := punti.filter(func(x: Array) -> bool: return x[0] > 0)
	var scelte: Array = (trovate if not trovate.is_empty() else punti).slice(0, 3)
	return {"trovate": not trovate.is_empty(), "ricette": scelte.map(func(x: Array) -> String: return str(ricette[x[1]].slug))}
