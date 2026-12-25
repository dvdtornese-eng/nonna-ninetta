class_name ParteRicetta
extends RefCounted
## I blocchi lunghi della scheda: ingredienti e passi, storia, fonti, immagini. Mostrano solo ciò che la scheda dice.

const FOTO_PROPORZIONE := 0.66
const FOTO_QUOTA_SCHERMO := 0.45  ## col telefono girato la foto non si mangia tutto il pannello
const FOTO_QUOTA_TABLET := 0.24  ## sul foglio del tablet in piedi, sennò sotto la foto non si vedeva altro


static func foto_di(r: Dictionary) -> Dictionary:
	return (load("res://ui/pezzi/scheda_ricetta.gd") as GDScript).call(&"foto_di", r)


static func url_foto(m: Dictionary, mini: bool) -> String:
	return Rete.gioco("ricettario.php?azione=media&id=%d%s" % [int(m.id), "&m=1" if mini else ""])


static func illustrazione(m: Dictionary) -> bool:
	return str(m.get("licenza", "")).to_lower().begins_with("illustrazione")


## La foto grande con la didascalia e l'attribuzione per intero; null se la ricetta non ha immagini
static func foto_grande(r: Dictionary, quota: float = 0.0) -> Control:
	var m := foto_di(r)
	if m.is_empty():
		return null
	var c := VBoxContainer.new()
	c.add_theme_constant_override(&"separation", 4)
	_con_credito(c, _immagine(url_foto(m, false), r, str(m.get("alt", m.get("titolo", ""))), quota), m)
	return c


## Il credito compare insieme alla foto: sotto il piatto disegnato nominerebbe l'autore di un'altra immagine
static func _con_credito(c: Control, f: FotoRete, m: Dictionary) -> void:
	c.add_child(f)
	var scritto := credito(m)
	scritto.visible = f.ha_foto()
	f.arrivata.connect(scritto.show)
	c.add_child(scritto)


## Didascalia, autore, titolo dell'opera, licenza e i collegamenti che si aprono: la licenza li chiede tutti
static func credito(m: Dictionary) -> Control:
	var c := VBoxContainer.new()
	c.add_theme_constant_override(&"separation", 2)
	var d := dati_credito(m)
	for riga: String in [d.didascalia, d.testo]:
		if riga != "":
			c.add_child(Pezzi.testo(riga, &"Piccolo"))
	var collegamenti: Array[Control] = []
	for coppia: Array in d.collegamenti:
		var url: String = coppia[1]
		var b := Pezzi.bottone(coppia[0], func() -> void: Ponte.apri(url), &"Link")
		b.tooltip_text = url
		b.accessibility_name = "%s. Si apre in un'altra scheda" % coppia[0]
		collegamenti.append(b)
	if not collegamenti.is_empty():
		c.add_child(Pezzi.riga(collegamenti))
	return c


## {didascalia, testo, collegamenti: [[nome, indirizzo]]}: gli indirizzi escono dal testo e diventano tasti
static func dati_credito(m: Dictionary) -> Dictionary:
	var licenza := _testo(m, "licenza")
	var testo := _testo(m, "attribuzione")
	var indirizzi: Array[String] = []
	for trovato in RegEx.create_from_string("https?://[^\\s]+").search_all(testo):
		var u := trovato.get_string().rstrip(".,;")
		# la parentesi che chiude la frase non è dell'indirizzo (quelle del nome del file sì)
		while u.ends_with(")") and u.count(")") > u.count("("):
			u = u.left(-1)
		indirizzi.append(u)
	for u in indirizzi:
		testo = testo.replace(" (%s)" % u, "").replace("Licenza: %s" % u, "").replace(u, "")
	testo = testo.strip_edges()
	var didascalia := _testo(m, "didascalia")
	if licenza == "":
		licenza = "non indicata"
	if illustrazione(m):
		# una riga sola: la licenza comincia già con «Illustrazione», e la didascalia ripeteva il nome della ricetta
		if testo.begins_with("Immagine generata con l'IA"):
			testo = licenza.replace("(licenza ", "(") + ": non è una foto del piatto"
		elif testo != "":
			testo = licenza + " · " + testo.trim_prefix("Illustrazione · ")
		else:
			testo = licenza
		if didascalia == _testo(m, "titolo"):
			didascalia = ""
	elif not testo.to_lower().contains(licenza.to_lower()):
		testo += ("" if testo == "" else " · ") + "Licenza: " + licenza
	var collegamenti: Array = []
	var con_licenza := false
	for u in indirizzi:
		if u.contains("creativecommons.org"):
			collegamenti.append(["Licenza " + licenza, u])
			con_licenza = true
		elif u.contains("commons.wikimedia.org"):
			collegamenti.append(["La foto su Commons", u])
		else:
			collegamenti.append(["Pagina della foto", u])
	if not con_licenza and licenza.begins_with("CC0"):
		collegamenti.append(["Licenza " + licenza, "https://creativecommons.org/publicdomain/zero/1.0/deed.it"])
	return {"didascalia": didascalia, "testo": testo, "collegamenti": collegamenti}


## La frase di «stato di verifica» che parla di uova crude («I tuorli … sono crudi.»), o ""
static func avviso_uova(r: Dictionary) -> String:
	var uova := RegEx.create_from_string("(?i)(uov|tuorl|album)")
	for frase: String in _testo(r, "verifica").split(". ", false):
		if uova.search(frase) and frase.to_lower().contains("crud"):
			return frase.trim_suffix(".") + "."
	return ""


## Gli avvisi di sicurezza che stanno in testa ai consigli (mandorle amare, pesce o ricci crudi, conserve): dalla prima
## frase all'ultima che ne parla. Chi cucina passo per passo i consigli non li vede, quindi si mostrano a parte.
static func avviso_sicurezza(r: Dictionary) -> String:
	var rischio := RegEx.create_from_string("(?i)(cianuro|parassiti|rest(a|ano) crud|non rifare questo metodo|istituto superiore)")
	var frasi := _testo(r, "consigli").split(". ", false)
	var fino := 0
	for i in frasi.size():
		if rischio.search(frasi[i]):
			fino = i + 1
	return "" if fino == 0 else ". ".join(frasi.slice(0, fino)).trim_suffix(".") + "."


## Il passo in cui mettere l'avviso: quello che nomina le uova (non quelle sode) e più parole della frase; −1 se non c'è avviso
static func passo_con_uova(r: Dictionary) -> int:
	var avviso := avviso_uova(r)
	if avviso == "":
		return -1
	var uova := RegEx.create_from_string("(?i)\\b(uova|uovo|tuorl|album|rossi)")
	var sode := RegEx.create_from_string("(?i)\\b(uov[ao]|tuorl[oi]|ross[oi]) sod[aeio]")
	var parole: Array = Array(Ricerca.piano(avviso).replace(".", " ").replace("'", " ").split(" ", false)).filter(
		func(p: String) -> bool: return p.length() > 4 and not p.begins_with("crud") and not p in ["della", "nella", "delle", "nelle", "dello", "nello"])
	var meglio := -1
	var punti := 0
	var passi: Array = r.get("passi", [])
	for i in passi.size():
		var t := sode.sub(str(passi[i].testo), "", true)
		var n := (1 if uova.search(t) else 0) + parole.filter(func(p: String) -> bool: return Ricerca.piano(t).contains(p)).size()
		if n > punti:
			punti = n
			meglio = i
	return meglio


static func riquadro_avviso(testo: String, titolo: String = "Attenzione: uova crude") -> Control:
	var box := Pezzi.riquadro(&"Avviso")
	var col := Pezzi.colonna(box)
	col.add_theme_constant_override(&"separation", 2)
	col.add_child(Pezzi.testo(titolo, &"Forte"))
	col.add_child(Pezzi.testo(testo))
	return box


static func _immagine(url: String, r: Dictionary, alt: String, meno: float = 0.0) -> FotoRete:
	var f := FotoRete.new()
	f.imposta(url, r)
	f.accessibility_name = alt
	f.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	f.raggio_basso = 16.0
	f.resized.connect(func() -> void:
		var schermo := f.get_viewport_rect().size
		var quota := FOTO_QUOTA_TABLET if Misure.foglio_largo(schermo) else FOTO_QUOTA_SCHERMO
		if meno > 0.0 and schermo.x < 600.0:  # chi la vuole più bassa, sul telefono
			quota = meno
		f.custom_minimum_size.y = floorf(minf(f.size.x * FOTO_PROPORZIONE, schermo.y * quota)))
	return f


static func _testo(d: Dictionary, chiave: String) -> String:
	var v: Variant = d.get(chiave)
	return "" if v == null else str(v)


## I passi numerati, con la nota della nonna e «⏱ 5 min · al forno»
static func procedimento(r: Dictionary) -> Control:
	var c := VBoxContainer.new()
	c.add_theme_constant_override(&"separation", 10)
	var passi: Array = r.get("passi", [])
	var crudo := passo_con_uova(r)
	if passi.is_empty():
		c.add_child(Pezzi.testo("Il procedimento non è ancora scritto.", &"Muto"))
	for i in passi.size():
		var p: Dictionary = passi[i]
		var box := Pezzi.riquadro()
		var col := Pezzi.colonna(box)
		col.add_child(Pezzi.testo("Passo %d" % (i + 1), &"Muto"))
		col.add_child(Pezzi.testo(str(p.testo)))
		if i == crudo:
			col.add_child(riquadro_avviso(avviso_uova(r)))
		if _testo(p, "nota") != "":
			col.add_child(Pezzi.testo(str(p.nota), &"Mano"))
		var sotto: Array[String] = []
		if p.get("timer") != null and int(p.timer) > 0:
			sotto.append("Timer: " + Formati.secondi(int(p.timer)))
		if Formati.DOVE.has(p.get("luogo", "")):
			sotto.append(Formati.DOVE[p.luogo])
		if not sotto.is_empty():
			col.add_child(Pezzi.testo(" · ".join(sotto), &"Piccolo"))
		c.add_child(box)
	return c


## La ricetta in testo semplice, da incollare in un messaggio: dosi per le porzioni scelte, avvisi e fonti compresi
static func testo_da_copiare(r: Dictionary, porzioni: int) -> String:
	var righe := PackedStringArray([str(r.get("titolo", ""))])
	var fattore := float(porzioni) / maxf(1.0, float(r.get("porzioni") if r.get("porzioni") else 1))
	righe.append("Per " + Formati.porzioni(porzioni, r.get("unita_porzioni")))
	for avviso: String in [avviso_uova(r), avviso_sicurezza(r)]:
		if avviso != "":
			righe.append("Attenzione: " + avviso)
	righe.append_array(["", "INGREDIENTI"])
	for i: Dictionary in r.get("ingredienti", []):
		var voce := "- %s: %s" % [i.nome, Formati.quantita(i.get("quantita"), _testo(i, "unita"), fattore)]
		if i.get("facoltativo", false):
			voce += " (facoltativo)"
		if _testo(i, "nota") != "":
			voce += " - " + _testo(i, "nota")
		righe.append(voce)
	righe.append_array(["", "PROCEDIMENTO"])
	var n := 0
	for p: Dictionary in r.get("passi", []):
		n += 1
		righe.append("%d. %s" % [n, p.testo])
		if _testo(p, "nota") != "":
			righe.append("   " + _testo(p, "nota"))
	if _testo(r, "consigli") != "":
		righe.append_array(["", "Consiglio: " + _testo(r, "consigli")])
	righe.append_array(["", "FONTI"])
	for f: Dictionary in r.get("fonti", []):
		righe.append("- " + (_testo(f, "titolo") + " " + _testo(f, "url")).strip_edges())
	if _testo(r, "verifica") != "":
		righe.append("Stato di verifica: " + _testo(r, "verifica"))
	return "\n".join(righe)


## Consiglio, storia, origine, territorio, feste, varianti; null se non c'è niente
static func storia(r: Dictionary) -> Control:
	var c := VBoxContainer.new()
	c.add_theme_constant_override(&"separation", 10)
	if _testo(r, "consigli") != "":
		var box := Pezzi.riquadro(&"Festa")
		Pezzi.colonna(box).add_child(Pezzi.testo("Consiglio della nonna", &"Forte"))
		Pezzi.colonna(box).add_child(Pezzi.testo(str(r.consigli), &"Mano"))
		c.add_child(box)
	var territori: Array = (r.get("territori", []) as Array).map(func(t: Dictionary) -> String:
		return Formati.territorio(t) + (" (%s)" % str(t.legame).replace("_", " ") if _testo(t, "legame") != "" else ""))
	var feste: Array = (r.get("festivita", []) as Array).map(func(x: Dictionary) -> String: return str(x.nome))
	for coppia: Array in [["Storia", _testo(r, "storia")], ["Origine", _testo(r, "origine")], ["Territorio", ", ".join(territori)], ["Feste", ", ".join(feste)]]:
		if coppia[1] != "":
			c.add_child(Pezzi.testo(coppia[0], &"Forte"))
			c.add_child(Pezzi.testo(coppia[1]))
	var varianti: Array = r.get("varianti", [])
	if not varianti.is_empty():
		c.add_child(Pezzi.testo("Varianti", &"Forte"))
		for v: Dictionary in varianti:
			c.add_child(_variante(v))
	if c.get_child_count() == 0:
		c.free()
		return null
	return c


## C'è qualcosa da mettere sotto «Storia»? Senza costruirlo: l'indice lo chiede a ogni disegno
static func ha_storia(r: Dictionary) -> bool:
	var liste := ["territori", "festivita", "varianti"].any(func(k: String) -> bool: return not (r.get(k, []) as Array).is_empty())
	return liste or ["consigli", "storia", "origine"].any(func(k: String) -> bool: return _testo(r, k) != "")


static func _variante(v: Dictionary) -> Control:
	var box := Pezzi.riquadro()
	var col := Pezzi.colonna(box)
	var nome := _testo(v, "nome") if _testo(v, "nome") != "" else _testo(v, "titolo")
	if _testo(v, "comune") != "":
		nome += " · " + _testo(v, "comune")
	var dentro := VBoxContainer.new()
	dentro.visible = false
	var apri := Pezzi.bottone(nome, func() -> void: dentro.visible = not dentro.visible, &"Link")
	Pezzi.largo(apri)
	apri.alignment = HORIZONTAL_ALIGNMENT_LEFT
	col.add_child(apri)
	col.add_child(dentro)
	dentro.add_child(Pezzi.testo(_testo(v, "descrizione")))
	if _testo(v, "differenze") != "":
		dentro.add_child(Pezzi.testo(_testo(v, "differenze"), &"Muto"))
	for f: Dictionary in v.get("fonti", []):
		dentro.add_child(_fonte(f))
	return box


## Le fonti (ogni titolo con indirizzo web si apre) e lo stato di verifica
static func fonti(r: Dictionary) -> Control:
	var c := VBoxContainer.new()
	c.add_theme_constant_override(&"separation", 10)
	var elenco: Array = r.get("fonti", [])
	if elenco.is_empty():
		c.add_child(Pezzi.testo("Nessuna fonte: questa ricetta non dovrebbe essere pubblicata."))
	for f: Dictionary in elenco:
		c.add_child(_fonte(f))
	if _testo(r, "verifica") != "":
		var box := Pezzi.riquadro(&"Avviso")
		Pezzi.colonna(box).add_child(Pezzi.testo("Stato di verifica", &"Forte"))
		Pezzi.colonna(box).add_child(Pezzi.testo(str(r.verifica), &"Muto"))
		c.add_child(box)
	return c


static func _fonte(f: Dictionary) -> Control:
	var c := VBoxContainer.new()
	c.add_theme_constant_override(&"separation", 2)
	var url := _testo(f, "url")
	if url.begins_with("http://") or url.begins_with("https://"):
		var b := Pezzi.bottone(str(f.titolo), func() -> void: Ponte.apri(url), &"Link")
		Pezzi.largo(b)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.accessibility_name = "Apri la fonte: %s" % f.titolo
		c.add_child(b)
	else:
		c.add_child(Pezzi.testo(str(f.titolo), &"Forte"))
	var chi := ", ".join([_testo(f, "autore"), _testo(f, "ente")].filter(func(x: String) -> bool: return x != ""))
	var quando := "consultata il %s" % _data(_testo(f, "consultata")) if _testo(f, "consultata") != "" else ""
	var meta := " · ".join([chi, quando].filter(func(x: String) -> bool: return x != ""))
	if meta != "":
		c.add_child(Pezzi.testo(meta, &"Piccolo"))
	if _testo(f, "supporta") != "":
		c.add_child(Pezzi.testo("Sostiene: " + _testo(f, "supporta"), &"Muto"))
	return c


## «2026-12-06» → «06/12/2026»
static func _data(iso: String) -> String:
	var p := iso.left(10).split("-")
	return "%s/%s/%s" % [p[2], p[1], p[0]] if p.size() == 3 else iso


## Le altre immagini (quella grande sta già in testa, col suo credito)
static func immagini(r: Dictionary) -> Control:
	var grande := foto_di(r)
	var media: Array = (r.get("media", []) as Array).filter(func(m: Dictionary) -> bool: return grande.is_empty() or int(m.id) != int(grande.id))
	if media.is_empty():
		return null
	var c := VBoxContainer.new()
	c.add_theme_constant_override(&"separation", 8)
	c.add_child(Pezzi.testo("Immagini", &"Forte"))
	for m: Dictionary in media:
		_con_credito(c, _immagine(url_foto(m, true), r, _testo(m, "alt") if _testo(m, "alt") != "" else _testo(m, "titolo")), m)
	return c
