extends Vista
## Il quaderno: preferite, salvate, fatte con la nonna, luoghi e feste conosciuti. Raccoglie, non misura.

const CRONOLOGIA_IN_VISTA := 30


func mostra(_argomento: String) -> void:
	titolo = "Quaderno"
	Ricettario.assicura()
	if not Ricettario.caricato.is_connected(_disegna):
		Ricettario.caricato.connect(_disegna)
		Ricettario.mio_cambiato.connect(_disegna)
	_disegna()


func _disegna() -> void:
	svuota()
	var mio := Ricettario.mio
	add_child(Pezzi.titolo("Il tuo quaderno"))
	var rete := ViaRicette.box_rete()
	if rete:
		add_child(rete)
	if not Ricettario.account:
		add_child(Pezzi.testo("%s il quaderno resta solo su questo dispositivo." % ("Dal link pubblico" if Rete.pubblico() else "Senza accesso"), &"Muto"))
	_lista("Preferite", mio.preferite, "Tocca «Preferita» in una ricetta per ritrovarla qui.")
	_lista("Salvate per dopo", mio.salvate, "Nessuna ricetta salvata.")
	_cronologia(mio.cronologia)
	_collezione("Luoghi che hai conosciuto", "territorio", "Aprendo le ricette conosci i posti da cui vengono.")
	_collezione("Feste che hai incontrato", "festa", "Alcune ricette sono legate a una festa: le trovi qui.")


func _lista(nome: String, slug: Array, vuoto: String) -> void:
	add_child(Pezzi.sezione(nome))
	var ricette: Array = Ricettario.ricette.filter(func(r: Dictionary) -> bool: return slug.has(r.slug))
	if ricette.is_empty():
		add_child(Pezzi.testo(vuoto, &"Muto"))
		return
	var e := ElencoRicette.new()
	add_child(e)
	e.imposta(ricette)


func _cronologia(voci: Array) -> void:
	add_child(Pezzi.sezione("Fatte con la nonna"))
	if voci.is_empty():
		add_child(Pezzi.testo("Quando finisci una ricetta la trovi qui.", &"Muto"))
		return
	for v: Dictionary in voci.slice(0, CRONOLOGIA_IN_VISTA):
		var c := VBoxContainer.new()
		c.add_theme_constant_override(&"separation", 0)
		var slug := str(v.slug)
		var b := Pezzi.bottone(str(v.titolo), func() -> void: ViaRicette.apri(&"ricetta", slug), &"Link")
		Pezzi.largo(b)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		c.add_child(b)
		var meta := ParteRicetta._data(str(v.get("quando", "")))
		if v.get("porzioni"):
			meta += " · %d porzioni" % int(v.porzioni)
		c.add_child(Pezzi.testo(meta, &"Piccolo"))
		add_child(c)


## Luoghi e feste hanno il nome che c'è nelle schede
func _collezione(nome: String, tipo: String, vuoto: String) -> void:
	add_child(Pezzi.sezione(nome))
	var chiavi: Array = (Ricettario.mio.scoperte as Array).filter(func(s: Dictionary) -> bool: return s.tipo == tipo).map(func(s: Dictionary) -> String: return str(s.chiave))
	var targhette: Array[Control] = []
	for k: String in chiavi:
		targhette.append(Pezzi.etichetta(_nome_di(tipo, k)))
	if targhette.is_empty():
		add_child(Pezzi.testo(vuoto, &"Muto"))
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
	return chiave
