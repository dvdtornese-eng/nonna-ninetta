extends Control
## L'interfaccia: barra, fumetto, pannello, avvisi; apre le viste e tiene indirizzo, Indietro e tastiera.

const VISTE := "res://ui/viste/%s.tscn"
const RADICI: Array[StringName] = [&"casa", &"archivio", &"quaderno", &"impostazioni"]
const GENITORE := {&"ricetta": &"archivio", &"cucina": &"archivio", &"fine": &"archivio"}
## Le viste da leggere all'avvio (la Casa si apre subito da sé)
const DA_SCALDARE: Array[StringName] = [&"archivio", &"ricetta", &"cucina", &"fine", &"quaderno", &"impostazioni", &"mappa", &"proponi"]

var pannello: Pannello
var barra: Barra
var fumetto: Fumetto
var avvisi: Avvisi

var _grandezza := 1.0  ## la grandezza del testo già messa
var _scena: Control  ## ciò che sta sopra la masseria, sotto il pannello
var _vista: StringName = &""
var _slug := ""
var _nodo: Vista
var _storia: Array = []  ## [vista, slug] da cui si è venuti
var _scorrimenti: Dictionary = {}
var _libero := Rect2()
var _attesa_tolta := false
var _da_tastiera := false
var _mondo_visto := false
var _invito: InvitoVoce
var _da_invitare := false
var _tastiera := 0.0  ## quanto dello schermo copre in basso la tastiera del telefono
var _fuoco_tolto: Control  ## chi aveva il fuoco quando barra e pannello sono usciti di scena
var _lette: Array[Resource] = []  ## le scene delle viste già lette: tenute qui, al primo tocco non si rileggono


func _enter_tree() -> void:
	Gioco.interfaccia = self


func _exit_tree() -> void:
	if Gioco.interfaccia == self:
		Gioco.interfaccia = null  # chi la cerca dopo trova «non c'è», non un oggetto già tolto


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS  # l'atlante si guarda quasi sempre ristretto
	_scena = Control.new()
	_scena.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scena.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_scena)
	barra = Barra.new()
	barra.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(barra)
	fumetto = Fumetto.new()
	_scena.add_child(fumetto)
	pannello = Pannello.new()
	add_child(pannello)
	avvisi = Avvisi.new()
	avvisi.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	avvisi.z_index = 30
	add_child(avvisi)
	pannello.cambiato.connect(_pannello_cambiato)
	pannello.scheda_scelta.connect(func(v: StringName) -> void:
		if pannello.stato == &"linea":
			pannello.metti_stato(&"ridotto")
		apri(v))
	pannello.indietro_chiesto.connect(indietro)
	barra.aiuto_chiesto.connect(comandi)
	avvisi.cambiato.connect(_ingombri)
	barra.solo_nonna_chiesto.connect(_solo_nonna)
	barra.audio_chiesto.connect(func() -> void:
		scopri_pannello()
		apri(&"impostazioni"))
	resized.connect(disponi)
	Preferenze.cambiate.connect(disponi)
	Eventi.avviso.connect(avvisi.mostra)
	Eventi.mondo_pronto.connect(_mondo_pronto)
	Ricettario.caricato.connect(_ridisegna)
	Ricettario.mio_cambiato.connect(_ridisegna)
	Ponte.quando_cambia_ancora(_da_indirizzo)
	Eventi.tutto_pronto.connect(_aggancia_mani)
	Eventi.vista_cambiata.connect(func(_v: StringName, _s: String) -> void: _aggancia_mani())
	_aggancia_mani.call_deferred()
	disponi()
	if Ricettario.rete == &"attesa":
		Ricettario.carica()
	_da_indirizzo(Ponte.ancora())
	# subito, dietro la schermata d'attesa: così l'interfaccia non compare per poi sparire
	if Ingresso.serve(Preferenze.calmo(), _vista, Avvio.parametro("prova"), Avvio.parametro("intro")):
		_velo.call_deferred()
	_da_invitare = InvitoVoce.serve(Avvio.parametro("prova"), Avvio.parametro("invito"))
	_scalda_viste(DA_SCALDARE.duplicate())


## Scena e script di ogni vista, una per fotogramma, mentre c'è ancora la schermata d'attesa: al primo tocco
## restano da fare solo i comandi (leggerli lì costava da 10 a 90 ms in più). Stanno tutti nel pacco «base»
func _scalda_viste(rimaste: Array[StringName]) -> void:
	if rimaste.is_empty():
		return
	_lette.append(load(VISTE % rimaste.pop_front()))
	get_tree().process_frame.connect(_scalda_viste.bind(rimaste), CONNECT_ONE_SHOT)


## L'ingresso col titolo (bordo e maniglia del pannello nascono un attimo dopo di lui)
func _velo() -> void:
	var velati: Array[CanvasItem] = [_scena, barra, pannello, pannello.bordo, pannello.maniglia, avvisi]
	add_child(Ingresso.new(velati))


func _mondo_pronto() -> void:
	_mondo_visto = true
	_togli_attesa()
	barra.aggiorna()
	_libero = Rect2()
	_pannello_cambiato()
	_ridisegna()  # la Casa disegnata prima della nonna non aveva «Dove va la nonna»
	# ricaricando a metà ricetta la nonna arriva dopo la cucina: le si ridice il passo, e non saluta come all'arrivo
	if _vista == &"cucina" and _nodo and _nodo.has_method(&"ripassa"):
		_nodo.call(&"ripassa")
	elif Gioco.nonna and _vista != &"ricetta":
		Gioco.nonna.saluto_arrivo({"stagione": Ambiente.stagione, "tempo": Ambiente.tempo, "festa": Calendario.festa(Ambiente.data, Ricettario.ricette)})


## Al primo tocco (a masseria visibile e senza il titolo d'ingresso davanti) la nonna chiede se la si vuole sentire
func _invita() -> void:
	if not _da_invitare or not _mondo_visto or get_tree().has_group(&"sopra_tutto"):
		return
	_da_invitare = false
	_invito = InvitoVoce.new()
	_scena.add_child(_invito)
	fumetto.nascondi()
	_posa_invito()
	_posa_invito.call_deferred()
	Ponte.annuncia(_invito.accessibility_name)


func _posa_invito() -> void:
	if is_instance_valid(_invito):
		var cima := barra.fondo() + 6.0
		var r := _fuori_dalla_tacca(libero())
		var sopra_il_foglio := r.end.y - cima < _invito.get_combined_minimum_size().y + 32.0  # la domanda e il suo margine
		# col foglio alto non resta nascosto (il gioco taceva finché non si tornava in Casa): va sopra di lui,
		# in basso ma senza coprire i tasti fermi
		var padre: Control = self if sopra_il_foglio else _scena
		if _invito.get_parent() != padre:
			_invito.reparent(padre, false)
		if sopra_il_foglio:
			var tutto := _fuori_dalla_tacca(Rect2(Vector2.ZERO, size))
			_invito.posa(Rect2(tutto.position.x, cima, tutto.size.x, tutto.end.y - cima - 76.0))
		else:
			_invito.posa(Rect2(r.position.x, cima, r.size.x, r.end.y - cima - (8.0 if pannello.largo() else 24.0)))


## La parte di un rettangolo dello schermo che non finisce nella tacca di lato o sulla barra di casa
func _fuori_dalla_tacca(r: Rect2) -> Rect2:
	var s := Misure.sicuri()
	return r.intersection(Rect2(s.x, 0.0, size.x - s.x - s.z, size.y - maxf(s.w, _tastiera)))


func _togli_attesa() -> void:
	if not _attesa_tolta:
		_attesa_tolta = true
		Ponte.attesa(1.0)


## Lo schermo è cambiato
func disponi() -> void:
	if Grandezza.fattore() != _grandezza:
		_grandezza = Grandezza.fattore()
		var t := Grandezza.tema(theme, _grandezza) if theme else null
		pannello.theme = t
		fumetto.theme = t
	var sicuri := Misure.sicuri()
	pannello.disponi(size, sicuri, _tastiera)
	barra.disponi(size, sicuri, pannello.stato == &"linea")
	_pannello_cambiato()


## La scritta breve e il «?» stanno sulla scena: il fumetto non li copre
func _ingombri() -> void:
	var l: Array[Rect2] = []
	for r: Rect2 in [barra.ingombro(), avvisi.ingombro()]:
		if r.has_area():
			l.append(r)
	fumetto.ingombri = l


## «Come si gioca»: una volta aperto resta lì finché non lo si chiude
func comandi() -> void:
	if get_tree().has_group(&"sopra_tutto"):
		return
	var c := Comandi.new()
	c.theme = pannello.theme  # col testo grande anche la guida
	add_child(c)
	c.apri(pannello.largo(), Misure.sotto_la_croce())


## Il rettangolo dello schermo lasciato libero dal pannello, in punti dell'interfaccia
func libero() -> Rect2:
	var r := Rect2(Vector2.ZERO, size)
	var c := pannello.coperto()
	if c.has_area():
		if pannello.largo():
			r.size.x = maxf(0.0, c.position.x)
		else:
			r.size.y = maxf(0.0, c.position.y)
	return r


func _pannello_cambiato() -> void:
	var r := libero()
	var pieno := pannello.stato == &"pieno" and not pannello.largo()
	fumetto.metti_dentro(pieno, pannello.posto_fumetto, _scena)
	var cima := barra.fondo() + 6.0
	var sotto := 8.0 if pannello.largo() or not pannello.coperto().has_area() else 24.0  # non sopra la lineetta del foglio
	var sano := _fuori_dalla_tacca(r)
	var limiti := Rect2(sano.position.x + 8.0, cima, sano.size.x - 16.0, sano.end.y - cima - sotto)
	fumetto.limiti(limiti)
	# coperta tutta la scena dal foglio, il 3D non serve disegnarlo
	get_viewport().disable_3d = pieno and pannello.size.y >= pannello.altezza_di(&"pieno") - 1.0
	barra.disponi(size, Misure.sicuri(), pannello.stato == &"linea")
	avvisi.disponi(barra.fondo(), Rect2() if pieno else r, not pannello.largo())
	_ingombri.call_deferred()  # la barra e la scritta si assestano dopo il giro di misure
	_posa_invito()
	if r == _libero:
		return
	_libero = r
	var scena := Rect2(r.position.x, barra.fondo(), r.size.x, maxf(0.0, r.size.y - barra.fondo()))
	if Gioco.camera:
		Gioco.camera.inquadra_libero(scena)
	Eventi.pannello_cambiato.emit(scena, pannello.stato)


## «Solo nonna» chiude il pannello e la inquadra; «Apri ricette» lo riapre
func _solo_nonna() -> void:
	if pannello.stato == &"linea":
		pannello.metti_stato(&"ridotto")
		return
	pannello.metti_stato(&"linea")
	if Gioco.camera:
		Gioco.camera.inquadra()
	if Gioco.nonna:
		Gioco.nonna.attivita()
	barra.nonna.grab_focus(not _da_tastiera)  # l'anello del fuoco solo a chi usa la tastiera


func scopri_pannello() -> void:
	if pannello.stato == &"linea":
		pannello.metti_stato(&"ridotto")


## Fa vedere la scena (dopo «Dove va la nonna»)
func scopri_scena() -> void:
	if pannello.stato == &"pieno" and not pannello.largo():
		pannello.metti_stato(&"ridotto")


# --- «Lo faccio io»: barra e foglio lasciano la scena al gesto

## La cucina delle mani arriva col pacco della casa: appena c'è si ascolta. Il gesto che nasce o se ne va è un suo figlio
func _aggancia_mani() -> void:
	var m := get_tree().get_first_node_in_group(&"cucina_mani")
	if m and not m.child_entered_tree.is_connected(_mani_entra):
		m.child_entered_tree.connect(_mani_entra)
		m.child_exiting_tree.connect(_mani_esce)
		guarda_mani()


func _mani_entra(_nodo_nuovo: Node) -> void:
	guarda_mani()


func _mani_esce(_nodo_tolto: Node) -> void:
	guarda_mani.call_deferred()


## C'è un gesto in corso? Allora restano la scena, il lavoro e «Fai tu, nonna» (ed Esc)
func guarda_mani() -> void:
	var m := get_tree().get_first_node_in_group(&"cucina_mani") if is_inside_tree() else null
	var si := m != null and m.get(&"gesto") != null
	if si == barra.tolta:
		return
	if si:
		var f := get_viewport().gui_get_focus_owner()
		_fuoco_tolto = f if f and f.has_focus(true) else null
	barra.togli(si)
	pannello.togli(si)
	disponi()
	if not si and is_instance_valid(_fuoco_tolto) and _fuoco_tolto.is_visible_in_tree():
		_fuoco_tolto.grab_focus()


# --- la tastiera del telefono

## Aperta la tastiera su un campo, il pannello sale sopra di lei: sennò copre proprio ciò che si sta scrivendo.
## Si guarda solo mentre un campo ha il fuoco (e finché non si è richiusa)
func _process(_delta: float) -> void:
	var fuoco := get_viewport().gui_get_focus_owner()
	var scrive := fuoco is LineEdit or fuoco is TextEdit
	if not scrive and _tastiera == 0.0:
		return
	# premendo «Chiedi» il fuoco lascia il campo: finché il dito è giù il pannello non scende, sennò il tasto si perde
	if not scrive and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		return
	var alta := Misure.tastiera() if scrive else 0.0
	if is_equal_approx(alta, _tastiera):
		return
	_tastiera = alta
	disponi()
	if scrive:
		pannello.scorri.porta_in_vista.call_deferred(fuoco)


# --- viste

## La vista aperta adesso
func vista() -> StringName:
	return _vista


func slug() -> String:
	return _slug


func nodo_vista() -> Vista:
	return _nodo


## Apre una vista: casa, archivio, ricetta, cucina, fine, quaderno, proponi, mappa, impostazioni
func apri(nuova: StringName, nuovo_slug: String = "", da: StringName = &"tocco") -> void:
	if nuova == _vista and nuovo_slug == _slug and _nodo:
		pannello.segna_scheda(_vista)  # ritoccare la scheda già aperta la spegneva
		scopri_pannello_se(da)
		return
	if _nodo and not _nodo.si_puo_uscire():
		if da == &"indirizzo":
			Ponte.imposta_ancora(_ancora_di(_vista, _slug))
		return
	if _nodo:
		_scorrimenti[_vista + "/" + _slug] = pannello.scorri.scroll_vertical
		if nuova in RADICI:
			_storia.clear()
		elif da == &"tocco" and not (_vista == &"cucina" and nuova == &"fine"):
			# dal piatto in tavola Indietro torna alla ricetta, non a ricominciare a cucinarla
			_storia.append([_vista, _slug])
			if _storia.size() > 20:
				_storia.pop_front()
	var prima_volta := _vista == &""
	var fuoco := get_viewport().gui_get_focus_owner()
	var aveva_fuoco := fuoco != null and pannello.is_ancestor_of(fuoco)
	var verso := 0.0 if prima_volta else verso_di(_vista, nuova, da)
	_vista = nuova
	_slug = nuovo_slug
	_monta(verso)
	if da != &"indirizzo":
		Ponte.imposta_ancora(_ancora_di(nuova, nuovo_slug))
	Eventi.vista_cambiata.emit(nuova, nuovo_slug)
	if not prima_volta:
		scopri_pannello_se(da)
		Ponte.annuncia(_nodo.titolo)
		Suoni.effetto(&"voltapagina")
		if Gioco.nonna:
			Gioco.nonna.attivita()
	_riprendi_scorrimento(_vista + "/" + _slug)
	# con la tastiera il fuoco resta nel pannello, sulla prima cosa della vista nuova
	if _da_tastiera and aveva_fuoco and (not is_instance_valid(fuoco) or not fuoco.is_visible_in_tree() or fuoco.is_queued_for_deletion()):
		_fuoco_in_vista()


func scopri_pannello_se(da: StringName) -> void:
	if da == &"tocco":
		scopri_pannello()


## Da che parte entra la pagina nuova: fra le schede segue il loro ordine; andando a fondo da destra, tornando da sinistra
static func verso_di(prima: StringName, dopo: StringName, da: StringName) -> float:
	if prima in RADICI and dopo in RADICI:
		return signf(RADICI.find(dopo) - RADICI.find(prima))
	return -1.0 if da == &"indietro" or dopo in RADICI else 1.0


func _monta(verso: float) -> void:
	if _nodo:
		_nodo.get_parent().remove_child(_nodo)
		_nodo.queue_free()
	var percorso := VISTE % _vista
	if ResourceLoader.exists(percorso):
		_nodo = (load(percorso) as PackedScene).instantiate()
	else:
		_nodo = _mancante()
	_nodo.titolo_cambiato.connect(_titolo)
	pannello.contenuto.add_child(_nodo)
	_nodo.mostra(_slug)
	_titolo(_nodo.titolo)
	pannello.segna_scheda(_vista)
	Moto.scivola(_nodo, verso)


func _mancante() -> Vista:
	var v := Vista.new()
	v.titolo = "Un momento"
	v.add_child(Pezzi.testo("Questa pagina non si è aperta. Torna a casa e riprova.", &"Testo"))
	v.add_child(Pezzi.bottone("Torna a casa", func() -> void: apri(&"casa"), &"Pieno", &"casa"))
	return v


func _titolo(testo: String) -> void:
	pannello.metti_titolo(testo, not _vista in RADICI)


## Ridisegna le viste che dipendono dal ricettario quando arriva o cambia
func _ridisegna() -> void:
	if _nodo and _vista in [&"casa", &"mappa"]:
		var y := pannello.scorri.scroll_vertical
		_nodo.mostra(_slug)
		pannello.scorri.set_deferred(&"scroll_vertical", y)


func _riprendi_scorrimento(chiave: String) -> void:
	var y: int = _scorrimenti.get(chiave, 0)
	pannello.scorri.scroll_vertical = 0
	for i in 2:
		await get_tree().process_frame
	if chiave == _vista + "/" + _slug:
		pannello.scorri.scroll_vertical = y


func _fuoco_in_vista() -> void:
	await get_tree().process_frame
	var f := pannello.testata.find_next_valid_focus()
	if f:
		f.grab_focus()


func indietro() -> void:
	var prima: Array = _storia.pop_back() if not _storia.is_empty() else [GENITORE.get(_vista, &"casa"), ""]
	apri(prima[0], prima[1], &"indietro")


static func _ancora_di(v: StringName, s: String) -> String:
	if v == &"casa":
		return ""
	return "%s/%s" % [v, s] if s != "" else String(v)


func _da_indirizzo(ancora: Variant) -> void:
	var parti := str(ancora if ancora != null else "").split("/")
	var v := StringName(parti[0]) if parti[0] != "" else &"casa"
	if not (ResourceLoader.exists(VISTE % v) or v in [&"casa", &"archivio", &"ricetta", &"cucina", &"fine", &"quaderno", &"proponi", &"mappa", &"impostazioni"]):
		v = &"casa"
	var s := parti[1] if parti.size() > 1 else ""
	chiudi_sopra()  # col tasto Indietro menu, guida e domande non restano sopra un'altra pagina
	if not _storia.is_empty() and _storia[-1][0] == v and _storia[-1][1] == s:
		_storia.pop_back()
	apri(v, s, &"indirizzo")


## Una scritta breve che compare e se ne va
func avviso(testo: String) -> void:
	avvisi.mostra(testo)


# --- tastiera e tasto Indietro

## Chiude ciò che sta sopra tutto (menu, guida, domanda); vero se c'era qualcosa
func chiudi_sopra() -> bool:
	var chiuso := false
	for n in get_tree().get_nodes_in_group(&"sopra_tutto"):
		if is_ancestor_of(n) and n.has_method(&"chiudi"):
			n.chiudi()
			chiuso = true
	return chiuso


func _input(evento: InputEvent) -> void:
	# Esc in un campo: un colpo solo per uscirne (il campo da sé ne voleva due, e il terzo chiudeva il pannello)
	var fuoco := get_viewport().gui_get_focus_owner()
	if fuoco is LineEdit and is_ancestor_of(fuoco) and evento.is_action_pressed(&"ui_cancel") and not get_tree().has_group(&"sopra_tutto"):
		get_viewport().set_input_as_handled()
		fuoco.release_focus()
		return
	if evento is InputEventKey and evento.pressed:
		_da_tastiera = true
	elif evento is InputEventMouseButton and evento.pressed:
		_da_tastiera = false
		Suoni.effetto(&"sblocca")
		_invita.call_deferred()


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_esc()
	elif evento is InputEventKey and evento.pressed and not evento.echo and (evento.keycode == KEY_F1 or evento.unicode == 63):  # 63 = «?»
		get_viewport().set_input_as_handled()
		comandi()
	elif evento is InputEventKey and evento.pressed and not evento.echo and evento.keycode == KEY_F and not evento.ctrl_pressed and not evento.meta_pressed:
		get_viewport().set_input_as_handled()
		Ponte.schermo_intero()
	elif (evento.is_action_pressed(&"ui_focus_next") or evento.is_action_pressed(&"ui_focus_prev")) and get_viewport().gui_get_focus_owner() == null:
		# il primo Tab parte dalla barra in alto
		get_viewport().set_input_as_handled()
		var primo := barra.find_next_valid_focus()
		if primo:
			primo.grab_focus()


## Esc: prima toglie il fuoco da un campo (o richiude la domanda), poi chiude il pannello
func _esc() -> void:
	var fuoco := get_viewport().gui_get_focus_owner()
	if pannello.chat_aperta_girato():
		pannello.chiudi_chat()
	elif fuoco is LineEdit:
		fuoco.release_focus()
	elif pannello.stato != &"linea":
		_solo_nonna()


func _notification(che: int) -> void:
	if che == NOTIFICATION_WM_GO_BACK_REQUEST and is_node_ready():
		if chiudi_sopra():
			return
		if _vista != &"casa":
			indietro()
		else:
			_solo_nonna()
