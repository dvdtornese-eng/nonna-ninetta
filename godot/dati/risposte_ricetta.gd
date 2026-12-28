class_name RisposteRicetta
extends RefCounted
## Le domande su una ricetta, senza IA. Ogni risposta è fatta di campi della scheda (ingredienti, passi, tempi,
## consigli, storia…); dove la scheda tace si dice che non c'è scritto. `q` è la domanda in parole nude.

## Come si chiede un passaggio della lavorazione → come lo chiamano le schede
const LAVORI := [
	["ammollo|\\bmollo\\b|a bagno", "ammollo|a bagno|in acqua fredda", "ammollo"],
	["ripos|in fresco", "ripos|in fresco", "riposo"],
	["liev", "lievit(a\\b|are|azione|ato)|raddoppi", "lievitazione"],
	["frigg|frittur", "frigg", "frittura"],
	["cuoc|cottur|\\bcott[oaie]\\b|boll|\\bless", "cuoc|cottur|lessa|bolli|inforna", "cottura"],
	["impasta(re)?\\b|come si fa l impasto", "impast", "impasto"],
]
const NUMERI := {"un": 1, "una": 1, "uno": 1, "due": 2, "tre": 3, "quattro": 4, "cinque": 5, "sei": 6, "sette": 7, "otto": 8, "nove": 9, "dieci": 10, "dodici": 12, "venti": 20}


## La risposta, o "" se la domanda non è fra quelle che si riconoscono
static func rispondi(q: String, r: Dictionary, passo: int) -> String:
	var ingr: Array = r.get("ingredienti", [])
	var detti := Ricerca.ingredienti_del_passo(r, q)
	var nome := str(r.titolo)
	if _ha(q, "allerg|glutine|lattosio|celiac|intoller|vegan|vegetarian"):
		return _allergeni(r)
	if _ha(q, "calori|kcal|nutrizion|ingrass|\\bdieta\\b|protein"):
		return "Le calorie e i valori nutrizionali di %s nella mia scheda non ci sono." % nome
	if _ha(q, "abbin|da bere|che vino|quale vino|che birra"):
		return "Di abbinamenti con %s la mia scheda non dice niente." % nome
	if _ha(q, "conserv|congel|surgel|\\bfrigo|avanz|riscald|giorno (dopo|prima)|si mantiene"):
		var f := _frasi(r, "conserv|congel|frigo|riscald|giorno dopo|giorno prima|sera prima")
		return f if f != "" else "Su come conservare %s la mia scheda non dice niente, e non voglio inventare." % nome
	# chi gioca non sente mai fonti né note di redazione: «sei sicura?» va alle avvertenze qui sotto
	if _ha(q, "\\bfont[ei]\\b|dove l hai|chi lo dice|verific|come lo sai"):
		return "La ricetta di %s è quella che ho nel mio quaderno: seguila con calma, un passo alla volta." % nome
	if _ha(q, "\\bcrud[oaie]\\b|\\bsicur|incint|gravidanza|bambin|velen|tossic|fa male"):
		return _sicurezza(r)
	if _ha(q, "sostitui|al posto|invece d|posso (usare|mettere|aggiungere|evitare|togliere|non mettere)|si puo (usare|mettere|aggiungere|evitare|togliere|non mettere)|\\bnon ho\\b|\\bsenza\\b"):
		return _sostituire(q, r, detti)
	var t := _passo(q, r, passo)
	if t != "":
		return t
	if _ha(q, "a che (cosa )?serve|perche (si (mette|usa)|ci va|serve)") and not detti.is_empty():
		var come := _frasi(r, "\\b%s" % _radice(Ricerca.parole(str(ingr[detti[0]].nome))[0]))
		return "La scheda di %s non spiega a che serve.%s" % [nome, " Si usa così: " + come if come != "" else ""]
	if detti.any(func(k: int) -> bool: return _ha(q, "\\b(che|quale|quali) (tipo di )?%s" % _radice(Ricerca.parole(str(ingr[k].nome))[0]))):
		return _dosi(q, r, detti)
	# «quanto olio»: la dose viene prima di tutto (anche se la domanda nomina la frittura)
	var dose := _dose_chiesta(q, ingr, detti)
	if not dose.is_empty():
		return _dosi(q, r, dose)
	if _ha(q, "gradi|temperatura|\\bforno\\b|inforn"):
		return _forno(r)
	if _ha(q, "\\bcald[oaie]\\b|\\bfredd[oaie]\\b|tiepid|si serve|come (si |la |lo |le |li )?(serv|mangi)|si mangia subito"):
		var s := _frasi(r, "\\bservi|\\bsubito\\b|servil|serviti")
		return s if s != "" else "La scheda di %s non dice come va servita." % nome
	for l: Array in LAVORI:
		if _ha(q, l[0]):
			return _lavoro(r, l, detti)
	if _ha(q, "tempo|quanto ci\\b|quanto ci (vuole|metto|vorra)|quant[ei] (ore|minuti)|durata|\\bdura\\b|veloce|\\blung[oa]\\b|si mette"):
		return _tempi(r)
	if _ha(q, "quante (persone|porzioni)|quanti (pezzi|ne vengono|ne escono)|quante ne vengono|per quant[ie]\\b"):
		return "La dose di %s è per %d %s." % [nome, int(float(r.get("porzioni", 0))), r.get("unita_porzioni", "persone")]
	if _ha(q, "utensil|attrezz|pentol|padell|teglia|strument|stampi|che cosa uso|cosa uso"):
		var u := PackedStringArray(r.get("utensili", []))
		return "Per %s servono questi attrezzi: %s." % [nome, ", ".join(u)] if not u.is_empty() else "Gli attrezzi nella scheda di %s non ci sono scritti." % nome
	if _ha(q, "variant|altre versioni|altro modo|altri modi"):
		return _varianti(r)
	if _ha(q, "consigli|\\btrucc[oh]|segreto|suggeri|viene meglio|sbagli"):
		return _consiglio(r)
	if _ha(q, "difficil|\\bfacile|difficolta|principiant|ce la faccio|sono capace"):
		return "%s: difficoltà %s, %d passi.%s" % [nome, str(Formati.NOMI_DIFF.get(int(float(r.get("difficolta", 1))), "non indicata")).to_lower(), (r.get("passi", []) as Array).size(), " " + _tempi(r)]
	if _ha(q, "ingredient|\\bspesa\\b|comprare|occorr|cosa (mi )?(serve|servono)|cosa ci (vuole|va|vanno)|cosa (ci )?metto|\\bdos[ei]\\b"):
		return _dosi(q, r, range(ingr.size()), true)
	var uno := _ingrediente_presente(q, r, detti)
	if uno != "":
		return uno
	if _ha(q, "serve|servono|ci vuole|ci vogliono"):
		return _dosi(q, r, range(ingr.size()), true)
	if _ha(q, "di dove|da dove|dove (e )?(nat|si fa|viene|si mangia)|provenien|paese|zona|territorio"):
		return _luogo(r)
	if _ha(q, "stagione|periodo|\\bfest[ae]\\b|natale|pasqua|quando si (fa|mangia|prepara|cucina)"):
		return _quando(r)
	if _ha(q, "dialetto|come si chiama|in salentino"):
		var d := _testo(r, "titolo_dialetto")
		return "In dialetto si dice «%s»." % d if d != "" else "Il nome in dialetto di %s nella scheda non c'è." % nome
	if _ha(q, "storia|origine|tradizion|\\bnat[oa]\\b|\\bnome\\b|si chiam|leggenda|quando"):
		var s := _testo(r, "storia")
		if s == "":
			s = _testo(r, "origine")
		return s if s != "" else Risposte.NON_VERIFICATO
	if _ha(q, "come (si )?(fa|fanno|preparo|prepara|preparano|cucino|cucina|faccio|e fatt)|ricetta|insegn|procedimento|\\bpassi\\b|spiega|preparazione"):
		return _procedimento(r)
	if q == "" or _ha(q, "\\bcos e\\b|che cos|che cosa e|parlami|descri|com e|che piatto e"):
		return "%s. %s" % [nome, _testo(r, "descrizione")]
	return ""


static func _ha(testo: String, modello: String) -> bool:
	return RegEx.create_from_string(modello).search(testo) != null


static func _testo(r: Dictionary, chiave: String) -> String:
	return "" if r.get(chiave) == null else str(r[chiave])


## Le frasi di consigli, passi e note che nominano quello che si cerca (al massimo tre, ognuna una volta)
static func _frasi(r: Dictionary, modello: String) -> String:
	var testi: Array[String] = [_testo(r, "consigli")]
	for p: Dictionary in r.get("passi", []):
		testi.append(_testo(p, "testo"))
		testi.append(_testo(p, "nota"))
	var cerca := RegEx.create_from_string(modello)
	var trovate := PackedStringArray()
	for testo in testi:
		for f: String in testo.split(". ", false):
			var frase := f.strip_edges().trim_suffix(".") + "."
			if cerca.search(Ricerca.piano(frase)) and not trovate.has(frase) and trovate.size() < 3:
				trovate.append(frase)
	return " ".join(trovate)


static func _allergeni(r: Dictionary) -> String:
	var a: Variant = r.get("allergeni")
	if a is Array and not (a as Array).is_empty():
		return "Gli allergeni scritti nella scheda di %s: %s." % [r.titolo, ", ".join(PackedStringArray(a))]
	if a is String and a != "":
		return "Allergeni di %s, dalla scheda: %s" % [r.titolo, a]
	return "Gli allergeni di %s nella scheda non sono scritti, e su queste cose non tiro a indovinare. Controlla tu gli ingredienti e le etichette: %s." % [r.titolo, ", ".join(_nomi(r))]


static func _nomi(r: Dictionary) -> PackedStringArray:
	var nomi := PackedStringArray()
	for i: Dictionary in r.get("ingredienti", []):
		if not nomi.has(str(i.nome).to_lower()):
			nomi.append(str(i.nome).to_lower())
	return nomi


static func _sicurezza(r: Dictionary) -> String:
	var avvisi := PackedStringArray([ParteRicetta.avviso_uova(r), ParteRicetta.avviso_sicurezza(r)])
	var t := " ".join(Array(avvisi).filter(func(a: String) -> bool: return a != ""))
	return t if t != "" else "Nella scheda di %s non ci sono avvertenze su questo, e non ne invento. Se è una questione di salute, chiedi a un medico." % r.titolo


static func _sostituire(q: String, r: Dictionary, detti: Array) -> String:
	var ingr: Array = r.get("ingredienti", [])
	var pezzi := PackedStringArray()
	var cercate := PackedStringArray()
	for k: int in detti:
		var i: Dictionary = ingr[k]
		cercate.append(_radice(Ricerca.parole(str(i.nome))[0]))
		if i.get("facoltativo", false):
			pezzi.append("%s: è fra gli ingredienti facoltativi, puoi farne a meno." % i.nome)
		elif _testo(i, "nota").to_lower().contains("strutto") or _testo(i, "nota").to_lower().contains("al posto"):
			pezzi.append("%s: %s." % [i.nome, _testo(i, "nota")])
	if cercate.is_empty():
		# qualcosa che non è fra gli ingredienti: vale solo se i consigli ne parlano
		for p in Ricerca.parole(q):
			if p.length() > 3 and not p in Risposte.VUOTE and not _ha(p, "^(sostitui|invece|usare|mettere|aggiungere|evitare|togliere)"):
				cercate.append(_radice(p))
	if not cercate.is_empty():
		# solo i consigli: un passo che nomina il burro non dice come sostituirlo
		var cerca := RegEx.create_from_string("\\b(%s)" % "|".join(cercate))
		for f: String in _testo(r, "consigli").split(". ", false):
			if cerca.search(Ricerca.piano(f)):
				pezzi.append(f.strip_edges().trim_suffix(".") + ".")
	if pezzi.is_empty():
		return "Di sostituzioni o aggiunte per questo la scheda di %s non dice niente, e non voglio inventare." % r.titolo
	return " ".join(pezzi)


static func _radice(p: String) -> String:
	return p.left(-1) if p.length() > 3 and "aeio".contains(p.right(1)) else p


## «Passo 3», «e poi?», «che faccio adesso?», «come si comincia?»
static func _passo(q: String, r: Dictionary, passo: int) -> String:
	var passi: Array = r.get("passi", [])
	if passi.is_empty():
		return ""
	var m := RegEx.create_from_string("\\bpasso (\\d+)\\b").search(q)
	if m:
		var n := int(m.get_string(1))
		return _dillo(passi, n - 1) if n >= 1 and n <= passi.size() else "%s ha %d passi." % [r.titolo, passi.size()]
	if _ha(q, "primo passo|come (si )?(comincia|inizia)|da dove (si )?(comincio|inizio|comincia)|cosa (si fa|faccio) per prima|prima cosa"):
		return _dillo(passi, 0)
	if passo < 0 or passo >= passi.size():
		return ""
	if _ha(q, "prossimo|successivo|^(e )?(poi|dopo)\\b|(cosa|che) (faccio |si fa |devo fare )?(dopo|poi)\\b"):
		return _dillo(passi, passo + 1) if passo + 1 < passi.size() else "Questo è l'ultimo passo: poi si porta in tavola."
	if _ha(q, "(che|cosa) (faccio|devo fare|si fa)|\\b(adesso|ora)\\b|ripeti|non ho capito|^aiuto|come (si )?(fa|faccio)$"):
		return _dillo(passi, passo)
	return ""


static func _dillo(passi: Array, n: int) -> String:
	var nota := _testo(passi[n], "nota")
	return "Passo %d di %d: %s%s" % [n + 1, passi.size(), _testo(passi[n], "testo"), " " + nota if nota != "" else ""]


## Gli ingredienti di cui si chiede «quanto»
static func _dose_chiesta(q: String, ingr: Array, detti: Array) -> Array:
	return detti.filter(func(k: int) -> bool:
		var radice := _radice(Ricerca.parole(str(ingr[k].nome))[0])
		return _ha(q, "(quant[oaie]|dos[ei]|quantita)( (grammi|millilitri|litri|cucchiai|spicchi))?( (di|d|del|della|dello|dei|delle))? %s|%s\\w* (ci vuole|ci vogliono|serve|servono|ci va|ci vanno) quant" % [radice, radice]))


## Quante persone (o pezzi) chiede la domanda: {n, unita}; n=0 se non lo dice
static func _per_quanti(q: String) -> Dictionary:
	var m := RegEx.create_from_string("\\b(?:per|siamo in|in) (\\d+|un|una|due|tre|quattro|cinque|sei|sette|otto|nove|dieci|dodici|venti)\\b(?: (persone|persona|porzioni|porzione|pezzi|di noi))?").search(q)
	if not m:
		return {"n": 0, "unita": ""}
	var numero := m.get_string(1)
	var unita := m.get_string(2)
	# «per un ora», «per 30 minuti» non sono persone: senza la parola dopo vale solo un numero che chiude la frase
	if unita == "" and m.get_end() != q.length():
		return {"n": 0, "unita": ""}
	var n := int(numero) if numero.is_valid_int() else int(NUMERI[numero])
	return {"n": clampi(n, 0, 200), "unita": "pezzi" if unita == "pezzi" else ("persone" if unita != "" else "")}


## Le dosi di alcuni ingredienti (o di tutti), rifatte per chi le chiede quando la scheda lo permette
static func _dosi(q: String, r: Dictionary, quali: Array, tutti: bool = false) -> String:
	var base := maxi(1, int(float(r.get("porzioni", 1))))
	var unita := str(r.get("unita_porzioni", "persone"))
	var chiesto := _per_quanti(q)
	var per := base
	var premessa := ""
	if chiesto.n > 0 and chiesto.unita in ["", unita]:
		per = chiesto.n
	elif chiesto.n > 0:
		premessa = "La scheda conta in %s, non in %s. " % [unita, chiesto.unita]
	var ingr: Array = r.get("ingredienti", [])
	var voci := PackedStringArray()
	for k: int in quali:
		var i: Dictionary = ingr[k]
		var um := _testo(i, "unita")
		var v := Formati.quantita(i.get("quantita"), um, float(per) / base)
		if per != base and i.get("quantita") != null and _ha(um, "\\d"):
			v = "%s ogni %d %s" % [Formati.quantita(i.quantita, um, 1.0), base, unita]  # «uovo e 1 tuorlo» non si moltiplica
		var coda := ""
		var doppio := ingr.filter(func(x: Dictionary) -> bool: return x.nome == i.nome).size() > 1
		if _testo(i, "nota") != "" and (not tutti or doppio):
			coda += " (%s)" % _testo(i, "nota")
		if i.get("facoltativo", false):
			coda += " (facoltativo)"
		voci.append("%s %s%s" % [str(i.nome).to_lower(), v, coda])
	var testa := "Per %s servono (dosi per %d %s)" if tutti else "%s, per %d %s"
	return "%s%s: %s." % [premessa, testa % [r.titolo, per, unita], ", ".join(voci).trim_suffix(".")]


## «Ci va l'aglio?»: sì con la dose, oppure no (solo per quello che la scheda elenca)
static func _ingrediente_presente(q: String, r: Dictionary, detti: Array) -> String:
	const CHIEDE := "(?:\\bci (?:va|vanno|vuole|vogliono|metto|si mette|sono|e)|\\bsi mett\\w+|\\bserv(?:e|ono)|\\bc e|\\bmetto|\\bcontiene)"
	if not detti.is_empty() and _ha(q, CHIEDE):
		return "Sì. " + _dosi(q, r, detti)
	var m := RegEx.create_from_string(CHIEDE + "(?: anche| pure)?(?: il| lo| la| i| gli| le| l| un| una| dell| del| della| dello| dei| delle)? (\\w+)").search(q)
	if not m:
		return ""
	var p := m.get_string(1)
	if p.length() < 3 or p in Risposte.VUOTE or p.is_valid_int() or _ha(p, "^(ingredient|spesa|per|tutto|cosa|che|quant|molto|tanto|pentol|padell|teglia)"):
		return ""
	var altro := _frasi(r, "\\b%s" % _radice(p))
	return "«%s» non è fra gli ingredienti di %s.%s" % [p, r.titolo, " La scheda però dice: " + altro if altro != "" else ""]


static func _forno(r: Dictionary) -> String:
	var pezzi := PackedStringArray()
	var gradi := PackedStringArray(r.get("temperature", []))
	if not gradi.is_empty():
		pezzi.append("Per %s: %s." % [r.titolo, ", ".join(gradi)])
	for p: Dictionary in r.get("passi", []):
		if str(p.get("luogo", "")) == "forno" or Ricerca.piano(_testo(p, "testo")).contains("in forno"):
			pezzi.append(_testo(p, "testo"))
	return " ".join(pezzi) if not pezzi.is_empty() else "Nella scheda di %s il forno non c'è." % r.titolo


## Ammollo, riposo, lievitazione, frittura, cottura: si ripetono i passi (e il consiglio) che ne parlano
static func _lavoro(r: Dictionary, l: Array, detti: Array) -> String:
	var cerca := RegEx.create_from_string(l[1])
	var trovati: Array = (r.get("passi", []) as Array).filter(func(p: Dictionary) -> bool: return cerca.search(Ricerca.piano(_testo(p, "testo"))) != null)
	# se la domanda dice che cosa («quanto cuociono i ceci»), contano i passi che lo nominano
	var del_nome := trovati.filter(func(p: Dictionary) -> bool:
		return Ricerca.ingredienti_del_passo(r, _testo(p, "testo")).any(func(k: int) -> bool: return detti.has(k)))
	if not del_nome.is_empty():
		trovati = del_nome
	var pezzi := PackedStringArray()
	for p: Dictionary in trovati.slice(0, 2):
		var timer := int(float(p.get("timer"))) if p.get("timer") != null else 0
		pezzi.append(_testo(p, "testo") + (" (timer: %s)" % Formati.secondi(timer) if timer > 0 else ""))
	for f: String in _testo(r, "consigli").split(". ", false):
		if cerca.search(Ricerca.piano(f)):
			pezzi.append(f.strip_edges().trim_suffix(".") + ".")
	if not pezzi.is_empty():
		return " ".join(pezzi)
	if l[2] == "riposo" and Formati.attesa(r) > 0:
		return "%s vuole %s di attesa." % [r.titolo, Formati.tempo(Formati.attesa(r))]
	return "La scheda di %s non parla di %s." % [r.titolo, l[2]]


static func _tempi(r: Dictionary) -> String:
	var pezzi := PackedStringArray()
	for v: Array in [["tempo_preparazione", "%s di preparazione"], ["tempo_cottura", "%s di cottura"]]:
		var m := int(float(r.get(v[0]))) if r.get(v[0]) != null else 0
		if m > 0:
			pezzi.append(v[1] % Formati.tempo(m))
	var t := "il tempo non è indicato" if pezzi.is_empty() else "%s (%s)" % [Formati.tempo(Formati.minuti(r)), ", ".join(pezzi)]
	var attesa := Formati.attesa(r)
	return "%s: %s%s." % [r.titolo, t, ", più %s di attesa" % Formati.tempo(attesa) if attesa > 0 else ""]


static func _varianti(r: Dictionary) -> String:
	var nomi := PackedStringArray()
	for v: Dictionary in r.get("varianti", []):
		nomi.append(_testo(v, "nome") if _testo(v, "nome") != "" else _testo(v, "titolo"))
	return "Nella scheda di %s ci sono queste varianti: %s." % [r.titolo, ", ".join(nomi)] if not nomi.is_empty() else "Nella scheda di %s non ho varianti." % r.titolo


static func _consiglio(r: Dictionary) -> String:
	var c := _testo(r, "consigli")
	if c != "":
		return c
	for p: Dictionary in r.get("passi", []):
		if _testo(p, "nota") != "":
			return _testo(p, "nota")
	return "Per %s nella scheda non ho consigli in più." % r.titolo


static func _luogo(r: Dictionary) -> String:
	var posti := PackedStringArray()
	for t: Dictionary in r.get("territori", []):
		posti.append(Formati.territorio(t))
	var origine := _testo(r, "origine")
	if origine != "":
		return origine
	return "La scheda di %s la lega a: %s." % [r.titolo, ", ".join(posti)] if not posti.is_empty() else Risposte.NON_VERIFICATO


static func _quando(r: Dictionary) -> String:
	var pezzi := PackedStringArray()
	var stagioni := PackedStringArray(r.get("stagioni", []))
	if not stagioni.is_empty():
		pezzi.append("stagione: %s" % ", ".join(stagioni))
	var feste := PackedStringArray((r.get("festivita", []) as Array).map(func(f: Dictionary) -> String: return str(f.nome)))
	if not feste.is_empty():
		pezzi.append("feste: %s" % ", ".join(feste))
	return "%s, %s." % [r.titolo, "; ".join(pezzi)] if not pezzi.is_empty() else "La scheda non lega %s a una stagione o a una festa." % r.titolo


static func _procedimento(r: Dictionary) -> String:
	var passi: Array = r.get("passi", [])
	if passi.is_empty():
		return "Il procedimento di %s non è ancora scritto." % r.titolo
	return "%s si fa in %d passi. Si comincia così: %s Apri la scheda e tocca «Cuciniamola insieme»." % [r.titolo, passi.size(), _testo(passi[0], "testo")]
