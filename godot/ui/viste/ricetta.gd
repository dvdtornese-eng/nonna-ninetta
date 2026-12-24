extends Vista
## La scheda di una ricetta (Indietro e titolo stanno nella testata del pannello): in alto ciò che serve per decidere e il tasto per cucinare, sotto un indice che porta a
## Ingredienti, Procedimento, Storia, Fonti. Porzioni, spunte, preferita e salvata cambiano sul posto.

const PORZIONI_MASSIME := 40  ## o il triplo della dose della ricetta, se è di più (i mustaccioli ne fanno 40)
const DUE_COLONNE := 580.0  ## da questa larghezza ingredienti e procedimento stanno affiancati
const ALTO_PER_INDICE := 500.0  ## con lo schermo più basso (telefono girato) l'indice fermo toglierebbe troppo alla lettura

var _slug := ""
var _ricetta: Dictionary = {}
var _porzioni := 4
var _presi: Dictionary = {}  ## indice dell'ingrediente (stringa) → spuntato
var _quantita: Array[RigaIngrediente] = []
var _conta: Label
var _preferita: Button
var _salvata: Button
var _meno: Button
var _piu: Button
var _voce_scelta := ""  ## la sezione toccata nell'indice
var _sezioni: Dictionary = {}  ## nome → il titolo della sezione
var _vista_segnata := false
var _indice_fisso: Control  ## l'indice che resta in cima quando quello della scheda è passato
var _piede: Control  ## «Cuciniamola insieme», sempre a portata
var _indice_dentro: Control
var _presi_conta: Label
var _torna: Button


func mostra(argomento: String) -> void:
	_slug = argomento
	Ricettario.aperta = argomento
	Ricettario.assicura()
	if not Ricettario.caricato.is_connected(_disegna):
		Ricettario.caricato.connect(_disegna)
		Ricettario.mio_cambiato.connect(_aggiorna_segni)
	_disegna()


func _disegna() -> void:
	_ricetta = Ricettario.ricetta(_slug)
	_togli_fissi()
	svuota()
	_quantita.clear()
	_sezioni.clear()
	if _ricetta.is_empty():
		titolo = "Ricetta"
		var rete := ViaRicette.box_rete()
		if rete:
			add_child(rete)
		add_child(Pezzi.testo("Apro il ricettario…" if Ricettario.rete == &"attesa" else "Questa ricetta nel ricettario non c'è.", &"Muto"))
		return
	titolo = str(_ricetta.titolo)  # nella testata: sul telefono la foto spingeva il nome sotto la piega
	var salvata := CucinaSalvata.leggi(_slug)
	_presi = salvata.get("got", {})
	_porzioni = int(float(salvata.get("serv", _ricetta.get("porzioni") if _ricetta.get("porzioni") else 4)))
	_testa()
	_indice_dentro = _indice()
	add_child(_indice_dentro)
	_affiancate()
	var storia := ParteRicetta.storia(_ricetta)
	if storia:
		_sezione("storia", "Storia", storia)
	var fonti := ParteRicetta.fonti(_ricetta)
	var immagini := ParteRicetta.immagini(_ricetta)
	if immagini:
		fonti.add_child(immagini)
	_sezione("fonti", "Fonti", fonti)
	_scrivi_quantita()
	_scrivi_presi()
	_fissa_pezzi()
	_entra()


func _testa() -> void:
	var rete := ViaRicette.box_rete()
	if rete:
		add_child(rete)
	var foto := ParteRicetta.foto_grande(_ricetta)
	# col telefono girato la foto da sola riempiva il pannello: prima i dati, lei dopo i tasti
	var foto_dopo := Misure.corto(get_viewport_rect().size)
	if foto and not foto_dopo:
		add_child(foto)
	var nome := VBoxContainer.new()
	nome.add_theme_constant_override(&"separation", 6)
	var dialetto: Variant = _ricetta.get("titolo_dialetto")
	if dialetto and str(dialetto).to_lower() != str(_ricetta.titolo).to_lower():
		nome.add_child(Pezzi.testo(str(dialetto), &"Mano"))
	nome.add_child(_dati())
	add_child(nome)
	var avviso := ParteRicetta.avviso_uova(_ricetta)
	if avviso != "":
		add_child(ParteRicetta.riquadro_avviso(avviso))
	var rischio := ParteRicetta.avviso_sicurezza(_ricetta)
	if rischio != "":
		add_child(ParteRicetta.riquadro_avviso(rischio, "Attenzione"))
	add_child(Pezzi.testo(str(_ricetta.get("descrizione", ""))))
	_azioni()
	if foto and foto_dopo:
		add_child(foto)


## Tempo, difficoltà e il resto, ognuno con la sua icona
func _dati() -> Control:
	var voci: Array[Control] = []
	var t := Formati.tempi(_ricetta)
	if t != "":
		voci.append(_dato(&"orologio", t))
	voci.append(_dato(&"pentola", str(Formati.NOMI_DIFF.get(int(_ricetta.get("difficolta") if _ricetta.get("difficolta") else 1), ""))))
	var stagioni: Array = (_ricetta.get("stagioni", []) as Array).map(func(x: String) -> String: return str(Calendario.NOMI_STAGIONE.get(x, x)))
	if not stagioni.is_empty():
		voci.append(_dato(&"sole", ", ".join(stagioni)))
	for x: String in _ricetta.get("temperature", []):
		voci.append(_dato(&"", x))
	var classe := str(_ricetta.get("classificazione", ""))
	voci.append(Pezzi.etichetta(str(Formati.NOMI_CLASSE.get(classe, classe))))
	var r := Pezzi.riga(voci)
	r.add_theme_constant_override(&"h_separation", 14)
	return r


func _dato(icona: StringName, testo: String) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override(&"separation", 5)
	if icona != &"":
		h.add_child(Pezzi.figura(icona, 18.0))
	var l := Pezzi.testo(testo, &"Muto")
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	h.add_child(l)
	return h


func _azioni() -> void:
	_preferita = _tessera(Pezzi.chip("Preferita", false, func(si: bool) -> void: Ricettario.segna(_slug, "preferita", si), &"cuore"), "Preferita")
	_salvata = _tessera(Pezzi.chip("Salva", false, func(si: bool) -> void: Ricettario.segna(_slug, "salvata", si), &"segnalibro"), "Salva per dopo")
	var condividi := Pezzi.bottone("Condividi", func() -> void: ViaRicette.condividi(_ricetta), &"Velato", &"condividi")
	# il disegno di Godot non si seleziona: il testo si prende con un tasto
	var copia := Pezzi.bottone("Copia", copia_testo, &"Velato", &"quaderno")
	var leggi := Pezzi.versione_da_leggere(_slug)
	leggi.text = "Leggi"
	var riga := Pezzi.riga([_preferita, _salvata, _tessera(condividi, "Condividi"), _tessera(copia, "Copia il testo della ricetta"),
		_tessera(leggi, "Versione da leggere")])
	riga.add_theme_constant_override(&"h_separation", 4)  # cinque in fila anche a 320 punti
	add_child(riga)
	_aggiorna_segni()


## Un tasto minore della scheda: figura sopra e una parola sotto, così i cinque stanno in una riga e gli ingredienti
## salgono. Il nome intero lo dice il suggerimento e lo sente chi usa il lettore di schermo
static func _tessera(b: Button, nome: String) -> Button:
	b.theme_type_variation = &"Tessera"
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.accessibility_name = nome
	b.tooltip_text = nome
	return b


## Negli appunti del dispositivo la ricetta intera, con le dosi per le porzioni scelte
func copia_testo() -> void:
	DisplayServer.clipboard_set(ParteRicetta.testo_da_copiare(_ricetta, _porzioni))
	Eventi.avviso.emit("Ricetta copiata: ora la puoi incollare.")


## «Cuciniamola insieme» fermo in fondo (o «Riprendi», se si era a metà) e l'indice che compare in cima
func _fissa_pezzi() -> void:
	if not (_ricetta.get("passi", []) as Array).is_empty():
		_piede = _tasti_cucina()
		ViaRicette.fissa(self, _piede)
	var s := ViaRicette.scorrimento(self)
	if s:
		if get_viewport_rect().size.y >= ALTO_PER_INDICE:
			_indice_fisso = _indice()
			ViaRicette.fissa(self, _indice_fisso, true)
		if not s.get_v_scroll_bar().value_changed.is_connected(_segui_indice):
			s.get_v_scroll_bar().value_changed.connect(_segui_indice)


## A cucina già iniziata «Cuciniamola» ripartirebbe dal primo passo: qui si riprende, e da capo si chiede a parte
func _tasti_cucina() -> Control:
	var salvata := CucinaSalvata.leggi(_slug)
	var passo := CucinaSalvata.passo(salvata, _ricetta) if salvata.get("cucina", false) else 0
	var avvia := Pezzi.bottone("Cuciniamola insieme" if passo == 0 else "Riprendi dal passo %d" % (passo + 1),
		func() -> void: _cuciniamola(passo), &"Pieno", &"pentola")
	Pezzi.largo(avvia)
	if passo == 0:
		return avvia
	var riga := HBoxContainer.new()
	riga.add_theme_constant_override(&"separation", 10)
	riga.add_child(avvia)
	var capo := Pezzi.bottone("Da capo", func() -> void:
		Ricettario.timer.togli(_slug)
		_cuciniamola(0))
	capo.accessibility_name = "Ricomincia dal primo passo"
	riga.add_child(capo)
	return riga


## La sezione che si legge: l'ultima il cui titolo è passato nel terzo alto dello schermo; in fondo, l'ultima.
## Se quella toccata sta alla stessa altezza (due colonne) o non può salire (fine pagina) vale lei
func sezione_in_vista() -> String:
	var s := ViaRicette.scorrimento(self)
	if not s:
		return ""
	var barra := s.get_v_scroll_bar()
	var in_fondo := s.scroll_vertical > 0 and s.scroll_vertical + barra.page >= barra.max_value - 2.0
	var soglia := s.scroll_vertical + s.size.y / 3.0
	var qui := ""
	var quota := -INF
	for nome: String in _sezioni:
		var y: float = (_sezioni[nome] as Control).global_position.y - global_position.y
		if (in_fondo or y <= soglia) and y > quota:
			qui = nome
			quota = y
	if _sezioni.has(_voce_scelta) and qui != "":
		var y: float = (_sezioni[_voce_scelta] as Control).global_position.y - global_position.y
		if is_equal_approx(y, quota) or (in_fondo and y >= s.scroll_vertical):
			return _voce_scelta
	return qui


func _accendi_indice() -> void:
	var qui := sezione_in_vista()
	for indice: Variant in [_indice_dentro, _indice_fisso]:
		if is_instance_valid(indice):
			for voce: Button in (indice as Control).find_children("*", "Button", true, false):
				voce.set_pressed_no_signal(str(voce.get_meta(&"sezione", "")) == qui)


## Quando l'indice della scheda esce dall'alto ne compare uno uguale fermo in cima; lo scorrimento si sposta di
## quanto è alto, così ciò che si sta leggendo non salta
func _segui_indice(_v: float = 0.0) -> void:
	_accendi_indice()
	var s := ViaRicette.scorrimento(self)
	if not s or not is_instance_valid(_indice_fisso) or not is_instance_valid(_indice_dentro):
		return
	var alta := _indice_fisso.get_combined_minimum_size().y + (ViaRicette.in_colonna(s).get_parent() as VBoxContainer).get_theme_constant(&"separation")
	# calcolato dal valore di scorrimento: nel momento del segnale le posizioni sullo schermo sono ancora quelle di prima
	var passato := _indice_dentro.global_position.y - global_position.y + _indice_dentro.size.y - s.scroll_vertical
	# passato il nome in cima alla scheda, lo dice la testata
	titolo = str(_ricetta.titolo) if passato < 0.0 else "Ricetta"
	var serve := s.visible and (passato < (-alta if _indice_fisso.visible == false else 0.0))
	if serve == _indice_fisso.visible:
		return
	_indice_fisso.visible = serve
	s.scroll_vertical += int(alta if serve else -alta)


func _togli_fissi() -> void:
	ViaRicette.togli(_indice_fisso)
	ViaRicette.togli(_piede)
	_indice_fisso = null
	_piede = null


func _exit_tree() -> void:
	var s := ViaRicette.scorrimento(self)
	if s and s.get_v_scroll_bar().value_changed.is_connected(_segui_indice):
		s.get_v_scroll_bar().value_changed.disconnect(_segui_indice)
	_togli_fissi()


func _aggiorna_segni() -> void:
	if is_instance_valid(_preferita):
		_preferita.set_pressed_no_signal(Ricettario.mio.preferite.has(_slug))
		_salvata.set_pressed_no_signal(Ricettario.mio.salvate.has(_slug))


func _indice() -> Control:
	var voci: Array[Control] = []
	for coppia: Array in [["ingredienti", "Ingredienti"], ["procedimento", "Procedimento"], ["storia", "Storia"], ["fonti", "Fonti"]]:
		var chiave: String = coppia[0]
		if chiave == "storia" and not ParteRicetta.ha_storia(_ricetta):
			continue
		var voce := Pezzi.bottone(coppia[1], func() -> void: vai_a_sezione(chiave), &"Link")
		voce.toggle_mode = true  # acceso = la sezione che si sta leggendo
		voce.set_meta(&"sezione", chiave)
		voci.append(voce)
	return Pezzi.riga(voci)


func vai_a_sezione(nome: String) -> void:
	var s := ViaRicette.scorrimento(self)
	if not s or not _sezioni.has(nome):
		return
	_voce_scelta = nome
	_accendi_indice.call_deferred()  # dopo che il tasto toccato ha cambiato stato
	var y := int(s.scroll_vertical + (_sezioni[nome] as Control).global_position.y - s.global_position.y)
	if Preferenze.calmo():
		s.scroll_vertical = y
	else:
		create_tween().tween_property(s, ^"scroll_vertical", y, 0.22).set_trans(Tween.TRANS_SINE)


func _sezione(chiave: String, nome: String, corpo: Control, dove: Control = null) -> void:
	var t := Pezzi.sezione(nome)
	_sezioni[chiave] = t
	var qui: Control = dove if dove else self
	qui.add_child(t)
	qui.add_child(corpo)


## Ingredienti a sinistra e procedimento a destra quando c'è posto, sennò uno sotto l'altro
func _affiancate() -> void:
	var due := BoxContainer.new()
	due.add_theme_constant_override(&"separation", 18)
	for i in 2:
		var c := VBoxContainer.new()
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.add_theme_constant_override(&"separation", get_theme_constant(&"separation"))
		due.add_child(c)
	_sezione_ingredienti(due.get_child(0))
	_sezione("procedimento", "Procedimento", ParteRicetta.procedimento(_ricetta), due.get_child(1))
	due.vertical = size.x < DUE_COLONNE
	if not resized.is_connected(_gira):
		resized.connect(_gira)
	due.name = "Affiancate"
	add_child(due)


func _gira() -> void:
	var due := get_node_or_null(^"Affiancate") as BoxContainer
	if due:
		due.vertical = size.x < DUE_COLONNE


func _sezione_ingredienti(dove: Control) -> void:
	var c := VBoxContainer.new()
	c.add_theme_constant_override(&"separation", 8)
	var box := Pezzi.riquadro()
	var porzioni := HBoxContainer.new()
	porzioni.add_theme_constant_override(&"separation", 12)
	porzioni.alignment = BoxContainer.ALIGNMENT_CENTER
	_meno = Pezzi.bottone_icona(&"meno", "Meno porzioni", func() -> void: _cambia_porzioni(-1), &"Velato")
	_conta = Pezzi.testo("", &"Numero")
	_conta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_conta.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_piu = Pezzi.bottone_icona(&"piu", "Più porzioni", func() -> void: _cambia_porzioni(1), &"Velato")
	porzioni.add_child(_meno)
	porzioni.add_child(_conta)
	porzioni.add_child(_piu)
	Pezzi.colonna(box).add_child(porzioni)
	_torna = Pezzi.bottone("", func() -> void: _cambia_porzioni(_porzioni_scheda() - _porzioni), &"Link")
	_torna.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	Pezzi.colonna(box).add_child(_torna)
	c.add_child(box)
	_presi_conta = Pezzi.testo("", &"Muto")
	c.add_child(_presi_conta)
	var ingredienti: Array = _ricetta.get("ingredienti", [])
	for k in ingredienti.size():
		c.add_child(_riga_ingrediente(k, ingredienti[k]))
	var serve: Array = (_ricetta.get("utensili", []) as Array) + (_ricetta.get("tecniche", []) as Array)
	if not serve.is_empty():
		c.add_child(Pezzi.testo("Serve anche", &"Forte"))
		c.add_child(Pezzi.testo(", ".join(PackedStringArray(serve))))
	_sezione("ingredienti", "Ingredienti", c, dove)


func _riga_ingrediente(k: int, i: Dictionary) -> Control:
	var chiave := str(k)
	var nome := str(i.nome) + (" (facoltativo)" if i.get("facoltativo", false) else "")
	var riga := RigaIngrediente.new(nome, str(i.nota) if i.get("nota") else "", bool(_presi.get(chiave, false)))
	riga.toggled.connect(func(si: bool) -> void:
		_presi[chiave] = si
		_scrivi_presi()
		_ricorda())
	_quantita.append(riga)
	return riga


func _porzioni_scheda() -> int:
	return int(_ricetta.get("porzioni") if _ricetta.get("porzioni") else 4)


func _scrivi_presi() -> void:
	var quanti := (_ricetta.get("ingredienti", []) as Array).size()
	var presi := _presi.values().filter(func(x: Variant) -> bool: return bool(x)).size()
	if presi == 0:
		_presi_conta.text = "Tocca un ingrediente quando ce l'hai."
	else:
		_presi_conta.text = "Ce li hai tutti: si può cominciare." if presi >= quanti else "Ne hai %d su %d." % [presi, quanti]


func _cambia_porzioni(di: int) -> void:
	_porzioni = clampi(_porzioni + di, 1, _massime())
	_scrivi_quantita()
	_ricorda()


func _massime() -> int:
	return maxi(PORZIONI_MASSIME, _porzioni_scheda() * 3)


func _scrivi_quantita() -> void:
	var f := float(_porzioni) / maxf(1.0, float(_ricetta.get("porzioni") if _ricetta.get("porzioni") else 1))
	_conta.text = Formati.porzioni(_porzioni, _ricetta.get("unita_porzioni"))
	_meno.disabled = _porzioni <= 1
	_piu.disabled = _porzioni >= _massime()
	_torna.visible = _porzioni != _porzioni_scheda()
	_torna.text = "Torna alla dose della ricetta (%d)" % _porzioni_scheda()
	var ingredienti: Array = _ricetta.get("ingredienti", [])
	for k in ingredienti.size():
		var u: Variant = ingredienti[k].get("unita")
		_quantita[k].scrivi_quantita(Formati.quantita(ingredienti[k].get("quantita"), "" if u == null else str(u), f))


func _ricorda() -> void:
	CucinaSalvata.scrivi(_slug, {"serv": _porzioni, "got": _presi})


## La prima volta che si apre: quaderno (vista, territori, feste) e la nonna va alla tavola
func _entra() -> void:
	if _vista_segnata:
		return
	_vista_segnata = true
	if Ricettario.account:
		Ricettario.segna(_slug, "vista", true)
	for t: Dictionary in _ricetta.get("territori", []):
		Ricettario.scopri("territorio", str(t.slug))
	for x: Dictionary in _ricetta.get("festivita", []):
		Ricettario.scopri("festa", str(x.chiave))
	if Gioco.nonna:
		Gioco.nonna.vai_a(&"tavola", &"sprinkle")
	var frase := str(_ricetta.get("frase_inizio", "")) if _ricetta.get("frase_inizio") else "Questa è %s." % _ricetta.titolo
	ViaRicette.nonna_dice(frase, {"stato": &"Spiegazione", "perche": "apre la scheda"})


func _cuciniamola(passo: int = 0) -> void:
	CucinaSalvata.scrivi(_slug, {"cucina": true, "passo": passo, "serv": _porzioni, "got": _presi})
	if Gioco.nonna:
		Gioco.nonna.vai_stato(&"Cucina", "inizia a cucinare")
	if passo == 0:  # riprendendo, «Rieccoci» lo dice la cucina
		ViaRicette.nonna_dice(ViaRicette.frase("inizio"), {"stato": &"Spiegazione", "perche": "inizio cucina"})
	ViaRicette.apri(&"cucina", _slug)
