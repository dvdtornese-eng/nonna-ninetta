class_name ParteRicetta
extends RefCounted
## I blocchi lunghi della scheda: ingredienti e passi, storia, fonti, immagini. Mostrano solo ciò che la scheda dice.

const FOTO_PROPORZIONE := 0.66
const FOTO_QUOTA_SCHERMO := 0.45  ## col telefono girato la foto non si mangia tutto il pannello


static func foto_di(r: Dictionary) -> Dictionary:
	return (load("res://ui/pezzi/scheda_ricetta.gd") as GDScript).call(&"foto_di", r)


static func url_foto(m: Dictionary, mini: bool) -> String:
	return Rete.gioco("ricettario.php?azione=media&id=%d%s" % [int(m.id), "&m=1" if mini else ""])


static func illustrazione(m: Dictionary) -> bool:
	return str(m.get("licenza", "")).to_lower().begins_with("illustrazione")


## La foto grande con la sua didascalia e l'attribuzione; null se la ricetta non ha immagini
static func foto_grande(r: Dictionary) -> Control:
	var m := foto_di(r)
	if m.is_empty():
		return null
	var c := VBoxContainer.new()
	c.add_child(_immagine(url_foto(m, false), r, str(m.get("alt", m.get("titolo", "")))))
	var parti: Array = []
	if illustrazione(m):
		parti = ["Illustrazione", RegEx.create_from_string("(?i)^illustrazione\\s*[·:,-]?\\s*").sub(str(m.licenza), "")]
	else:
		parti = [_testo(m, "didascalia"), _testo(m, "attribuzione")]
	var dida := " · ".join(parti.filter(func(x: String) -> bool: return x != ""))
	if dida != "":
		c.add_child(Pezzi.testo(dida, &"Piccolo"))
	return c


static func _immagine(url: String, r: Dictionary, alt: String) -> FotoRete:
	var f := FotoRete.new()
	f.imposta(url, r.get("colori", []))
	f.accessibility_name = alt
	f.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	f.raggio_basso = 16.0
	f.resized.connect(func() -> void:
		f.custom_minimum_size.y = floorf(minf(f.size.x * FOTO_PROPORZIONE, f.get_viewport_rect().size.y * FOTO_QUOTA_SCHERMO)))
	return f


static func _testo(d: Dictionary, chiave: String) -> String:
	var v: Variant = d.get(chiave)
	return "" if v == null else str(v)


## I passi numerati, con la nota della nonna e «⏱ 5 min · al forno»
static func procedimento(r: Dictionary) -> Control:
	var c := VBoxContainer.new()
	c.add_theme_constant_override(&"separation", 10)
	var passi: Array = r.get("passi", [])
	if passi.is_empty():
		c.add_child(Pezzi.testo("Il procedimento non è ancora scritto.", &"Muto"))
	for i in passi.size():
		var p: Dictionary = passi[i]
		var box := Pezzi.riquadro()
		var col := Pezzi.colonna(box)
		col.add_child(Pezzi.testo("Passo %d" % (i + 1), &"Muto"))
		col.add_child(Pezzi.testo(str(p.testo)))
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
	return c if c.get_child_count() > 0 else null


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


static func immagini(r: Dictionary) -> Control:
	var media: Array = r.get("media", [])
	if media.is_empty():
		return null
	var c := VBoxContainer.new()
	c.add_theme_constant_override(&"separation", 8)
	c.add_child(Pezzi.testo("Immagini", &"Forte"))
	for m: Dictionary in media:
		c.add_child(_immagine(url_foto(m, true), r, _testo(m, "alt") if _testo(m, "alt") != "" else _testo(m, "titolo")))
		var parti := ["Illustrazione" if illustrazione(m) else "", _testo(m, "didascalia"), _testo(m, "licenza"), _testo(m, "attribuzione")]
		c.add_child(Pezzi.testo(" · ".join(parti.filter(func(x: String) -> bool: return x != "")), &"Piccolo"))
	return c
