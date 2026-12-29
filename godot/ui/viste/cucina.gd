extends Vista
## La cucina passo passo: un passo alla volta, gli ingredienti che il passo nomina, il timer, avanti e indietro
## anche con le frecce e scorrendo col dito. Lo schermo resta acceso; il punto si ricorda (chiave nn-cucina-<slug>).
## I timer avviati continuano cambiando passo (Ricettario.timer): quelli degli altri passi stanno sopra i tasti.

const SCORRIMENTO_MINIMO := 60.0  ## punti di dito in orizzontale per cambiare passo
const ALTO_COMODO := 500.0  ## con lo schermo più basso (telefono girato) il passo sta nella testata e si scrive più piccolo
## sotto quest'altezza, col telefono in piedi, «Leggimi» e «Fammi vedere» sono due icone di fianco al numero del passo:
## in fila sotto il timer finivano mezzi coperti dai tasti fermi
const ALTO_PIENO := 720.0

var _slug := ""
var _ricetta: Dictionary = {}
var _passo := 0
var _porzioni := 4
var _timer: TimerCucina
var _tempo: Label
var _altri: HFlowContainer  ## i timer avviati negli altri passi
var _altri_tasti: Dictionary = {}  ## passo → tasto
var _tasto_timer: Button
var _azzera: Button
var _dito := Vector2.INF
var _piede: Control  ## Indietro e Avanti, fermi sotto il contenuto che scorre
var _mani_tasto: Button  ## «Lo faccio io»
var _mani: Node  ## la CucinaMani in corso, o null
var _stretta := false  ## schermo in piedi e basso: aiuti a icone nella testa del passo


func _ready() -> void:
	add_theme_constant_override(&"separation", 10)  # testo e timer devono stare nel foglio a metà
	Gioco.in_cucina = true
	Ponte.sveglio(true)
	Ricettario.timer.cambiati.connect(_mostra_timer)
	Eventi.tutto_pronto.connect(_mani_arrivate)


func _exit_tree() -> void:
	_lascia_mani()
	Ricettario.timer.cambiati.disconnect(_mostra_timer)
	Suoni.continuo(&"friggere", 0.0)
	Gioco.in_cucina = false
	Ricettario.passo_corrente = -1
	Ponte.sveglio(false)
	_togli_piede()
	if is_instance_valid(Gioco.nonna):  # da qualunque parte si esca, smette di spiegare il passo
		Gioco.nonna.vai_stato(&"AttivitaQuotidiana", "esce dalla cucina")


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
	Ricettario.timer.riprendi([_ricetta])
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
	var fuoco := _comando_col_fuoco()
	_lascia_mani()
	_togli_piede()
	svuota()
	var passi: Array = _ricetta.passi
	var p: Dictionary = passi[_passo]
	var ultimo := _passo == passi.size() - 1
	titolo = str(_ricetta.titolo)
	CucinaSalvata.scrivi(_slug, {"cucina": true, "passo": _passo, "serv": _porzioni})
	Ricettario.passo_corrente = _passo
	Gioco.in_cucina = true
	var schermo := get_viewport_rect().size
	var basso := schermo.y < ALTO_COMODO
	_stretta = not basso and schermo.y < ALTO_PIENO and not Misure.largo(schermo)
	if basso:  # niente riga del passo: lo dice la testata, e si esce con la sua freccia
		titolo = "Passo %d di %d" % [_passo + 1, passi.size()]
	else:
		_testa(p, passi.size())
	add_child(Pezzi.testo(str(p.testo), &"Forte" if basso else &"Sottotitolo"))
	if _passo == ParteRicetta.passo_con_uova(_ricetta):
		add_child(ParteRicetta.riquadro_avviso(ParteRicetta.avviso_uova(_ricetta)))
	if _passo == 0 and ParteRicetta.avviso_sicurezza(_ricetta) != "":
		add_child(ParteRicetta.riquadro_avviso(ParteRicetta.avviso_sicurezza(_ricetta), "Attenzione"))
	# timer e tasti prima della nota: sul telefono col foglio a metà devono vedersi senza scorrere
	_timer = null
	_tempo = null
	if p.get("timer") != null and int(p.timer) > 0:
		_riquadro_timer(int(p.timer))
	_aiuti(p)
	if str(p.get("nota", "")) != "":
		add_child(Pezzi.testo(str(p.nota), &"Mano"))
	_ingredienti(str(p.testo))
	_naviga(ultimo)
	_mostra_timer()
	_ridai_fuoco(fuoco)
	ripassa()
	_frigge(p)
	if _passo > 0 and str(p.get("nota", "")) != "":
		ViaRicette.nonna_dice(str(p.nota), {"stato": &"Spiegazione", "perche": "passo %d" % (_passo + 1)})
	Ponte.annuncia("Passo %d di %d. %s" % [_passo + 1, passi.size(), p.testo])


## Dice alla nonna dov'è il passo di adesso. La richiama anche l'interfaccia quando la nonna arriva dopo la cucina
## (ricaricando a metà ricetta): sennò resterebbe al pozzo
func ripassa() -> void:
	if _ricetta.is_empty():
		return
	var dato: Dictionary = (_ricetta.passi[_passo] as Dictionary).duplicate()
	dato["stazione"] = str(dato.get("luogo", ""))
	Eventi.passo_ricetta.emit(_slug, _passo, dato)


## Il nome del comando della cucina che ha il fuoco della tastiera ("" se non ce l'ha nessuno)
func _comando_col_fuoco() -> String:
	var f := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	if not f or not f.has_focus(true) or not (is_ancestor_of(f) or (is_instance_valid(_piede) and _piede.is_ancestor_of(f))):
		return ""
	return _nome_di(f)


## Ridisegnato il passo, il fuoco torna sullo stesso comando; se non c'è più («Avanti» diventato «Servi in tavola»,
## o spento), sul tasto principale: con la tastiera non si deve ripartire dalla barra in alto
func _ridai_fuoco(nome: String) -> void:
	if nome == "":
		return
	var tasti := _piede.find_children("*", "Button", true, false)
	for c: Button in find_children("*", "Button", true, false) + tasti:
		if _nome_di(c) == nome and not c.disabled:
			c.grab_focus()
			return
	(tasti.back() as Button).grab_focus()


static func _nome_di(c: Control) -> String:
	return c.accessibility_name if c.accessibility_name != "" else str(c.get("text"))


## Il nome della ricetta sta già nella testata del pannello, con la freccia per uscire: qui solo il passo e la barra.
## Un tasto «Esci» in più si prendeva 44 punti, quelli del timer
func _testa(p: Dictionary, quanti: int) -> void:
	var sopra := "Passo %d di %d" % [_passo + 1, quanti]
	if Formati.DOVE.has(p.get("luogo", "")):
		sopra += " · " + str(Formati.DOVE[p.luogo])
	var c := VBoxContainer.new()
	c.add_theme_constant_override(&"separation", 2)
	c.add_child(Pezzi.testo(sopra, &"Muto"))
	c.add_child(BarraPassi.new(_passo, quanti))
	if not _stretta:
		add_child(c)
		return
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var riga := HBoxContainer.new()
	riga.add_theme_constant_override(&"separation", 8)
	riga.add_child(c)
	for dato: Array in [[&"suono", "Leggimi il passo", _leggi], [&"occhio", "Fammi vedere: la nonna rifà il gesto di questo passo", _fammi_vedere]]:
		if dato[0] == &"suono" and not _si_legge():
			continue
		var b := Pezzi.bottone_icona(dato[0], dato[1], dato[2], &"Velato")
		b.custom_minimum_size = Vector2(44, 44)
		riga.add_child(b)
	add_child(riga)


## Leggimi il passo, fammi vedere e, se la cucina delle mani c'è e il passo lo permette, «Lo faccio io»
func _aiuti(p: Dictionary) -> void:
	_fai_tasto_mani(p)
	if _stretta:  # stanno già nella testa del passo
		return
	var vedi := Pezzi.bottone("Fammi vedere", _fammi_vedere, &"Velato", &"occhio")
	vedi.accessibility_name = "Fammi vedere: la nonna rifà il gesto di questo passo"
	var tasti: Array[Control] = [vedi]
	if _si_legge():
		tasti.push_front(Pezzi.bottone("Leggimi il passo", _leggi, &"Velato", &"suono"))
	add_child(Pezzi.riga(tasti))


func _fai_tasto_mani(p: Dictionary) -> void:
	_mani_tasto = null
	var mani := _trova_mani()
	if mani and bool(mani.call(&"si_puo", p)):
		_mani_tasto = Pezzi.bottone("Lo faccio io", _tocco_mani, &"Pieno")  # va nella riga ferma: vedi _naviga


## La cucina delle mani arriva per ultima, col pacco della casa: chi sta già leggendo un passo riceve il tasto appena
## c'è. Si rifanno solo i tasti in fondo: la nonna non ricomincia il passo
func _mani_arrivate() -> void:
	if _ricetta.is_empty() or _mani_tasto or not is_inside_tree():
		return
	_fai_tasto_mani(_ricetta.passi[_passo])
	if _mani_tasto:
		_togli_piede()
		_naviga(_passo == (_ricetta.passi as Array).size() - 1)
		_mostra_timer()


## La classe la scrive il reparto cucina: si cerca il nodo (gruppo «cucina_mani» o nome CucinaMani), senza nominarla
func _trova_mani() -> Node:
	if not is_inside_tree():
		return null
	var n := get_tree().get_first_node_in_group(&"cucina_mani")
	if not n:
		n = get_tree().root.find_child("CucinaMani", true, false)
	return n if n and n.has_method(&"si_puo") and n.has_method(&"comincia") and n.has_method(&"lascia") else null


func _tocco_mani(di_seguito := false) -> void:
	if _mani:
		_lascia_mani()
		return
	_mani = _trova_mani()
	if not _mani:
		return
	if _mani_tasto:
		_mani_tasto.text = "Fai tu, nonna"
	var passi: Array = _ricetta.passi
	var p: Dictionary = passi[_passo]
	if di_seguito:  # non l'ha letto sul foglio: va nella targhetta del gesto
		p = p.merged({"di_seguito": "Passo %d di %d. %s" % [_passo + 1, passi.size(), p.testo]})
	_mani.call(&"comincia", p, _mani_finito)
	if _mani and _passo < passi.size() - 1 and _mani.has_method(&"poi"):
		_mani.call(&"poi", _mani_avanti)


## L'olio si sente per tutto il passo della frittura, anche dopo il gesto con le mani (che finendo lo spegne)
func _frigge(p: Dictionary) -> void:
	Suoni.continuo(&"friggere", 0.35 if str(p.get("azione", "")) == "fry" else 0.0)


## Il passo si guarda al momento: con «Avanti», intanto è già quello dopo
func _rifrigge() -> void:
	if is_inside_tree() and _passo < (_ricetta.get("passi", []) as Array).size():
		_frigge(_ricetta.passi[_passo])


## «Avanti» a gesto riuscito: il passo dopo, e subito il suo gesto se ne ha uno
func _mani_avanti() -> void:
	if not is_inside_tree() or _passo >= (_ricetta.passi as Array).size() - 1:
		return
	avanti()
	if _mani_tasto:
		_tocco_mani.call_deferred(true)


## Gesto compiuto o lasciato: si torna al passo com'era
func _mani_finito() -> void:
	_mani = null
	_rifrigge.call_deferred()
	if is_instance_valid(_mani_tasto):
		_mani_tasto.text = "Lo faccio io"


func _lascia_mani() -> void:
	var m := _mani
	_mani = null
	if is_instance_valid(m):
		m.call(&"lascia")


## Senza registrazione il tasto resterebbe muto: allora non c'è
func _si_legge() -> bool:
	return not VoceNonna.cerca(str(_ricetta.passi[_passo].testo), _slug).is_empty()


func _leggi() -> void:
	var voce: Variant = Suoni.canali.get("voce", {})
	if voce is Dictionary and not voce.get("on", true):
		Eventi.avviso.emit("La voce è spenta: si accende in Impostazioni.")
		return
	Suoni.parla(str(_ricetta.passi[_passo].testo))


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


## Una riga sola: il tempo grande, Avvia/Pausa e, se è partito, Azzera
func _riquadro_timer(secondi: int) -> void:
	_timer = Ricettario.timer.timer(_slug, _passo, secondi)
	var box := Pezzi.riquadro(&"Festa")
	var riga := HBoxContainer.new()
	riga.add_theme_constant_override(&"separation", 10)
	riga.add_child(Pezzi.figura(&"orologio", 22.0))
	_tempo = Pezzi.testo("", &"Numero")
	_tempo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_tempo.autowrap_mode = TextServer.AUTOWRAP_OFF
	_tempo.tooltip_text = "Timer di " + Formati.secondi(secondi)
	riga.add_child(_tempo)
	var t := _timer
	var passo := _passo
	_tasto_timer = Pezzi.bottone("Avvia", func() -> void: Ricettario.timer.tocco(_slug, passo, t), &"Pieno")
	_azzera = Pezzi.bottone_icona(&"ricarica", "Azzera il timer", func() -> void: Ricettario.timer.azzera(_slug, passo, t), &"Velato")
	riga.add_child(_tasto_timer)
	riga.add_child(_azzera)
	Pezzi.colonna(box).add_child(riga)
	add_child(box)


## Aggiorna il timer di questo passo e i richiami degli altri (chiamata quando cambiano)
func _mostra_timer() -> void:
	if _ricetta.is_empty():
		return
	if _timer and is_instance_valid(_tempo):
		_tasto_timer.text = _timer.etichetta()
		_tasto_timer.accessibility_name = "%s. %s" % [_timer.etichetta(), _timer.descrizione()]
		_azzera.visible = _timer.stato != &"ferma"
	_richiami()
	_scrivi_tempi()
	set_process(Ricettario.timer.di(_slug).any(func(v: Dictionary) -> bool: return v.t.stato == &"corre"))


## I timer degli altri passi: «Passo 2 · 4:32», toccato riporta lì
func _richiami() -> void:
	if not is_instance_valid(_altri):
		return
	for f in _altri.get_children():
		_altri.remove_child(f)
		f.queue_free()
	_altri_tasti.clear()
	for v: Dictionary in Ricettario.timer.di(_slug):
		if v.passo == _passo:
			continue
		var n: int = v.passo
		var b := Pezzi.bottone("", func() -> void: vai_al_passo(n), &"Velato", &"orologio")
		_altri.add_child(b)
		_altri_tasti[n] = [b, v.t]
	_altri.visible = not _altri_tasti.is_empty()


func _scrivi_tempi() -> void:
	if _timer and is_instance_valid(_tempo):
		var testo := "Tempo!" if _timer.stato == &"finito" else Formati.orologio(_timer.resta())
		if testo != _tempo.text:
			_tempo.text = testo
	for n: int in _altri_tasti:
		var t: TimerCucina = _altri_tasti[n][1]
		var testo := "Passo %d · %s" % [n + 1, "Tempo!" if t.stato == &"finito" else Formati.orologio(t.resta())]
		var b: Button = _altri_tasti[n][0]
		if testo != b.text:
			b.text = testo


func _process(_delta: float) -> void:
	_scrivi_tempi()


## I tasti vanno a capo quando non ci stanno: in fila fissa allargavano il pannello oltre lo schermo
func _naviga(ultimo: bool) -> void:
	var riga := Pezzi.riga()
	# Indietro è sempre la freccia a sinistra: con la scritta nei passi senza «Lo faccio io» i tasti cambiavano posto
	# da un passo all'altro, sotto il dito di chi tocca «Avanti» di fila
	var prima := Pezzi.bottone_icona(&"indietro", "Indietro", indietro, &"Velato")
	prima.disabled = _passo == 0
	# se il passo si può fare con le mani, il tasto pieno è quello: «Avanti» resta, ma non gli fa concorrenza
	var dopo := Pezzi.bottone("Servi in tavola" if ultimo else "Avanti", avanti, &"Velato" if _mani_tasto and not ultimo else &"Pieno")
	dopo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	riga.add_child(prima)
	if _mani_tasto:
		_mani_tasto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		riga.add_child(_mani_tasto)
	riga.add_child(dopo)
	var piede := VBoxContainer.new()
	piede.add_theme_constant_override(&"separation", 6)
	_altri = Pezzi.riga()
	_altri_tasti = {}
	piede.add_child(_altri)
	piede.add_child(riga)
	_fissa(piede)


## Indietro e Avanti restano sempre in vista, anche col pannello ridotto
func _fissa(riga: Control) -> void:
	_piede = riga
	ViaRicette.fissa(self, riga)


func _togli_piede() -> void:
	ViaRicette.togli(_piede)
	_piede = null


func indietro() -> void:
	if _passo > 0:
		_passo -= 1
		_cambiato(-1.0)


## Avanti; dall'ultimo passo si serve in tavola solo col tasto (le frecce e il dito non finiscono la ricetta)
func avanti() -> void:
	if _passo < (_ricetta.passi as Array).size() - 1:
		_passo += 1
		_cambiato(1.0)
		return
	Ricettario.da_registrare = {"slug": _slug, "porzioni": _porzioni}
	if Gioco.nonna:
		Gioco.nonna.vai_a(&"sala", &"plate")
	ViaRicette.apri(&"fine", _slug)


func vai_al_passo(n: int) -> void:
	var prima := _passo
	_passo = clampi(n, 0, (_ricetta.passi as Array).size() - 1)
	_cambiato.call_deferred(signf(_passo - prima))  # il tasto toccato sta nel piede che si ridisegna


## Il passo nuovo entra di lato (da destra andando avanti), come le pagine; il piede coi tasti resta fermo sotto il dito
func _cambiato(verso: float) -> void:
	_disegna()
	var s := ViaRicette.scorrimento(self)
	if s:
		s.scroll_vertical = 0
	Moto.scivola(self, verso)


func _fammi_vedere() -> void:
	var p: Dictionary = _ricetta.passi[_passo]
	if Gioco.nonna:
		var luogo := StringName(str(p.get("luogo", "")))
		if Gioco.nonna.luogo == luogo:
			Gioco.nonna.rifai()  # è già lì: ripete il gesto da capo
		else:
			Gioco.nonna.vai_a(luogo, StringName(str(p.get("azione", ""))))
		_con_lena()
	ViaRicette.nonna_dice(ViaRicette.frase("aiuto"), {"stato": &"Spiegazione"})


## Come nel gioco di prima: rifà il gesto a mani più leste, con uno sbuffo di farina dalle dita
func _con_lena() -> void:
	if Gioco.nonna.has_method(&"sprona"):
		Gioco.nonna.call(&"sprona")
	if Gioco.nonna.visible:
		Eventi.gesto.emit(&"farina", Gioco.nonna.mano_destra())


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
