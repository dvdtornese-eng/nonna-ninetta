class_name Pannello
extends PanelContainer
## Il pannello delle ricette. Telefono e tablet in piedi: foglio dal basso con tre altezze (linea, ridotto, pieno),
## si trascina dalla testa con inerzia. Da 600 punti, se non è in piedi: colonna a destra, larga quanto si vuole.

signal cambiato()  ## misura o stato: chi inquadra la scena si aggiorna
signal scheda_scelta(vista: StringName)
signal indietro_chiesto()

const STATI: Array[StringName] = [&"linea", &"ridotto", &"pieno"]
const CHIAVE_LARGHEZZA := "nn-larghezza"
const CHIAVE_STATO := "nn-pannello"
const SCHEDE := [[&"casa", "Casa", "casa"], [&"archivio", "Ricette", "libro"], [&"quaderno", "Quaderno", "quaderno"], [&"impostazioni", "Impostazioni", "regolazioni"]]
const MARGINE := 12.0  ## dal bordo dello schermo, nella colonna
const ALTO_MANIGLIA := 44.0
const SPORGE := 12.0  ## quanto i 44 punti della lineetta salgono sulla scena: di più, toccando la nonna si apriva il pannello
const CIMA := 62.0  ## sotto la barra in alto, nella colonna
const DENTRO_TABLET := 640.0  ## punti: sul foglio del tablet le righe non si tirano da un bordo all'altro
const QUOTA_TABLET := 0.42  ## il foglio a metà sul tablet in piedi: più basso che sul telefono, c'è posto lo stesso
## Nelle pagine che si leggono (ricettario, ricetta, quaderno, proposte) il foglio a metà sul telefono sale: a 0,55 si vedevano
## una riga e mezzo di ricette e nessun ingrediente
const PAGINE_DA_LEGGERE: Array[StringName] = [&"archivio", &"ricetta", &"quaderno", &"proponi"]
const QUOTA_LETTURA := 0.7
## In Casa (la schermata d'arrivo), sul telefono in piedi, il foglio sta basso: si arriva alla masseria, non a un menu
const MINIMO_CASA := 240.0  ## di solito chiede di più la testa del foglio: schede, saluto, data e «cosa preparo?»
const SCHERMO_BASSO := 600.0  ## punti d'altezza sotto i quali, col telefono in piedi, la scena conta più del foglio
const LISTA_MINIMA := 88.0  ## punti di lista che a metà foglio restano sempre (due righe col testo più grande)
const SCIVOLA := 48.0  ## punti di cui la colonna scivola uscendo di scena

var stato: StringName = &"ridotto"
var larghezza := 400.0
var _larghezza_scelta := false  ## chi gioca l'ha trascinata: da allora comanda la sua
var testata: PanelHeader
var scorri: Scorri
var contenuto: VBoxContainer
var posto_fumetto: VBoxContainer
var chat: Control
var bordo: Bordo
var maniglia: Maniglia

var _schermo := Vector2(390, 844)
var _sicuri := Vector4.ZERO
var _tastiera := 0.0  ## punti coperti in basso dalla tastiera del telefono
var _alta := 0.0  ## altezza del foglio sul telefono, anche mentre si trascina
var _colonna_voluta := Vector2.ZERO  ## misura della colonna
var _tween: Tween
var _colonna: VBoxContainer
var _margini: MarginContainer
var _segmenti: PanelContainer
var _riga_schede: HBoxContainer
var _schede: Dictionary = {}
var _fila: Schede
var _in_cucina := false  ## in cucina o col piatto appena servito
var _vista_accesa: StringName  ## l'ultima vista segnata
var _chiedi: Button
var _chiede := false
var _cima: Control
var _sfuma: Sfumatura
var _dito := {"giu": false, "preso": false, "y": 0.0, "h": 0.0, "passi": []}
var tolto := false  ## fuori scena: si cucina con le mani (interfaccia.gd)
var _alzato_per_mappa := false
var _sparito := false  ## finita la dissolvenza: niente disegno e niente tocchi
var _via: Tween


func _init() -> void:
	theme_type_variation = &"Foglio"
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_force_pass_scroll_events = false  # la rotella sul pannello non deve ingrandire la scena
	_larghezza_scelta = Memoria.leggi(CHIAVE_LARGHEZZA) != null
	larghezza = float(Memoria.leggi(CHIAVE_LARGHEZZA, 400))
	var ricordato := StringName(_stato_ricordato())
	stato = ricordato if ricordato in [&"linea", &"ridotto"] else &"ridotto"


## Il gioco di prima scriveva lo stato come testo semplice, questo come JSON (fra virgolette): si leggono tutti e due
static func _stato_ricordato() -> String:
	if not OS.has_feature("web"):
		return str(Memoria.leggi(CHIAVE_STATO, "ridotto"))
	var deposito := JavaScriptBridge.get_interface("localStorage")
	var v: Variant = deposito.getItem(CHIAVE_STATO) if deposito else null
	return stato_da_testo(v if v is String else "")


static func stato_da_testo(testo: String) -> String:
	return testo.trim_prefix("\"").trim_suffix("\"")


func _ready() -> void:
	_margini = MarginContainer.new()
	add_child(_margini)
	_margini.minimum_size_changed.connect(_fai_posto, CONNECT_DEFERRED)
	_colonna = VBoxContainer.new()
	_colonna.add_theme_constant_override(&"separation", 4)
	_margini.add_child(_colonna)
	_cima = Control.new()  # il posto della lineetta, che sta a cavallo del bordo per avere 44 punti da toccare
	_cima.custom_minimum_size.y = 26
	_cima.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_colonna.add_child(_cima)
	maniglia = Maniglia.new()
	maniglia.tocco.connect(_alterna)
	maniglia.su.connect(func() -> void: _sali(1))
	maniglia.giu.connect(func() -> void: _sali(-1))
	maniglia.estremo.connect(func(alto: bool) -> void: metti_stato(&"pieno" if alto else &"linea"))
	_crea_schede()
	posto_fumetto = VBoxContainer.new()
	_colonna.add_child(posto_fumetto)
	testata = PanelHeader.new()
	testata.indietro.connect(func() -> void: indietro_chiesto.emit())
	_colonna.add_child(testata)
	# «Chiedi alla nonna» sta nella riga del titolo: fra le schede, a 320 punti, non ci starebbe
	_chiedi = Pezzi.bottone_icona(&"chat", "Chiedi alla nonna", _apri_chat, &"Velato")
	_chiedi.custom_minimum_size = Vector2(44, 44)
	_chiedi.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_chiedi.visible = false
	testata.add_child(_chiedi)
	var zona := MarginContainer.new()  # la lista e, sopra, la sfumatura che dice «c'è altro sotto»
	zona.size_flags_vertical = Control.SIZE_EXPAND_FILL
	zona.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_colonna.add_child(zona)
	scorri = Scorri.new()
	# la lista non passa al pannello la sua larghezza: una riga troppo larga di una vista si taglia (e si raggiunge
	# di lato), ma non porta fuori dallo schermo schede, titolo e «Chiedi»
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	zona.add_child(scorri)
	_sfuma = Sfumatura.new()
	_sfuma.size_flags_vertical = Control.SIZE_SHRINK_END
	zona.add_child(_sfuma)
	scorri.margine_sotto = _sfuma.get_combined_minimum_size().y
	# il posto della sfumatura resta chiesto anche quando in fondo alla lista sparisce: sennò il foglio si abbassa, la lista
	# non è più in fondo, la sfumatura torna, il foglio si rialza… senza fine nello stesso fotogramma (crollo del 23/12)
	zona.custom_minimum_size.y = scorri.margine_sotto
	scorri.visibility_changed.connect(func() -> void: zona.visible = scorri.visible)
	var barretta := scorri.get_v_scroll_bar()
	barretta.changed.connect(_aggiorna_sfumatura)
	barretta.value_changed.connect(func(_v: float) -> void: _aggiorna_sfumatura())
	var aria := MarginContainer.new()  # spazio perché l'alone del fuoco non venga tagliato
	aria.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	aria.mouse_filter = Control.MOUSE_FILTER_PASS
	for lato: String in ["left", "right", "top"]:
		aria.add_theme_constant_override("margin_" + lato, 4)
	aria.add_theme_constant_override(&"margin_bottom", 14)
	scorri.add_child(aria)
	contenuto = VBoxContainer.new()
	contenuto.mouse_filter = Control.MOUSE_FILTER_PASS
	aria.add_child(contenuto)
	const CHAT := "res://ui/chat/chat.tscn"  # la scrive il reparto ricettario
	if ResourceLoader.exists(CHAT):
		chat = (load(CHAT) as PackedScene).instantiate()
		_colonna.add_child(chat)
	bordo = Bordo.new()
	bordo.trascinato.connect(func(x: float) -> void: imposta_larghezza(_schermo.x - _sicuri.z - MARGINE - x))
	bordo.spinto.connect(func(d: float) -> void: imposta_larghezza(size.x + d, true))
	bordo.lasciato.connect(func() -> void: imposta_larghezza(size.x, true))
	add_sibling.call_deferred(bordo)
	add_sibling.call_deferred(maniglia)


## La sfumatura in fondo alla lista si vede solo quando sotto c'è ancora qualcosa
func _aggiorna_sfumatura() -> void:
	var b := scorri.get_v_scroll_bar()
	_sfuma.visible = b.value + b.page < b.max_value - 4.0


func _crea_schede() -> void:
	var riga := HBoxContainer.new()
	riga.add_theme_constant_override(&"separation", 6)
	_colonna.add_child(riga)
	_riga_schede = riga
	_segmenti = PanelContainer.new()
	_segmenti.theme_type_variation = &"Segmenti"
	_segmenti.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	riga.add_child(_segmenti)
	_fila = Schede.new()
	_fila.add_theme_constant_override(&"separation", 2)
	_segmenti.add_child(_fila)
	for s: Array in SCHEDE:
		var v: StringName = s[0]
		var b := Pezzi.bottone(s[1], func() -> void: scheda_scelta.emit(v), &"Scheda", StringName(s[2]))
		b.toggle_mode = true
		b.accessibility_name = s[1]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.custom_minimum_size = Vector2(44, 44)
		b.clip_text = true
		_fila.aggiungi(b)
		_schede[v] = b


## Accende la scheda della vista aperta (ricetta, cucina e fine stanno sotto Ricette; proponi e mappa sotto Casa)
func segna_scheda(vista: StringName) -> void:
	var sotto := {&"ricetta": &"archivio", &"cucina": &"archivio", &"fine": &"archivio", &"proponi": &"casa", &"mappa": &"casa"}
	var accesa: StringName = sotto.get(vista, vista)
	for v: StringName in _schede:
		(_schede[v] as Button).set_pressed_no_signal(v == accesa)
	if accesa in _schede:
		_fila.accendi(_schede[accesa])
	if _in_cucina != (vista in [&"cucina", &"fine"]):
		_in_cucina = vista in [&"cucina", &"fine"]
		_mostra_schede()
	# «Cuciniamola» col foglio tirato in alto: a tutto schermo la cucina non si vedeva mai
	if vista == &"cucina" and _vista_accesa != vista and stato == &"pieno" and not largo():
		metti_stato(&"ridotto", false, false)
	# la mappa sul telefono si apre tutta; toccato un posto il foglio scende (scopri_scena) e si vede la nonna che va
	# e così «In tavola» col testo molto grande: a metà del piatto restava una striscia
	var tutta := vista == &"mappa" or (vista == &"fine" and Grandezza.fattore() > 1.2)
	if tutta and _vista_accesa != vista and not largo() and stato != &"pieno":
		_alzato_per_mappa = true
		metti_stato(&"pieno", false, false)
	elif not tutta and _alzato_per_mappa:
		_alzato_per_mappa = false
		if stato == &"pieno":
			metti_stato(&"ridotto", false, false)
	var cambia_altezza := _taglia(_vista_accesa) != _taglia(vista)
	_vista_accesa = vista
	if cambia_altezza and stato == &"ridotto" and not largo():
		_applica(true)


## Quale delle altezze a metà vuole una vista: lettura, Casa o le altre
static func _taglia(vista: StringName) -> int:
	return 1 if vista in PAGINE_DA_LEGGERE else (2 if vista == &"casa" else 0)


## Cucinando sul telefono il foglio è tutto del passo, e alla fine del piatto in tavola (si esce con la freccia o coi
## tasti in fondo): con le schede davanti, timer, ingredienti e tasti finivano sotto la piega. Girato, lo stesso nelle pagine da cui si torna con Indietro (ricetta, mappa…);
## e mentre si scrive e la tastiera lascia poco, resta il posto per il campo. A foglio chiuso le schede sono il foglio
func _mostra_schede() -> void:
	if _segmenti:
		var dentro := _in_cucina or (testata != null and testata.tasto.visible)
		var passo := _in_cucina and not largo() and stato != &"linea"
		_riga_schede.visible = not (passo or (dentro and Misure.corto(_schermo)) or _stretto_per_scrivere())


func _stretto_per_scrivere() -> bool:
	return _tastiera > 0.0 and _schermo.y - _tastiera < Misure.CORTO


func scheda(vista: StringName) -> Button:
	return _schede.get(vista)


## Il titolo della vista; girato il telefono si vede solo quando serve il tasto Indietro
func metti_titolo(testo: String, con_indietro: bool) -> void:
	testata.metti(testo, con_indietro)
	_posa_chiedi()
	_mostra_schede()
	if stato != &"linea" or largo():
		testata.visible = _serve_testata()


func _serve_testata() -> bool:
	var chiedi_qui := _chiedi.visible and _chiedi.get_parent() == testata
	return not _stretto_per_scrivere() and (testata.tasto.visible or chiedi_qui or not Misure.corto(_schermo))


## Girato il telefono l'altezza è poca: nelle pagine delle schede il tasto «Chiedi» sta di fianco a loro, e la riga
## del titolo (che ripete la scheda accesa) lascia il posto alla lista
func _posa_chiedi() -> void:
	# col testo ingrandito i quattro nomi non avrebbero posto anche per lui
	var fra_le_schede := Misure.corto(_schermo) and not testata.tasto.visible and not _in_cucina and Grandezza.fattore() == 1.0
	var padre: Node = _riga_schede if fra_le_schede else testata
	if _chiedi.get_parent() != padre:
		_chiedi.reparent(padre, false)


## Vero se è una colonna di lato
func largo() -> bool:
	return Misure.colonna(_schermo)


## La parte di schermo che il pannello copre adesso (vuota se chiuso nella colonna, o fuori scena)
func coperto() -> Rect2:
	return Rect2(position, size) if visible and not tolto else Rect2()


## Esce di scena (e torna) con una dissolvenza: il foglio intanto scende da sé, la colonna scivola a destra
func togli(si: bool) -> void:
	if si == tolto:
		return
	tolto = si
	_sparito = false
	if _via:
		_via.kill()
	_vedi()
	var pezzi: Array[Control] = [self, maniglia, bordo]
	if Preferenze.calmo() or not is_inside_tree():
		for c in pezzi:
			c.modulate.a = 0.0 if si else 1.0
		_fine_uscita()
		return
	_via = create_tween().set_parallel()
	for c in pezzi:
		_via.tween_property(c, ^"modulate:a", 0.0 if si else 1.0, 0.18)
	if largo():
		var x := _schermo.x - _sicuri.z - size.x - (8.0 if Misure.corto(_schermo) else MARGINE)
		_via.tween_property(self, ^"position:x", x + (SCIVOLA if si else 0.0), 0.2).from(x + (0.0 if si else SCIVOLA)) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN if si else Tween.EASE_OUT)
	_via.chain().tween_callback(_fine_uscita)


func _fine_uscita() -> void:
	_sparito = tolto
	_vedi()


## Chi si vede: dipende dalla larghezza, dallo stato e dall'essere o no in scena
func _vedi() -> void:
	var colonna := largo()
	visible = not _sparito and (not (colonna and stato == &"linea") or tolto)
	bordo.visible = colonna and visible
	maniglia.visible = not colonna and not _sparito


## Ciò che sta fermo nel pannello è cresciuto o calato. Un Control che per un attimo ha chiesto troppo (un titolo non
## ancora largo quanto il pannello) resta grande anche dopo: qui torna alla misura giusta. A metà foglio l'altezza si rifà
func _fai_posto() -> void:
	if _dito.giu or (_tween and _tween.is_running()) or not visible:
		return
	if largo():
		if not size.is_equal_approx(_colonna_voluta):
			size = _colonna_voluta
			_fine_misura()
	elif not (is_equal_approx(altezza_di(stato), size.y) and is_equal_approx(_schermo.x, size.x)):
		_alza(altezza_di(stato))


## Lo schermo è cambiato: si rifanno le misure
func disponi(schermo: Vector2, sicuri: Vector4, tastiera: float = 0.0) -> void:
	var era_largo := largo()
	_schermo = schermo
	_sicuri = sicuri
	_tastiera = tastiera
	if tastiera > 0.0:
		_sicuri.w = 0.0  # la barra di casa è sotto la tastiera
	if era_largo != largo():
		_chiede = false
	if not _larghezza_scelta:
		larghezza = larghezza_di_partenza(schermo.x)
	_applica(false)


## Sul computer la colonna parte larga quanto basta a non sembrare un telefono allungato
static func larghezza_di_partenza(schermo_x: float) -> float:
	return clampf(roundf(schermo_x * 0.42), 400.0, 680.0)


## Cambia stato: linea, ridotto, pieno. «ricorda» a falso per gli stati di passaggio (il gesto con le mani): al riavvio
## si ritrova quello scelto da chi gioca
func metti_stato(nuovo: StringName, subito: bool = false, ricorda: bool = true) -> void:
	if not nuovo in STATI:
		return
	if nuovo != stato and is_inside_tree():
		Suoni.effetto(&"foglio")
	stato = nuovo
	if ricorda:
		Memoria.scrivi(CHIAVE_STATO, String(nuovo))
	_applica(not subito)
	maniglia.accessibility_name = {&"pieno": "Pannello a tutto schermo: tocca per ridurlo a metà", &"ridotto": "Pannello a metà: tocca per aprirlo tutto", &"linea": "Pannello chiuso: tocca per aprirlo"}[nuovo]


func imposta_larghezza(px: float, salva: bool = false) -> void:
	var massimo := maxf(320.0, minf(960.0, _schermo.x * 0.65))
	larghezza = roundf(clampf(px, 320.0, massimo))
	if salva:
		_larghezza_scelta = true
		Memoria.scrivi(CHIAVE_LARGHEZZA, larghezza)
	_applica(false)


## L'altezza del foglio nei tre stati (telefono)
func altezza_di(quale: StringName) -> float:
	match quale:
		&"linea":
			# mai meno di quello che le schede chiedono (sennò il foglio sborda sotto)
			return ceilf(_cima.custom_minimum_size.y + _segmenti.get_combined_minimum_size().y + 6.0 + 2.0 + 10.0 + _sicuri.w + 2.0)
		&"ridotto":
			# su uno schermo piccolo, col testo grande e il piede della cucina, il foglio si alza quanto serve alla lista
			var serve := _margini.get_combined_minimum_size().y + LISTA_MINIMA if is_node_ready() else 0.0
			var quota := 0.55
			var minimo := 340.0
			if _vista_accesa == &"casa" and _schermo.y > _schermo.x and not Misure.foglio_largo(_schermo):
				quota = 0.0  # alto quanto chiede («serve»), non una parte dello schermo: il resto si tira su
				minimo = MINIMO_CASA
			elif Misure.foglio_largo(_schermo):
				quota = QUOTA_TABLET
			elif _vista_accesa in PAGINE_DA_LEGGERE:
				quota = QUOTA_LETTURA
			elif _schermo.y < SCHERMO_BASSO and _schermo.y > _schermo.x:
				minimo = MINIMO_CASA  # riquadro basso (nel sito, con le barre del telefono): sennò la nonna spariva sotto i tasti
			return minf(maxf(maxf(minimo, serve), roundf(_schermo.y * quota)), _schermo.y - _tastiera)
	return _schermo.y - _tastiera  # fin sopra la tacca: sennò resta una striscia grigia (il 3D è fermo)


func _applica(anima: bool) -> void:
	if not is_node_ready():
		return
	var colonna := largo()
	var chiuso := stato == &"linea"
	var pieno := stato == &"pieno" and not colonna
	_vedi()
	_cima.visible = not colonna
	# a tutto schermo la lineetta non ha scena sopra: si prende il suo posto, sennò copre le schede
	_cima.custom_minimum_size.y = 34 if pieno else 26
	posto_fumetto.visible = pieno  # vuoto, non deve costare i suoi punti d'aria
	_angoli(pieno)
	var corpo := colonna or not chiuso
	scorri.visible = corpo
	if chat:
		# nel telefono si scrive solo a foglio pieno; girato, dietro il tasto «Chiedi»
		chat.visible = corpo and (_chiede if Misure.corto(_schermo) else (colonna or pieno))
	_chiedi.visible = chat != null and not chiuso and (Misure.corto(_schermo) or (not colonna and not pieno))
	var lati := 14.0 if _schermo.x >= 360 else 10.0
	if Misure.foglio_largo(_schermo):
		lati = maxf(lati, roundf((_schermo.x - DENTRO_TABLET) / 2.0))
	var sinistra := 22.0 if colonna and Preferenze.tocco else lati
	_margini.add_theme_constant_override(&"margin_left", int(sinistra + (0.0 if colonna else _sicuri.x)))
	_margini.add_theme_constant_override(&"margin_right", int(lati + (0.0 if colonna else _sicuri.z)))
	var orlo := 6.0 if Misure.corto(_schermo) else 10.0  # girato, ogni punto va alla lista
	_margini.add_theme_constant_override(&"margin_top", int(orlo if colonna else 2.0 + (maxf(_sicuri.y, Misure.sotto_la_croce().y - _cima.custom_minimum_size.y) if pieno else 0.0)))
	_margini.add_theme_constant_override(&"margin_bottom", int(orlo if colonna else 6.0 + _sicuri.w))
	_posa_chiedi()
	testata.visible = corpo and _serve_testata()
	_nomi_schede()
	_mostra_schede()
	if _tween:
		_tween.kill()
	if colonna:
		var massimo := maxf(320.0, minf(960.0, _schermo.x * 0.65))
		var w := clampf(larghezza, 320.0, massimo)
		var cima := _sicuri.y + (58.0 if Misure.corto(_schermo) else CIMA)
		if _stretto_per_scrivere():
			cima = _sicuri.y + 8.0  # sopra la barra: finché si scrive serve tutto
		var fondo := _tastiera + _sicuri.w + (8.0 if Misure.corto(_schermo) else MARGINE)
		position = Vector2(_schermo.x - _sicuri.z - w - (8.0 if Misure.corto(_schermo) else MARGINE), cima)
		_colonna_voluta = Vector2(w, _schermo.y - cima - fondo)
		size = _colonna_voluta
		_fine_misura()
		return
	var alta := altezza_di(stato)
	if anima and not Preferenze.calmo() and _alta > 0.0 and is_inside_tree():
		_tween = create_tween()
		_tween.tween_method(_alza, _alta, alta, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		# intanto il fumetto può essere uscito dal pannello: a foglio arrivato l'altezza si rifà
		_tween.finished.connect(_fai_posto, CONNECT_DEFERRED)
	else:
		_alza(alta)


## A tutto schermo niente angoli tondi: dietro non c'è la scena e si vedrebbe il grigio
func _angoli(dritti: bool) -> void:
	remove_theme_stylebox_override(&"panel")
	var s := get_theme_stylebox(&"panel") as StileAtlante
	if dritti and s:
		var d := s.duplicate() as StileAtlante
		d.raggio = 0.0
		add_theme_stylebox_override(&"panel", d)


func _alza(h: float) -> void:
	_alta = h
	size = Vector2(_schermo.x, h)
	position = Vector2(0, _schermo.y - _tastiera - size.y)  # se le schede chiedono di più, il foglio sale invece di sbordare
	_fine_misura()


func _fine_misura() -> void:
	maniglia.position = Vector2(position.x + size.x / 2.0 - 60.0, maxf(0.0 if largo() else _sicuri.y, position.y - SPORGE))
	maniglia.size = Vector2(120, ALTO_MANIGLIA)
	maniglia.linea_y = maxf(position.y, 0.0 if largo() else _sicuri.y) - maniglia.position.y + 10.0  # la lineetta sta appena dentro il foglio
	maniglia.queue_redraw()
	bordo.position = position + Vector2(-30, 24)  # entra nel pannello di 14 punti: il suo margine, non i tasti
	bordo.size = Vector2(44, maxf(0.0, size.y - 48))
	bordo.valore = size.x
	cambiato.emit()


## Nel pannello stretto «Impostazioni» non ci sta: diventa «Opzioni». Girato il telefono restano le sole parole: con
## l'icona sopra le schede si prendevano un quinto dell'altezza
func _nomi_schede() -> void:
	for s: Array in SCHEDE:
		(_schede[s[0]] as Button).icon = null if Misure.corto(_schermo) else Pezzi.icona(StringName(s[2]))
	var largo_pannello := (clampf(larghezza, 320.0, _schermo.x * 0.65) if largo() else _schermo.x) - 40.0
	var per_scheda := largo_pannello / 4.0 / Grandezza.fattore()
	(_schede[&"impostazioni"] as Button).text = "Impostazioni" if per_scheda >= 84.0 else "Opzioni"


func _alterna() -> void:
	metti_stato(&"ridotto" if stato != &"ridotto" else &"pieno")


func _sali(passo: int) -> void:
	metti_stato(STATI[clampi(STATI.find(stato) + passo, 0, 2)])


func _apri_chat() -> void:
	if Misure.corto(_schermo):
		_chiede = not _chiede
		_applica(false)
	else:
		metti_stato(&"pieno")
	if chat and chat.visible and chat.has_method(&"apri_campo"):
		chat.call_deferred(&"apri_campo")


func chat_aperta_girato() -> bool:
	return _chiede


func chiudi_chat() -> void:
	_chiede = false
	_applica(false)
	_chiedi.grab_focus()


# --- il dito sulla testa del foglio (maniglia e schede): trascina fra le tre altezze

func _input(evento: InputEvent) -> void:
	if largo() or tolto or not is_visible_in_tree() or get_tree().has_group(&"sopra_tutto"):
		return
	var bottone := evento as InputEventMouseButton
	if bottone and bottone.button_index == MOUSE_BUTTON_LEFT:
		if bottone.pressed:
			var sopra := Vector2(0, ALTO_MANIGLIA / 2.0)
			var ultima: Control = _riga_schede if _riga_schede.visible else testata  # fin dove si afferra il foglio
			var zona := Rect2(position, Vector2(size.x, ultima.global_position.y + ultima.size.y - position.y + 4.0))
			if maniglia.get_global_rect().has_point(bottone.position):
				zona = zona.merge(Rect2(position - sopra, sopra * 2.0))
			if zona.has_point(bottone.position):
				if _tween:
					_tween.kill()
				_dito = {"giu": true, "preso": false, "y": bottone.position.y, "h": size.y, "passi": [Vector2(Time.get_ticks_msec(), bottone.position.y)]}
		elif _dito.giu:
			_dito.giu = false
			if _dito.preso:
				_molla(bottone.position.y)
			elif maniglia.get_global_rect().has_point(bottone.position):
				_alterna()
		return
	if _dito.giu and evento is InputEventMouseMotion:
		var y: float = evento.position.y
		if not _dito.preso and absf(y - _dito.y) > 6.0:
			_dito.preso = true
			propagate_notification(NOTIFICATION_SCROLL_BEGIN)
			testata.visible = true
			scorri.visible = true
		if _dito.preso:
			_alza(clampf(_dito.h + _dito.y - y, altezza_di(&"linea"), altezza_di(&"pieno")))
			var t := float(Time.get_ticks_msec())
			var passi: Array = _dito.passi
			passi.append(Vector2(t, y))
			while passi.size() > 2 and t - passi[0].x > 100.0:
				passi.pop_front()
			get_viewport().set_input_as_handled()


## Dove si ferma: con uno scatto va al punto dopo nella direzione del dito, altrimenti al più vicino
func _molla(y: float) -> void:
	var p0: Vector2 = _dito.passi[0]
	var velocita := (p0.y - y) / maxf(1.0, Time.get_ticks_msec() - p0.x)  # punti al millisecondo, positivo in su
	metti_stato(scegli_stato(size.y, velocita, [altezza_di(&"linea"), altezza_di(&"ridotto"), altezza_di(&"pieno")]))


static func scegli_stato(h: float, velocita: float, punti: Array) -> StringName:
	var k := 0
	for i in 3:
		if absf(punti[i] - h) < absf(punti[k] - h):
			k = i
	if absf(velocita) > 0.45:
		var su := velocita > 0.0
		k = 2 if su else 0
		for i: int in ([0, 1, 2] if su else [2, 1, 0]):
			if (su and punti[i] > h + 4.0) or (not su and punti[i] < h - 4.0):
				k = i
				break
	return STATI[k]
