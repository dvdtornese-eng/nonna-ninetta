extends Control
## Il banco di prova delle viste: un pannello che scorre, come quello dell'interfaccia, senza la masseria.
## Serve a fotografarle e toccarle finché il pannello vero non c'è (strumenti del regista, `--prova=…`).
## `--foto-dir=<cartella>` mette nelle carte le foto già scaricate (<id>m.img e <id>.img).

const LARGO := 600.0  ## da qui in su il pannello sta a destra
const PANNELLO := 392.0

var _vista := &"archivio"
var _scorre: ScrollContainer
var _corpo: MarginContainer
var _pannello: PanelContainer
var _chat: Control


func _enter_tree() -> void:
	Gioco.interfaccia = self


func _ready() -> void:
	get_window().content_scale_factor = Preferenze.densita
	theme = load("res://ui/tema.tres")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sfondo := ColorRect.new()
	sfondo.color = Color("2b4a57")
	sfondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(sfondo)
	_pannello = PanelContainer.new()
	_pannello.theme_type_variation = &"Carta"
	add_child(_pannello)
	var margini := MarginContainer.new()
	for lato: String in ["left", "right", "bottom"]:
		margini.add_theme_constant_override("margin_" + lato, 14)
	_pannello.add_child(margini)
	var colonna := VBoxContainer.new()
	margini.add_child(colonna)
	_scorre = ScrollContainer.new()
	_scorre.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scorre.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scorre.follow_focus = true
	colonna.add_child(_scorre)
	_corpo = MarginContainer.new()
	_corpo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for lato: String in ["left", "right", "top", "bottom"]:
		_corpo.add_theme_constant_override("margin_" + lato, 4)
	_corpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scorre.add_child(_corpo)
	if ResourceLoader.exists("res://ui/chat/chat.tscn") and Avvio.parametro("chat", "1") == "1":
		_chat = (load("res://ui/chat/chat.tscn") as PackedScene).instantiate()
		colonna.add_child(_chat)
	resized.connect(_disponi)
	_disponi()
	_metti_foto()
	if Avvio.parametro("prova") != "":
		add_child((load("res://prove/regista.gd") as GDScript).new())
	Ricettario.caricato.connect(func() -> void: Eventi.mondo_pronto.emit(), CONNECT_ONE_SHOT)
	apri(StringName(Avvio.parametro("vista", "archivio").get_slice("/", 0)), Avvio.parametro("vista").get_slice("/", 1))


func _disponi() -> void:
	var largo := size.x >= LARGO
	_pannello.position = Vector2(size.x - PANNELLO - 8.0, 8.0) if largo else Vector2.ZERO
	_pannello.size = Vector2(PANNELLO, size.y - 16.0) if largo else size


func apri(vista_nuova: StringName, slug: String = "") -> void:
	var percorso := "res://ui/viste/%s.tscn" % vista_nuova
	if not ResourceLoader.exists(percorso):
		print("BANCO vista che manca: ", vista_nuova)
		return
	for v in _corpo.get_children():
		_corpo.remove_child(v)
		v.queue_free()
	_vista = vista_nuova
	var v: Vista = (load(percorso) as PackedScene).instantiate()
	_corpo.add_child(v)
	v.mostra(slug)
	_scorre.scroll_vertical = 0
	Eventi.vista_cambiata.emit(vista_nuova, slug)


func vista() -> StringName:
	return _vista


func avviso(testo: String) -> void:
	print("BANCO avviso: ", testo)


func libero() -> Rect2:
	return get_viewport_rect()


## Scorre il pannello (nelle prove: {"chiama":["Gioco.interfaccia","scorri",[600]]})
func scorri(y: int) -> void:
	_scorre.scroll_vertical = y


## Fa finire subito il timer del passo (per fotografare «Tempo!»)
func finisci_timer() -> void:
	var v := _corpo.get_child(0)
	var t: TimerCucina = v.get("_timer")
	t.orologio = func() -> float: return Time.get_unix_time_from_system() + 1.0e6


func stato() -> String:
	var v := _corpo.get_child(0)
	var vive := 0
	for n in v.find_children("*", "Control", true, false):
		if n is ElencoRicette:
			vive += (n as ElencoRicette).carte_vive()
	return "vista=%s carte=%d scorrimento=%d alto=%d" % [_vista, vive, _scorre.scroll_vertical, int(v.size.y)]


func _metti_foto() -> void:
	var cartella := Avvio.parametro("foto-dir")
	if cartella == "":
		return
	for f in DirAccess.get_files_at(cartella):
		var id := f.get_basename()
		var mini := id.ends_with("m")
		var img := FotoRete.immagine(FileAccess.get_file_as_bytes(cartella.path_join(f)))
		if img:
			img.generate_mipmaps()
			var url := Rete.gioco("ricettario.php?azione=media&id=%d%s" % [int(id.trim_suffix("m")), "&m=1" if mini else ""])
			FotoRete._tenute[url] = ImageTexture.create_from_image(img)
