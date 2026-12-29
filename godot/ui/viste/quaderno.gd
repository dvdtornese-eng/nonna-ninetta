extends Vista
## Il quaderno: preferite, salvate, fatte con la nonna, luoghi e feste conosciuti. Raccoglie, non misura.

const CRONOLOGIA_IN_VISTA := 30


func mostra(_argomento: String) -> void:
	titolo = "Il tuo quaderno"
	Ricettario.assicura()
	if not Ricettario.caricato.is_connected(_disegna):
		Ricettario.caricato.connect(_disegna)
		Ricettario.mio_cambiato.connect(_disegna)
	_disegna()


func _disegna() -> void:
	svuota()
	var mio := Ricettario.mio
	add_child(Pezzi.testo("Qui metto le ricette che ti sono care e le cose che abbiamo fatto insieme.", &"Mano"))
	var rete := ViaRicette.box_rete()
	if rete:
		add_child(rete)
	if not Ricettario.account:
		add_child(Pezzi.testo("%s il quaderno resta solo su questo dispositivo." % ("Dal link pubblico" if Rete.pubblico() else "Senza accesso"), &"Muto"))
	_lista("Preferite", mio.preferite, "Tocca «Preferita» in una ricetta per ritrovarla qui.")
	_lista("Salvate per dopo", mio.salvate, "Nessuna ricetta salvata.")
	_cronologia(mio.cronologia)
	# luoghi e feste solo se nel ricettario ce ne sono: sennò erano due pagine che non si riempiranno mai
	if Ricettario.ricette.any(func(r: Dictionary) -> bool: return not (r.get("territori", []) as Array).is_empty()):
		_collezione("Luoghi conosciuti", "territorio", "Aprendo le ricette conosci i posti da cui vengono.")
	if Ricettario.ricette.any(func(r: Dictionary) -> bool: return not (r.get("festivita", []) as Array).is_empty()):
		_collezione("Feste incontrate", "festa", "Alcune ricette sono legate a una festa: le trovi qui.")


func _lista(nome: String, slug: Array, vuoto: String) -> void:
	add_child(Pezzi.sezione(nome))
	var ricette: Array = Ricettario.ricette.filter(func(r: Dictionary) -> bool: return slug.has(r.slug))
	if ricette.is_empty() and Ricettario.ricette.is_empty() and not slug.is_empty():
		# senza schede non è una pagina vuota: quello che si è segnato c'è ancora
		var quante := "Una ricetta segnata: torna" if slug.size() == 1 else "%d ricette segnate: tornano" % slug.size()
		add_child(_pagina_bianca(&"libro", "%s appena arriva il ricettario." % quante))
	elif ricette.is_empty():
		add_child(_pagina_bianca(&"cuore" if nome == "Preferite" else &"segnalibro", vuoto))
		return
	var e := ElencoRicette.new()
	add_child(e)
	e.imposta(ricette)


## Una pagina ancora da scrivere: l'icona e una frase
func _pagina_bianca(icona: StringName, frase: String) -> Control:
	var box := Pezzi.riquadro()
	var h := HBoxContainer.new()
	h.add_theme_constant_override(&"separation", 12)
	h.add_child(Pezzi.figura(icona, 26.0))
	h.add_child(Pezzi.testo(frase, &"Muto"))
	Pezzi.colonna(box).add_child(h)
	return box


## Le ricette fatte, come un diario: la più recente in cima
func _cronologia(voci: Array) -> void:
	add_child(Pezzi.sezione("Fatte con la nonna"))
	if voci.is_empty():
		add_child(_pagina_bianca(&"pentola", "Quando finisci una ricetta la trovi qui."))
		return
	var box := Pezzi.riquadro()
	var col := Pezzi.colonna(box)
	col.add_theme_constant_override(&"separation", 2)
	for v: Dictionary in voci.slice(0, CRONOLOGIA_IN_VISTA):
		var slug := str(v.slug)
		var h := HBoxContainer.new()
		h.add_theme_constant_override(&"separation", 10)
		var r := Ricettario.ricetta(slug)
		var foto := FotoRete.new()
		var m := ParteRicetta.foto_di(r)
		foto.imposta("" if m.is_empty() else ParteRicetta.url_foto(m, true), r)
		foto.custom_minimum_size = Vector2(52, 52)
		foto.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		foto.raggio_alto = 12.0
		foto.raggio_basso = 12.0
		h.add_child(foto)
		var c := VBoxContainer.new()
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.add_theme_constant_override(&"separation", 0)
		if r.is_empty() and not Ricettario.ricette.is_empty():
			c.add_child(Pezzi.testo("  " + str(v.titolo), &"Testo"))  # tolta dal ricettario: resta il ricordo, senza collegamento
		else:
			var b := Pezzi.bottone(str(v.titolo), func() -> void: ViaRicette.apri(&"ricetta", slug), &"Link")
			Pezzi.largo(b)
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			c.add_child(b)
		var meta := ParteRicetta._data(str(v.get("quando", "")))
		if v.get("porzioni"):
			meta += " · per %d %s" % [int(v.porzioni), r.get("unita_porzioni", "porzioni")]
		if r.is_empty() and not Ricettario.ricette.is_empty():
			meta += " · non è più nel ricettario"  # sennò una riga senza foto né collegamento pareva un guasto
		c.add_child(Pezzi.testo("  " + meta, &"Piccolo"))
		h.add_child(c)
		col.add_child(h)
	add_child(box)


## Luoghi e feste hanno il nome che c'è nelle schede
func _collezione(nome: String, tipo: String, vuoto: String) -> void:
	add_child(Pezzi.sezione(nome))
	var chiavi: Array = (Ricettario.mio.scoperte as Array).filter(func(s: Dictionary) -> bool: return s.tipo == tipo).map(func(s: Dictionary) -> String: return str(s.chiave))
	var targhette: Array[Control] = []
	for k: String in chiavi:
		targhette.append(Pezzi.etichetta(_nome_di(tipo, k)))
	if targhette.is_empty():
		add_child(_pagina_bianca(&"luoghi" if tipo == "territorio" else &"sole", vuoto))
	else:
		add_child(Pezzi.riga(targhette))


static func _nome_di(tipo: String, chiave: String) -> String:
	for r: Dictionary in Ricettario.ricette:
		if tipo == "territorio":
			for t: Dictionary in r.get("territori", []):
				if t.slug == chiave:
					return Formati.territorio(t)
		else:
			for f: Dictionary in r.get("festivita", []):
				if f.chiave == chiave:
					return str(f.nome)
	return chiave.replace("-", " ").capitalize()
