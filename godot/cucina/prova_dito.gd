extends Node
## Solo per le prove: gioca i gesti nel gioco intero con un dito vero (eventi del mouse, come chi gioca) e fotografa
## all'inizio, a metà e alla fine. Si avvia col regista:
##   {"chiama":["Principale/Mondo/CucinaMani","prova_dito",["/tmp/foto",["knead","cut"]]]} e poi {"aspetta":…}
## "frisa#3" gioca il passo 3 (da zero) di quella ricetta, col testo vero di prove/dati/ricettario.json.
## Modi: "trascina" (predefinito), "fermo" (dito fermo), "tocchi" (tocco ripetuto), "gira" (finestra girata a metà). Scrive righe «PROVA gesto».

const TESTI := {"knead": "Impasta la semola", "cut": "Affetta le zucchine", "stir": "Mescola le fave", "pour": "Versa l'olio",
	"water": "Aggiungi l'acqua", "sprinkle": "Spolvera il sale", "roll": "Stendi la sfoglia", "shape": "Forma le orecchiette",
	"plate": "Impiatta le fave", "oven": "Inforna i pasticciotti", "fry": "Friggi le pittule", "pick": "Sgrana le fave", "taste": "Assaggia il sugo"}
const MOSSE := 4  ## movimenti del dito per fotogramma (qui si disegna piano)
const PASSO_S := 0.04

var mani: CucinaMani
var _giu := false
var _dove := Vector2.ZERO


func gioca(cartella: String, azioni: Array, modo: String) -> void:
	Input.use_accumulated_input = false
	get_viewport().scaling_3d_scale = 0.6  # qui non c'è scheda grafica
	for a: String in azioni:  # "stir" oppure "stir:fermo"
		await _uno(cartella, a.get_slice(":", 0), a.get_slice(":", 1) if ":" in a else modo)
	print("PROVA gesto FINITI")


## Il passo di prova: finto per un'azione («cut»), vero per «slug#numero»
static func passo_di(nome: String) -> Dictionary:
	if not "#" in nome:
		return {"azione": nome, "testo": TESTI[nome]}
	var dati: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://prove/dati/ricettario.json"))
	for r: Dictionary in dati.ricette:
		if r.slug == nome.get_slice("#", 0):
			var passo: Dictionary = (r.passi[int(nome.get_slice("#", 1))] as Dictionary).duplicate()
			passo["ricetta"] = r.titolo
			passo["ingredienti"] = ", ".join((r.ingredienti as Array).map(func(i: Dictionary) -> String: return str(i.nome)))
			return passo
	return {}


func _uno(cartella: String, nome: String, modo: String) -> void:
	var passo := passo_di(nome)
	var azione := str(passo.azione)
	nome = nome.replace("#", "-")
	mani.comincia(passo, Callable())
	var g := mani.gesto
	await _arriva()
	await _foto("%s/%s_0.png" % [cartella, nome])
	if azione in ["cut", "roll", "oven"]:
		var scia: PackedVector2Array = (mani.get(&"_ombra_dito") as Control).get(&"scia")
		print("PROVA gesto %s traccia=%d toccato=%s t=%.2f" % [azione, scia.size(), mani.get(&"_toccato"), mani.get(&"_t_accenno")])
	var meta := false
	var t := 0.0
	var giri := 0
	var inizio := Time.get_ticks_msec()
	get_viewport().disable_3d = true  # si disegna solo per le foto: qui ogni fotogramma 3D costa secondi
	while mani.gesto == g and g.fatto < 1.0 and Time.get_ticks_msec() - inizio < 40000:
		giri += 1
		match modo:
			"fermo":
				if not _giu:
					_premi(g, g.guida(0.0))
			"tocchi":
				if giri % 8 == 1:
					_premi(g, g.guida(t))
					_alza()
				t += PASSO_S * 8
			_:
				for i in MOSSE:
					_mossa(g, t)
					t += PASSO_S
					if g.fatto >= 1.0:
						break
		await get_tree().process_frame
		if not meta and g.fatto >= 0.5:
			meta = true
			if modo == "gira":
				var prima := g.fatto
				mani.prova_gira(int(get_viewport().get_visible_rect().size.y), int(get_viewport().get_visible_rect().size.x))
				await _fotogrammi(4)
				_alza()  # il dito si rialza, come quando si gira il telefono
				await _arriva()
				get_viewport().disable_3d = true
				await _foto("%s/%s_girato.png" % [cartella, nome])
				get_viewport().disable_3d = true
				print("PROVA gesto %s girato %s prima=%.2f dopo=%.2f" % [azione, get_viewport().get_visible_rect().size, prima, g.fatto])
			await _foto("%s/%s_1.png" % [cartella, nome])
	_alza()
	await _fotogrammi(2)  # la riuscita la annuncia la cucina al suo fotogramma
	mani.set(&"_chiude", 60.0)  # il gesto resta a schermo per la foto
	print("PROVA gesto %s %s fatto=%.2f giri=%d chiamate=%d triangoli=%d" % [nome, modo, g.fatto, giri,
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
	await _foto("%s/%s_2.png" % [cartella, nome])
	mani.lascia()
	await _fotogrammi(3)


## Un passo del dito, come lo farebbe chi gioca (senza toccare lo stato del gesto)
func _mossa(g: GestoMani, t: float) -> void:
	var azione := str(g.passo.azione)
	if azione == "shape" and not g.has_method(&"_primo"):
		azione = "fry"  # le pittule col cucchiaio
	match azione:
		"oven":
			var fase: int = g.get(&"_fase")
			var u := fmod(t, 0.8) / 0.64
			var p: Vector3 = [Vector3(0, g.piano, 0.25 - u * 0.3), Vector3(0, g.piano, -0.05 + u * 0.3), Vector3(0.15 - u * 0.3, g.piano, 0.1)][fase]
			_tratto(g, p, u <= 1.0)
		"shape":
			var i: int = g.call(&"_primo")
			var u := fmod(t, 0.8)
			if i >= 0:
				_tratto(g, g.call(&"posto", i) + Vector3(0, g.piano, sin(u * 16.0) * 0.022), u < 0.7)
		"pick":
			var i: int = (g.get(&"_stato") as PackedInt32Array).find(0)
			var u := fmod(t, 0.8) / 0.6
			if i >= 0:
				var da: Vector3 = (g.call(&"_sul_tavolo", i) as Transform3D).origin
				_tratto(g, da.lerp(g.get(&"CIOTOLA"), minf(u, 1.0)), u <= 1.2)
		"pour", "water", "sprinkle":
			if not _giu:
				_premi(g, g.guida(t))
			else:
				_muovi(g, g.guida(t))
		_:
			_tratto(g, g.guida(t), true)


func _tratto(g: GestoMani, p: Vector3, giu: bool) -> void:
	if not giu:
		_alza()
	elif not _giu:
		_premi(g, p)
	else:
		_muovi(g, p)


func _schermo(g: GestoMani, p: Vector3) -> Vector2:
	return get_tree().root.get_final_transform() * get_viewport().get_camera_3d().unproject_position(g.to_global(p))


func _premi(g: GestoMani, p: Vector3) -> void:
	_dove = _schermo(g, p)
	_giu = true
	_bottone(true)


func _alza() -> void:
	if _giu:
		_giu = false
		_bottone(false)


func _bottone(giu: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = giu
	e.position = _dove
	e.global_position = _dove
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if giu else 0
	Input.parse_input_event(e)


func _muovi(g: GestoMani, p: Vector3) -> void:
	var nuovo := _schermo(g, p)
	var e := InputEventMouseMotion.new()
	e.position = nuovo
	e.global_position = nuovo
	e.relative = nuovo - _dove
	e.button_mask = MOUSE_BUTTON_MASK_LEFT
	_dove = nuovo
	Input.parse_input_event(e)


func _fotogrammi(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## Aspetta, senza disegnare il 3D, che la camera sia arrivata sul lavoro
func _arriva() -> void:
	get_viewport().disable_3d = true
	var n := 0
	while n < 400 and get_viewport().get_camera_3d().global_position.distance_to((mani.call(&"_sguardo") as Transform3D).origin) > 0.04:
		n += 1
		await get_tree().process_frame
	get_viewport().disable_3d = false


func _foto(dove: String) -> void:
	var spento := get_viewport().disable_3d
	get_viewport().disable_3d = false
	await _fotogrammi(2)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dove)
	get_viewport().disable_3d = spento
	print("PROVA gesto foto ", dove.get_file())
