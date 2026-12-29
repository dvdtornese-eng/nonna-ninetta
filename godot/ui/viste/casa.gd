extends Vista
## La Casa: saluto e stagione, la ricetta lasciata a metà, «Nonna, cosa preparo?», la festa, i luoghi, le ricette del momento.

const GIORNI := ["Domenica", "Lunedì", "Martedì", "Mercoledì", "Giovedì", "Venerdì", "Sabato"]
const MESI := ["gennaio", "febbraio", "marzo", "aprile", "maggio", "giugno", "luglio", "agosto", "settembre", "ottobre", "novembre", "dicembre"]
const CUCINA := "nn-cucina-"
const SCADE := 2 * 24 * 3600  ## secondi: una cucina lasciata a metà si ricorda due giorni
const MOSTRATE := 6

var _in_corso: Array = []  ## per ogni timer avviato: [tasto, TimerCucina, «ricetta, passo n»]


func mostra(_argomento: String) -> void:
	svuota()
	titolo = titolo_per(Ambiente.ora)  # il saluto fa da titolo: una riga sola, più spazio al resto
	# chi non ha ancora portato niente in tavola legge che cosa si fa qui, al posto della data
	if (Ricettario.mio.preparate as Array).is_empty():
		add_child(Pezzi.testo("Scegli un piatto: lo cuciniamo insieme.", &"Forte"))
	else:
		_oggi()
	if Ricettario.rete == &"errore":
		_rete()
	_timer_accesi()
	_riprendi()
	_strade()
	_festa()  # sotto i tasti: sopra, su un telefono basso spingeva «Nonna, cosa preparo?» fuori dallo schermo
	_luoghi()
	_momento()
	if Ricettario.rete == &"cache":
		_rete()
	_entra()


## I timer che stanno correndo si vedono anche da qui, col tempo che scorre: toccati portano alla loro ricetta
func _timer_accesi() -> void:
	if not Ricettario.timer.cambiati.is_connected(_timer_cambiati):
		Ricettario.timer.cambiati.connect(_timer_cambiati)
	_in_corso.clear()
	for v: Dictionary in Ricettario.timer.tutti():
		var slug := str(v.slug)
		var b := Pezzi.bottone("", func() -> void: Gioco.interfaccia.apri(&"cucina", slug), &"Velato", &"orologio")
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		add_child(b)
		_in_corso.append([b, v.t, "%s, passo %d" % [str(Ricettario.ricetta(slug).get("titolo", "La cucina")), v.passo + 1]])
	_scrivi_tempi()
	set_process(_in_corso.any(func(x: Array) -> bool: return x[1].stato == &"corre"))


func _timer_cambiati() -> void:
	if is_visible_in_tree():
		mostra("")


func _scrivi_tempi() -> void:
	for x: Array in _in_corso:
		var t: TimerCucina = x[1]
		var testo := "%s · %s" % ["Tempo!" if t.stato == &"finito" else Formati.orologio(t.resta()), x[2]]
		if is_instance_valid(x[0]) and (x[0] as Button).text != testo:
			(x[0] as Button).text = testo


func _process(_delta: float) -> void:
	_scrivi_tempi()


func _exit_tree() -> void:
	if Ricettario.timer.cambiati.is_connected(_timer_cambiati):
		Ricettario.timer.cambiati.disconnect(_timer_cambiati)


static func saluto_per(ora_del_giorno: float) -> String:
	var h := int(ora_del_giorno * 24.0)
	if h >= 5 and h < 12:
		return "Buongiorno, accomodati."
	if h >= 12 and h < 18:
		return "Buon pomeriggio, vieni."
	return "Buonasera, il fuoco è acceso." if h >= 18 and h < 23 else "È tardi, parliamo piano."


static func titolo_per(ora_del_giorno: float) -> String:
	var h := int(ora_del_giorno * 24.0)
	if h >= 5 and h < 12:
		return "Buongiorno!"
	if h >= 12 and h < 18:
		return "Buon pomeriggio!"
	return "Buonasera!" if h >= 18 and h < 23 else "Buonanotte!"


static func data_scritta(d: Dictionary) -> String:
	var unix := Time.get_unix_time_from_datetime_dict({"year": d.year, "month": d.month, "day": d.day})
	var giorno: int = Time.get_datetime_dict_from_unix_time(unix).weekday
	return "%s %d %s" % [GIORNI[giorno], d.day, MESI[d.month - 1]]


## La stagione accanto alla data è quella della data: il ricettario salvato senza rete può ricordarne una vecchia.
## Solo le prove (`?stagione=`) la forzano.
static func stagione_di(d: Dictionary) -> StringName:
	return Ambiente.stagione if Avvio.parametro("stagione") != "" else Calendario.stagione(d)


## Che giorno è alla masseria, con l'icona del tempo
func _oggi() -> void:
	var riga := HBoxContainer.new()
	riga.add_theme_constant_override(&"separation", 6)
	riga.add_child(Pezzi.figura(Barra.ICONE_TEMPO.get(Ambiente.tempo, &"sole"), 18.0))
	riga.add_child(Pezzi.testo("%s · %s, %s" % [data_scritta(Ambiente.data), Calendario.NOMI_STAGIONE[String(stagione_di(Ambiente.data))].to_lower(), Ambiente.tempo], &"Piccolo"))
	add_child(riga)


func _festa() -> void:
	var festa := Calendario.festa(Ambiente.data, Ricettario.ricette)
	if festa.is_empty():
		return
	var q := Pezzi.riquadro(&"Festa")
	var c := Pezzi.colonna(q)
	c.add_theme_constant_override(&"separation", 2)
	c.add_child(Pezzi.testo(festa.oggi, &"Sottotitolo"))
	c.add_child(Pezzi.testo("Nel ricettario:", &"Muto"))
	for r: Dictionary in festa.ricette:
		var slug: String = r.slug
		var b := Pezzi.largo(Pezzi.bottone(r.titolo, func() -> void: Gioco.interfaccia.apri(&"ricetta", slug), &"Link", &"avanti"))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		c.add_child(b)
	add_child(q)


## Quando il ricettario non è quello fresco del sito: senza rete basta una riga in fondo
func _rete() -> void:
	if Ricettario.rete == &"errore":
		var q := Pezzi.riquadro(&"Avviso")
		var c := Pezzi.colonna(q)
		c.add_child(Pezzi.testo("Non riesco a raggiungere il ricettario.", &"Forte"))
		c.add_child(Pezzi.testo("Controlla la connessione: le ricette non sono sparite, non riesco solo a leggerle.", &"Muto"))
		c.add_child(Pezzi.bottone("Riprova", func() -> void: Ricettario.carica(), &"Velato", &"ricarica"))
		add_child(q)
		return
	var riga := HBoxContainer.new()
	riga.add_child(Pezzi.testo("Senza rete: uso il ricettario salvato qui.", &"Muto"))
	riga.add_child(Pezzi.bottone("Aggiorna", func() -> void: Ricettario.carica(), &"Link", &"ricarica"))
	add_child(riga)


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


## La ricetta lasciata a metà, con la sua foto: un tocco e si riprende
func _riprendi() -> void:
	var s := in_sospeso(Ricettario.ricette, Time.get_unix_time_from_system())
	if s.is_empty():
		return
	var q := Pezzi.riquadro()
	var c := Pezzi.colonna(q)
	c.add_theme_constant_override(&"separation", 6)
	var cima := HBoxContainer.new()
	cima.add_theme_constant_override(&"separation", 10)
	var r := Ricettario.ricetta(str(s.slug))
	if not r.is_empty():
		var foto := FotoRete.new()
		foto.custom_minimum_size = Vector2(60, 60)
		foto.raggio_basso = 12.0
		foto.raggio_alto = 12.0
		var m: Dictionary = preload("res://ui/pezzi/scheda_ricetta.gd").foto_di(r)
		foto.imposta(Rete.gioco("ricettario.php?azione=media&id=%d&m=1" % int(m.id)) if not m.is_empty() else "", r)
		cima.add_child(foto)
	var testi := VBoxContainer.new()
	testi.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	testi.alignment = BoxContainer.ALIGNMENT_CENTER
	testi.add_theme_constant_override(&"separation", 0)
	testi.add_child(Pezzi.testo("Eravamo rimasti qui", &"Sopra"))
	testi.add_child(Pezzi.testo(s.titolo, &"Forte"))
	testi.add_child(Pezzi.testo("Passo %d di %d" % [s.passo + 1, s.passi], &"Piccolo"))
	cima.add_child(testi)
	c.add_child(cima)
	var riga := Pezzi.riga()  # col testo grande «Non serve» va a capo
	var vai := Pezzi.bottone("Riprendi", func() -> void: Gioco.interfaccia.apri(&"cucina", s.slug), &"Pieno", &"pentola")
	vai.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	riga.add_child(vai)
	riga.add_child(Pezzi.bottone("Non serve", func() -> void:
		Memoria.togli(CUCINA + str(s.slug))
		mostra(""), &"Link"))
	c.add_child(riga)
	add_child(q)


func _strade() -> void:
	var proponi := Pezzi.largo(Pezzi.bottone("Nonna, cosa preparo?", func() -> void: Gioco.interfaccia.apri(&"proponi"), &"Pieno", &"dado"))
	proponi.custom_minimum_size.y = 52
	proponi.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	add_child(proponi)
	var riga := HBoxContainer.new()
	riga.add_theme_constant_override(&"separation", 8)
	for voce: Array in [["Le ricette", &"archivio", &"libro"], ["La mappa", &"mappa", &"luoghi"]]:
		var vista: StringName = voce[1]
		riga.add_child(Pezzi.largo(Pezzi.bottone(voce[0], func() -> void: Gioco.interfaccia.apri(vista), &"Velato", voce[2])))
	add_child(riga)


## «Dove va la nonna»: sul telefono una riga che scorre di lato, nel pannello largo va a capo
func _luoghi() -> void:
	var l := Luoghi.disponibili()
	if l.is_empty():
		return
	add_child(Pezzi.sezione("Dove va la nonna"))
	var tessere: Array[Control] = []
	for chiave in l:
		var b := Pezzi.bottone(Luoghi.nome(chiave), func() -> void: Luoghi.vai(chiave), &"Luogo", Luoghi.icona(chiave))
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.custom_minimum_size = Vector2(76, 62)
		tessere.append(b)
	if Misure.largo(get_viewport_rect().size):
		add_child(Pezzi.riga(tessere))
		return
	var scorri := Scorri.new()
	scorri.orizzontale = true
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override(&"separation", 8)
	var aria := MarginContainer.new()  # il posto per l'ombra e per l'anello del fuoco
	for lato: String in ["left", "right", "top", "bottom"]:
		aria.add_theme_constant_override("margin_" + lato, 3)
	aria.mouse_filter = Control.MOUSE_FILTER_PASS
	for b in tessere:
		fila.add_child(b)
	aria.add_child(fila)
	scorri.add_child(aria)
	add_child(scorri)


func _momento() -> void:
	var stagione := String(stagione_di(Ambiente.data))  # la stessa scritta in cima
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
		add_child(Pezzi.largo(Pezzi.bottone("Vedi tutte le %d di stagione" % di_stagione.size(), func() -> void: _tutte_di(stagione), &"Velato", &"avanti")))


## Il ricettario già filtrato sulla stagione, col filtro aperto perché si veda (e si possa togliere)
func _tutte_di(stagione: String) -> void:
	Ricettario.filtri = Ricerca.filtri_vuoti()
	Ricettario.filtri.stagione = stagione
	Ricettario.filtri_aperti = true
	Gioco.interfaccia.apri(&"archivio")


## Le parti della Casa entrano una dopo l'altra, in fretta; delle griglie, una carta alla volta
func _entra() -> void:
	var pezzi: Array = []
	for figlio in get_children():
		pezzi.append_array(figlio.get_children() if figlio is Griglia else [figlio])
	Moto.cascata(pezzi)
