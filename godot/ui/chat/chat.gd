extends VBoxContainer
## «Chiedi alla nonna»: il campo è sempre a portata; la risposta la dice la nonna nel fumetto. Lo storico si apre solo
## a richiesta (e intanto il fumetto tace: sarebbe lo stesso testo due volte) e si chiude cambiando pagina. Le risposte
## scritte dall'IA sono segnate; senza IA la nonna risponde solo con quello che c'è nel ricettario.
## Scena autonoma: il pannello dell'interfaccia la mette in fondo, sotto la vista.

const STORICO_MASSIMO := 200.0  ## punti di altezza dello storico
const QUOTA_SCHERMO := 0.34  ## con lo schermo basso lo storico ne prende al massimo questa parte
const STORICO_MINIMO := 44.0  ## punti: meno di due righe non servono a niente
const SOPRA_IL_PANNELLO := 58.0  ## punti della barra in alto
const MESSAGGI_TENUTI := 20
## il gruppo per cui il fumetto aspetta (fumetto.gd): con lo storico aperto la stessa frase non si ripete sopra
const FUMETTO_ASPETTA := &"invito_voce"
const LUNGHEZZA := 400  ## caratteri, come accetta chiedi.php

var _campo: LineEdit
var _manda: Button
var _apri_storico: Button
var _riquadro: PanelContainer
var _scorre: ScrollContainer
var _messaggi: VBoxContainer
var _proposte: Scorri  ## le ricette nominate nell'ultima risposta, in una riga sola
var _proposte_riga: HBoxContainer
var _occupata := false


func _ready() -> void:
	add_theme_constant_override(&"separation", 8)
	_fai_storico()
	_fai_proposte()
	var riga := HBoxContainer.new()
	riga.add_theme_constant_override(&"separation", 8)
	_apri_storico = Pezzi.bottone_icona(&"chat", "Conversazione con la nonna", func() -> void: _mostra_storico(not _riquadro.visible))
	_apri_storico.visible = false
	riga.add_child(_apri_storico)
	_campo = Pezzi.campo("Chiedi alla nonna…")
	_campo.max_length = LUNGHEZZA
	_campo.text_submitted.connect(func(_t: String) -> void: chiedi())
	riga.add_child(_campo)
	_manda = Pezzi.bottone("Chiedi", chiedi)
	riga.add_child(_manda)
	add_child(riga)
	custom_minimum_size.y = riga.get_combined_minimum_size().y
	get_viewport().size_changed.connect(_schermo_cambiato)
	Eventi.vista_cambiata.connect(_vista_cambiata)
	# il foglio che si abbassa nasconde la chat: riaprendolo non si ritrova lo storico sopra la pagina
	visibility_changed.connect(func() -> void:
		if not is_visible_in_tree():
			_mostra_storico(false))


func _fai_storico() -> void:
	_riquadro = Pezzi.riquadro()
	_riquadro.visible = false
	var col := Pezzi.colonna(_riquadro)
	var testa := HBoxContainer.new()
	testa.add_child(Pezzi.testo("Nonna Ninetta", &"Forte"))
	testa.add_child(Pezzi.bottone("Nascondi", func() -> void: _mostra_storico(false), &"Link"))
	col.add_child(testa)
	_scorre = ScrollContainer.new()
	_scorre.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scorre.follow_focus = true
	_messaggi = VBoxContainer.new()
	_messaggi.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_messaggi.add_theme_constant_override(&"separation", 8)
	_messaggi.minimum_size_changed.connect(_misura_storico)
	_scorre.add_child(_messaggi)
	col.add_child(_scorre)
	add_child(_riquadro)


func _fai_proposte() -> void:
	_proposte = Scorri.new()
	_proposte.orizzontale = true
	_proposte.visible = false
	_proposte.custom_minimum_size.y = Pezzi.BERSAGLIO
	_proposte_riga = HBoxContainer.new()
	_proposte_riga.add_theme_constant_override(&"separation", 8)
	_proposte.add_child(_proposte_riga)
	add_child(_proposte)


func _mostra_storico(si: bool) -> void:
	_riquadro.visible = si
	if not si:
		_riquadro.remove_from_group(FUMETTO_ASPETTA)
		return
	_riquadro.add_to_group(FUMETTO_ASPETTA)
	var ui: Variant = Gioco.interfaccia
	if ui and ui.get("fumetto"):
		ui.fumetto.nascondi()
	_proposte.visible = false  # le stesse ricette sono già nello storico
	_misura_storico()
	# dall'inizio dell'ultima domanda, così la risposta non comincia a metà di una riga
	var domande := _messaggi.get_children().filter(func(n: Node) -> bool: return n is Label)
	if not domande.is_empty():
		_mostra_da(domande[-1])


## Cambiata pagina, ciò che riguarda la domanda di prima non sta più sopra quella nuova
func _vista_cambiata(_vista: StringName, _slug: String) -> void:
	_mostra_storico(false)
	_svuota_proposte()


func _svuota_proposte() -> void:
	for b in _proposte_riga.get_children():
		_proposte_riga.remove_child(b)
		b.queue_free()
	_proposte.visible = false


## Un tasto per ogni ricetta nominata, tranne quella che si sta già guardando
func _proponi(slugs: Array) -> void:
	_svuota_proposte()
	var ui: Variant = Gioco.interfaccia
	var aperta: String = Ricettario.aperta if ui and ui.vista() in [&"ricetta", &"cucina"] else ""
	for slug: String in slugs:
		var ricetta := Ricettario.ricetta(slug)
		if slug != aperta and not ricetta.is_empty():
			var b := Pezzi.bottone(str(ricetta.titolo), func() -> void: _apri_ricetta(slug), &"Velato", &"libro")
			b.accessibility_name = "Apri la ricetta %s" % ricetta.titolo
			_proposte_riga.add_child(b)
	_proposte.visible = _proposte_riga.get_child_count() > 0 and not _riquadro.visible


## Telefono girato: lo storico non ci sta; come nel gioco di prima la risposta si legge nel fumetto
func _girato() -> bool:
	return Misure.corto(get_viewport_rect().size)


func _schermo_cambiato() -> void:
	_apri_storico.visible = _messaggi.get_child_count() > 0 and not _girato()
	if _girato():
		_mostra_storico(false)
	elif _riquadro.visible:
		_misura_storico()


## Lo storico non deve spingere il campo fuori dallo schermo: prende solo quello che il resto del pannello lascia
func _misura_storico() -> void:
	var alto := get_viewport_rect().size.y
	var tetto := minf(STORICO_MASSIMO, alto * QUOTA_SCHERMO)
	var p := get_parent()
	while p and not p is Pannello:
		p = p.get_parent()
	if p and _riquadro.visible:
		var resto := (p as Pannello).get_combined_minimum_size().y - _scorre.get_combined_minimum_size().y
		tetto = clampf(alto - SOPRA_IL_PANNELLO - resto, STORICO_MINIMO, tetto)
	_scorre.custom_minimum_size.y = minf(_messaggi.get_combined_minimum_size().y, tetto)


## Il pannello lo chiama col tasto «Chiedi alla nonna»: il campo pronto per scrivere (sul telefono con la tastiera)
func apri_campo() -> void:
	_campo.grab_focus()
	_campo.edit()


## Manda la domanda che sta nel campo
func chiedi() -> void:
	var q := _campo.text.strip_edges()
	if _occupata:
		return  # la domanda scritta intanto resta nel campo
	if q == "":
		apri_campo()
		return
	_occupata = true
	_manda.disabled = true
	_campo.text = ""
	_campo.release_focus()  # sul telefono chiude la tastiera e lascia vedere la nonna
	_svuota_proposte()
	if Gioco.nonna:
		Gioco.nonna.attivita()
		Gioco.nonna.vai_stato(&"Interazione", "domanda")
		Gioco.nonna.pensa()
	var girato := _girato()
	_apri_storico.visible = not girato
	var domanda := Pezzi.testo("Tu: " + q, &"Muto")
	_messaggio(domanda)
	var attesa := Pezzi.testo("Fammi pensare…", &"Mano")
	_messaggio(attesa)
	if girato:
		_chiudi_girato()
	var slug := "" if not Gioco.interfaccia or Gioco.interfaccia.vista() in [&"casa", &"archivio"] else Ricettario.aperta
	var r := await Ricettario.chiedi(q, slug)
	if not is_inside_tree():
		return
	_messaggi.remove_child(attesa)
	attesa.queue_free()
	_risposta(r)
	if _riquadro.visible:
		_mostra_da(domanda)
	_occupata = false
	_manda.disabled = false


func _risposta(r: Dictionary) -> void:
	var c := VBoxContainer.new()
	c.add_theme_constant_override(&"separation", 4)
	var segno := Pezzi.riga([Pezzi.etichetta("Risposta scritta dall'IA" if r.ia else "Dal ricettario")])
	c.add_child(segno)
	c.add_child(Pezzi.testo(str(r.testo)))
	for slug: String in r.ricette:
		var ricetta := Ricettario.ricetta(slug)
		if not ricetta.is_empty():
			var b := Pezzi.bottone(str(ricetta.titolo), func() -> void: _apri_ricetta(slug), &"Link", &"libro")
			Pezzi.largo(b)
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			c.add_child(b)
	_messaggio(c)
	_proponi(r.ricette)
	ViaRicette.nonna_dice(str(r.testo), {"stato": &"Interazione", "perche": "risposta IA" if r.ia else "domanda senza IA", "ia": r.ia})
	Ponte.annuncia(("Risposta scritta dall'IA. " if r.ia else "") + str(r.testo))


## Scelta una ricetta dalla risposta, lo storico si chiude: sennò resta sopra la scheda (nel telefono ne copriva metà)
func _apri_ricetta(slug: String) -> void:
	_mostra_storico(false)
	_svuota_proposte()
	ViaRicette.apri(&"ricetta", slug)


## Spedita la domanda con il telefono girato il campo si richiude e si vede la nonna
func _chiudi_girato() -> void:
	_mostra_storico(false)
	var ui: Variant = Gioco.interfaccia
	if ui and ui.get("pannello") and ui.pannello.chat_aperta_girato():
		ui.pannello.chiudi_chat()


## Una risposta lunga si legge dall'inizio: si scorre alla domanda, non in fondo
func _mostra_da(domanda: Control) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if is_instance_valid(domanda) and is_instance_valid(_scorre):
		_scorre.scroll_vertical = int(domanda.position.y)


func _messaggio(m: Control) -> void:
	_messaggi.add_child(m)
	while _messaggi.get_child_count() > MESSAGGI_TENUTI:
		var vecchio := _messaggi.get_child(0)
		_messaggi.remove_child(vecchio)
		vecchio.queue_free()


func _unhandled_key_input(e: InputEvent) -> void:
	if _riquadro.visible and e.is_action_pressed(&"ui_cancel"):
		_mostra_storico(false)
		get_viewport().set_input_as_handled()
