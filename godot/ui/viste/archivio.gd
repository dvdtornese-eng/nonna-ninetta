extends Vista
## Il ricettario: ricerca, una riga di categorie che scorre, gli altri filtri dietro un tasto (una riga per gruppo), la lista.
## Toccare una categoria o un filtro aggiorna solo la lista: la riga delle categorie non torna all'inizio.

var _elenco: ElencoRicette
var _quante: Label
var _vuoto: VBoxContainer
var _tasto_filtri: Button
var _mostra_tasto: Button  ## chiude i filtri e dice quante ricette restano
var _pannello_filtri: VBoxContainer
var _categorie: Dictionary = {}  ## slug ("" = tutte) → chip
var _filtri: Dictionary = {}  ## "chiave|valore" → chip
var _cerca: LineEdit
var _girato := false  ## disegnata per il telefono girato


func mostra(_argomento: String) -> void:
	titolo = "Il ricettario"
	Ricettario.assicura()
	if not Ricettario.caricato.is_connected(_disegna):
		Ricettario.caricato.connect(_disegna)
	_disegna()


## Girando il telefono la pagina si rifà: cambia il posto delle categorie
func _notification(cosa: int) -> void:
	if cosa == NOTIFICATION_RESIZED and _elenco and Misure.corto(get_viewport_rect().size) != _girato:
		_disegna.call_deferred()


func _disegna() -> void:
	_girato = is_inside_tree() and Misure.corto(get_viewport_rect().size)
	svuota()
	_categorie.clear()
	_filtri.clear()
	_elenco = null
	_quante = Pezzi.testo("", &"Muto")
	var rete := ViaRicette.box_rete()
	if rete:
		add_child(rete)
	if Ricettario.ricette.is_empty():
		if Ricettario.rete == &"attesa":
			add_child(Pezzi.testo("Apro il ricettario…", &"Muto"))
		elif Ricettario.rete != &"errore":
			add_child(Pezzi.testo("Il ricettario per ora è vuoto.", &"Muto"))
		return
	_riga_ricerca()
	if not _girato:
		_riga_categorie(self)
	_riquadro_filtri()
	add_child(_quante)
	_vuoto = VBoxContainer.new()
	_vuoto.add_theme_constant_override(&"separation", 10)
	add_child(_vuoto)
	_elenco = ElencoRicette.new()
	add_child(_elenco)
	_aggiorna()


func _riga_ricerca() -> void:
	var r := HBoxContainer.new()
	r.add_theme_constant_override(&"separation", 8)
	_cerca = Pezzi.campo("Nome o ingrediente", Ricettario.filtri.q, func(t: String) -> void:
		Ricettario.filtri.q = t
		_aggiorna())
	_cerca.accessibility_name = "Cerca una ricetta per nome o per ingrediente"
	_cerca.clear_button_enabled = true
	r.add_child(_cerca)
	_tasto_filtri = Pezzi.bottone("Filtri", func() -> void:
		Ricettario.filtri_aperti = not Ricettario.filtri_aperti
		_pannello_filtri.visible = Ricettario.filtri_aperti, &"Velato", &"filtro")
	r.add_child(_tasto_filtri)
	add_child(r)


func _riga_categorie(dove: Control) -> void:
	# Scorri e non lo scorrimento del motore: la riga si trascina anche partendo col dito da una categoria
	var scorre := Scorri.new()
	scorre.orizzontale = true
	scorre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var riga := _riga_di_lato(scorre)
	var conta := {}
	for r: Dictionary in Ricettario.ricette:
		conta[r.categoria] = int(conta.get(r.categoria, 0)) + 1
	_chip_categoria(riga, "", "Tutte", Ricettario.ricette.size())
	for c: Dictionary in Ricettario.categorie:
		if conta.has(c.slug):
			_chip_categoria(riga, str(c.slug), str(c.nome), conta[c.slug])
	dove.add_child(scorre)
	if Ricettario.filtri.categoria != "" and _categorie.has(Ricettario.filtri.categoria):
		_mostra_scelta.call_deferred(scorre, _categorie[Ricettario.filtri.categoria])


func _riga_di_lato(scorre: Scorri) -> HBoxContainer:
	scorre.custom_minimum_size.y = 50
	var riga := HBoxContainer.new()
	riga.add_theme_constant_override(&"separation", 8)
	scorre.add_child(riga)
	return riga


## Tornando al ricettario la scelta accesa si vede, anche se sta in fondo alla riga
func _mostra_scelta(scorre: ScrollContainer, scelta: Control) -> void:
	if not is_inside_tree():
		return
	await get_tree().process_frame  # i tasti prendono posto al fotogramma dopo
	if is_instance_valid(scorre) and is_instance_valid(scelta):
		scorre.ensure_control_visible(scelta)


func _chip_categoria(riga: Control, slug: String, nome: String, quante: int) -> void:
	var b := Pezzi.chip("%s  %d" % [nome, quante], Ricettario.filtri.categoria == slug, func(_si: bool) -> void:
		Ricettario.filtri.categoria = slug
		_aggiorna())
	_categorie[slug] = b
	riga.add_child(b)


func _riquadro_filtri() -> void:
	_pannello_filtri = VBoxContainer.new()
	_pannello_filtri.add_theme_constant_override(&"separation", 8)
	_pannello_filtri.visible = Ricettario.filtri_aperti
	# col telefono girato le categorie stanno qui dentro: nella pagina toglievano il posto alle ricette
	if _girato:
		_riga_categorie(_pannello_filtri)
	var feste := {}
	for r: Dictionary in Ricettario.ricette:
		for f: Dictionary in r.get("festivita", []):
			feste[str(f.chiave)] = str(f.nome)
	_gruppo("classificazione", "Tradizione", Formati.NOMI_CLASSE)
	_gruppo("stagione", "Stagione", Calendario.NOMI_STAGIONE)
	_gruppo("festivita", "Festa", feste)
	_gruppo("tempo", "Tempo", Formati.NOMI_TEMPI)
	_gruppo("difficolta", "Difficoltà", {"1": "Facile", "2": "Media", "3": "Impegnativa"})
	_mostra_tasto = Pezzi.bottone("", func() -> void:
		Ricettario.filtri_aperti = false
		_pannello_filtri.visible = false, &"Pieno")
	_pannello_filtri.add_child(Pezzi.riga([_mostra_tasto, _tasto_azzera("Togli i filtri")]))
	add_child(_pannello_filtri)


func _gruppo(chiave: String, nome: String, voci: Dictionary) -> void:
	# solo le scelte che trovano qualcosa; un gruppo senza scelte non c'è
	var piene := {}
	var tutte := false  # c'è una scelta che le prende tutte
	for v: String in voci:
		var solo := Ricerca.filtri_vuoti()
		solo[chiave] = v
		var quante := Ricerca.filtra(Ricettario.ricette, solo).size()
		if Ricettario.filtri[chiave] == v or quante > 0:
			piene[v] = voci[v]
			tutte = tutte or quante == Ricettario.ricette.size()
	voci = piene
	# vuoto, o una scelta sola che non toglie niente (oggi «Tradizione: Tradizionale»)
	if voci.is_empty() or (voci.size() == 1 and tutte and Ricettario.filtri[chiave] == ""):
		return
	_pannello_filtri.add_child(Pezzi.testo(nome, &"Muto"))
	# una riga sola che scorre, come le categorie: a capo i cinque gruppi prendevano tutto lo schermo e non si vedeva
	# più che cosa restava
	var scorre := Scorri.new()
	scorre.orizzontale = true
	var chips := _riga_di_lato(scorre)
	for v: String in voci:
		var b := Pezzi.chip(str(voci[v]), Ricettario.filtri[chiave] == v, func(_si: bool) -> void:
			# toccare di nuovo la scelta accesa la toglie
			Ricettario.filtri[chiave] = "" if Ricettario.filtri[chiave] == v else v
			_aggiorna())
		b.accessibility_name = "%s: %s" % [nome, voci[v]]
		_filtri[chiave + "|" + v] = b
		chips.add_child(b)
		if Ricettario.filtri[chiave] == v:
			_mostra_scelta.call_deferred(scorre, b)
	_pannello_filtri.add_child(scorre)


func _tasto_azzera(testo: String) -> Button:
	var b := Pezzi.bottone(testo, func() -> void:
		Ricettario.filtri = Ricerca.filtri_vuoti()
		_disegna()
		if _cerca and _cerca.is_inside_tree():
			_cerca.grab_focus.call_deferred())
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return b


func _aggiorna() -> void:
	var f := Ricettario.filtri
	var trovate := Ricerca.filtra(Ricettario.ricette, f)
	_quante.text = "1 ricetta" if trovate.size() == 1 else "%d ricette" % trovate.size()
	var altri := Ricerca.quanti_altri(f) + int(_girato and f.categoria != "")
	# girato, il numero si scrive solo quando dice qualcosa (una ricerca o un filtro)
	_quante.visible = not _girato or altri > 0 or str(f.q).strip_edges() != ""
	_tasto_filtri.text = "Filtri · %d" % altri if altri else "Filtri"
	for slug: String in _categorie:
		(_categorie[slug] as Button).set_pressed_no_signal(f.categoria == slug)
	for k: String in _filtri:
		(_filtri[k] as Button).set_pressed_no_signal(f[k.get_slice("|", 0)] == k.get_slice("|", 1))
	_elenco.imposta(trovate)
	_mostra_tasto.text = "Nessuna ricetta" if trovate.is_empty() else "Mostra " + _quante.text
	_mostra_tasto.disabled = trovate.is_empty()
	for figlio in _vuoto.get_children():
		_vuoto.remove_child(figlio)
		figlio.queue_free()
	_vuoto.visible = trovate.is_empty()
	if trovate.is_empty():
		_vuoto.add_child(Pezzi.testo("Nessuna ricetta con questi filtri.", &"Muto"))
		var scelte := _scelte_attive()
		if not scelte.is_empty():
			_vuoto.add_child(Pezzi.testo("Hai scelto: %s." % ", ".join(scelte), &"Muto"))
		_vuoto.add_child(_tasto_azzera("Togli i filtri"))


func _scelte_attive() -> PackedStringArray:
	var f := Ricettario.filtri
	var s := PackedStringArray()
	if str(f.q).strip_edges() != "":
		s.append("«%s»" % str(f.q).strip_edges())
	for slug: String in _categorie:
		if slug != "" and f.categoria == slug:
			s.append((_categorie[slug] as Button).text.get_slice("  ", 0))
	for k: String in _filtri:
		if (_filtri[k] as Button).button_pressed:
			s.append((_filtri[k] as Button).text)
	return s
