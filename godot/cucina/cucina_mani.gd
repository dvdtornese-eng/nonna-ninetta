class_name CucinaMani
extends Node3D
## «Lo faccio io»: mentre si segue una ricetta, nei passi adatti, il gesto lo fa chi gioca.
## Chi la usa: `CucinaMani.si_puo(passo)`, `CucinaMani.attiva.comincia(passo, finito)`, `CucinaMani.attiva.lascia()`.
## `finito` si chiama senza argomenti quando si torna alla ricetta (gesto compiuto o lasciato: è uguale).
## Niente punti, tempo o errori.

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
const DA_TOGLIERE := {&"SPIANATOIA": [&"SPIANATOIA"], &"TAGLIERE": [&"TAGLIERE", &"tagliere"], &"PENTOLA": [&"pentola"], &"FORNO": []}
const VISTI := "ninetta-gesti-visti"  ## i gesti di cui si è già visto l'accenno
const DURATA_ACCENNO := 1.5
## incoraggiamenti della nonna: non dicono niente sulle ricette
const FRASI := ["Brava gente, chi mette le mani in cucina!", "Così, con calma. La fretta lasciala fuori dalla porta.",
	"Mi piace come lo fai.", "Ecco fatto. Lo vedi che sai fare?", "Bello! Mi hai fatto compagnia.", "Le tue mani stanno imparando."]
const RIPIEGO := Vector3(0, -400, 0)  ## lontano da tutto: il banco di ripiego
const CAMPO := 38.0
const CAMPO_FOCOLARE := 60.0

static var attiva: CucinaMani

var gesto: GestoMani
var _finito := Callable()
var _strato: CanvasLayer
var _area: Control
var _anello: Control
var _scritta: Label
var _esci: Button
var _camera: Camera3D
var _prima: Camera3D
var _banco: Node3D
var _stato_pannello: StringName = &""
var _tastiera := false
var _t_tasto := 0.0
var _ombra_dito: Control
var _t_accenno := -1.0
var _chiude := -1.0
var _libero := Rect2()
var _campo := CAMPO
var _posto: StringName = &""  ## il posto della cucina vera in uso
var _spenti: Array[Node3D] = []  ## gli oggetti del lavoro della nonna, tolti durante il gesto


## Il passo si può fare con le mani?
static func si_puo(passo: Dictionary) -> bool:
	return GESTI.has(StringName(str(passo.get("azione", ""))))


func _enter_tree() -> void:
	attiva = self
	add_to_group(&"cucina_mani")  # il ricettario ci cerca così


func _exit_tree() -> void:
	# alla chiusura del gioco non si rimette a posto l'interfaccia: se ne sta andando anche lei
	_stato_pannello = &""
	_finito = Callable()
	lascia()
	if attiva == self:
		attiva = null


func _ready() -> void:
	set_process(false)
	set_process_input(false)
	get_viewport().size_changed.connect(func() -> void: _girato.call_deferred())
	Eventi.vista_cambiata.connect(func(v: StringName, _s: String) -> void:
		if gesto and v != &"cucina":
			_stato_pannello = &""  # la vista nuova si tiene il pannello com'è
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
	gesto = (load("res://cucina/gesti/%s.gd" % GESTI[azione]) as GDScript).new()
	gesto.passo = passo
	gesto.calmo = Preferenze.calmo()
	add_child(gesto)
	_posto = _vai_in_cucina(azione)
	gesto.in_casa = _posto != &""
	if gesto.in_casa:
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
			# il davanti del gesto (+z) guarda la camera consigliata dalla casa
			occhio = casa.camera_mani(_posto).origin - qui
		gesto.global_transform = Transform3D(Basis(Vector3.UP, atan2(occhio.x, occhio.z)), qui)
	else:
		gesto.global_position = RIPIEGO
	gesto.prepara()
	_campo = CAMPO
	if _posto == &"PENTOLA":
		# sopra il focolare c'è la cappa: si guarda da vicino e più basso, restandole sotto
		_campo = CAMPO_FOCOLARE
		gesto.elevazione = 48.0
	elif _posto == &"FORNO":
		_campo = 44.0
	if not gesto.in_casa:
		_fai_banco()
	_fai_strato()
	_abbassa_pannello()
	_mostra_fumetto(false)
	_inquadra(gesto.in_casa)
	if gesto.in_casa:
		_nascondi_casa(true)
		_nascondi_lavoro()
		if Gioco.nonna and _posto != &"FORNO":
			Gioco.nonna.guarda_mani(gesto.global_position)
	var visti: Variant = Memoria.leggi(VISTI, [])
	_t_accenno = 0.0 if not (visti is Array and str(azione) in visti) else -1.0
	if _t_accenno >= 0.0:
		Memoria.scrivi(VISTI, (visti if visti is Array else []) + [str(azione)])
	Ponte.annuncia(gesto.istruzione + ". Oppure tieni premuto spazio o una freccia. Esc per lasciare.", true)
	set_process(true)
	set_process_input(true)


## Per le prove col regista (che non sa passare una Callable)
func prova_gesto(azione: String, testo: String = "") -> void:
	comincia({"azione": azione, "testo": testo}, Callable())


## Torna alla ricetta, a gesto compiuto o no
func lascia() -> void:
	if not gesto:
		return
	set_process(false)
	set_process_input(false)
	gesto.queue_free()
	gesto = null
	for n: Node in [_strato, _banco, _camera]:
		if is_instance_valid(n):
			n.queue_free()
	_strato = null
	_banco = null
	if _camera:
		_camera = null
		if is_instance_valid(_prima):
			_prima.current = true
	elif Gioco.camera:
		Gioco.camera.lascia_mani()
	_nascondi_casa(false)
	for n in _spenti:
		if is_instance_valid(n):
			n.visible = true
	_spenti.clear()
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
		# davanti alla bocca coprirebbe tutto: si fa da parte finché la teglia è dentro
		if Gioco.nonna.visible:
			Gioco.nonna.visible = false
			_spenti.append(Gioco.nonna)
		return nome
	Gioco.nonna.salta(StringName(ManiCasa.POSTI[nome].luogo))
	return nome


func _nascondi_casa(si: bool) -> void:
	if _posto == &"" or Casa.attiva == null:
		return
	for g: StringName in DA_TOGLIERE[_posto]:
		# la spianatoia di casa resta: è il piano del gesto. Si toglie solo ciò che la ingombra
		Casa.attiva.nascondi(g, si)


## Gli oggetti che la nonna usa in quel luogo (la sua pasta, il suo mestolo) starebbero dentro il gesto
func _nascondi_lavoro() -> void:
	if _posto == &"FORNO":
		return
	var g := Gioco.nonna.find_child("og_" + str(ManiCasa.POSTI[_posto].luogo), true, false) as Node3D
	if g and g.visible:
		g.visible = false
		_spenti.append(g)


## Durante il gesto il fumetto coprirebbe il lavoro e il tasto
func _mostra_fumetto(si: bool) -> void:
	if is_instance_valid(Gioco.interfaccia) and Gioco.interfaccia.get(&"fumetto"):
		(Gioco.interfaccia.get(&"fumetto") as Control).modulate.a = 1.0 if si else 0.0


## Il banco di ripiego: tavolo di noce, muro di calce, due luci calde
func _fai_banco() -> void:
	_banco = Node3D.new()
	_banco.position = RIPIEGO
	add_child(_banco)
	Forme.pezzo(_banco, Forme.lastra(2.4, 1.3, 0.05, 0.03), Forme.legno(false), Vector3(0, -0.062, 0))
	var muro := Forme.materiale(Color("d9cbb0"), 0.95)
	muro.albedo_texture = Forme.tessitura("calce", Color("e4ddd0"), Color.WHITE, Vector2.ONE, 0.05)
	muro.uv1_triplanar = true
	Forme.pezzo(_banco, Forme.lastra(5.0, 2.4, 0.04, 0.02), muro, Vector3(0, 0.5, -0.7)).rotation.x = deg_to_rad(90.0)
	var sole := OmniLight3D.new()
	sole.position = Vector3(-0.55, 0.75, 0.3)
	sole.omni_range = 3.0
	sole.light_energy = 0.65
	sole.light_color = Color(1.0, 0.88, 0.7)
	_banco.add_child(sole)
	var cielo := OmniLight3D.new()
	cielo.position = Vector3(0.8, 0.45, 0.45)
	cielo.omni_range = 2.5
	cielo.light_energy = 0.22
	cielo.light_color = Color(0.72, 0.82, 1.0)
	_banco.add_child(cielo)


## Telefono girato o finestra cambiata a metà gesto: si rifà l'inquadratura, sennò il lavoro esce dallo schermo
func _girato() -> void:
	if not gesto:
		return
	if gesto.in_casa and Gioco.camera:
		Gioco.camera.mani(_sguardo(), _campo, 0.0)
	elif is_instance_valid(_camera):
		_camera.global_transform = _sguardo()


func _inquadra(in_casa: bool) -> void:
	var t := _sguardo()
	if in_casa and Gioco.camera:
		Gioco.camera.mani(t, _campo, 0.0 if gesto.calmo else 0.7)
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


## La camera sopra il lavoro, abbastanza lontana perché il gesto stia nella parte libera (in piedi o sdraiato)
func _sguardo() -> Transform3D:
	var schermo := get_viewport().get_visible_rect().size
	var aspetto := maxf(0.3, schermo.x / maxf(1.0, schermo.y))
	var mezzo := tan(deg_to_rad(_campo / 2.0))
	var lontano := maxf(gesto.raggio / (mezzo * aspetto), gesto.alto / (mezzo * 0.72)) * 1.04
	var e := deg_to_rad(gesto.elevazione)
	var meta := gesto.to_global(gesto.centro)
	var davanti := gesto.global_basis.z
	return Transform3D(Basis.IDENTITY, meta + (davanti * cos(e) + Vector3.UP * sin(e)) * lontano).looking_at(meta)


func _abbassa_pannello() -> void:
	if is_instance_valid(Gioco.interfaccia) and Gioco.interfaccia.get(&"pannello"):
		_stato_pannello = Gioco.interfaccia.pannello.stato
		Gioco.interfaccia.pannello.metti_stato(&"linea")


func _fai_strato() -> void:
	_strato = CanvasLayer.new()
	_strato.layer = 5
	add_child(_strato)
	_area = Control.new()
	_area.theme = load("res://ui/tema.tres")
	_area.mouse_filter = Control.MOUSE_FILTER_STOP
	_area.gui_input.connect(_su_area)
	_strato.add_child(_area)
	_scritta = Pezzi.testo(gesto.istruzione, &"Forte")
	_scritta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_scritta.add_theme_color_override(&"font_color", Color("fff6e4"))
	_scritta.add_theme_color_override(&"font_outline_color", Color("2a1c10"))
	_scritta.add_theme_constant_override(&"outline_size", 8)
	_scritta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_area.add_child(_scritta)
	_anello = (load("res://cucina/anello.gd") as GDScript).new()
	_anello.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_anello.size = Vector2(48, 48)
	_area.add_child(_anello)
	_ombra_dito = (load("res://cucina/ombra_dito.gd") as GDScript).new()
	_ombra_dito.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ombra_dito.size = Vector2(56, 56)
	_ombra_dito.visible = false
	_area.add_child(_ombra_dito)
	_esci = Pezzi.bottone("Fai tu, nonna", lascia, &"Pieno")
	_esci.custom_minimum_size = Vector2(180, 48)
	_area.add_child(_esci)
	_libero = Rect2()
	_disponi()


## La parte dello schermo per il gesto: quella che l'interfaccia lascia libera, sotto la barra in alto
func _disponi() -> void:
	var r := get_viewport().get_visible_rect()
	if is_instance_valid(Gioco.interfaccia) and Gioco.interfaccia.has_method(&"libero"):
		var cima: float = Gioco.interfaccia.barra.fondo()
		var l: Rect2 = Gioco.interfaccia.libero()
		# libero() vale anche a metà scorrimento del pannello: si rilegge a ogni fotogramma
		r = Rect2(0, cima, l.size.x, l.size.y - cima)
	if r == _libero:
		return
	_libero = r
	_area.position = r.position
	_area.size = r.size
	_scritta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_scritta.position = Vector2(16, 64)
	_scritta.size = Vector2(r.size.x - 32, 0)
	_anello.position = Vector2(r.size.x / 2.0 - 24, 8)
	_esci.position = Vector2((r.size.x - 180) / 2.0, r.size.y - 64)


## Il punto dello schermo portato sul piano di lavoro
func _sul_piano(p: Vector2) -> Vector3:
	var cam := get_viewport().get_camera_3d()
	var da := gesto.to_local(cam.project_ray_origin(p))
	var verso := gesto.global_basis.inverse() * cam.project_ray_normal(p)  # il lavoro in cucina è girato verso la camera
	if absf(verso.y) < 0.01:
		return gesto.dito
	return da + verso * ((gesto.piano - da.y) / verso.y)


func _su_area(e: InputEvent) -> void:
	if not gesto or _chiude >= 0.0:
		return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			_tastiera = false
			_t_accenno = -1.0
			gesto.premi(_sul_piano(e.position + _area.position))
		else:
			gesto.rilascia()
	elif e is InputEventMouseMotion and gesto.premuto and not _tastiera:
		gesto.muovi(_sul_piano(e.position + _area.position))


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
		_t_accenno = -1.0
		gesto.premi(gesto.guida(_t_tasto))
	elif not giu and _tastiera:
		_tastiera = false
		gesto.rilascia()


func _process(delta: float) -> void:
	_disponi()
	if _tastiera:
		_t_tasto += delta
		gesto.muovi(gesto.guida(_t_tasto))
	_anello.quota = gesto.fatto
	_passo_accenno(delta)
	if _scritta.text != gesto.istruzione and _chiude < 0.0:
		_scritta.text = gesto.istruzione
	if gesto.fatto >= 1.0 and _chiude < 0.0:
		_compiuto()
	elif _chiude >= 0.0:
		_chiude -= delta
		if _chiude < 0.0:
			lascia()


## L'ombra del dito fa vedere il movimento, solo la prima volta e solo finché non si tocca
func _passo_accenno(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	_ombra_dito.visible = _t_accenno >= 0.0 and cam != null
	if not _ombra_dito.visible:
		return
	var p := cam.unproject_position(gesto.to_global(gesto.accenno(_t_accenno)))
	_ombra_dito.position = p - _area.position - _ombra_dito.size / 2.0
	# il primo istante serve alla camera per arrivare
	_t_accenno += minf(delta, 0.1)
	if _t_accenno >= DURATA_ACCENNO:
		_t_accenno = -1.0
		_ombra_dito.visible = false


func _compiuto() -> void:
	_chiude = 2.2
	gesto.rilascia()
	_tastiera = false
	var frase: String = gesto.frase_fine if gesto.frase_fine else FRASI[randi() % FRASI.size()]
	_scritta.text = frase
	_esci.text = "Torna alla ricetta"
	gesto.vibra(60)
	gesto.suono(&"bravo")
	if Gioco.nonna:
		ViaRicette.nonna_dice(frase, {"stato": &"Spiegazione", "perche": "gesto compiuto"})
	Ponte.annuncia(frase)
