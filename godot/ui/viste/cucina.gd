extends Vista
## La cucina passo passo: un passo alla volta, gli ingredienti che il passo nomina, il timer, avanti e indietro
## anche con le frecce e scorrendo col dito. Lo schermo resta acceso; il punto si ricorda (chiave nn-cucina-<slug>).

const SCORRIMENTO_MINIMO := 60.0  ## punti di dito in orizzontale per cambiare passo

var _slug := ""
var _ricetta: Dictionary = {}
var _passo := 0
var _porzioni := 4
var _timer: TimerCucina
var _tempo: Label
var _tasto_timer: Button
var _azzera: Button
var _dito := Vector2.INF
var _piede: Control  ## Indietro e Avanti, fermi sotto il contenuto che scorre


func _ready() -> void:
	Gioco.in_cucina = true
	Ponte.sveglio(true)


func _exit_tree() -> void:
	Gioco.in_cucina = false
	Ricettario.passo_corrente = -1
	Ponte.sveglio(false)
	_togli_piede()


func mostra(argomento: String) -> void:
	_slug = argomento
	Ricettario.assicura()
	if not Ricettario.caricato.is_connected(_apri):
		Ricettario.caricato.connect(_apri)
	_apri()


func _apri() -> void:
	if not _ricetta.is_empty():
		return
	if _slug == "":
		_slug = str(CucinaSalvata.in_sospeso(Ricettario.ricette).get("slug", ""))
	_ricetta = Ricettario.ricetta(_slug)
	if (_ricetta.get("passi", []) as Array).is_empty():
		_ricetta = {}
		_senza_ricetta()
		return
	Ricettario.aperta = _slug
	var stato := CucinaSalvata.leggi(_slug)
	_passo = CucinaSalvata.passo(stato, _ricetta)
	_porzioni = int(float(stato.get("serv", _ricetta.get("porzioni") if _ricetta.get("porzioni") else 4)))
	if _passo > 0:
		ViaRicette.nonna_dice("Rieccoci: eravamo al passo %d." % (_passo + 1), {"stato": &"Spiegazione", "perche": "riprende la cucina"})
	_disegna()


func _senza_ricetta() -> void:
	_togli_piede()
	svuota()
	titolo = "Cucina"
	add_child(Pezzi.testo("Apro il ricettario…" if Ricettario.rete == &"attesa" else "Non c'è nessuna ricetta da cucinare.", &"Muto"))
	add_child(Pezzi.bottone("Vai al ricettario", func() -> void: ViaRicette.apri(&"archivio")))


func _disegna() -> void:
	_togli_piede()
	svuota()
	var passi: Array = _ricetta.passi
	var p: Dictionary = passi[_passo]
	var ultimo := _passo == passi.size() - 1
	titolo = str(_ricetta.titolo)
	CucinaSalvata.scrivi(_slug, {"cucina": true, "passo": _passo, "serv": _porzioni})
	Ricettario.passo_corrente = _passo
	Gioco.in_cucina = true
	_testa(p, passi.size())
	add_child(Pezzi.testo(str(p.testo), &"Sottotitolo"))
	if str(p.get("nota", "")) != "":
		add_child(Pezzi.testo(str(p.nota), &"Mano"))
	_ingredienti(str(p.testo))
	_timer = null
	if p.get("timer") != null and int(p.timer) > 0:
		_riquadro_timer(int(p.timer))
	_naviga(ultimo)
	var dato := p.duplicate()
	dato["stazione"] = str(p.get("luogo", ""))
	Eventi.passo_ricetta.emit(_slug, _passo, dato)
	if str(p.get("azione", "")) == "fry":
		Suoni.effetto(&"sfrigolio")
	if _passo > 0 and str(p.get("nota", "")) != "":
		ViaRicette.nonna_dice(str(p.nota), {"stato": &"Spiegazione", "perche": "passo %d" % (_passo + 1)})
	Ponte.annuncia("Passo %d di %d. %s" % [_passo + 1, passi.size(), p.testo])


func _testa(p: Dictionary, quanti: int) -> void:
	var sopra := "Passo %d di %d" % [_passo + 1, quanti]
	if Formati.DOVE.has(p.get("luogo", "")):
		sopra += " · " + str(Formati.DOVE[p.luogo])
	var c := VBoxContainer.new()
	c.add_theme_constant_override(&"separation", 4)
	c.add_child(Pezzi.testo(sopra, &"Muto"))
	c.add_child(Pezzi.titolo(str(_ricetta.titolo)))
	add_child(c)
	var vedi := Pezzi.bottone("Fammi vedere", _fammi_vedere)
	vedi.accessibility_name = "Fammi vedere: la nonna rifà il gesto di questo passo"
	var esci := Pezzi.bottone("Esci", _esci)
	add_child(Pezzi.riga([vedi, esci]))
	var barra := ProgressBar.new()
	barra.max_value = quanti
	barra.value = _passo + 1
	barra.show_percentage = false
	barra.custom_minimum_size.y = 8
	barra.accessibility_name = sopra
	add_child(barra)


## Gli ingredienti che il testo del passo nomina, con la dose per le porzioni scelte
func _ingredienti(testo: String) -> void:
	var quali := Ricerca.ingredienti_del_passo(_ricetta, testo)
	if quali.is_empty():
		return
	var fattore := float(_porzioni) / maxf(1.0, float(_ricetta.get("porzioni") if _ricetta.get("porzioni") else 1))
	var box := Pezzi.riquadro()
	var col := Pezzi.colonna(box)
	col.add_child(Pezzi.testo("In questo passo", &"Muto"))
	for k: int in quali:
		var i: Dictionary = _ricetta.ingredienti[k]
		var u: Variant = i.get("unita")
		var riga := HBoxContainer.new()
		var nome := str(i.nome)
		if i.get("nota"):
			nome += " (%s)" % i.nota
		riga.add_child(Pezzi.testo(nome))
		var q := Pezzi.testo(Formati.quantita(i.get("quantita"), "" if u == null else str(u), fattore), &"Forte")
		q.size_flags_horizontal = Control.SIZE_SHRINK_END
		q.autowrap_mode = TextServer.AUTOWRAP_OFF
		riga.add_child(q)
		col.add_child(riga)
	add_child(box)


func _riquadro_timer(secondi: int) -> void:
	_timer = TimerCucina.new(secondi)
	var box := Pezzi.riquadro(&"Festa")
	var col := Pezzi.colonna(box)
	_tempo = Pezzi.testo("", &"Numero")
	_tempo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(Pezzi.testo("Timer di " + Formati.secondi(secondi), &"Muto"))
	col.add_child(_tempo)
	_tasto_timer = Pezzi.bottone("Avvia", func() -> void:
		_timer.tocco()
		_mostra_timer(), &"Velato", &"timer")
	_azzera = Pezzi.bottone("Azzera", func() -> void:
		_timer.azzera()
		_mostra_timer())
	col.add_child(Pezzi.riga([_tasto_timer, _azzera]))
	add_child(box)
	_mostra_timer()


func _mostra_timer() -> void:
	_tempo.text = "Tempo!" if _timer.stato == &"finito" else Formati.orologio(_timer.resta())
	_tasto_timer.text = _timer.etichetta()
	_tasto_timer.accessibility_name = "%s. %s" % [_timer.etichetta(), _timer.descrizione()]
	_azzera.visible = _timer.stato != &"ferma"
	set_process(_timer.stato == &"corre")


func _process(_delta: float) -> void:
	if not _timer or _timer.stato != &"corre":
		set_process(false)
		return
	if _timer.scaduto():
		_suona()
	if _timer.stato == &"finito":
		_mostra_timer()
		return
	var testo := Formati.orologio(_timer.resta())
	if testo != _tempo.text:
		_tempo.text = testo


func _suona() -> void:
	Suoni.effetto(&"timer")
	Ponte.vibra(900)
	Ponte.annuncia("Tempo!", true)
	Eventi.timer_finito.emit(_slug)
	ViaRicette.nonna_dice(ViaRicette.frase("timer"), {"stato": &"Spiegazione"})


func _naviga(ultimo: bool) -> void:
	var riga := HBoxContainer.new()
	riga.add_theme_constant_override(&"separation", 10)
	var prima := Pezzi.bottone("Indietro", indietro)
	prima.disabled = _passo == 0
	prima.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var dopo := Pezzi.bottone("Servi in tavola" if ultimo else "Avanti", avanti, &"Pieno")
	dopo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	riga.add_child(prima)
	riga.add_child(dopo)
	_fissa(riga)


## Indietro e Avanti restano sempre in vista, anche col pannello ridotto: stanno accanto al contenuto che scorre
## e non dentro (se il pannello non è fatto così, in fondo alla vista)
func _fissa(riga: Control) -> void:
	_piede = riga
	var s := ViaRicette.scorrimento(self)
	if s and s.get_parent() is VBoxContainer:
		s.add_sibling(riga)
		riga.visible = s.visible
		if not s.visibility_changed.is_connected(_segui_scorrimento):
			s.visibility_changed.connect(_segui_scorrimento)
	else:
		add_child(riga)


## Col pannello chiuso il contenuto sparisce, e Indietro e Avanti con lui
func _segui_scorrimento() -> void:
	var s := ViaRicette.scorrimento(self)
	if s and is_instance_valid(_piede):
		_piede.visible = s.visible


func _togli_piede() -> void:
	if is_instance_valid(_piede):
		_piede.get_parent().remove_child(_piede)
		_piede.queue_free()
	_piede = null


func indietro() -> void:
	if _passo > 0:
		_passo -= 1
		_cambiato()


## Avanti; dall'ultimo passo si serve in tavola solo col tasto (le frecce e il dito non finiscono la ricetta)
func avanti() -> void:
	if _passo < (_ricetta.passi as Array).size() - 1:
		_passo += 1
		_cambiato()
		return
	Ricettario.da_registrare = {"slug": _slug, "porzioni": _porzioni}
	if Gioco.nonna:
		Gioco.nonna.vai_a(&"sala", &"plate")
	ViaRicette.apri(&"fine", _slug)


func _cambiato() -> void:
	_disegna()
	var s := ViaRicette.scorrimento(self)
	if s:
		s.scroll_vertical = 0


func _fammi_vedere() -> void:
	var p: Dictionary = _ricetta.passi[_passo]
	if Gioco.nonna:
		Gioco.nonna.vai_a(StringName(str(p.get("luogo", ""))), StringName(str(p.get("azione", ""))))
	ViaRicette.nonna_dice(ViaRicette.frase("aiuto"), {"stato": &"Spiegazione"})


func _esci() -> void:
	if Gioco.nonna:
		Gioco.nonna.vai_stato(&"AttivitaQuotidiana", "esce dalla cucina")
	ViaRicette.apri(&"ricetta", _slug)


func _input(e: InputEvent) -> void:
	if _ricetta.is_empty() or not is_visible_in_tree():
		return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_LEFT, KEY_RIGHT]:
		var fuoco := get_viewport().gui_get_focus_owner()
		if fuoco is LineEdit or e.ctrl_pressed or e.alt_pressed or e.meta_pressed or e.shift_pressed:
			return
		if e.keycode == KEY_LEFT:
			indietro()
		elif _passo < (_ricetta.passi as Array).size() - 1:
			avanti()
		get_viewport().set_input_as_handled()
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		# sul telefono il tocco arriva anche come mouse (emulate_mouse_from_touch)
		var area := ViaRicette.scorrimento(self)
		var dentro := (area if area else self).get_global_rect().has_point(e.position)
		if e.pressed:
			_dito = e.position if dentro else Vector2.INF
		elif _dito != Vector2.INF:
			var d: Vector2 = e.position - _dito
			_dito = Vector2.INF
			if absf(d.x) >= SCORRIMENTO_MINIMO and absf(d.x) > 2.0 * absf(d.y):
				if d.x > 0.0:
					indietro()
				elif _passo < (_ricetta.passi as Array).size() - 1:
					avanti()
				get_viewport().set_input_as_handled()
