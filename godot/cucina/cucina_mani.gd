class_name CucinaMani
extends Node3D
## «Lo faccio io»: mentre si segue una ricetta, nei passi adatti, il gesto lo fa chi gioca.
## Chi la usa: `CucinaMani.si_puo(passo)`, `CucinaMani.attiva.comincia(passo, finito)`, `CucinaMani.attiva.lascia()`.
## `finito` si chiama senza argomenti quando si torna alla ricetta (gesto compiuto o lasciato: è uguale).
## Niente punti, tempo o errori.

const Cibo := preload("res://cucina/cibo.gd")
const Lessa := preload("res://cucina/gesti/lessa.gd")
const GESTI := {
	&"knead": "impasta", &"cut": "taglia", &"stir": "mescola", &"pour": "versa", &"water": "versa", &"sprinkle": "versa",
	&"roll": "stendi", &"shape": "forma", &"plate": "impiatta",
	&"oven": "forno", &"fry": "friggi", &"pick": "monda", &"taste": "assaggia",
}
## dove sta ogni gesto in cucina (posti del reparto casa)
const PUNTI := {&"knead": &"SPIANATOIA", &"roll": &"SPIANATOIA", &"shape": &"SPIANATOIA", &"cut": &"TAGLIERE", &"stir": &"PENTOLA",
	&"pour": &"SPIANATOIA", &"water": &"SPIANATOIA", &"sprinkle": &"SPIANATOIA", &"plate": &"SPIANATOIA",
	&"oven": &"FORNO", &"fry": &"PENTOLA", &"pick": &"SPIANATOIA", &"taste": &"PENTOLA"}
## che cosa togliere dalla cucina vera perché il gesto abbia posto
## le parole che dicono «nell'acqua» che bolle: lì si tuffa, non si versa. L'ammollo e l'acqua fredda restano da versare
const NELL_ACQUA := "(lessa(te|telo|tele|le|li)?\\b|lessal[aei]|tuffa|scott(a|ate|atele)\\b|arricciare|mezza cottura|(fatel|fall)[ei] bollire in acqua|cuoci (gli spaghetti|i maccheroni)|cuocil[ae] in acqua|butta la pasta|a bollire acqua|al fuoco l'acqua|(in |nell')acqua (bollente|fredda|fresca|salata)|con molta acqua)"
const AMMOLLO := "(ammollo|bagno\\b|sciacqu|giorn|notte|ore\\b)"
## «impiatta» che non impiattano: la pasta da lessare, quello che si spalma o si fa a strati, quello che va in pentola
const SI_SPALMA := "(ungi|ungile|distendi|spalm|farcisc|riemp|stampo|forma scannellata|strato|strati|savoiard|doratel|doral|ricopri|srotola|rivestil)"
const IN_PENTOLA := "((nella|in) (padella|pignata|pentola)|nel (sugo|tegame)|a (metà|fine) cottura|cottura del sugo|^spegni, aggiung|sul fuoco|^aggiungi qua|legateli)"
## passi che nessun gesto racconta: meglio nessun «Lo faccio io» che le orecchiette al posto di un tappo
const SENZA_GESTO := {&"shape": "(tura\\b|tappi|legate la carne|stecca\\b|battete|spianali|avvolgetele|avvolgile|batti |lega la carne|dallo staccio|al setaccio|buchi del ferro)",
	&"pick": "(setaccio|filtra)",
	# arrotolare il rotolo nel canovaccio non è stendere col mattarello
	&"roll": "^(?!.*(stendi|mattarello|sfoglia)).*arrotol"}
const DA_TOGLIERE := {&"SPIANATOIA": [&"SPIANATOIA"], &"TAGLIERE": [&"TAGLIERE", &"tagliere"], &"PENTOLA": [&"pentola"], &"FORNO": []}
## la traccia del dito: un giro dura CICLO_TRACCIA_S, di cui MOSSA_S in movimento; torna dopo FERMO_S senza toccare
const CICLO_TRACCIA_S := 2.2
const MOSSA_S := 1.5
const FERMO_S := 6.0
const PASSI_STRADA := 40  ## punti in cui si campiona la strada che la mano fa vedere
## dito fermo (entro TREMITO_PT punti, anche se trema) per TIENI_S: il movimento lo fa il gioco; un tocco ne fa COLPO_S
const TREMITO_PT := 18.0
const TIENI_S := 0.6
const COLPO_S := 0.7
## incoraggiamenti della nonna: non dicono niente sulle ricette
const FRASI := ["Brava gente, chi mette le mani in cucina!", "Così, con calma. La fretta lasciala fuori dalla porta.",
	"Mi piace come lo fai.", "Ecco fatto. Lo vedi che sai fare?", "Bello! Mi hai fatto compagnia.", "Le tue mani stanno imparando."]
## da che parte guarda la camera in cucina (assi della casa): dritta sul tavolo e dentro il camino, sennò il piano, i muri
## e il pavimento dietro il lavoro vengono storti
const FRONTE := {&"SPIANATOIA": Vector3(0, 0, -1), &"TAGLIERE": Vector3(0, 0, -1), &"PENTOLA": Vector3(0, 0, 1)}
const RIPIEGO := Vector3(0, -400, 0)  ## lontano da tutto: il banco di ripiego
## i passi d'acqua che dicono «al pozzo» si fanno lì, su un banchetto: dove sta (nel mondo) e quanto è alta
const AL_POZZO := Vector3(-1.05, 0, 1.55)
const ALTA_PILA := 0.72
## col mouse le istruzioni non parlano di dita
const COL_MOUSE := [["col pollice", "col mouse"], ["col dito", "col mouse"], ["Passa le dita", "Passa il mouse"],
	["passa il dito", "passa il mouse"], ["Passa il dito", "Passa il mouse"], ["Tieni il dito giù", "Tieni premuto il mouse"],
	["Tocca l'olio", "Fai clic sull'olio"], ["Tocca l'acqua", "Fai clic sull'acqua"],
	["ogni tocco", "ogni clic"]]
const DA_TASTIERA := "Va bene anche Spazio tenuto giù."
const CAMPO := 38.0
const CAMPO_FOCOLARE := 60.0

static var attiva: CucinaMani

var gesto: GestoMani
var _finito := Callable()
var _avanti := Callable()  ## c'è un passo dopo: a gesto riuscito il tasto ci porta (vedi `poi`)
var _resta: Button  ## «Torna alla ricetta», quando il tasto grande dice «Avanti»
var _letto: Label  ## il testo del passo nella targhetta, arrivando di seguito
var _strato: CanvasLayer
var _penombra: CanvasLayer  ## i bordi scuriti: l'occhio resta sul lavoro
const QUANTO_FONDO := 0.36  ## quanta altezza dello schermo prende la cucina sfocata, in alto
## lo sfondo dei passi che non si fanno in cucina (gli altri hanno il camino)
const FONDI := {"cantina": "cantina", "sala": "sala", "orto": "orto", "uliveto": "orto", "pozzo": "orto", "belvedere": "orto"}
var _area: Control
var _anello: Control
var _targa: PanelContainer  ## la targhetta col filo di quanto manca e la scritta del gesto
var _scritta: Label
var _nota: Label  ## la riga dello Spazio, solo col mouse
var _tacca := 0  ## quarti di lavoro già festeggiati
var _larga_targa := 300.0
var _esci: Button
var _camera: Camera3D
var _prima: Camera3D
var _banco: Node3D
var _quinta: MeshInstance3D  ## la foto della masseria dietro il lavoro
var _oltre: MeshInstance3D  ## la spianatoia allungata dietro, finché dura il gesto
var _stato_pannello: StringName = &""
var _tastiera := false
var _t_tasto := 0.0
var _ombra_dito: Control
var _t_accenno := 0.0
var _toccato := false
var _fermo := 0.0
var _giu := false  ## il dito (o il mouse) è giù e non si è mosso
var _giu_da := Vector2.ZERO
var _giu_t := 0.0
var _colpo := 0.0  ## quanto resta del movimento fatto da un tocco
var _chiude := -1.0
var _libero := Rect2()
var _sicuri := Vector4.ZERO
var _sicuri_di := Vector2.ZERO
var _giri := 0
var _sotto := -1.0  ## quanto il tasto sta su dal fondo
var _inquadrato: Array = []  ## ciò per cui è stata fatta l'inquadratura: [parte libera, centro, raggio]
var _campo := CAMPO
var _posto: StringName = &""  ## il posto della cucina vera in uso
var _da_luogo: StringName = &""  ## dove stava la nonna per questo passo, per riportarcela
var _da_atto: StringName = &""
var _spenti: Array[Node3D] = []  ## gli oggetti del lavoro della nonna, tolti durante il gesto


## Quale gesto e in quale posto: di solito lo dice l'azione, ma le parole del passo possono cambiarlo
## (la carne nella teglia non si impasta, le pittule non si fanno come le orecchiette).
## Dà [nome del file in gesti/, azione che sceglie il posto in cucina].
static func quale(passo: Dictionary, contesto: Array) -> Array:
	var azione := StringName(str(passo.get("azione", "")))
	var testo := str(passo.get("testo", "")).to_lower()
	var tutto := testo + " " + str(contesto[0])
	# mondando si tuffa solo se il passo comincia da lì: «pulisci e lava le cicorie, lessale» resta mondare
	var si_tuffa := azione in [&"stir", &"pour", &"water"] or (azione == &"pick" and testo.begins_with("lessa"))
	if si_tuffa and Cibo.dice(testo, NELL_ACQUA) and not Cibo.dice(testo, AMMOLLO) and not Lessa.acqua_fredda(testo):
		return ["lessa", &"fry"]
	# scaldare l'olio e basta: non si gira niente
	if azione in [&"stir", &"pour", &"fry"] and Cibo.dice(testo, "scald\\w+ [^.]*olio") and not Cibo.dice(testo, "(aggiung|unisc|con |coi |poi |pomodor|aglio|cipoll)"):
		return ["riscalda", &"fry"]
	# il passo comincia tagliando: si taglia, anche se poi va in pentola
	if azione in [&"stir", &"pour", &"water"] and Cibo.dice(testo, "^(tagli(a|ate) |pulisci le seppie e tagli)"):
		return ["taglia", &"cut"]
	# la carne si rigira solo se sta nella teglia: l'impasto delle polpette e del ripieno si impasta
	if azione == &"knead" and Cibo.quali(testo, [&"carne"]).size() > 0 and Cibo.dice(testo, "(teglia|tiella|taj|rigira)"):
		return ["rigira", azione]
	if azione == &"plate":
		if Cibo.dice(testo, "^(less|cuoci)"):
			return ["lessa", &"fry"]
		if Cibo.dice(testo, SI_SPALMA):
			return ["spalma", azione]
		if Cibo.dice(testo, IN_PENTOLA) and not Cibo.dice(testo, "(in tavola|vassoio)"):
			return ["mescola", &"stir"]
	# quello che si versa al focolare finisce in pentola, sul fuoco, non in una ciotola in tavola
	if azione in [&"pour", &"water", &"sprinkle"] and str(passo.get("luogo", "")) == "focolare":
		return ["versa", &"stir"]
	if azione == &"shape":
		if Cibo.dice(testo, "(uno strato|vagliettino)"):
			return ["rigira", &"knead"]
		if Cibo.dice(testo, "strisce") and not Cibo.dice(testo, "nastri"):
			return ["stendi", &"roll"]
		if Cibo.dice(testo, "cucchiaio") and (Cibo.dice(testo, "olio") or Cibo.dice(tutto, "pittul")):
			return ["cucchiaio", &"fry"]
		if Cibo.dice(testo, "(disco di|stampin)") or Cibo.dice(tutto, "pasticciott"):
			return ["stampini", azione]
	# quello che si gira in tavola si gira al tavolo: la ciotola finiva sopra la brace
	if azione == &"stir" and str(passo.get("luogo", "")) == "tavola":
		return ["mescola", &"knead"]
	return [str(GESTI[azione]), azione]


## L'istruzione com'è per chi usa il dito (touch) o il mouse, con la riga della tastiera
static func parole(testo: String, tocco: bool) -> String:
	if tocco:
		return testo
	for c: Array in COL_MOUSE:
		testo = testo.replace(c[0], c[1])
	return testo + "\n" + DA_TASTIERA


## Quanto il tasto sta su dal fondo: sopra la lineetta del foglio (telefono) o la barra di casa
static func margine_sotto(sicuri: Vector4, sul_foglio: bool) -> float:
	return 28.0 if sul_foglio else maxf(12.0, sicuri.w + 6.0)


## Il passo si può fare con le mani?
static func si_puo(passo: Dictionary) -> bool:
	var azione := StringName(str(passo.get("azione", "")))
	if SENZA_GESTO.has(azione) and Cibo.dice(str(passo.get("testo", "")), SENZA_GESTO[azione]):
		return false
	# il caffè in ghiaccio si beve: niente mestolo né piatto
	if azione == &"plate" and Cibo.dice(Cibo.contesto(passo, Ricettario.ricette)[0], "^caff"):
		return false
	return GESTI.has(azione)


func _enter_tree() -> void:
	attiva = self
	add_to_group(&"cucina_mani")  # il ricettario ci cerca così


func _exit_tree() -> void:
	# alla chiusura del gioco non si rimette a posto l'interfaccia: se ne sta andando anche lei
	_stato_pannello = &""
	_finito = Callable()
	_da_luogo = &""
	lascia()
	if attiva == self:
		attiva = null


func _ready() -> void:
	set_process(false)
	set_process_input(false)
	var scalda: Node = (load("res://cucina/scalda.gd") as GDScript).new()
	scalda.name = "Scalda"
	add_child(scalda)
	get_viewport().size_changed.connect(func() -> void: _girato.call_deferred())
	Eventi.vista_cambiata.connect(func(v: StringName, _s: String) -> void:
		if gesto and v != &"cucina":
			_stato_pannello = &""  # la vista nuova si tiene il pannello com'è
			_da_luogo = &""  # e decide lei dove va la nonna
			lascia())


func comincia(passo: Dictionary, finito: Callable) -> void:
	if gesto:
		lascia()
	if not si_puo(passo):
		if finito.is_valid():
			finito.call()
		return
	var azione := StringName(str(passo.azione))
	_finito = finito
	_chiude = -1.0
	_tastiera = false
	_avanti = Callable()
	# prima la ricetta aperta: «Servilo caldo.» sta in più d'una
	var contesto := Cibo.contesto(passo, [Ricettario.ricetta(Ricettario.aperta)] + Ricettario.ricette)
	var quale_gesto := quale(passo, contesto)
	gesto = (load("res://cucina/gesti/%s.gd" % quale_gesto[0]) as GDScript).new()
	gesto.passo = passo
	gesto.ricetta_nome = contesto[0]
	gesto.ingredienti = contesto[1]
	gesto.calmo = Preferenze.calmo()
	add_child(gesto)
	_da_luogo = Gioco.nonna.luogo if Gioco.nonna else &""
	_da_atto = azione
	if quale_gesto[1] == &"water" and str(passo.get("luogo", "")) == "pozzo" and Gioco.nonna and Gioco.camera:
		_posto = &"POZZO"
		if Gioco.nonna.luogo != &"pozzo":
			Gioco.nonna.salta(&"pozzo")
	else:
		_posto = _vai_in_cucina(quale_gesto[1])
	gesto.in_casa = _posto != &"" and _posto != &"POZZO"
	if _posto == &"POZZO":
		gesto.global_position = Vector3(AL_POZZO.x, Quote.altezza(AL_POZZO.x, AL_POZZO.z) + ALTA_PILA, AL_POZZO.z)
	elif gesto.in_casa:
		var casa := Casa.attiva
		var qui: Vector3
		var occhio: Vector3
		if _posto == &"FORNO":
			# il forno non ha un posto per le mani: si lavora sulla soglia della bocca, di fronte
			qui = casa.punto(&"TOCCO_forno_bocca")
			occhio = casa.punto(&"ST_forno") - qui
			qui.y = casa.global_position.y + 0.952
		else:
			qui = casa.posto(_posto).origin
			# il davanti del gesto (+z) sta dalla parte della camera consigliata dalla casa, ma in asse coi muri
			occhio = casa.global_basis * (FRONTE[_posto] as Vector3)
		gesto.global_transform = Transform3D(Basis(Vector3.UP, atan2(occhio.x, occhio.z)), qui)
	else:
		gesto.global_position = RIPIEGO
	gesto.prepara()
	if _posto == &"POZZO":
		_pila()
	if quale_gesto[0] in ["mescola", "assaggia", "friggi", "cucchiaio", "riscalda", "lessa"] and gesto.in_casa and _posto == &"PENTOLA":
		_accendi()
	if not gesto.calmo:
		# gli oggetti arrivano con un piccolo rimbalzo, dal piano in su
		gesto.scale = Vector3.ONE * 0.84
		gesto.create_tween().tween_property(gesto, "scale", Vector3.ONE, 0.5).set_delay(0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tacca = 0
	_campo = CAMPO
	if _posto == &"PENTOLA":
		# sopra il focolare c'è la cappa: si guarda da vicino e più basso, restandole sotto
		_campo = CAMPO_FOCOLARE
		gesto.elevazione = 48.0
	elif _posto == &"FORNO":
		_campo = 44.0
	if _posto == &"":
		_banco = (load("res://cucina/banco.gd") as GDScript).call(&"fai", self, RIPIEGO)
	if _posto == &"SPIANATOIA" or _posto == &"TAGLIERE":  # solo al tavolo: altrove c'è già il fuoco o il sole
		_fai_luce()
	_abbassa_pannello()
	_fai_penombra()
	_fai_strato()
	_mostra_fumetto(false)
	if not RenderingServer.frame_pre_draw.is_connected(_zittisci_disegno):
		RenderingServer.frame_pre_draw.connect(_zittisci_disegno)
	_inquadra(_posto != &"")
	_allunga_piano()
	if _posto != &"":
		_nascondi_casa(true)
		if Gioco.nonna:
			# il suo mattarello, il suo coltello, la sua ciotola starebbero dentro il gesto
			Gioco.nonna.nascondi_oggetti(true)
			if gesto.in_casa and _posto != &"FORNO":
				Gioco.nonna.guarda_mani(gesto.global_position)
			# così da vicino di lei resterebbero un corpo tagliato e un braccio dentro il tavolo: per il tempo del
			# gesto le mani sono quelle di chi gioca, e lei torna appena finito
			if Gioco.nonna.visible:
				Gioco.nonna.visible = false
				_spenti.append(Gioco.nonna)
	_t_accenno = -0.6  # il primo istante serve alla camera per arrivare
	_toccato = false
	_fermo = 0.0
	_giu = false
	_colpo = 0.0
	var dito := "il dito" if Preferenze.tocco else "il mouse"
	Ponte.annuncia(parole(gesto.istruzione, Preferenze.tocco).get_slice("\n", 0) + ". Oppure tieni fermo %s, o tieni premuto spazio. Esc per lasciare." % dito, true)
	set_process(true)
	set_process_input(true)


## Una lucetta calda da sinistra, solo sul lavoro (senza ombre: niente disegni in più)
func _fai_luce() -> void:
	var calda := OmniLight3D.new()
	calda.light_color = Color(1.0, 0.8, 0.56)
	calda.light_energy = 0.34
	calda.omni_range = 0.95
	calda.position = Vector3(-0.28, 0.45, 0.2)
	gesto.add_child(calda)


## La stanza intorno si fa più scura verso i bordi. Sta sotto l'interfaccia (strato -1) e non prende il dito
func _fai_penombra() -> void:
	_penombra = CanvasLayer.new()
	_penombra.layer = -1
	add_child(_penombra)
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.45, 0.75, 1.0])
	var scuro := Color(0.09, 0.05, 0.02)
	g.colors = PackedColorArray([Color(scuro, 0.0), Color(scuro, 0.0), Color(scuro, 0.28), Color(scuro, 0.6)])
	var t := GradientTexture2D.new()
	t.width = 64
	t.height = 64
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(0.5, 1.16)  # di lato resta chiaro: di lì entrano le braccia
	var velo := TextureRect.new()
	velo.texture = t
	velo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_penombra.add_child(velo)
	if _posto == &"SPIANATOIA" or _posto == &"TAGLIERE":
		_sfuma_il_fondo(scuro)
	if not gesto.calmo:
		for v: Control in _penombra.get_children():
			v.modulate.a = 0.0
			v.create_tween().tween_property(v, "modulate:a", 1.0, 0.6)


## Oltre il tavolo si vedevano pavimento e muro chiari, a quadri, che parevano quelli di un bagno e tiravano
## l'occhio. In alto ci sta la masseria fuori fuoco (foto del gioco sfocate: camino e rami, cantina, sala, orto),
## come in una foto col fuoco sul tavolo, con un filo d'ombra dove si unisce al piano. La foto sta in scena, alla
## profondità del fondo del tavolo: ciò che è più vicino (mani, braccia, cibo) le passa davanti
func _sfuma_il_fondo(scuro: Color) -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://cucina/fondo.gdshader")
	m.render_priority = -1  # farina e vapore si disegnano dopo, sopra
	# il passo dice dove siamo: in cantina, in sala o fuori, dietro non c'è il camino
	m.set_shader_parameter(&"foto", load("res://cucina/fondo_%s.webp" % FONDI.get(str(gesto.passo.get("luogo", "")), "cucina")))
	m.set_shader_parameter(&"quanto", QUANTO_FONDO)
	_quinta = MeshInstance3D.new()
	_quinta.name = "Cucina"
	_quinta.mesh = QuadMesh.new()
	_quinta.material_override = m
	_quinta.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_quinta)
	if not gesto.calmo:
		m.set_shader_parameter(&"velo", 0.0)
		_quinta.create_tween().tween_method(func(v: float) -> void: m.set_shader_parameter(&"velo", v), 0.0, 1.0, 0.6)
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.24, 0.32, 0.42])
	g.colors = PackedColorArray([Color(scuro, 0.22), Color(scuro, 0.14), Color(scuro, 0.24), Color(scuro, 0.0)])
	var t := GradientTexture2D.new()
	t.width = 4
	t.height = 128
	t.gradient = g
	t.fill_from = Vector2(0.5, 0.0)
	t.fill_to = Vector2(0.5, 1.0)
	var velo := TextureRect.new()
	velo.name = "Fondo"
	velo.texture = t
	velo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_penombra.add_child(velo)


## Per le prove col regista (che non sa passare una Callable)
func prova_gesto(azione: String, testo: String = "", ricetta: String = "", luogo: String = "") -> void:
	var passo := {"azione": azione, "testo": testo, "luogo": luogo}
	if ricetta != "":
		passo["ricetta"] = ricetta
	comincia(passo, Callable())


## Per le prove: i gesti giocati con un dito vero (vedi prova_dito.gd)
func prova_dito(cartella: String, azioni: Array, modo: String = "trascina") -> void:
	var dito: Node = (load("res://cucina/prova_dito.gd") as GDScript).new()
	dito.set(&"mani", self)
	add_child(dito)
	await dito.call(&"gioca", cartella, azioni, modo)
	dito.queue_free()
	get_tree().quit()


## Per le prove: la finestra cambia misura a metà gesto, come il telefono girato
func prova_gira(largo: int, alta: int) -> void:
	get_window().size = Vector2i(largo, alta)


## Chi ha chiesto il gesto dice come si va al passo dopo: a gesto riuscito si va di seguito, senza tornare al foglio
func poi(avanti: Callable) -> void:
	_avanti = avanti


## Torna alla ricetta, a gesto compiuto o no
func lascia() -> void:
	if not gesto:
		return
	_avanti = Callable()
	_resta = null
	set_process(false)
	set_process_input(false)
	gesto.queue_free()
	gesto = null
	for n: Node in [_strato, _penombra, _banco, _camera, _quinta, _oltre]:
		if is_instance_valid(n):
			n.queue_free()
	_quinta = null
	_oltre = null
	_strato = null
	_penombra = null
	_banco = null
	if _camera:
		_camera = null
		if is_instance_valid(_prima):
			_prima.current = true
	elif Gioco.camera:
		Gioco.camera.lascia_mani()
	_nascondi_casa(false)
	if Gioco.nonna:
		Gioco.nonna.nascondi_oggetti(false)
	for n in _spenti:
		if is_instance_valid(n):
			n.visible = true
	_spenti.clear()
	# il gesto l'ha portata al piano di lavoro: se il passo la voleva altrove (al pozzo, nell'orto), ci torna
	if _posto != &"" and _da_luogo != &"" and Gioco.nonna and Gioco.nonna.luogo != _da_luogo:
		Gioco.nonna.salta(_da_luogo, _da_atto)
	if RenderingServer.frame_pre_draw.is_connected(_zittisci_disegno):
		RenderingServer.frame_pre_draw.disconnect(_zittisci_disegno)
	_mostra_fumetto(true)
	if _stato_pannello != &"" and is_instance_valid(Gioco.interfaccia):
		Gioco.interfaccia.pannello.metti_stato(_stato_pannello)
	_stato_pannello = &""
	var f := _finito
	_finito = Callable()
	if f.is_valid():
		f.call()


## Porta la nonna al posto del gesto nella cucina vera; &"" se la casa non c'è ancora (si usa il banco di ripiego)
func _vai_in_cucina(azione: StringName) -> StringName:
	var casa := Casa.attiva
	if casa == null or not Gioco.nonna or not PUNTI.has(azione):
		return &""
	var nome: StringName = PUNTI[azione]
	if nome == &"FORNO":
		# lei ci va lo stesso, sennò se era fuori la casa resterebbe spenta
		Gioco.nonna.salta(&"forno")
		return nome
	Gioco.nonna.salta(StringName(ManiCasa.POSTI[nome].luogo))
	return nome


func _nascondi_casa(si: bool) -> void:
	if not DA_TOGLIERE.has(_posto) or Casa.attiva == null:
		return
	for g: StringName in DA_TOGLIERE[_posto]:
		# la spianatoia di casa resta: è il piano del gesto. Si toglie solo ciò che la ingombra
		Casa.attiva.nascondi(g, si)


## Sotto la pentola un fuoco basso; il focolare di casa, coi suoi fiammoni, durante il gesto si abbassa
func _accendi() -> void:
	var fuoco: Node3D = (load("res://cucina/fuoco_sotto.gd") as GDScript).new()
	fuoco.name = "FuocoSotto"
	gesto.add_child(fuoco)
	fuoco.call(&"prepara", 0.15, gesto.calmo)
	fuoco.call(&"spegni_casa", Casa.attiva, gesto.global_position)


## Al pozzo: un banchetto d'ulivo su due fianchi, sotto la terrina (la pietra chiara al sole veniva bianca)
func _pila() -> void:
	Forme.pezzo(gesto, Forme.lastra(0.66, 0.46, 0.05, 0.03), Forme.legno(false), Vector3(0, -0.036, 0))  # al sole il chiaro sbiancava
	var alti := ALTA_PILA - 0.06
	for x: float in [-0.24, 0.24]:
		Forme.pezzo(gesto, Forme.lastra(0.06, 0.36, alti, 0.015), Forme.legno(false), Vector3(x, -0.06 - alti / 2.0, 0))


## Durante il gesto il fumetto coprirebbe il lavoro e il tasto
## (l'apparizione del fumetto anima la sua trasparenza dopo i nostri passi: la si rimette a zero
## subito prima di disegnare, finché il gesto è aperto)
func _zittisci_disegno() -> void:
	if gesto:
		_mostra_fumetto(false)


func _mostra_fumetto(si: bool) -> void:
	if is_instance_valid(Gioco.interfaccia) and Gioco.interfaccia.get(&"fumetto"):
		(Gioco.interfaccia.get(&"fumetto") as Control).modulate.a = 1.0 if si else 0.0


## Telefono girato o finestra cambiata a metà gesto: si rifà l'inquadratura, sennò il lavoro esce dallo schermo
func _girato() -> void:
	_riinquadra(0.0)


func _riinquadra(durata: float) -> void:
	if not gesto:
		return
	if _posto != &"" and Gioco.camera:
		Gioco.camera.mani(_sguardo(), _campo, durata)
	elif is_instance_valid(_camera):
		_camera.global_transform = _sguardo()
	_posa_quinta()


## La foto sta dove lo sguardo, in fondo al suo riquadro (lì è già trasparente), incontra il piano di lavoro
func _posa_quinta() -> void:
	if not is_instance_valid(_quinta) or not gesto:
		return
	var t := _sguardo()
	var mezzo := tan(deg_to_rad((CAMPO if _posto == &"" else _campo) / 2.0))
	var su := (0.5 - QUANTO_FONDO * 0.95) * 2.0 * mezzo
	var avanti := -t.basis.z
	var calo := -(avanti.y + su * t.basis.y.y)  # quanto scende quel raggio per ogni metro in avanti
	var lontano := (t.origin.y - gesto.global_position.y) / maxf(0.15, calo)
	var schermo := get_viewport().get_visible_rect().size
	var alta := 2.0 * lontano * mezzo
	_quinta.global_transform = Transform3D(t.basis.scaled_local(Vector3(alta * schermo.x / schermo.y * 1.4, alta * 1.4, 1.0)), t.origin + avanti * lontano)


## La spianatoia di casa è corta: oltre i suoi bordi si vedeva il tavolo scuro, due fasce a taglio netto. Sotto ne va
## una più profonda, dello stesso legno: la venatura è stesa sul mondo e continua senza giunte
func _allunga_piano() -> void:
	if _posto != &"SPIANATOIA" or Casa.attiva == null:
		return
	var piano := Casa.attiva.find_child("Spianatoia", true, false) as MeshInstance3D
	if piano == null:
		return
	var tavola := BoxMesh.new()
	tavola.size = Vector3(0.62, 0.022, 1.42)
	_oltre = MeshInstance3D.new()
	_oltre.mesh = tavola
	_oltre.material_override = piano.material_override
	_oltre.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_oltre.position = Vector3(0, -0.0002, 0)
	piano.add_child(_oltre)


func _inquadra(nel_mondo: bool) -> void:
	var t := _sguardo()
	if nel_mondo and Gioco.camera:
		gesto.mostra_mani(gesto.calmo)
		Gioco.camera.mani(t, _campo, 0.0 if gesto.calmo else 0.7)
		_posa_quinta()
		return
	_prima = get_viewport().get_camera_3d()
	_camera = Camera3D.new()
	_camera.fov = CAMPO
	_camera.near = 0.05
	_camera.far = 12.0
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("3a2a1c")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.78, 0.7, 0.62)
	e.ambient_light_energy = 0.36
	e.tonemap_exposure = 0.9
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_camera.environment = e
	add_child(_camera)
	_camera.global_transform = t
	_camera.current = true
	_posa_quinta()


## La camera sopra il lavoro, abbastanza lontana perché il gesto stia nella parte libera (in piedi o sdraiato)
func _sguardo() -> Transform3D:
	var schermo := get_viewport().get_visible_rect().size
	# conta la parte libera: con la colonna o il foglio riaperti il lavoro deve starci lo stesso
	var libero := _libero.size if _libero.has_area() else schermo
	var aspetto := maxf(0.3, libero.x / maxf(1.0, schermo.y))
	var quota := clampf(libero.y / maxf(1.0, schermo.y), 0.3, 0.72)
	var mezzo := tan(deg_to_rad(_campo / 2.0))
	var lontano := maxf(gesto.raggio / (mezzo * aspetto), gesto.alto / (mezzo * quota)) * 1.04
	_inquadrato = [_libero, gesto.centro, gesto.raggio]
	if _chiude >= 0.0:
		lontano *= 1.13  # finito: un passo indietro per guardare
	var e := deg_to_rad(gesto.elevazione)
	# senza la scala: il rimbalzo dell'ingresso non deve spostare la vista
	var dove := gesto.global_transform.orthonormalized()
	var meta := dove * gesto.centro
	var davanti := dove.basis.z
	return Transform3D(Basis.IDENTITY, meta + (davanti * cos(e) + Vector3.UP * sin(e)) * lontano).looking_at(meta)


func _abbassa_pannello() -> void:
	if is_instance_valid(Gioco.interfaccia) and Gioco.interfaccia.get(&"pannello"):
		_stato_pannello = Gioco.interfaccia.pannello.stato
		Gioco.interfaccia.pannello.metti_stato(&"linea", false, false)


func _fai_strato() -> void:
	_strato = CanvasLayer.new()
	_strato.layer = 5
	add_child(_strato)
	_area = Control.new()
	_area.theme = load("res://ui/tema.tres")
	_area.mouse_filter = Control.MOUSE_FILTER_STOP
	_area.gui_input.connect(_su_area)
	_strato.add_child(_area)
	_fai_targa()
	_ombra_dito = (load("res://cucina/ombra_dito.gd") as GDScript).new()
	_ombra_dito.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_area.add_child(_ombra_dito)
	_esci = Pezzi.bottone("Fai tu, nonna", lascia, &"Pieno")
	_esci.custom_minimum_size = Vector2(180, 48)
	_area.add_child(_esci)
	_libero = Rect2()
	_sotto = -1.0
	_sicuri_di = Vector2.ZERO
	_giri = 0
	_disponi()


## La targhetta: chiara e tonda come il resto del gioco, così si legge sopra qualsiasi scena
func _fai_targa() -> void:
	_targa = PanelContainer.new()
	_targa.theme_type_variation = &"Fumetto"
	_targa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var colonna := VBoxContainer.new()
	colonna.add_theme_constant_override(&"separation", 6)
	colonna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_targa.add_child(colonna)
	_anello = (load("res://cucina/anello.gd") as GDScript).new()
	_anello.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_anello.custom_minimum_size = Vector2(120, 24)
	_anello.size_flags_horizontal = Control.SIZE_FILL
	colonna.add_child(_anello)
	_scritta = Pezzi.testo("", &"Forte")
	_scritta.add_theme_font_size_override(&"font_size", 17)
	_nota = Pezzi.testo("", &"Piccolo")
	for l: Label in [_scritta, _nota]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		colonna.add_child(l)
	_scrivi(parole(gesto.istruzione, Preferenze.tocco))
	# arrivati di seguito con «Avanti»: il passo non è stato letto sul foglio, lo dice la targhetta
	_letto = null
	if gesto.passo.has("di_seguito"):
		_letto = Pezzi.testo(str(gesto.passo.di_seguito), &"Piccolo")
		_letto.max_lines_visible = 4
		_letto.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_letto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_letto.mouse_filter = Control.MOUSE_FILTER_IGNORE
		colonna.add_child(_letto)
	_area.add_child(_targa)
	if not gesto.calmo:
		_targa.modulate.a = 0.0
		_targa.scale = Vector2.ONE * 0.9
		var t := _targa.create_tween().set_parallel()
		t.tween_property(_targa, "modulate:a", 1.0, 0.25)
		t.tween_property(_targa, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## La targhetta dà un colpetto: un quarto di lavoro fatto, o tutto
func _pulsa(quanto: float) -> void:
	if gesto.calmo:
		return
	var t := _targa.create_tween()
	t.tween_property(_targa, "scale", Vector2.ONE * quanto, 0.1).set_trans(Tween.TRANS_QUAD)
	t.tween_property(_targa, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## A ogni quarto di lavoro due scintille, un colpetto e una vibrazione brevissima
func _passo_tacche() -> void:
	var tacca := int(gesto.fatto * 4.0)
	if tacca > _tacca and tacca < 4:
		_tacca = tacca
		gesto.sbuffo(&"stelle", gesto.centro + Vector3(0, 0.06, 0))
		gesto.vibra(22)
		_pulsa(1.05)


## La prima riga è il gesto, in grande; la seconda (se c'è) dice dello Spazio
func _scrivi(testo: String) -> void:
	var righe := testo.split("\n")
	_scritta.text = righe[0]
	_nota.text = righe[1] if righe.size() > 1 else ""
	_nota.visible = righe.size() > 1


## La parte dello schermo per il gesto: quella che l'interfaccia lascia libera, sotto la barra in alto
func _disponi() -> void:
	var r := get_viewport().get_visible_rect()
	if is_instance_valid(Gioco.interfaccia) and Gioco.interfaccia.has_method(&"libero"):
		var cima: float = Gioco.interfaccia.barra.fondo()
		var l: Rect2 = Gioco.interfaccia.libero()
		# libero() vale anche a metà scorrimento del pannello: si rilegge a ogni fotogramma
		r = Rect2(0, cima, l.size.x, l.size.y - cima)
	var pannello: Control = Gioco.interfaccia.get(&"pannello") if is_instance_valid(Gioco.interfaccia) else null
	var sul_foglio: bool = pannello != null and not pannello.largo() and pannello.coperto().has_area()
	# nel web i margini si chiedono alla pagina: solo quando cambia la misura, non a ogni fotogramma
	var schermo := get_viewport().get_visible_rect().size
	if schermo != _sicuri_di:
		_sicuri_di = schermo
		_sicuri = Misure.sicuri()
	var sicuri := _sicuri
	var sotto := margine_sotto(sicuri, sul_foglio)
	# col pannello riaperto il «Fai tu, nonna» è già lì: due insieme confondono
	_giri += 1
	if _giri % 6 == 1:  # cerca fra tutti i tasti del pannello: basta dieci volte al secondo
		_esci.visible = not _gia_nel_pannello(pannello)
		if is_instance_valid(_resta):
			_resta.visible = _esci.visible
	if r == _libero and sotto == _sotto:
		return
	_libero = r
	_sotto = sotto
	_area.position = r.position
	_area.size = r.size
	_ombra_dito.size = r.size
	_esci.custom_minimum_size = Vector2(180, 48)
	var lungo := is_instance_valid(_letto)
	if lungo:  # sdraiato la targhetta ha tutta l'altezza: il passo ci sta per intero
		_letto.max_lines_visible = 8 if di_lato(r.size) else 4
	# mai sotto la tacca, anche se la barra in alto è nascosta
	var cima := maxf(8.0, sicuri.y + 8.0 - r.position.y)
	if di_lato(r.size):
		# telefono sdraiato: la targhetta in una colonna a sinistra, il tasto in basso a destra;
		# in mezzo resta solo il lavoro, che così si vede grande
		_larga_targa = minf(250.0, r.size.x * 0.32) if lungo else minf(230.0, r.size.x * 0.27)
		_targa.position = Vector2(12 + sicuri.x, cima + 6.0)
		_misura_targa()
		_esci.position = Vector2(r.size.x - 192 - sicuri.z, r.size.y - 48 - sotto)
		_posa_resta()
		return
	# stretta quanto basta a lasciare libero il tasto dell'aiuto nell'angolo
	_larga_targa = clampf(r.size.x - 112.0, 240.0, 330.0)
	_targa.position = Vector2((r.size.x - _larga_targa) / 2.0, cima)
	_misura_targa()
	_esci.position = Vector2((r.size.x - 180) / 2.0, r.size.y - 48 - sotto)
	_posa_resta()


## Il tasto secondario sta sopra quello grande
func _posa_resta() -> void:
	if is_instance_valid(_resta):
		_resta.size = Vector2(180, 44)
		_resta.position = _esci.position - Vector2(0, 52)


## Larga com'è stabilito e alta quanto il testo chiede (l'andata a capo si sa solo un fotogramma dopo)
func _misura_targa() -> void:
	_targa.size = Vector2(_larga_targa, 0)
	_targa.pivot_offset = _targa.size / 2.0


func _gia_nel_pannello(pannello: Control) -> bool:
	if pannello == null or not pannello.is_visible_in_tree() or pannello.get(&"stato") == &"linea":
		return false
	for b: Button in pannello.find_children("*", "Button", true, false):
		if b.text == "Fai tu, nonna" and b.is_visible_in_tree():
			return true
	return false


## Schermo basso e largo: i comandi vanno ai lati, non sopra e sotto il lavoro
static func di_lato(misura: Vector2) -> bool:
	return misura.y < 520.0 and misura.x > misura.y * 1.5


## Il punto dello schermo portato sul piano di lavoro
func _sul_piano(p: Vector2) -> Vector3:
	var cam := get_viewport().get_camera_3d()
	# non project_ray_normal: ignora la «lente spostata» della camera del gioco e il dito cadrebbe qualche centimetro più in là
	var s := get_viewport().get_visible_rect().size
	var q := cam.get_camera_projection().inverse() * Vector4(p.x / s.x * 2.0 - 1.0, 1.0 - p.y / s.y * 2.0, 0.0, 1.0)
	var da := gesto.to_local(cam.global_position)
	# il lavoro in cucina è girato verso la camera
	var verso := gesto.global_basis.inverse() * (cam.global_basis * (Vector3(q.x, q.y, q.z) / q.w).normalized())
	if absf(verso.y) < 0.01:
		return gesto.dito
	return da + verso * ((gesto.piano - da.y) / verso.y)


func _su_area(e: InputEvent) -> void:
	if not gesto or _chiude >= 0.0:
		return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			tasto(false)
			_toccato = true
			_colpo = 0.0
			_giu = true
			_giu_da = e.position
			_giu_t = 0.0
			gesto.premi(_sul_piano(e.position + _area.position))
		else:
			_alzato()
	elif e is InputEventMouseMotion and gesto.premuto:
		if _giu and e.position.distance_to(_giu_da) > TREMITO_PT:
			_giu = false
		if not _giu:
			if _tastiera:  # stava facendo il gioco: il dito si è mosso, torna a chi gioca
				tasto(false)
				gesto.premi(_sul_piano(e.position + _area.position))
			gesto.muovi(_sul_piano(e.position + _area.position))


## Il dito si alza: un tocco breve e fermo fa comunque un pezzo di movimento (per chi non può trascinare)
func _alzato() -> void:
	if _giu and not _tastiera and _giu_t < TIENI_S:
		_colpo = COLPO_S
		if not gesto.tieni_fermo:
			gesto.rilascia()
			tasto(true)
	else:
		tasto(false)
		gesto.rilascia()
	_giu = false


## Dito fermo giù: lo fa il gioco, come col tasto. Dopo un tocco il movimento dura poco e si ferma.
func _passo_aiuto(delta: float) -> void:
	if _giu:
		_giu_t += delta
		if _giu_t >= TIENI_S and not _tastiera and not gesto.tieni_fermo:
			gesto.rilascia()
			tasto(true)
	elif _colpo > 0.0:
		_colpo -= delta
		if _colpo <= 0.0:
			tasto(false)
			gesto.rilascia()


func _input(e: InputEvent) -> void:
	if not gesto or not e is InputEventKey:
		return
	if e.keycode == KEY_ESCAPE:
		if e.pressed:
			lascia()
		get_viewport().set_input_as_handled()
	elif e.keycode in [KEY_SPACE, KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN]:
		tasto(e.pressed)
		get_viewport().set_input_as_handled()


## Spazio o freccia tenuti giù: un dito finto fa il movimento
func tasto(giu: bool) -> void:
	if not gesto or _chiude >= 0.0:
		return
	if giu and not _tastiera:
		_tastiera = true
		_toccato = true
		gesto.premi(gesto.guida(_t_tasto))
	elif not giu and _tastiera:
		_tastiera = false
		gesto.rilascia()


func _process(delta: float) -> void:
	gesto.mostra_mani(_camera != null or Gioco.camera == null or Gioco.camera.mani_arrivate())
	_disponi()
	# pannello riaperto, telefono girato o il gesto che passa a un'altra parte del lavoro: si rifà l'inquadratura
	if _inquadrato != [_libero, gesto.centro, gesto.raggio]:
		_riinquadra(0.0 if gesto.calmo else 0.4)
	_passo_aiuto(delta)
	if _tastiera:
		_t_tasto += delta
		gesto.muovi(gesto.guida(_t_tasto))
	_anello.quota = gesto.fatto
	_passo_tacche()
	_mostra_fumetto(false)  # una battuta nuova lo riaccenderebbe sopra il lavoro
	_passo_accenno(delta)
	if _chiude < 0.0:
		_scrivi(parole(gesto.istruzione, Preferenze.tocco))
	_misura_targa()
	if gesto.fatto >= 1.0 and _chiude < 0.0:
		_compiuto()
	elif _chiude >= 0.0:
		_chiude -= delta
		if _chiude < 0.0:
			lascia()


## La traccia del dito fa vedere il movimento e lo ripete finché non si comincia (o se ci si ferma a lungo)
func _passo_accenno(delta: float) -> void:
	_fermo = 0.0 if gesto.premuto else _fermo + delta
	var cam := get_viewport().get_camera_3d()
	if cam == null or _chiude >= 0.0 or gesto.premuto or (_toccato and _fermo < FERMO_S):
		_ombra_dito.mostra(PackedVector2Array())
		return
	_t_accenno += minf(delta, 0.15)
	var u := fmod(maxf(0.0, _t_accenno), CICLO_TRACCIA_S)
	var sullo_schermo := func(t: float) -> Vector2: return cam.unproject_position(gesto.to_global(gesto.accenno(t))) - _area.position
	var strada := PackedVector2Array()
	for k in PASSI_STRADA + 1:
		strada.append(sullo_schermo.call(MOSSA_S * k / PASSI_STRADA))
	# nella pausa la mano resta in fondo alla strada: non sparisce mai, così non si perde l'occhio
	var punti := PackedVector2Array()
	for k in range(5, -1, -1):
		var q := minf(u, MOSSA_S) - k * 0.05
		if q >= 0.0:
			punti.append(sullo_schermo.call(q))
	_ombra_dito.mostra(punti, fmod(u / 0.9, 1.0) if gesto.tieni_fermo else -1.0, strada, gesto.sola_andata,
		gesto.tieni_fermo and str(gesto.passo.get("azione", "")) == "sprinkle")


func _compiuto() -> void:
	var da_tastiera := _tastiera
	_chiude = INF if _avanti.is_valid() else 2.2  # con «Avanti» si aspetta chi gioca
	_giu = false
	_colpo = 0.0
	gesto.rilascia()
	_tastiera = false
	var frase: String = gesto.frase_fine if gesto.frase_fine else FRASI[randi() % FRASI.size()]
	_scrivi(frase)
	if _avanti.is_valid():
		_fai_avanti()
		if da_tastiera:
			_esci.grab_focus()
	else:
		_esci.text = "Torna alla ricetta"
	_luccichio()
	_pulsa(1.09)
	if not gesto.calmo:
		_riinquadra(0.8)
	gesto.vibra(60)
	gesto.suono(&"bravo")
	if Gioco.nonna:
		ViaRicette.nonna_dice(frase, {"stato": &"Spiegazione", "perche": "gesto compiuto"})
	Ponte.annuncia(frase)


func _fai_avanti() -> void:
	var prima := _esci
	_esci = Pezzi.bottone("Avanti", _vai_avanti, &"Pieno")
	_esci.custom_minimum_size = prima.custom_minimum_size
	_esci.visible = prima.visible
	prima.hide()
	prima.queue_free()
	_area.add_child(_esci)
	_resta = Pezzi.bottone("Torna alla ricetta", lascia, &"Velato")
	_resta.custom_minimum_size = Vector2(180, 44)
	_resta.visible = _esci.visible
	_area.add_child(_resta)
	_sotto = -1.0  # i tasti si rimettono a posto


## Si lascia questo gesto e chi l'ha chiesto passa al passo dopo, col suo gesto se ne ha uno
func _vai_avanti() -> void:
	var f := _avanti
	lascia()
	if f.is_valid():
		f.call()


## Il segno della riuscita: faville dorate e qualche stella chiara (niente punti). Nascono su un giro fuori dal
## lavoro e vanno in fuori: il piatto finito si guarda senza niente davanti
func _luccichio() -> void:
	if gesto.calmo:
		return
	var punti := PackedVector3Array()
	var in_fuori := PackedVector3Array()
	for k in 32:
		var a := TAU * k / 32.0
		punti.append(Vector3(cos(a) * gesto.raggio, 0.0, sin(a) * gesto.raggio * 0.82))
		in_fuori.append(Vector3(cos(a), 0.3, sin(a)).normalized())
	# quante, per quanto, grandi quanto, di che colore, veloci quanto
	for d: Array in [[22, 1.1, 0.024, Color(1.0, 0.76, 0.28), 0.16], [5, 0.8, 0.05, Color(1.0, 0.93, 0.72), 0.1]]:
		var n := Forme.scoppio(Forme.nuvola(gesto, d[0], d[1], d[2], d[3], Vector3(0, -0.04, 0), d[4], 14.0))
		n.name = "Faville"
		Forme.stellata(n)
		n.position = gesto.centro + Vector3(0, 0.04, 0)
		n.direction = Vector3.BACK  # l'asse z di ogni punto è la sua normale
		n.emission_shape = CPUParticles3D.EMISSION_SHAPE_DIRECTED_POINTS
		n.emission_points = punti
		n.emission_normals = in_fuori
		n.emitting = true
