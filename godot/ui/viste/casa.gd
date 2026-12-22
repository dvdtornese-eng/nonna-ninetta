extends Vista
## La Casa: saluto, stagione e festa, «Nonna, cosa preparo?», la ricetta lasciata a metà, i luoghi, le ricette del momento.

const GIORNI := ["Domenica", "Lunedì", "Martedì", "Mercoledì", "Giovedì", "Venerdì", "Sabato"]
const MESI := ["gennaio", "febbraio", "marzo", "aprile", "maggio", "giugno", "luglio", "agosto", "settembre", "ottobre", "novembre", "dicembre"]
const CUCINA := "nn-cucina-"
const SCADE := 2 * 24 * 3600  ## secondi: una cucina lasciata a metà si ricorda due giorni
const MOSTRATE := 6


func mostra(_argomento: String) -> void:
	svuota()
	titolo = "Cosa cuciniamo?"
	_saluto()
	_festa()
	_rete()
	_riprendi()
	_strade()
	_luoghi()
	_momento()


static func saluto_per(ora_del_giorno: float) -> String:
	var h := int(ora_del_giorno * 24.0)
	if h >= 5 and h < 12:
		return "Buongiorno, accomodati."
	if h >= 12 and h < 18:
		return "Buon pomeriggio, vieni."
	return "Buonasera, il fuoco è acceso." if h >= 18 and h < 23 else "È tardi, parliamo piano."


static func data_scritta(d: Dictionary) -> String:
	var unix := Time.get_unix_time_from_datetime_dict({"year": d.year, "month": d.month, "day": d.day})
	var giorno: int = Time.get_datetime_dict_from_unix_time(unix).weekday
	return "%s %d %s" % [GIORNI[giorno], d.day, MESI[d.month - 1]]


func _saluto() -> void:
	var c := VBoxContainer.new()
	c.add_theme_constant_override(&"separation", 0)
	c.add_child(Pezzi.testo(saluto_per(Ambiente.ora), &"Mano"))
	c.add_child(Pezzi.testo("%s · %s, %s" % [data_scritta(Ambiente.data), Calendario.NOMI_STAGIONE[String(Ambiente.stagione)].to_lower(), Ambiente.tempo], &"Piccolo"))
	add_child(c)


func _festa() -> void:
	var festa := Calendario.festa(Ambiente.data, Ricettario.ricette)
	if festa.is_empty():
		return
	var q := Pezzi.riquadro(&"Festa")
	var c := Pezzi.colonna(q)
	c.add_theme_constant_override(&"separation", 2)
	c.add_child(Pezzi.testo("Oggi è %s" % festa.nome, &"Sottotitolo"))
	c.add_child(Pezzi.testo("Nel ricettario:", &"Muto"))
	for r: Dictionary in festa.ricette:
		var slug: String = r.slug
		var b := Pezzi.largo(Pezzi.bottone(r.titolo, func() -> void: Gioco.interfaccia.apri(&"ricetta", slug), &"Link", &"avanti"))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		c.add_child(b)
	add_child(q)


## Quando il ricettario non è quello fresco del sito
func _rete() -> void:
	if Ricettario.rete == &"errore":
		var q := Pezzi.riquadro(&"Avviso")
		var c := Pezzi.colonna(q)
		c.add_child(Pezzi.testo("Non riesco a raggiungere il ricettario.", &"Forte"))
		c.add_child(Pezzi.testo("Controlla la connessione: le ricette non sono sparite, non riesco solo a leggerle.", &"Muto"))
		c.add_child(Pezzi.bottone("Riprova", func() -> void: Ricettario.carica(), &"Velato", &"ricarica"))
		add_child(q)
	elif Ricettario.rete == &"cache":
		add_child(Pezzi.testo("Senza rete: uso il ricettario salvato su questo dispositivo.", &"Muto"))
		add_child(Pezzi.bottone("Aggiorna", func() -> void: Ricettario.carica(), &"Link", &"ricarica"))


## La cucina iniziata e non finita più recente, se la ricetta c'è ancora: {slug, titolo, passo, passi} oppure {}
static func in_sospeso(ricette: Array, adesso: float) -> Dictionary:
	var meglio := {}
	var quando := 0.0
	for r: Dictionary in ricette:
		var v: Variant = Memoria.leggi(CUCINA + str(r.slug))
		if not v is Dictionary or not v.get("cucina") or r.get("passi", []).is_empty():
			continue
		var t := float(v.get("t", 0)) / 1000.0  # come nel gioco di prima: millisecondi
		if adesso - t > SCADE or t <= quando:
			continue
		quando = t
		var passi: int = r.passi.size()
		meglio = {"slug": r.slug, "titolo": r.titolo, "passi": passi, "passo": clampi(int(v.get("passo", 0)), 0, passi - 1)}
	return meglio


func _riprendi() -> void:
	var s := in_sospeso(Ricettario.ricette, Time.get_unix_time_from_system())
	if s.is_empty():
		return
	var q := Pezzi.riquadro()
	var c := Pezzi.colonna(q)
	c.add_child(Pezzi.testo("Eravamo rimasti qui", &"Sopra"))
	c.add_child(Pezzi.testo(s.titolo, &"Sottotitolo"))
	var riga := Pezzi.riga()
	riga.add_child(Pezzi.bottone("Riprendi dal passo %d di %d" % [s.passo + 1, s.passi], func() -> void:
		Gioco.interfaccia.apri(&"cucina", s.slug), &"Pieno", &"pentola"))
	riga.add_child(Pezzi.bottone("Non serve", func() -> void:
		Memoria.togli(CUCINA + str(s.slug))
		mostra(""), &"Link"))
	c.add_child(riga)
	add_child(q)


func _strade() -> void:
	var proponi := Pezzi.largo(Pezzi.bottone("Nonna, cosa preparo?", func() -> void: Gioco.interfaccia.apri(&"proponi"), &"Pieno"))
	proponi.custom_minimum_size.y = 52
	add_child(proponi)
	var riga := HBoxContainer.new()
	riga.add_theme_constant_override(&"separation", 8)
	for voce: Array in [["Tutte le ricette", &"archivio", &"libro"], ["I luoghi", &"mappa", &"luoghi"]]:
		var vista: StringName = voce[1]
		var b := Pezzi.largo(Pezzi.bottone(voce[0], func() -> void: Gioco.interfaccia.apri(vista), &"Velato", voce[2]))
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.custom_minimum_size.y = 62
		riga.add_child(b)
	add_child(riga)


func _luoghi() -> void:
	var l := Luoghi.disponibili()
	if l.is_empty():
		return
	add_child(Pezzi.sezione("Dove va la nonna"))
	var riga := Pezzi.riga()
	for chiave in l:
		riga.add_child(Pezzi.bottone(Luoghi.nome(chiave), func() -> void: Luoghi.vai(chiave), &"Chip"))
	add_child(riga)


func _momento() -> void:
	var stagione := String(Ambiente.stagione)
	var di_stagione := Ricettario.ricette.filter(func(r: Dictionary) -> bool: return stagione in r.get("stagioni", []))
	if di_stagione.is_empty():
		if Ricettario.rete == &"attesa":
			add_child(Pezzi.testo("Sto aprendo il quaderno delle ricette…", &"Mano"))
		elif Ricettario.ricette.is_empty() and Ricettario.rete != &"errore":
			add_child(Pezzi.testo("Il ricettario per ora è vuoto.", &"Muto"))
		return
	add_child(Pezzi.sezione("In %s" % String(Calendario.NOMI_STAGIONE[stagione]).to_lower()))
	# ogni giorno si comincia da un punto diverso, ma per tutto il giorno l'elenco resta quello
	var inizio: int = (int(Ambiente.data.get("day", 1)) * 7) % di_stagione.size()
	var carte: Array[Control] = []
	for i in mini(MOSTRATE, di_stagione.size()):
		var r: Dictionary = di_stagione[(inizio + i) % di_stagione.size()]
		var slug: String = r.slug
		carte.append(Pezzi.scheda_ricetta(r, func() -> void: Gioco.interfaccia.apri(&"ricetta", slug)))
	add_child(Pezzi.griglia(carte))
	if di_stagione.size() > MOSTRATE:
		add_child(Pezzi.bottone("Vedi tutte le ricette", func() -> void: Gioco.interfaccia.apri(&"archivio"), &"Velato", &"avanti"))
	add_child(Pezzi.testo("Le ricette sono curate dalla redazione e ognuna ha le sue fonti. Quello che non è verificato è segnato.", &"Muto"))
