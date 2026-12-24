extends RefCounted
## Che cosa si sta tagliando, dalle parole della ricetta. Vince il cibo che viene dopo il verbo del taglio
## («lavate le acciughe… tritate la cipolla»): prima i verbi che tagliano davvero, poi quelli che puliscono,
## poi il primo cibo nominato. Se il passo non ne nomina nessuno si leggono il titolo e gli ingredienti.

const Cibo := preload("res://cucina/cibo.gd")

## nome: parole da cercare (espressioni regolari, sempre da inizio parola). A pari posto vince chi sta più in alto.
const PAROLE := {
	&"cotognata": ["cotognata"],
	&"cotogna": ["(mel[ae] )?cotogn[ae]\\b"],
	&"baccala": ["baccal", "stoccafisso", "merluzzo"],
	&"pesce": ["pesc[ei]\\b", "cernia", "trigli[ae]", "tonno\\b", "orata", "spigola"],
	&"polpo": ["polp[oi]\\b"],
	&"seppia": ["seppi"],
	&"ricci": ["ricci[o]?\\b"],
	&"acciughe": ["acciug", "alici\\b"],
	&"pollo": ["pollo\\b", "pollastr", "gallina", "cappone"],
	&"rigaglie": ["rigagli", "animell", "fegat"],
	&"salume": ["lardon", "lardo\\b", "carnesecca", "carne secca", "prosciutt", "ventresc", "pancett"],
	&"carne": ["carne\\b(?! secca)", "vitell", "manzo", "agnell", "bistecc", "maiale", "coniglio"],
	&"sfoglia": ["sfoglia", "taglierin", "tagliatell"],
	&"biscotto": ["biscott"],
	&"cialda": ["cialda"],
	&"torta": ["torta\\b", "crostata", "ciambella", "pan di spagna"],
	&"mandorle": ["mandorle\\b"],  # «a mandorla» è la forma del taglio, non le mandorle
	&"noci": ["noci\\b", "noce\\b(?! moscata)", "nocciole"],
	&"capperi": ["capper"],
	&"fico": ["fich[i]\\b", "fico\\b"],
	&"mela": ["mel[ae]\\b"],
	&"arancia": ["aranc(i|ia|io|e)\\b"],
	&"limone": ["limon[ei]\\b"],
	&"carciofo": ["carciof"],
	&"fungo": ["fungh", "fungo\\b"],
	&"cardo": ["cardon", "sedan"],
	&"zucca": ["zucc(a|he)\\b"],
	&"zucchina": ["zucchin"],
	&"cetriolo": ["cetriol"],
	&"insalata": ["insalat", "lattug", "acetosa"],
	&"spinaci": ["spinac"],
	&"verza": ["cavol[oi] (verz|cappuccio)", "verz(a\\b|e\\b|ott)"],  # «cavolo verzotto»: il posto è quello di «cavolo»
	&"cavolo": ["cavol"],
	&"prezzemolo": ["prezzemol", "basilico", "menta\\b"],
	&"cipolla": ["cipoll", "sponzal"],
	&"pomodoro": ["pomodor"],
	&"aglio": ["aglio\\b", "spicch(i|io) d'aglio"],
	&"cicoria": ["cicori", "rap[ae]\\b", "verdur", "erbe\\b", "bietol"],
	&"carota": ["carot"],
	&"patata": ["patat"],
	&"peperone": ["peperoni\\b", "peperone\\b"],
	&"melanzana": ["melanzan", "petoncian"],
}
## solo imperativi: «tritato» o «tagliati» raccontano com'è già, non che cosa fare
const VERBI := [
	"\\b(tagli(a|ate|ala|ale|ali|alo|atela|atele|ateli|atelo)|tagliuzz(a|ate|ale)|ritagli(a|ate)|affett(a|ate|ale)|trit(a|ate|ala|ale|ali|atele)|spezz(a|ate)|spezzett(a|ate)|pest(a|ate|ale))\\b",
	"\\b(sbucci(a|ate|ale|ateli)|spell(a|ate|ali)|pulisci|pulite|pel(a|ate)|spin(a|ate)|togli(ete)?|apri(te)?)\\b",
]

static var _regex: Dictionary = {}


static func _ogni(testo: String, regola: String) -> Array[int]:
	if not _regex.has(regola):
		_regex[regola] = RegEx.create_from_string("\\b" + regola)
	var dove: Array[int] = []
	for m: RegExMatch in (_regex[regola] as RegEx).search_all(testo):
		dove.append(m.get_start())
	return dove


## Il cibo che il testo dice di tagliare; &"ortaggio" se non ne nomina nessuno
static func scegli(testo: String) -> StringName:
	var t := testo.to_lower()
	# «le fettine di limone»: si taglia quello, qualunque altra cosa si nomini
	if Cibo.dice(t, "fett(e|ine) di limon"):
		return &"limone"
	var trovati: Array = []  # [posto, ordine, nome]
	var ordine := 0
	for nome: StringName in PAROLE:
		ordine += 1
		for parola: String in PAROLE[nome]:
			for i in _ogni(t, parola):
				trovati.append([i, ordine, nome])
	if trovati.is_empty():
		return &"ortaggio"
	trovati.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	for verbo: String in VERBI:
		for i in _ogni(t, verbo):
			var punto := t.find(".", i)
			for c: Array in trovati:
				if c[0] > i and (punto < 0 or c[0] < punto):
					return c[2]
	return trovati[0][2]


## Come sopra, ma leggendo anche titolo e ingredienti; poi le differenze che le parole da sole non dicono
static func di_che_cosa(testo: String, nome: String, ingredienti: String) -> StringName:
	var t := testo.to_lower()
	var n := nome.to_lower()
	var cosa := scegli(t)
	for altro: String in [n, ingredienti.to_lower()]:
		if cosa == &"ortaggio":
			cosa = scegli(altro)
	match cosa:
		&"biscotto":
			if Cibo.dice(t, "(spezz|sbriciol)"):
				return &"biscotti_secchi"
			# prima del forno sono pasta da ritagliare
			if Cibo.dice(t, "forma") and not Cibo.dice(t, "giorno dopo"):
				return &"pasta_cruda"
		&"noci":
			# per il nocino sono le noci verdi, col mallo
			if n.contains("nocino"):
				return &"noce_verde"
		&"carne":
			if Cibo.dice(t, "(spago|raffredd|lessa\\b|bollita)"):
				return &"carne_cotta"
		&"peperone":
			if Cibo.dice(n + " " + t, "giall"):
				return &"peperone_giallo"
		&"sfoglia":
			if Cibo.dice(n, "verd") or Cibo.dice(ingredienti, "spinac"):
				return &"sfoglia_verde"
	return cosa
