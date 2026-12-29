class_name Risposte
extends RefCounted
## La nonna senza IA: riconosce le domande di chi cucina con poche regole e risponde SOLO con quello che c'è nelle
## schede. Nessuna frase qui aggiunge fatti: se la scheda non lo dice, la nonna dice che non lo sa.
## Le domande su una ricetta stanno in risposte_ricetta.gd, qui si capisce di che cosa si parla.

const NON_VERIFICATO := "Questo non lo trovo nel mio ricettario, e non voglio inventare."
const SENZA_RETE := "Senza la rete posso dirti solo quello che c'è nel ricettario."
const PIATTO_IGNOTO := "Quel piatto nel mio ricettario non c'è, e non voglio inventare. Guarda fra le ricette quelle che ho."
const SALUTO := "Ciao! Siediti, scegli una ricetta e cuciniamo."
const PREGO := "Di niente. Quando vuoi, sono qui."
const CHI_SONO := "Sono Nonna Ninetta, un personaggio di questo gioco, non una persona. Adesso non uso l'intelligenza artificiale: ti dico quello che è scritto nel ricettario."
const AIUTO := "Chiedimi di una ricetta: ingredienti e dosi, tempi, forno, passi, consigli o storia. Oppure dimmi cosa hai in casa e cerco cosa cucinare."
## Parole che da sole non dicono di quale piatto o ingrediente si parla
const VUOTE := ["come", "cosa", "quali", "quale", "quando", "quanto", "quanta", "quanti", "quante", "della", "delle", "dello", "degli",
	"alla", "allo", "alle", "nella", "ricetta", "ricette", "piatto", "piatti", "nonna", "ninetta", "faccio", "fare", "fanno", "preparo",
	"prepara", "preparare", "cucina", "cucino", "cucinare", "mangio", "mangiare", "serve", "servono", "ingredienti", "tempo", "storia",
	"origine", "fonte", "fonti", "festa", "questo", "questa", "quello", "quella", "dimmi", "vorrei", "voglio", "sono", "senza", "forno",
	"fuoco", "pane", "verdure", "casa", "oggi", "stasera", "domani", "adesso", "qualcosa", "voglia", "posso", "puoi", "solo", "anche",
	"molto", "poco", "secchi", "secche", "nata", "nato", "persone", "porzioni", "pezzi", "impasto", "ricettario", "consigli", "consiglio", "proponi"]


## {testo, ricette: [slug]}. `aperta` è la ricetta sullo schermo (o {}), `passo` l'indice se si sta cucinando (o −1)
static func rispondi(domanda: String, ricette: Array, aperta: Dictionary, passo: int) -> Dictionary:
	var parole := Ricerca.parole(domanda)
	var q := " ".join(parole)  # minuscolo, senza accenti né punteggiatura: «l'olio» diventa «l olio»
	if q == "":
		return _esito(NON_VERIFICATO)
	var chiacchiera := _chiacchiera(q, parole)
	if chiacchiera != "":
		return _esito(chiacchiera)
	var nominata := _ricetta_detta(q, parole, ricette)
	if nominata.is_empty() and _piatto_ignoto(q, ricette):
		return _esito(PIATTO_IGNOTO)
	# «cosa cucino?» vale anche con una scheda aperta; in cucina «cosa preparo adesso» parla del passo
	if (nominata.is_empty() or q.begins_with("ho ")) and chiede_cosa_cucinare(q) and not (passo >= 0 and _ha(q, "\\b(adesso|ora|dopo|poi|prima)\\b")):
		return _proposta(q, parole, ricette)
	var r := aperta if nominata.is_empty() else nominata
	if not r.is_empty():
		var t := RisposteRicetta.rispondi(_senza_titolo(q, r), r, passo if r.get("slug") == aperta.get("slug") else -1)
		if t != "":
			return _esito(t, [str(r.slug)])
		if not nominata.is_empty():
			return _esito(NON_VERIFICATO, [str(r.slug)])
	# con una scheda aperta «calda o fredda?» parla di quella: altre ricette solo se si stanno cercando
	var altre := _cerca(parole, ricette) if r.is_empty() or _ha(q, "ricett|piatt|\\bcon\\b|\\bhai\\b|\\bc e\\b") else []
	if not altre.is_empty():
		return _elenco("Nel ricettario trovo", altre)
	return _esito(NON_VERIFICATO)


static func _esito(testo: String, ricette: Array = []) -> Dictionary:
	return {"testo": testo, "ricette": ricette}


static func _elenco(inizio: String, ricette: Array) -> Dictionary:
	var titoli := ricette.map(func(x: Dictionary) -> String: return str(x.titolo))
	return _esito("%s: %s." % [inizio, ", ".join(titoli)], ricette.map(func(x: Dictionary) -> String: return str(x.slug)))


static func _ha(testo: String, modello: String) -> bool:
	return RegEx.create_from_string(modello).search(testo) != null


static func _piano(testo: Variant) -> String:
	return "" if testo == null else " ".join(Ricerca.parole(str(testo)))


## Saluti, grazie, «chi sei», «cosa sai fare»: solo se la domanda non chiede altro
static func _chiacchiera(q: String, parole: PackedStringArray) -> String:
	if _ha(q, "^(ciao|buongiorno|buonasera|salve)( (nonna|ninetta|come|stai|va|tutto|bene))*$"):
		return SALUTO
	if parole.has("grazie") and parole.size() <= 4:
		return PREGO
	if _ha(q, "\\bchi sei\\b|\\bsei (un |una )?(persona|robot|programma|intelligenza|ia|bot|computer|vera|viva)\\b"):
		return CHI_SONO
	if _ha(q, "cosa sai fare|cosa posso chiederti|come funziona|^aiuto$|^che cosa sai$"):
		return AIUTO
	return ""


## La ricetta nominata nella domanda: il titolo intero, il nome dialettale o una parola del nome che sia solo sua
static func _ricetta_detta(q: String, parole: PackedStringArray, ricette: Array) -> Dictionary:
	for r: Dictionary in ricette:
		var dialetto := _piano(r.get("titolo_dialetto"))
		if (" %s " % q).contains(" %s " % _piano(r.titolo)) or (dialetto != "" and (" %s " % q).contains(" %s " % dialetto)):
			return r
	for p in parole:
		if p.length() < 4 or p in VUOTE:
			continue
		var trovate := ricette.filter(func(r: Dictionary) -> bool:
			return Array(Ricerca.parole(str(r.titolo))).any(func(t: String) -> bool: return _combacia(p, t)))
		if trovate.size() != 1:
			continue
		# «zuppa di pesce» non è la zuppa di ceci: se dopo il nome c'è qualcosa che quella scheda non ha, è un altro piatto
		var m := RegEx.create_from_string("\\b%s (di|del|della|dei|alla|al|con) (\\w+)" % p).search(q)
		if m and not m.get_string(2) in VUOTE and not _ha_parola(testo_intero(trovate[0]), m.get_string(2)):
			return {}
		return trovate[0]
	return {}


## Uguali, o diverse solo per l'ultima vocale («pasticciotti» è il pasticciotto, «ceci» il cece)
static func _combacia(a: String, b: String) -> bool:
	return a == b or (a.length() > 3 and a.length() == b.length() and a.left(-1) == b.left(-1) and "aeio".contains(a.right(1)) and "aeio".contains(b.right(1)))


## La parola intera nel testo: «lasagna» non è le «lasagnette»
static func _ha_parola(testo: String, parola: String) -> bool:
	return Array(testo.split(" ", false)).any(func(t: String) -> bool: return _combacia(parola, t))


## Tutto quello che una scheda dice, in parole nude: calcolato una volta e tenuto nella scheda
static func testo_intero(r: Dictionary) -> String:
	if not r.has("_tutto"):
		var pezzi: Array[String] = []
		for k: String in ["titolo", "titolo_dialetto", "descrizione", "consigli", "storia"]:
			pezzi.append(_piano(r.get(k)))
		for i: Dictionary in r.get("ingredienti", []):
			pezzi.append(_piano(i.get("nome")))
		for k: String in ["utensili", "tecniche"]:
			for x: Variant in r.get(k, []):
				pezzi.append(_piano(x))
		for p: Dictionary in r.get("passi", []):
			pezzi.append(_piano(p.get("testo")) + " " + _piano(p.get("nota")))
		r["_tutto"] = " ".join(pezzi)
	return r["_tutto"]


## «Come si fa il risotto?»: se la parola del piatto non compare in nessuna scheda, non si risponde con un'altra
static func _piatto_ignoto(q: String, ricette: Array) -> bool:
	const DOMANDA := "\\b(?:come (?:si )?(?:fa|fanno|preparo|prepara|preparano|cucino|cucina|cucinano|faccio)|ricetta (?:di|del|della|dei|delle|per)|(?:ingredienti|dosi|tempo) (?:per|di|del|della|dei|delle)|quanto (?:ci )?(?:vuole|serve|metto) per)(?: fare| preparare| cucinare)?(?: il| lo| la| i| gli| le| l| un| una| uno)? (\\w+)"
	var m := RegEx.create_from_string(DOMANDA).search(q)
	if not m or ricette.is_empty():
		return false
	var p := m.get_string(1)
	if p.length() < 4 or p in VUOTE or p.is_valid_int() or RisposteRicetta.NUMERI.has(p):
		return false
	return not ricette.any(func(r: Dictionary) -> bool: return _ha_parola(testo_intero(r), p))


## Il nome del piatto non deve far scattare le regole («agnello al forno» non è una domanda sul forno)
static func _senza_titolo(q: String, r: Dictionary) -> String:
	var s := " %s " % q
	for nome: String in [_piano(r.get("titolo")), _piano(r.get("titolo_dialetto"))]:
		if nome != "":
			s = s.replace(" %s " % nome, " ")
	return s.strip_edges()


## La domanda è «cosa cucino?» e non parla di una ricetta precisa
static func chiede_cosa_cucinare(q: String) -> bool:
	return _ha(q, "\\b(cosa|che) (posso )?(cucino|cucinare|preparo|preparare|mangio|mangiare)\\b|\\b(proponi|proponimi|consigliami)\\b|\\bmi consigli (un|una|qualcosa|qualche|che)\\b|\\b(qualcosa|qualche ricetta|una ricetta|un piatto|un dolce|dei dolci)\\b|\\b(che|quale|quali) (ricett\\w|dolc[ei]|piatti|primo|primi|secondi)\\b|\\b(ricette|piatti) (con|per|di)\\b|cosa (faccio|preparo|cucino) con|^ho (un po di |dei |delle |del |della |degli |le |i |solo )")


## Scelta fra le ricette: per tipo, tempo, difficoltà, stagione, festa o ingredienti
static func _proposta(q: String, parole: PackedStringArray, ricette: Array) -> Dictionary:
	# «vegetariano», «senza uova»: decide Ricerca.proponi, che quelle non le fa passare mai
	if not Ricerca.vietati(q).is_empty():
		var p := Ricerca.proponi(ricette, q)
		if not p.trovate:
			return _esito("Con quello che mi dici nel ricettario non trovo niente.")
		return _elenco("Ti direi", ricette.filter(func(r: Dictionary) -> bool: return (p.ricette as Array).has(str(r.slug))))
	var scelte := ricette.duplicate()
	var filtri := 0
	const TIPI := {"dolce": "dolci", "dolci": "dolci", "pasta": "pasta", "legumi": "legumi", "fritto": "fritti", "fritti": "fritti",
		"verdura": "verdure", "verdure": "verdure", "carne": "secondi", "secondo": "secondi", "secondi": "secondi", "antipasto": "antipasti", "antipasti": "antipasti"}
	for p in parole:
		if TIPI.has(p):
			scelte = scelte.filter(func(r: Dictionary) -> bool: return r.get("categoria") == TIPI[p])
			filtri += 1
			break
	if _ha(q, Ricerca.VELOCE):
		scelte = scelte.filter(Ricerca.veloce)
		filtri += 1
	if _ha(q, "\\b(facile|facili|semplice|semplici)\\b"):
		scelte = scelte.filter(func(r: Dictionary) -> bool: return int(float(r.get("difficolta", 0))) == 1)
		filtri += 1
	var stagione := ""
	for s: String in Ricerca.STAGIONI:
		if parole.has(s):
			stagione = s
	if stagione == "" and parole.has("stagione"):
		stagione = String(Ricettario.stagione)
	if stagione != "":
		scelte = scelte.filter(func(r: Dictionary) -> bool: return (r.get("stagioni", []) as Array).has(stagione))
		filtri += 1
	for festa: String in Ricerca.FESTE:
		if parole.has(festa):
			scelte = scelte.filter(func(r: Dictionary) -> bool: return Ricerca.della_festa(r, festa))
			filtri += 1
			break
	# le parole che restano sono ingredienti («ho dei ceci»)
	var resto := PackedStringArray()
	for p in parole:
		if p.length() > 3 and not p in VUOTE and not TIPI.has(p) and not _ha(p, "^(veloc|facil|semplic|rapid|fretta|presto|subito|primavera|estate|autunno|inverno|stagione|natale|immacolata|martino|giuseppe|pasqua|carnevale|proponimi|consigliami|consigli|ricette|piatti|qualche)"):
			resto.append(p)
	if not resto.is_empty():
		var con := _cerca(resto, scelte)
		if not con.is_empty():
			return _elenco("Nel ricettario trovo", con)
		# «ho dei ricci»: un ingrediente che non c'è non si sostituisce con un piatto a caso
		if filtri == 0 and _ha(q, "^ho | con "):
			return _esito("Con quello che mi dici nel ricettario non trovo niente.")
	if filtri == 0:
		var di_ora := ricette.filter(func(r: Dictionary) -> bool: return (r.get("stagioni", []) as Array).has(String(Ricettario.stagione)))
		if di_ora.is_empty():
			return _esito("Dimmi cosa hai in casa, o che voglia hai: un dolce, una pasta, qualcosa di veloce.")
		return _elenco("Di stagione adesso ho", di_ora.slice(0, 3))
	if scelte.is_empty():
		return _esito("Con quello che mi dici nel ricettario non trovo niente.")
	return _elenco("Ti direi", scelte.slice(0, 3))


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
		var h := _piano(Ricerca.paglia(r))
		for f: Dictionary in r.get("festivita", []):
			h += " " + _piano(f.get("nome"))
		h += " " + " ".join(PackedStringArray(r.get("stagioni", [])))
		var n := 0
		for p: String in utili:
			if _ha_parola(h, p):
				n += 1
		if n > 0:
			punti.append([n, i])
	punti.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0] if a[0] != b[0] else a[1] < b[1])
	return punti.slice(0, 3).map(func(x: Array) -> Dictionary: return ricette[x[1]])
