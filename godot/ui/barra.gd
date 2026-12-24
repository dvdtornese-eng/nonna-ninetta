class_name Barra
extends Control
## La barra in alto, su una riga anche a 320 punti: torna a tornil, ora e fase (tocco: passa il tempo),
## stagione e tempo (se c'è posto), Solo nonna / Ricette, Dove va la nonna, audio, schermo intero (dove si può).
## Tutto su una riga, «?» (come si gioca) compreso: se manca il posto si stringe, e solo a 320 punti il «?» va sotto.

signal solo_nonna_chiesto()
signal audio_chiesto()
signal aiuto_chiesto()

const LARGO_VENTO := 600.0  ## da qui il vento è scritto accanto all'ora, come nel gioco di prima
const BRANO_MINIMO := 110.0  ## con meno posto il titolo sarebbe illeggibile: lo dice una scritta breve
const SALE := 40.0  ## punti di cui la barra sale uscendo di scena
const ICONE_FASE := {&"alba": &"alba", &"giorno": &"sole", &"tramonto": &"tramonto", &"notte": &"luna"}
const ICONE_TEMPO := {&"sereno": &"sole", &"nuvoloso": &"nuvola", &"pioggia": &"pioggia"}

var casa: Button
var ora: Button
var meteo: Button
var nonna: Button
var luoghi: Button
var audio: Button
var schermo: Button
var aiuto: Button

var _riga: HBoxContainer
var _schermo := Vector2(390, 844)
var _sicuri := Vector4.ZERO
var _chiuso := false
var _orologio := 0.0
var _brano := ""  ## l'ultimo brano visto: si annuncia solo quando cambia
var tolta := false  ## fuori scena: si cucina con le mani (interfaccia.gd)
var _via: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_riga = HBoxContainer.new()
	_riga.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_riga)
	casa = _pillola(&"indietro", "Torna a tornil", _torna_al_sito)
	casa.visible = OS.has_feature("web") and not Rete.pubblico()
	ora = _pillola(&"sole", "Fai passare il tempo", func() -> void: Ambiente.avanza_fase())
	meteo = _pillola(&"sole", "Il tempo della masseria", func() -> void:
		Eventi.avviso.emit("Il tempo della masseria è inventato dal gioco: non è il meteo vero."))
	var molla := Control.new()
	molla.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	molla.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_riga.add_child(molla)
	aiuto = _pillola(&"aiuto", "Come si gioca (?)", func() -> void: aiuto_chiesto.emit())
	nonna = _pillola(&"occhio", "Solo nonna: chiudi il pannello e guarda la nonna", func() -> void: solo_nonna_chiesto.emit())
	luoghi = _pillola(&"luoghi", "Dove va la nonna", _menu)
	audio = _pillola(&"suono", "Suoni e voce", func() -> void: audio_chiesto.emit())
	schermo = _pillola(&"espandi", "Schermo intero (F)", func() -> void: Ponte.schermo_intero())
	Eventi.fase_cambiata.connect(func(_f: StringName) -> void: aggiorna())
	Eventi.ambiente_cambiato.connect(aggiorna)
	Eventi.mondo_pronto.connect(aggiorna)
	Suoni.cambiati.connect(aggiorna)


func _pillola(icona: StringName, nome: String, azione: Callable) -> Button:
	var b := Pezzi.bottone("", azione, &"Barra", icona)
	b.accessibility_name = nome
	b.tooltip_text = nome
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	b.mouse_force_pass_scroll_events = false  # la rotella sulla barra non deve ingrandire la scena
	_riga.add_child(b)
	return b


func disponi(dimensioni: Vector2, sicuri: Vector4, pannello_chiuso: bool) -> void:
	_schermo = dimensioni
	_sicuri = sicuri
	_chiuso = pannello_chiuso
	aggiorna()


static func si_puo_intero() -> bool:
	return Ponte.si_puo_intero()


## Nel browser lo schermo intero è della pagina intera, non della tela: Godot non lo sa, si chiede al documento
static func a_tutto_schermo() -> bool:
	if not OS.has_feature("web"):
		return DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	var d := JavaScriptBridge.get_interface("document")
	return d != null and (d.fullscreenElement != null or d.webkitFullscreenElement != null)


## Ciò che sporge sotto la riga (il «?» sul telefono): il fumetto gli gira intorno
func ingombro() -> Rect2:
	return aiuto.get_rect() if aiuto and aiuto.get_parent() == self and not tolta else Rect2()


## Quanto è alta (serve a fumetto, avvisi e inquadratura); fuori scena resta solo il margine
func fondo() -> float:
	return _sicuri.y + 8.0 + (0.0 if tolta else 44.0)


## Esce di scena verso l'alto (e torna), con una dissolvenza
func togli(si: bool) -> void:
	if si == tolta:
		return
	tolta = si
	if _via:
		_via.kill()
	if not si:
		visible = true
	if Preferenze.calmo() or not is_inside_tree():
		modulate.a = 1.0
		position.y = 0.0
		visible = not si
		return
	_via = create_tween().set_parallel()
	_via.tween_property(self, ^"modulate:a", 0.0 if si else 1.0, 0.18)
	_via.tween_property(self, ^"position:y", -SALE if si else 0.0, 0.2).set_trans(Tween.TRANS_CUBIC) \
		.set_ease(Tween.EASE_IN if si else Tween.EASE_OUT)
	if si:
		_via.chain().tween_callback(hide)


func aggiorna() -> void:
	if not is_node_ready():
		return
	var largo := Misure.largo(_schermo)
	var stretto := _schermo.x < 370.0
	var variante := &"BarraStretta" if stretto else &"Barra"
	for b: Button in [casa, ora, meteo, aiuto, nonna, luoghi, audio, schermo]:
		b.theme_type_variation = variante
	_riga.add_theme_constant_override(&"separation", 4 if _schermo.x < 420.0 else 8)
	var ora_testo := Ambiente.ora_scritta()
	var fase: String = Ambiente.NOMI_FASE[Ambiente.fase]
	ora.icon = Pezzi.icona(ICONE_FASE[Ambiente.fase])
	var fase_e_ora := "%s · %s" % [fase, ora_testo]
	ora.text = "%s · %s" % [fase_e_ora, Ambiente.vento_nome] if _schermo.x >= LARGO_VENTO else (fase_e_ora if _schermo.x >= (440.0 if casa.visible else 390.0) else ora_testo)
	var descrizione := "%s, %s. Fai passare il tempo. %s, %s." % [fase, ora_testo, Calendario.NOMI_STAGIONE[String(Ambiente.stagione)], Ambiente.tempo]
	ora.accessibility_name = descrizione
	ora.tooltip_text = descrizione
	# il tempo: scritto nel largo, sola icona dove c'è un po' di posto, assente nel telefono stretto
	meteo.visible = _schermo.x >= 430.0
	meteo.icon = Pezzi.icona(ICONE_TEMPO.get(Ambiente.tempo, &"sole"))
	meteo.text = "%s · %s" % [Calendario.NOMI_STAGIONE[String(Ambiente.stagione)], Ambiente.tempo] if _schermo.x >= 1000.0 else ""
	meteo.accessibility_name = "%s, %s" % [Calendario.NOMI_STAGIONE[String(Ambiente.stagione)], Ambiente.tempo]
	nonna.icon = Pezzi.icona(&"libro" if _chiuso else &"occhio")
	var nome_nonna := "Apri ricette" if _chiuso else "Solo nonna"
	nonna.text = nome_nonna if largo and _schermo.x >= 900.0 else ""
	nonna.accessibility_name = nome_nonna
	nonna.tooltip_text = nome_nonna
	luoghi.visible = not Luoghi.disponibili().is_empty()
	var accesi := 0
	for k: String in Suoni.canali:
		if k != "effetti" and Suoni.canali[k].on:
			accesi += 1
	audio.icon = Pezzi.icona(&"suono" if accesi > 0 or Suoni.canali.effetti.on else &"muto")
	audio.text = ("Suoni" if accesi > 0 else "Silenzio") if _schermo.x >= 900.0 else ""
	var immersa := Ponte.immersa()
	schermo.visible = si_puo_intero() and not immersa  # al suo posto c'è la ✕ del sito
	var intero := a_tutto_schermo()
	schermo.icon = Pezzi.icona(&"riduci" if intero else &"espandi")
	for b: Button in [casa, ora, meteo, aiuto, nonna, luoghi, audio, schermo]:
		b.custom_minimum_size.x = 44.0
		# l'icona sta al centro solo quando è da sola, sennò copre la scritta
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER if b.text == "" else HORIZONTAL_ALIGNMENT_LEFT
	var posto := _schermo.x - 16.0 - _sicuri.x - _sicuri.z - (44.0 + _riga.get_theme_constant(&"separation") if immersa else 0.0)
	# con la tacca di lato o una riga piena il vento lascia il posto: l'ultimo tasto non deve uscire
	if _schermo.x >= LARGO_VENTO and _occupato() > posto:
		ora.text = fase_e_ora
	_scrivi_brano(posto - _fuori_riga())
	if _occupato() + _fuori_riga() > posto:  # sul telefono con tutti i tasti: resta l'ora, senza il disegnino
		ora.icon = null
		ora.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if _occupato() + _fuori_riga() > posto:
		_riga.add_theme_constant_override(&"separation", 2)
	_posto_aiuto(largo or _occupato() + _fuori_riga() <= posto)
	_riga.position = Vector2(8.0 + _sicuri.x, 8.0 + _sicuri.y)
	_riga.size = Vector2(posto, 44.0)
	if aiuto.get_parent() == self:
		aiuto.position = Vector2(8.0 + _sicuri.x, fondo() + 8.0)
		aiuto.size = Vector2(44, 44)


## Quanto è larga la riga con ciò che ha dentro adesso
func _occupato() -> float:
	var somma := 0.0
	var quanti := 0
	for c: Control in _riga.get_children():
		if c.visible:
			somma += c.get_combined_minimum_size().x
			quanti += 1
	return somma + maxi(0, quanti - 1) * _riga.get_theme_constant(&"separation")


## Quanto chiederebbe in più il «?» se adesso sta sotto la riga
func _fuori_riga() -> float:
	return 0.0 if aiuto.get_parent() == _riga else 44.0 + _riga.get_theme_constant(&"separation")


## Il tasto dei suoni dice il brano che suona (tagliato se serve); dove non ci sta lo dice una scritta breve
func _scrivi_brano(posto: float) -> void:
	var t := Suoni.traccia() if Suoni.canali.musica.on else {}
	var nome := str(t.get("nome", ""))
	var detto := "Suoni e voce" if nome == "" else "Suoni e voce. Ora suona %s, di %s" % [nome, t.autore]
	audio.accessibility_name = detto
	audio.tooltip_text = detto
	audio.clip_text = false
	audio.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	var nuovo := nome != _brano
	_brano = nome
	if nome == "":
		return
	var prima := audio.text
	var libero := posto - _occupato() + audio.get_combined_minimum_size().x
	audio.text = nome
	audio.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	if audio.get_combined_minimum_size().x <= libero:
		return
	if libero >= BRANO_MINIMO:
		audio.clip_text = true
		audio.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		audio.custom_minimum_size.x = libero
		return
	audio.text = prima
	audio.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER if prima == "" else HORIZONTAL_ALIGNMENT_LEFT
	if nuovo:
		Eventi.avviso.emit("Ora suona «%s» di %s." % [nome, t.autore])


## Nella riga quando c'è posto, sotto quando no
func _posto_aiuto(in_riga: bool) -> void:
	var padre: Node = _riga if in_riga else self
	if aiuto.get_parent() == padre:
		return
	aiuto.reparent(padre, false)
	if in_riga:
		_riga.move_child(aiuto, nonna.get_index())


## L'ora scorre: si riscrive solo il testo, due volte al secondo
func _process(delta: float) -> void:
	_orologio += delta
	if _orologio < 0.5:
		return
	_orologio = 0.0
	if ora and not ora.text.ends_with(Ambiente.ora_scritta()):
		aggiorna()


func _menu() -> void:
	var m := MenuLuoghi.new()
	m.apri(luoghi)
	get_parent().add_child(m)


func _torna_al_sito() -> void:
	JavaScriptBridge.get_interface("location").href = Rete.sito("/dashboard")
