class_name Ricerca
extends RefCounted
## Ricerca e filtri del ricettario: senza accenti, per nome, dialetto, descrizione e ingredienti (come gioco.js).

const FILTRI := ["q", "categoria", "classificazione", "stagione", "festivita", "tempo", "difficolta"]
const ACCENTI := {"à": "a", "á": "a", "â": "a", "ä": "a", "è": "e", "é": "e", "ê": "e", "ë": "e",
	"ì": "i", "í": "i", "î": "i", "ï": "i", "ò": "o", "ó": "o", "ô": "o", "ö": "o",
	"ù": "u", "ú": "u", "û": "u", "ü": "u", "ç": "c", "ñ": "n"}
## Che cosa è «carne», «pesce», «uova»… dai nomi degli ingredienti. Stesse parole di NN_CIBI in lib/ricettario.php (una prova
## le confronta): si cambiano insieme
const CIBI := {
	"carne": "carne|carni|manzo|bue|vitell|maiale|suin|agnell|capretto|montone|pollo|polli|pollastr|gallin|cappon|tacchin|coniglio|piccion|fegat|rigagli|animelle|cervell|midollo|lingua|trippa|ossobuco|ossa|creste|bistecc|costolett|salsicc|salame|salami|mortadell|cotechin|zampon|prosciutt|pancett|guancial|speck|lardo|strutto|cotenn|brodo(?! vegetale| di verdur)|gelatina|colla di pesce",
	"pesce": "pesce|pesci|acciug|alici|tonno|baccal|merluzz|cozz|vongol|seppi|polpo|polipo|calamar|totan|gamber|scamp|aragost|ostric|anguill|sarda|sarde|sardin|trigli|sogliol|spigol|orata|cefalo|frutti di mare|ricci di mare|colla di pesce",
	"maiale": "maiale|suin|strutto|lardo|pancett|guancial|prosciutt|salsicc|salame|salami|mortadell|cotechin|zampon|cotenn|speck",
	"uova": "uov|tuorl|album|chiare|maionese|pan di spagna|savoiard|pasta frolla|crema",
	"latte": "latte(?! di mandorl)|burro(?! di cacao)|panna|formagg|cacio|parmigian|pecorin|ricott|mozzarell|mascarpon|provol|groviera|gruviera|scamorz|stracchin|raviggiol|besciamell|pasta frolla|pasta sfoglia|crema",
	"formaggio": "formagg|cacio|parmigian|pecorin|ricott|mozzarell|mascarpon|provol|groviera|gruviera|scamorz|stracchin|raviggiol",
	"glutine": "farin(?!a di riso|a di mais|a di patate)|semol|pane|panin|pangrattat|pasta(?! di mandorl)|maccheron|spaghett|orecchiett|tagliatell|pappardell|sagne|orzo|farro|grano|savoiard|biscott|pan di spagna|frisell|crusca|ostie|besciamell|birra|lievito \\(pasta",
	"alcol": "alcol|(?<!aceto di )vino|marsala|rum|cognac|liquor|alchermes|alkermes|maraschino|acquavite|rosolio|birra|brandy|grappa",
	"miele": "miele",
	"pasta": "semol|maccheron|spaghett|orecchiett|tagliatell|pappardell|sagne|pasta(?! frolla| sfoglia| matta| di mandorl| di pane)",
	"zucchero": "zucchero|pasta frolla|pan di spagna|savoiard|marmellata|confettura|confettini|candit|cotognata",
}
## parole della richiesta che non dicono che cosa si cerca (NN_PAROLE_VUOTE)
const PAROLE_VUOTE := ["nonna", "cosa", "che", "con", "per", "del", "dei", "della", "delle", "degli", "dello", "nel", "nella", "nelle", "alla", "alle", "allo", "agli", "dal", "dalla", "sul", "sulla", "una", "uno", "gli", "non", "mio", "mia", "miei", "anche", "poco", "molto", "tanto", "troppo", "bene", "come", "quale", "quali", "quanto", "quando", "dove", "questo", "questa", "quello", "quella", "sono", "sei", "abbiamo", "avete", "hai", "voglio", "vorrei", "voglia", "puoi", "posso", "devo", "faccio", "fare", "fai", "farei", "preparo", "prepara", "preparare", "preparazione", "cucino", "cucinare", "cucina", "mangio", "mangiare", "consigli", "consiglia", "consigliami", "proponi", "proponimi", "dammi", "dimmi", "fammi", "metto", "mette", "serve", "usare", "uso", "qualcosa", "qualche", "piatto", "piatti", "ricetta", "ricette", "stasera", "stamattina", "oggi", "domani", "pranzo", "cena", "casa", "frigo", "avanzo", "avanzi", "buono", "buona", "semplice", "facile", "leggero", "leggera", "caldo", "calda", "fresco", "fresca", "sale", "acqua", "pepe", "puo", "cucini", "deve", "cuocere", "cuoce", "vuole", "tempo", "fretta", "accendere", "tutto", "solo", "magari", "grazie", "ciao", "ospiti", "bambini", "famiglia", "tradizione"]
## «primo», «contorno»… → le categorie (NN_PORTATE)
const PORTATE := {"primo": ["pasta", "minestre", "risotti"], "primi": ["pasta", "minestre", "risotti"], "secondo": ["secondi"], "secondi": ["secondi"], "contorno": ["verdure"], "contorni": ["verdure"], "verdura": ["verdure"], "verdure": ["verdure"], "antipasto": ["antipasti"], "antipasti": ["antipasti"], "minestra": ["minestre"], "minestre": ["minestre"], "risotto": ["risotti"], "risotti": ["risotti"], "fritto": ["fritti"], "fritti": ["fritti"], "fritta": ["fritti"], "legumi": ["legumi"], "conserva": ["conserve"], "conserve": ["conserve"], "bevanda": ["bevande"], "bevande": ["bevande"], "dolce": ["dolci"], "dolci": ["dolci"], "colazione": ["dolci"], "merenda": ["dolci"]}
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
## «Nonna, cosa preparo?» senza rete, come nn_proponi del server: «senza X», vegetariano e vegano scartano sempre,
## il resto deve esserci tutto, la stagione ordina soltanto. Se niente risponde, `trovate` è falso e si rendono le più
## vicine, mai una di quelle scartate.
static func proponi(ricette: Array, richiesta: String, oggi: String = String(Ricettario.stagione)) -> Dictionary:
	var letta := _leggi_richiesta(richiesta, oggi)
	var lista: Array = []
	for i in ricette.size():
		var r: Dictionary = ricette[i]
		var dialetto: Variant = r.get("titolo_dialetto")
		var titolo := piano("%s %s" % [r.get("titolo", ""), "" if dialetto == null else str(dialetto)])
		var nomi := PackedStringArray()
		for ing: Dictionary in r.get("ingredienti", []):
			nomi.append(str(ing.get("nome", "")))
		var cibo := titolo + " ; " + piano(" ; ".join(nomi))
		if (letta.vietati as Array).any(func(v: String) -> bool: return _ha_il_vietato(r, cibo, v)):
			continue
		var tempo := Formati.minuti(r)
		var vuole: Array[bool] = []  # ogni richiesta riconosciuta: vera o falsa per questa ricetta
		if letta.veloce:
			vuole.append(veloce(r))
		if not letta.portate.is_empty():
			vuole.append(r.get("categoria") in letta.portate)
		if letta.stagione != "":
			vuole.append((r.get("stagioni", []) as Array).has(letta.stagione))
		if letta.festa:
			vuole.append(not (r.get("festivita", []) as Array).is_empty())
		if not letta.feste.is_empty():
			vuole.append((letta.feste as Array).any(func(f: String) -> bool: return della_festa(r, f)))
		var nominate := 0
		var nel_titolo := 0
		for w: String in letta.parole:
			# «ho del pesce», «con la carne»: valgono tutti i pesci e le carni (la colla di pesce no)
			var re := RegEx.create_from_string("\\b(" + str(CIBI[w]) + ")") if w in ["carne", "pesce", "formaggio", "pasta"] else _cerca_parola(w)
			nominate += int(re.search(cibo.replace("colla di pesce", "gelatina")) != null)
			nel_titolo += int(re.search(titolo) != null)
		var categoria := str(r.get("categoria", ""))
		var pietanza := 0 if categoria in ["salse", "conserve", "bevande", "pane"] else (1 if categoria == "dolci" else 2)
		var ora := (r.get("stagioni", []) as Array).has(oggi)
		lista.append({"slug": str(r.slug), "tutte": not vuole.has(false), "ora": ora,
			"ordine": [nominate, vuole.count(true), nel_titolo, int(ora), pietanza, -i]})
	lista.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.ordine > b.ordine)
	var buone := lista.filter(func(x: Dictionary) -> bool: return x.tutte and (letta.parole.is_empty() or x.ordine[0] > 0))
	if not letta.parole.is_empty() and not buone.is_empty():
		var massimo: int = buone[0].ordine[0]
		buone = buone.filter(func(x: Dictionary) -> bool: return x.ordine[0] == massimo)
	# nessuna richiesta («cosa preparo?»): si propone quel che è di stagione
	if letta.parole.is_empty() and letta.vietati.is_empty() and not letta.veloce and letta.portate.is_empty() \
			and letta.stagione == "" and not letta.festa and letta.feste.is_empty():
		buone = buone.filter(func(x: Dictionary) -> bool: return x.ora)
	var scelte: Array = (buone if not buone.is_empty() else lista).slice(0, 3)
	return {"trovate": not buone.is_empty(), "ricette": scelte.map(func(x: Dictionary) -> String: return x.slug)}


## Ciò che la richiesta non vuole («senza uova e burro», «vegano», «celiaco»): vuoto se non esclude niente
static func vietati(richiesta: String) -> Array:
	return _leggi_richiesta(richiesta, "").vietati


static func _leggi_richiesta(richiesta: String, oggi: String) -> Dictionary:
	var q := " %s " % piano(richiesta.left(300)).replace("'", " ").replace("’", " ")
	# quello che non si vuole si toglie dalla domanda, così «niente dolci» non diventa «un dolce»
	var no: Array[String] = []
	if _trova(q, "\\bvegan"):
		no = ["carne", "pesce", "uova", "latte", "miele"]
	elif _trova(q, "\\bvegetarian"):
		no = ["carne", "pesce"]
	q = _togli(q, "\\b(vegan|vegetarian)\\w*")
	if _trova(q, "\\bceliac"):
		no.append("glutine")
	q = _togli(q, "\\bceliac\\w*")
	var senza_fretta := _trova(q, "\\b(senza|nessuna|non ho|niente) fretta\\b")
	var senza_tempo := _trova(q, "\\b(non ho|senza) (molto |tanto |troppo )?tempo\\b")
	q = _togli(q, "\\b(senza|nessuna|non ho|niente) fretta\\b|\\b(non ho|senza) (molto |tanto |troppo )?tempo\\b")
	const ARTICOLI := "(?:(?:il|lo|la|i|gli|le|l|un|uno|una|di|del|dello|della|dei|degli|delle|usare|accendere|mettere|mangiare) +)*"
	var nega := RegEx.create_from_string("\\b(?:senza|niente|non (?:ho|mangio|voglio|uso|posso mangiare|posso usare)|(?:intoller|allerg)\\w* +(?:a|al|alla|alle|agli|ai|all)) +" + ARTICOLI + "([a-z]+)")
	var ancora := RegEx.create_from_string("\\G(?: *, *| +(?:e|ne|o) +)" + ARTICOLI + "([a-z]+)")
	var m := nega.search(q)
	while m:
		no.append(m.get_string(1))
		var fine := m.get_end()
		# «senza uova e burro», «senza carne né pesce»: anche le parole legate alla prima
		var altra := ancora.search(q, fine)
		while altra and not altra.get_string(1) in PAROLE_VUOTE and not PORTATE.has(altra.get_string(1)) \
				and not _trova(altra.get_string(1), "^(veloc|presto|subito|di|senza|niente|stagion|fest)"):
			no.append(altra.get_string(1))
			fine = altra.get_end()
			altra = ancora.search(q, fine)
		q = q.substr(0, m.get_start()) + " " + q.substr(fine)
		m = nega.search(q)
	var presto := senza_tempo or (not senza_fretta and _trova(q, "\\b(veloc\\w*|presto|fretta|poco tempo|subito|svelt\\w*|rapid\\w*)\\b"))
	var stagione := ""
	for coppia: Array in [["primavera", "primaver"], ["estate", "estate|estiv"], ["autunno", "autunn"], ["inverno", "invern"]]:
		if _trova(q, "\\b(%s)" % coppia[1]):
			stagione = coppia[0]
	if stagione == "" and _trova(q, "\\bstagion"):
		stagione = oggi
	var feste: Array[String] = []
	for coppia: Array in [["natale", "natal"], ["pasqua", "pasqua"], ["immacolata", "immacolat"], ["giuseppe", "giuseppe"], ["martino", "martino"], ["carnevale", "carneval"]]:
		if _trova(q, "\\b(%s)" % coppia[1]):
			feste.append(coppia[0])
	var festa := feste.is_empty() and _trova(q, "\\bfest[ae]\\b")
	q = _togli(q, "\\b(veloc\\w*|presto|poco tempo|subito|svelt\\w*|rapid\\w*|primaver\\w*|estate|estiv\\w*|autunn\\w*|invern\\w*|stagion\\w*|natal\\w*|pasqua\\w*|immacolat\\w*|san giuseppe|san martino|carneval\\w*|fest[ae]|secondo me)\\b")
	var portate: Array = []
	var cercate: Array[String] = []
	for t: RegExMatch in RegEx.create_from_string("[a-z]+").search_all(q):
		var w := t.get_string()
		if PORTATE.has(w):
			portate.append_array(PORTATE[w])
		elif w.length() >= 3 and not w in PAROLE_VUOTE and not w in cercate:
			cercate.append(w)
	return {"vietati": no, "veloce": presto, "stagione": stagione, "feste": feste, "festa": festa, "portate": portate, "parole": cercate}


static func _ha_il_vietato(r: Dictionary, cibo: String, v: String) -> bool:
	if v == "forno":
		if (r.get("passi", []) as Array).any(func(p: Dictionary) -> bool: return str(p.get("luogo", "")) == "forno"):
			return true
		var dice := PackedStringArray([str(r.get("titolo", ""))])
		for p: Dictionary in r.get("passi", []):
			dice.append(str(p.get("testo", "")))
		var utensili: Variant = r.get("utensili")
		if utensili is Array:
			for u: Variant in utensili:
				dice.append(str(u))
		return _trova(piano(" ".join(dice)), "\\bforno\\b|\\binforn|\\bsforn")
	if v in ["dolci", "dolce"]:
		return r.get("categoria") == "dolci"
	var gruppo := str({"uovo": "uova", "latticini": "latte", "lattosio": "latte", "formaggi": "formaggio", "alcool": "alcol"}.get(v, v))
	if CIBI.has(gruppo):
		return _trova(cibo, "\\b(" + str(CIBI[gruppo]) + ")")
	return _cerca_parola(v).search(cibo) != null


## La parola al singolare o al plurale («ceci», «uova», «arancia»), e non le parole più lunghe
static func _cerca_parola(w: String) -> RegEx:
	var radice := w
	while radice != "" and "aeiou".contains(radice.right(1)):
		radice = radice.left(radice.length() - 1)
	if radice.ends_with("h"):
		radice = radice.left(radice.length() - 1)
	if radice.length() < 3:
		return RegEx.create_from_string("\\b" + w + "\\b")
	return RegEx.create_from_string("\\b" + radice + "(h?[aeiou]|ia|io|ie)\\b")


static func _trova(testo: String, espressione: String) -> bool:
	return RegEx.create_from_string(espressione).search(testo) != null


static func _togli(testo: String, espressione: String) -> String:
	return RegEx.create_from_string(espressione).sub(testo, " ", true)