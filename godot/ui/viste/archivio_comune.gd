class_name ViaRicette
extends RefCounted
## Cose comuni alle viste del ricettario: aprire una ricetta, l'avviso di rete, le frasi della nonna.

const FRASI := "res://dati/dialoghi.json"

static var _frasi: Dictionary = {}


static func apri(vista: StringName, slug: String = "") -> void:
	if Gioco.interfaccia:
		Gioco.interfaccia.apri(vista, slug)


## La carta di una ricetta di una lista: toccata, apre la scheda
static func carta(r: Dictionary) -> Control:
	var slug := str(r.slug)
	return Pezzi.scheda_ricetta(r, func() -> void: apri(&"ricetta", slug))


## La nonna può non esserci ancora (la masseria arriva dopo l'interfaccia)
static func nonna_dice(testo: String, opzioni: Dictionary = {}) -> void:
	if Gioco.nonna and testo != "":
		Gioco.nonna.di(testo, opzioni)


## Le frasi fisse della nonna per la cucina (nessuna dice fatti sulle ricette)
static func frase(chiave: String) -> String:
	if _frasi.is_empty():
		var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(FRASI))
		_frasi = v if v is Dictionary else {}
	var f: Variant = (_frasi.get("cucina", {}) as Dictionary).get(chiave, "")
	return str((f as Array).pick_random()) if f is Array else str(f)


static func condividi(r: Dictionary) -> void:
	var indirizzo := Rete.pagina() + "#ricetta/" + str(r.slug).uri_encode()
	Ponte.condividi(str(r.titolo), "La ricetta di %s nella cucina di Nonna Ninetta" % r.titolo, indirizzo,
		func(esito: String) -> void:
			if esito == "copiato":
				Eventi.avviso.emit("Indirizzo copiato."))


## La sezione in cima quando il ricettario non è quello fresco del server; null se è tutto a posto
static func box_rete() -> Control:
	if Ricettario.rete == &"errore":
		var b := Pezzi.riquadro(&"Avviso")
		var c := Pezzi.colonna(b)
		c.add_child(Pezzi.testo("Non riesco a raggiungere il ricettario.", &"Forte"))
		c.add_child(Pezzi.testo("Controlla la connessione: le ricette non sono sparite, non riesco solo a leggerle."))
		c.add_child(_riprova("Riprova", &"Pieno"))
		return b
	if Ricettario.rete == &"cache":
		var v := VBoxContainer.new()
		var giorno := ""
		if Ricettario.quando_cache > 0.0:
			var d := Time.get_date_dict_from_unix_time(int(Ricettario.quando_cache / 1000.0))
			giorno = " il %d/%02d/%d" % [d.day, d.month, d.year]
		v.add_child(Pezzi.testo("Senza rete: ricettario salvato su questo dispositivo%s." % giorno, &"Muto"))
		v.add_child(_riprova("Aggiorna", &"Link"))
		return v
	return null


static func _riprova(testo: String, variante: StringName) -> Button:
	var b := Pezzi.bottone(testo, func() -> void: pass, variante)
	b.pressed.connect(func() -> void:
		b.disabled = true
		b.text = "Provo…"
		await Ricettario.riprova()
		if is_instance_valid(b):
			b.disabled = false
			b.text = testo)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return b


## Il contenitore che scorre in cui sta la vista (il pannello), o null
static func scorrimento(da: Node) -> ScrollContainer:
	var n := da.get_parent()
	while n and not n is ScrollContainer:
		n = n.get_parent()
	return n as ScrollContainer


## Tiene un pezzo fermo sopra o sotto il contenitore che scorre (non dentro). Se il pannello non è fatto così, finisce
## in fondo alla vista. Si toglie con togli(). Col pannello chiuso si nasconde insieme al contenuto.
static func fissa(vista: Control, pezzo: Control, in_cima: bool = false) -> void:
	var s := scorrimento(vista)
	var blocco := in_colonna(s)
	if not blocco:
		vista.add_child(pezzo)
		return
	blocco.add_sibling(pezzo)
	if in_cima:
		blocco.get_parent().move_child(pezzo, blocco.get_index())
	pezzo.visible = s.visible and not in_cima
	var segui := func() -> void:
		if is_instance_valid(pezzo) and not in_cima:
			pezzo.visible = s.visible
	s.visibility_changed.connect(segui)
	pezzo.tree_exiting.connect(func() -> void:
		if is_instance_valid(s) and s.visibility_changed.is_connected(segui):
			s.visibility_changed.disconnect(segui))


## Ciò che contiene lo scorrimento e sta nella colonna del pannello: lo scorrimento stesso, o la zona che lo avvolge
## con la sfumatura. I pezzi fermi vanno accanto a lui, non dentro
static func in_colonna(s: Control) -> Control:
	var n: Node = s
	while n is Control and n.get_parent():
		if n.get_parent() is VBoxContainer:
			return n as Control
		n = n.get_parent()
	return null


static func togli(pezzo: Control) -> void:
	if is_instance_valid(pezzo):
		pezzo.visible = false  # si libera a fine fotogramma: intanto non occupa posto
		pezzo.queue_free()
