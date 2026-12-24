class_name Fumetto
extends VBoxContainer
## Il fumetto della nonna: sopra la testa, a pagine n/N, con le lettere che compaiono, «Avanti» e «Fammi pensare».
## La nonna decide le pagine (Eventi.battuta); qui si disegnano. Non esce dallo schermo e non va sotto il pannello.
## Un discorso vale dove è stato detto: cambiato luogo non la segue, e ogni pagina ha una scadenza.
## Sui telefoni piccoli, se il fumetto intero coprirebbe viso o busto, si fa stretto: due o tre righe e «avanti».

const LETTERE := 36.0  ## al secondo, come nel gioco di prima
const SILENZIO := 7.0  ## secondi dopo cui sparisce se la nonna non parla
const LARGO_MASSIMO := 300.0
const LARGO_STRISCIA := 322.0  ## sulla striscia del telefono: più largo vuol dire più basso, ma accanto al «?» ci deve stare
const STRISCIA := 460.0  ## punti: una scena più bassa di così vuole il fumetto basso
const CORPO_MINIMO := 15  ## sulla scena bassa la frase si scrive più piccola fino a qui, pur di starci
const VISO_ALTO := 56.0  ## punti: il viso alla distanza di sempre
const CIMA_CAPO := 0.2  ## m sopra l'osso del capo (che sta all'altezza del mento): l'attaccatura dei capelli
const SOTTO_IL_MENTO := 0.02  ## m
const FERMA := 22.0  ## punti: la testa che dondola meno di così non sposta il fumetto
const AVANTI_STRETTO := 48.0  ## punti che nel fumetto stretto vanno al tasto «avanti» e al suo spazio
const ARIA_IN_CIMA := 4.0  ## dei 6 punti lasciati sotto la barra, quanti ne può prendere il fumetto stretto
const SEGNO_IA := "Risposta scritta dall'IA"  ## la stessa etichetta della chat (ui/chat)

var _carta: PanelContainer
var _corpo: BoxContainer
var _cima: HBoxContainer
var _piede: HBoxContainer
var _ia: PanelContainer
var _ancora := Vector2.INF  ## la testa su cui è appoggiato
var _nome: Label
var _pagina: Label
var _testo: Label
var _avanti: Button
var _coda: Coda

var _lettere := 0.0
var _scrive := false
var _pensa := false
var _muto := 0.0  ## da quanto non parla
var _intero := ""  ## la pagina come l'ha detta la nonna
var _stretto := false  ## non c'è posto intorno a viso e busto: poche righe e «avanti»
var _pezzi := PackedStringArray()  ## stretto, la pagina si legge a bocconi
var _pezzo := 0
var _sosta := 0.0  ## secondi prima del boccone dopo
var _luogo_detto: StringName  ## dove stava (o andava) la nonna quando ha cominciato il discorso
var _scade := 0  ## ms dell'orologio vero: la pagina se ne va anche se la nonna non la chiude
var _limiti := Rect2(0, 0, 390, 400)
var _dentro := false  ## sta dentro il foglio a schermo pieno
var _punti := 0.0
## Ciò che sta sulla scena e non va coperto (il «?», la scritta breve in alto)
var ingombri: Array[Rect2] = []


func _init() -> void:
	add_theme_constant_override(&"separation", -1)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_carta = PanelContainer.new()
	_carta.theme_type_variation = &"Fumetto"
	_carta.mouse_filter = Control.MOUSE_FILTER_STOP  # il tocco sul fumetto non arriva alla nonna che sta dietro
	_carta.mouse_force_pass_scroll_events = false
	_carta.gui_input.connect(_tocco)
	add_child(_carta)
	var c := VBoxContainer.new()
	c.add_theme_constant_override(&"separation", 0)
	_carta.add_child(c)
	_cima = HBoxContainer.new()
	c.add_child(_cima)
	_nome = Pezzi.testo("Nonna Ninetta", &"Sopra")
	_nome.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_cima.add_child(_nome)
	_ia = Pezzi.etichetta("Risposta dell'IA")  # una risposta dell'IA è sempre segnata
	_ia.visible = false
	_cima.add_child(_ia)
	_corpo = BoxContainer.new()  # in colonna; in riga quando la frase è corta
	_corpo.vertical = true
	_corpo.add_theme_constant_override(&"separation", 0)
	c.add_child(_corpo)
	_testo = Pezzi.testo("", &"Mano")
	_testo.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING  # le righe non si muovono mentre scrive
	_corpo.add_child(_testo)
	_piede = HBoxContainer.new()
	_corpo.add_child(_piede)
	_pagina = Pezzi.testo("", &"Piccolo")
	_pagina.autowrap_mode = TextServer.AUTOWRAP_OFF
	_pagina.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_piede.add_child(_pagina)
	_avanti = Pezzi.bottone("Avanti", avanti, &"Link", &"avanti")
	_avanti.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_avanti.accessibility_name = "Avanti: la nonna continua a parlare"
	_piede.add_child(_avanti)
	_coda = Coda.new()
	add_child(_coda)
	visible = false
	set_process(false)


func _ready() -> void:
	Eventi.battuta.connect(_battuta)
	Eventi.discorso.connect(func(testo: String) -> void: _ia.visible = dall_ia(testo))
	Eventi.pensa.connect(_pensiero)
	Eventi.discorso_finito.connect(func() -> void: _muto = 0.0)


## Cambiata la grandezza del testo col fumetto aperto, le misure si rifanno: sennò la frase «su una riga» coi
## caratteri nuovi allarga il pannello oltre lo schermo
func _notification(che: int) -> void:
	if che == NOTIFICATION_THEME_CHANGED and is_node_ready() and visible:
		_misura.call_deferred()


## La nonna avvisa che quello che dice è una risposta dell'IA (Nonna.di con ia)
func segna_ia(si: bool) -> void:
	_ia.visible = si
	if visible:
		_misura()


func attivo() -> bool:
	return visible


func testo_intero() -> String:
	return _intero


## In cucina la nota del passo è già scritta nel pannello aperto: la nonna la dice a voce, senza ripeterla qui
static func gia_scritta(testo: String) -> bool:
	var ui: Variant = Gioco.interfaccia
	if ui == null or ui.vista() != &"cucina" or ui.pannello.stato == &"linea":
		return false
	var passi: Array = Ricettario.ricetta(Ricettario.aperta).get("passi", [])
	var i := Ricettario.passo_corrente
	if i < 0 or i >= passi.size() or testo.strip_edges() == "":
		return false
	return _piano(str(passi[i].get("nota", ""))).contains(_piano(testo))


## Con gli spazi e gli a capo di chi l'ha scritta la frase della nonna (che li stringe) non si riconoscerebbe
static func _piano(testo: String) -> String:
	return " ".join(testo.replace("\n", " ").replace("\t", " ").split(" ", false))


func _battuta(testo: String, indice: int, totale: int) -> void:
	if indice <= 1:
		_luogo_detto = _meta()
		_stretto = false  # un discorso nuovo ricomincia dal fumetto intero
	# in cucina è già scritta, l'invito ha la precedenza, o è il resto di un discorso fatto altrove
	if gia_scritta(testo) or (is_inside_tree() and get_tree().has_group(&"invito_voce")) or _meta() != _luogo_detto:
		nascondi()
		return
	_pensa = false
	# il tempo per scriverla e leggerla, più il silenzio: sull'orologio vero, perché quello del gioco rallenta
	# insieme ai fotogrammi e il saluto restava lì per minuti
	_scade = Time.get_ticks_msec() + int((testo.length() / LETTERE + 1.3 + testo.length() * 0.04 + SILENZIO) * 1000.0)
	_nuova_pagina(testo)
	_pagina.text = "%d/%d" % [indice, totale] if totale > 1 else ""  # la nonna conta le pagine da 1
	_lettere = testo.length() if Preferenze.calmo() else 0.0
	_scrive = not Preferenze.calmo()
	_testo.visible_characters = -1 if Preferenze.calmo() else 0
	_avanti.visible = true
	_mostra()
	Ponte.annuncia(testo)  # al lettore di schermo la frase intera, non le lettere


## La chat scrive la risposta con la sua etichetta e poi la fa dire alla nonna: qui la si riconosce
func dall_ia(testo: String) -> bool:
	var ui: Variant = Gioco.interfaccia
	if ui == null or ui.pannello.chat == null:
		return false
	for l: Label in (ui.pannello.chat as Control).find_children("*", "Label", true, false):
		if l.text != testo:
			continue
		for altra: Label in l.get_parent().find_children("*", "Label", true, false):
			if altra.text == SEGNO_IA:
				return true
	return false


func _pensiero(testo: String) -> void:
	_ia.visible = false
	_pensa = true
	_scrive = false
	_nuova_pagina(testo)
	_testo.visible_characters = -1
	_pagina.text = ""
	_avanti.visible = false
	_mostra()
	Ponte.annuncia(testo)


func _nuova_pagina(testo: String) -> void:
	_intero = testo
	_testo.text = testo
	_pezzi = PackedStringArray()
	_pezzo = 0
	_sosta = 0.0


func _mostra() -> void:
	_muto = 0.0
	var era := visible
	visible = true
	set_process(true)
	_misura()
	if not era:
		_ancora = Vector2.INF
		_posa(1.0)
		modulate.a = 1.0
		scale = Vector2.ONE
		if not Preferenze.calmo():
			modulate.a = 0.0
			scale = Vector2(0.92, 0.92)
			pivot_offset = Vector2(_coda.punta, size.y)  # sboccia dalla punta
			var t := create_tween().set_parallel()
			t.tween_property(self, ^"modulate:a", 1.0, 0.16)
			t.tween_property(self, ^"scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func nascondi() -> void:
	visible = false
	set_process(false)


## Dove la nonna sta andando (o sta). Con le mani occupate la meta aspetta da parte, e ciò che dice intanto vale
## già per quella: sennò partendo la frase sparirebbe
static func _meta() -> StringName:
	if Gioco.nonna == null:
		return &""
	var cammino: Variant = Gioco.nonna.get(&"_cammino")
	if cammino is Object:
		for attesa: StringName in [&"voluto", &"_salto_dopo"]:
			var v: Variant = (cammino as Object).get(attesa)
			if v is Dictionary and v.has("luogo"):
				return StringName(v.luogo)
	return Gioco.nonna.luogo


## «Avanti»: prima finisce la riga, poi la nonna passa alla pagina dopo
func avanti() -> void:
	if _pensa:
		return
	if _stretto and _pezzo < _pezzi.size() - 1:  # prima si finisce di leggere la pagina
		if _scrive:
			_scrive = false
			_testo.visible_characters = -1
			_metti_sosta()
		else:
			_boccone(_pezzo + 1)
		return
	var scriveva := _scrive
	if scriveva:
		_scrive = false
		_testo.visible_characters = -1
	if Gioco.nonna:
		Gioco.nonna.salta_battuta()
	if not scriveva and (Gioco.nonna == null or not Gioco.nonna.sta_parlando()) and not _scrive and not _pensa:
		nascondi()


func _tocco(evento: InputEvent) -> void:
	if evento is InputEventMouseButton and evento.button_index == MOUSE_BUTTON_LEFT and not evento.pressed:
		avanti()


## Lo spazio dove può stare sulla scena
func limiti(rettangolo: Rect2) -> void:
	_limiti = rettangolo
	if visible and gia_scritta(_intero):  # il foglio si è aperto adesso: la nota si legge lì
		nascondi()
		return
	if visible and not _dentro:
		_misura()


## A foglio pieno il fumetto entra nel pannello
func metti_dentro(si: bool, posto: Control, scena: Control) -> void:
	if si == _dentro:
		return
	_dentro = si
	_stretto = false
	if not _pezzi.is_empty():  # la pagina torna tutta intera, già scritta
		_nuova_pagina(_intero)
		_scrive = false
		_testo.visible_characters = -1
	reparent(posto if si else scena, false)
	_coda.visible = not si
	_nome.visible = not si  # nel foglio lo spazio è prezioso: parla già da sola
	_carta.theme_type_variation = &"FumettoDentro" if si else &"Fumetto"
	scale = Vector2.ONE
	if not si:
		size_flags_horizontal = Control.SIZE_FILL
	if visible:
		_misura()


## Frase corta: tutto su una riga, grande quanto serve. Frase lunga: in colonna, largo al più LARGO_MASSIMO
func _misura() -> void:
	_testo.remove_theme_font_size_override(&"font_size")
	_carta.theme_type_variation = &"FumettoDentro" if _dentro else (&"FumettoStretto" if _stretto else &"Fumetto")
	if _stretto:
		_misura_stretta()
		return
	var f := _testo.get_theme_font(&"font")
	var una := f.get_string_size(_testo.text, HORIZONTAL_ALIGNMENT_LEFT, -1, _testo.get_theme_font_size(&"font_size")).x
	var basso := not _dentro and _limiti.size.y < STRISCIA
	var largo := _limiti.size.x
	if basso and Grandezza.fattore() > 1.0 and not ingombri.is_empty() and ingombri[0].end.x < _limiti.get_center().x:
		largo = _limiti.end.x - ingombri[0].end.x - 2.0  # accanto al «?»: più largo, lo coprirebbe
	var massimo := clampf(largo, 160.0, (LARGO_STRISCIA if basso else LARGO_MASSIMO) * Grandezza.fattore())
	var conta := 34.0 if _pagina.text != "" else 0.0
	# nel foglio comanda lo schermo, non la larghezza del foglio stesso: se si è già allargato, resterebbe largo
	var in_riga := una + conta + 90.0 <= (_limiti.size.x - 24.0 if _dentro else massimo)
	# nel foglio e sulla striscia «Avanti» sta di fianco al testo, per non rubare righe
	var stretto := in_riga or _dentro or basso
	# sulla striscia «Risposta dell'IA» e il nome non stanno di fianco: il nome andava su tre righe
	_nome.visible = not _dentro and not (basso and _ia.visible)
	_conta_pagine(basso and not in_riga)
	_corpo.vertical = not stretto
	_corpo.add_theme_constant_override(&"separation", 10 if stretto else 0)
	_testo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_testo.autowrap_mode = TextServer.AUTOWRAP_OFF if in_riga else TextServer.AUTOWRAP_WORD_SMART
	_testo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_avanti.text = "" if stretto else "Avanti"
	_avanti.custom_minimum_size = Vector2(44, 44)
	_avanti.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_piede.alignment = BoxContainer.ALIGNMENT_BEGIN if stretto else BoxContainer.ALIGNMENT_END
	_pagina.visible = _pagina.text != ""
	if _dentro:
		_carta.custom_minimum_size.x = 0
		custom_minimum_size.x = 0
		return
	var w := massimo if not in_riga else 0.0
	_carta.custom_minimum_size.x = w
	custom_minimum_size.x = w
	size = Vector2(w, 0)


## Poco posto intorno alla nonna: senza nome, numero né punta, di fianco al «?», alto quanto il posto sopra il viso
## (due o tre righe). La pagina che non ci sta si legge a bocconi
func _misura_stretta() -> void:
	var corpo := mini(_testo.get_theme_font_size(&"font_size"), roundi(CORPO_MINIMO * Grandezza.fattore()))
	_testo.add_theme_font_size_override(&"font_size", corpo)
	_nome.visible = false
	_pagina.visible = false
	_coda.visible = false
	_corpo.vertical = false
	_corpo.add_theme_constant_override(&"separation", 4)
	_testo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_testo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_testo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_avanti.text = ""
	_avanti.custom_minimum_size = Vector2(44, 44)
	_piede.alignment = BoxContainer.ALIGNMENT_BEGIN
	var sinistra := _limiti.position.x
	if not ingombri.is_empty() and ingombri[0].end.x < _limiti.get_center().x:
		sinistra = ingombri[0].end.x + 2.0
	var w := clampf(_limiti.end.x - sinistra, 160.0, LARGO_STRISCIA * Grandezza.fattore())
	var f := _testo.get_theme_font(&"font")
	var riga := maxf(1.0, f.get_height(corpo) + _testo.get_theme_constant(&"line_spacing"))
	var cima := _volto().x
	var righe := clampi(int((cima - _limiti.position.y) / riga), 2, 3) if is_finite(cima) else 3
	var margini := _carta.get_theme_stylebox(&"panel").get_minimum_size().x
	_pezzi = spezza(_intero, f, corpo, w - margini - AVANTI_STRETTO, righe)
	_pezzo = mini(_pezzo, _pezzi.size() - 1)
	if _pezzo >= _pezzi.size() - 1:
		_sosta = 0.0  # con più spazio i bocconi diminuiscono: dopo questo non c'è più niente da aspettare
	_testo.text = _pezzi[_pezzo]
	_carta.custom_minimum_size.x = w
	custom_minimum_size.x = w
	size = Vector2(w, 0)


## La pagina a bocconi di al più «righe» righe larghe «largo»: si va a capo solo fra le parole
static func spezza(testo: String, font: Font, corpo: int, largo: float, righe: int) -> PackedStringArray:
	var out := PackedStringArray()
	var boccone := ""
	var massimo := font.get_height(corpo) * (righe + 0.5)
	for parola in testo.split(" ", false):
		var prova := parola if boccone == "" else boccone + " " + parola
		if boccone != "" and font.get_multiline_string_size(prova, HORIZONTAL_ALIGNMENT_LEFT, largo, corpo).y > massimo:
			out.append(boccone)
			boccone = parola
		else:
			boccone = prova
	out.append(boccone)
	return out


## Scritto un boccone, dopo il tempo di leggerlo viene il seguente
func _metti_sosta() -> void:
	var segue := _stretto and _pezzo < _pezzi.size() - 1
	_sosta = 0.6 + _testo.text.length() * 0.03 if segue else 0.0


func _boccone(quale: int) -> void:
	_pezzo = quale
	_testo.text = _pezzi[quale]
	_lettere = 0.0
	_scrive = not Preferenze.calmo()
	_testo.visible_characters = 0 if _scrive else -1
	if not _scrive:
		_metti_sosta()


## Il numero di pagina: di solito accanto ad «Avanti», sulla striscia in cima per lasciare la riga al testo
func _conta_pagine(in_cima: bool) -> void:
	var posto: HBoxContainer = _cima if in_cima else _piede
	if _pagina.get_parent() == posto:
		return
	_pagina.reparent(posto, false)
	if not in_cima:
		posto.move_child(_pagina, 0)
	_pagina.size_flags_horizontal = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END if in_cima else Control.SIZE_FILL


## Col primo piano su un animale il fumetto si fa da parte: l'animale riempie la parte libera. Il discorso va avanti
func _scansa_animale() -> bool:
	var via := not _dentro and Gioco.camera != null and Gioco.camera.guarda_animale()
	_carta.visible = not via
	if via:
		_coda.visible = false
		_ancora = Vector2.INF
	return via


func _posa(peso: float) -> void:
	if _scansa_animale() or _dentro:
		return
	var minimo := get_combined_minimum_size()
	var w := maxf(custom_minimum_size.x, minimo.x)
	var h := minimo.y
	# più alto della scena (testo grande, telefono piccolo): finirebbe sul pannello. Un corpo in meno per fotogramma
	var corpo := _testo.get_theme_font_size(&"font_size")
	if h > _limiti.size.y and corpo > CORPO_MINIMO:
		_testo.add_theme_font_size_override(&"font_size", corpo - 1)
	size = Vector2(w, h)
	var testa := Gioco.camera.punto_fumetto() if Gioco.camera and Gioco.camera.is_inside_tree() else Vector2.INF
	var vista := testa.is_finite() and testa.x > _limiti.position.x and testa.x < _limiti.end.x and testa.y > _limiti.position.y and testa.y < _limiti.end.y
	if not vista:
		_ancora = Vector2.INF
	elif not _ancora.is_finite() or _ancora.distance_to(testa) > FERMA:
		_ancora = testa
	var volto := _volto()
	if _ancora.is_finite() and volto.x > -INF and volto.x < _ancora.y - 2.0:
		_ancora.y = volto.x  # si è tirata su: il punto fermo di prima adesso le starebbe sulla fronte
	var lavoro := _mani()
	var busto := persona(_ancora, volto.x, volto.y) if _ancora.is_finite() else Rect2()
	if _stretto and busto.has_area():  # stretto, c'è modo di scansare anche il busto
		lavoro = busto.merge(lavoro) if lavoro.has_area() else busto
	# stretto, anche i pochi punti d'aria sotto la barra in alto servono a stare sopra il viso
	var dove := _limiti.grow_individual(0, ARIA_IN_CIMA, 0, 0) if _stretto else _limiti
	var meta := posizione(dove, Vector2(w, h), _ancora, lavoro, ingombri, volto.x, volto.y)
	# sulla scena bassa di un telefono piccolo il fumetto intero finisce sul viso, sul busto o sulle mani: si stringe
	if not _stretto and _limiti.size.y < STRISCIA and busto.has_area():
		var r := Rect2(meta, Vector2(w, h))
		if r.intersects(busto) or r.intersects(lavoro):
			_stretto = true
			_misura()
			if not _scrive:
				_metti_sosta()
			_posa(1.0)
			return
	# segue la testa con morbidezza; i salti grandi vanno subito
	if peso < 1.0 and position.distance_to(meta) < 160.0 and not Preferenze.calmo():
		meta = position.lerp(meta, peso * 0.5)
	position = meta
	_coda.visible = not _stretto and vista and meta.y + h <= _ancora.y + 2.0
	_coda.punta = clampf(_ancora.x - meta.x, 24.0, maxf(24.0, w - 24.0)) if vista else w / 2.0
	_coda.queue_redraw()


## Il viso, sotto il punto dove si appoggia la punta del fumetto; «cima» è dove cominciano davvero i capelli e «alto»
## quanto è grande, se si sa. Mai più piccolo di 52×56 punti
static func viso(testa: Vector2, cima: float = -INF, alto: float = VISO_ALTO) -> Rect2:
	var a := maxf(VISO_ALTO, alto)
	var l := a * 52.0 / VISO_ALTO
	return Rect2(testa.x - l / 2.0, cima if is_finite(cima) else testa.y + 6.0, l, a)


## Viso e busto insieme, dai capelli a poco sotto il petto: il fumetto intero non ci deve stare sopra
static func persona(testa: Vector2, cima: float = -INF, alto: float = VISO_ALTO) -> Rect2:
	var a := maxf(24.0, alto)
	return Rect2(testa.x - a * 0.6, cima if is_finite(cima) else testa.y, a * 1.2, a * 2.6)


## Dove comincia il viso sullo schermo e quanto è alto: guardandola da vicino il punto del fumetto sta ben più su dei
## capelli, e il viso è molto più grande
func _volto() -> Vector2:
	var cam := Gioco.camera
	var ignoto := Vector2(-INF, VISO_ALTO)
	if Gioco.nonna == null or cam == null or not cam.is_inside_tree():
		return ignoto
	# «testa()» è l'osso del capo, all'altezza del mento: i capelli arrivano 23 cm più su (col riquadro di prima la
	# fronte e gli occhi restavano scoperti al fumetto)
	var su := Gioco.nonna.testa() + Vector3(0, CIMA_CAPO, 0)
	var giu := Gioco.nonna.testa() - Vector3(0, SOTTO_IL_MENTO, 0)
	if cam.is_position_behind(su) or cam.is_position_behind(giu):
		return ignoto
	var cima := cam.unproject_position(su).y
	return Vector2(cima, cam.unproject_position(giu).y - cima)


## Dove stanno le mani sullo schermo: la destra e il suo specchio rispetto alla testa (nei gesti lavorano davanti)
func _mani() -> Rect2:
	var cam := Gioco.camera
	if Gioco.nonna == null or cam == null or not cam.is_inside_tree() or not _ancora.is_finite():
		return Rect2()
	var p := Gioco.nonna.mano_destra()
	if cam.is_position_behind(p):
		return Rect2()
	return zona_mani(cam.unproject_position(p), _ancora.x, _ancora.y)


## Da lontano la nonna è piccola e il margine salirebbe oltre la testa, togliendo il posto più bello al fumetto:
## la zona comincia al più dal viso
static func zona_mani(mano: Vector2, asse: float, testa_y: float = -INF) -> Rect2:
	var r := Rect2(mano, Vector2.ZERO).expand(Vector2(2.0 * asse - mano.x, mano.y)).grow(28.0)
	var cima := maxf(r.position.y, testa_y + 6.0)
	return Rect2(r.position.x, cima, r.size.x, maxf(0.0, r.end.y - cima))


## Sopra la testa se ci sta; se coprirebbe il viso o le mani, di lato o in basso; senza testa in basso.
## Sempre dentro i limiti. `occupati`: prima ciò che resta (il «?»), poi ciò che passa (la scritta breve)
static func posizione(limiti_scena: Rect2, misura: Vector2, testa: Vector2, mani: Rect2 = Rect2(), occupati: Array[Rect2] = [], fronte: float = -INF, alto: float = VISO_ALTO) -> Vector2:
	var massimo := Vector2(maxf(limiti_scena.position.x, limiti_scena.end.x - misura.x), maxf(limiti_scena.position.y, limiti_scena.end.y - misura.y))
	var basso := Vector2(limiti_scena.get_center().x - misura.x / 2.0, limiti_scena.end.y - misura.y)
	if not testa.is_finite():
		var p := basso
		for o in occupati:  # la scritta breve in fondo: ci si mette sopra
			if Rect2(p, misura).intersects(o):
				p.y = o.position.y - misura.y - 4.0
		p = p.clamp(limiti_scena.position, massimo)
		if not occupati.is_empty() and Rect2(p, misura).intersects(occupati[0]):  # ciò che resta non si copre
			p.y = minf(occupati[0].end.y, massimo.y)
		return p.round()
	var sopra := Vector2(testa.x - misura.x / 2.0, testa.y - misura.y - 4.0).clamp(limiti_scena.position, massimo)
	var faccia := viso(testa, fronte, alto)
	var scelte: Array[Vector2] = [sopra]
	# sopra la testa ma scostato da ciò che sta in un angolo (il «?»), finché la punta ci arriva
	for o in occupati:
		if Rect2(sopra, misura).intersects(o):
			for x: float in [o.end.x + 2.0, o.position.x - misura.x - 2.0]:
				if x >= limiti_scena.position.x and x <= massimo.x and testa.x > x + 24.0 and testa.x < x + misura.x - 24.0:
					scelte.append(Vector2(x, sopra.y))
	for x: float in [faccia.end.x + 6.0, faccia.position.x - 6.0 - misura.x]:
		scelte.append(Vector2(x, testa.y - misura.y * 0.5).clamp(limiti_scena.position, massimo))
	scelte.append(basso.clamp(limiti_scena.position, massimo))
	# in cima e agli angoli: quando sopra la testa non c'è posto e in basso ci sono le mani
	for x: float in [sopra.x, limiti_scena.position.x, massimo.x]:
		scelte.append(Vector2(x, limiti_scena.position.y))
	# quando niente è libero del tutto si rinuncia prima alle mani, poi alla scritta, poi al «?»; il viso mai
	var rinunce: Array = [[mani] + occupati, occupati, occupati.slice(0, 1), []]
	for da_evitare: Array in rinunce:
		for p in scelte:
			var r := Rect2(p, misura)
			if not r.intersects(faccia) and not da_evitare.any(func(o: Rect2) -> bool: return o.has_area() and r.intersects(o)):
				return p.round()
	# non c'è un posto libero: prima si salva il viso vero (dai capelli al mento), poi il «?» e la scritta, poi il
	# margine sotto il mento. Il riquadro largo da solo faceva preferire la fronte al collo
	var vero := Rect2(faccia.position, Vector2(faccia.size.x, minf(faccia.size.y, alto)))
	var costo := func(p: Vector2) -> Vector3:
		var r := Rect2(p, misura)
		var sopra_altro := 0.0
		for o in occupati:
			sopra_altro += r.intersection(o).get_area()
		return Vector3(r.intersection(vero).get_area(), sopra_altro, r.intersection(faccia).get_area())
	var meglio := sopra
	for p in scelte:
		if costo.call(p) < costo.call(meglio):
			meglio = p
	return meglio.round()


func _process(delta: float) -> void:
	if not _pensa and (_meta() != _luogo_detto or (not _dentro and not _avanti.has_focus() and Time.get_ticks_msec() > _scade)):
		nascondi()
		return
	if _scrive:
		_lettere += delta * LETTERE
		_testo.visible_characters = int(_lettere)
		if _lettere >= _testo.text.length():
			_scrive = false
			_testo.visible_characters = -1
			_metti_sosta()
	elif _pensa:
		_punti += delta
		_testo.visible_characters = -1
		_nome.text = "Nonna Ninetta " + ".".repeat(1 + int(_punti * 3.0) % 3)
	else:
		_nome.text = "Nonna Ninetta"
		if _sosta > 0.0:
			_sosta -= delta
			if _sosta <= 0.0:
				_boccone(_pezzo + 1)
		var parla := Gioco.nonna != null and Gioco.nonna.sta_parlando()
		_muto = 0.0 if parla or _sosta > 0.0 or _avanti.has_focus() else _muto + delta
		if _muto > SILENZIO and not _dentro:
			nascondi()
			return
	_posa(minf(1.0, delta * 14.0))


## La punta verso la testa
class Coda extends Control:
	var punta := 60.0

	func _init() -> void:
		custom_minimum_size = Vector2(0, 11)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		Atlante.punta(get_canvas_item(), Vector2(punta, 0), Color("fffaec"), Color("e0cc9a"))
