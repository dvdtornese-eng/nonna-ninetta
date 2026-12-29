extends Node
## Prepara in anticipo, un poco a fotogramma, quello che il primo «Lo faccio io» (e il primo «Servi in tavola»)
## farebbe tutto insieme, inchiodando la pagina per un decimo o due di secondo: gli script dei gesti, le grane di
## legno e coccio, le maglie del cibo e le fette della ricetta che si sta guardando. A coda vuota non resta acceso.

const Cibo := preload("res://cucina/cibo.gd")
const Portata := preload("res://cucina/portata.gd")
const ManiNonna := preload("res://cucina/mani_nonna.gd")
const BILANCIO_US := 4000  ## quanto lavoro per fotogramma (uno script o una maglia vanno interi)
const RESPIRO := 8  ## fotogrammi liberi per ogni lavoro lungo: sedici script di fila erano un secondo a scatti
## gli shader dei gesti
const SHADER := ["acqua", "olio", "bollore", "liquido", "pasta", "fiamma_bassa", "fondo"]
## tutti i gesti, anche quelli scelti dalle parole del passo
const GESTI := ["impasta", "rigira", "taglia", "mescola", "versa", "stendi", "forma", "cucchiaio", "stampini", "impiatta",
	"forno", "friggi", "monda", "assaggia", "lessa", "riscalda", "spalma"]

static var _tenuti: Array[Resource] = []  ## gli script caricati: se nessuno li tiene si ricompilano

var coda: Array[Callable] = []  ## ogni lavoro rende vero quando ha finito
var _di_sempre := false
var _respiro := 0  ## fotogrammi che restano da lasciare liberi


func _ready() -> void:
	set_process(false)
	Eventi.tutto_pronto.connect(di_sempre)
	Eventi.vista_cambiata.connect(func(v: StringName, slug: String) -> void:
		if v == &"ricetta" or v == &"cucina":
			ricetta(Ricettario.ricetta(slug)))


## Ciò che serve a qualunque ricetta
func di_sempre() -> void:
	if _di_sempre:
		return
	_di_sempre = true
	for nome: String in GESTI:
		_accoda(func() -> bool:
			_tenuti.append(load("res://cucina/gesti/%s.gd" % nome))
			return true)
	if ManiNonna.ci_sono():
		_accoda(func() -> bool: return ManiNonna.ritaglio_a_fette(BILANCIO_US, Gioco.nonna))
		for posa: StringName in ManiNonna.POSE:
			for lato: int in [1, -1]:
				_accoda(ManiNonna.scalda_posa.bind(lato, posa))
	_accoda(_fai_vedere_shader)
	for chiave: String in Forme.GRANE:
		var g: Array = Forme.GRANE[chiave]
		_accoda(Forme.tessitura_a_fette.bind(chiave, g[0], g[1], g[2], g[3], g[4], BILANCIO_US))


## Uno shader si compila la prima volta che si disegna, e il gesto si inchioderebbe: si fanno disegnare una volta
## tutti, su un francobollo di un millimetro davanti alla camera, per mezzo secondo
func _fai_vedere_shader() -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return true
	var piano := PlaneMesh.new()
	piano.size = Vector2.ONE * 0.0004
	piano.orientation = PlaneMesh.FACE_Z
	for nome: String in SHADER:
		var m := ShaderMaterial.new()
		m.shader = load("res://cucina/%s.gdshader" % nome)
		if nome == "pasta":  # lui la misura della maglia non la guarda: senza, è una palla di 10 cm davanti agli occhi
			m.set_shader_parameter(&"raggio", 0.0002)
		var n := MeshInstance3D.new()
		n.mesh = piano
		n.material_override = m
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		camera.add_child(n)
		n.position = Vector3(0, 0, -camera.near - 0.05)
		get_tree().create_timer(0.5).timeout.connect(n.queue_free)
	if ManiNonna.ci_sono():
		# anche le mani: la loro forma «stretta» ha un programma suo, da compilare prima del primo gesto
		var mano := ManiNonna.nuova(1, &"presa")
		ManiNonna.stringi(mano, 0.5)
		mano.scale = Vector3.ONE * 0.001
		camera.add_child(mano)
		mano.position = Vector3(0, 0, -camera.near - 0.05)
		get_tree().create_timer(0.5).timeout.connect(mano.queue_free)
	return true


## Il cibo di quella ricetta: il suo piatto, quello che nomina e le fette di ciò che si taglia
func ricetta(r: Dictionary) -> void:
	if r.is_empty():
		return
	di_sempre()
	var titolo := str(r.get("titolo", "")).to_lower()
	var nomi := PackedStringArray()
	for i: Dictionary in r.get("ingredienti", []):
		nomi.append(str(i.get("nome", "")))
	var ingredienti := ", ".join(nomi).to_lower()
	var riga := Portata.riga_di(titolo, "", ingredienti)
	if str(riga[1]) != "":
		var g := Portata.grana_fondo(str(riga[1]))
		_accoda(Forme.tessitura_a_fette.bind(g[0], g[1], g[2], g[3], g[4], g[5], BILANCIO_US))
	var cibi := Cibo.quali(titolo + ", " + ingredienti)
	for c: Array in riga[2]:
		cibi.append(c[0])
	for nome: StringName in cibi:
		_accoda(func() -> bool:
			Cibo.maglia(nome)
			return true)
	var taglia: GDScript = load("res://cucina/gesti/taglia.gd")
	for p: Dictionary in r.get("passi", []):
		if str(p.get("azione", "")) == "cut":
			var cosa: StringName = taglia.call(&"di_che_cosa", str(p.get("testo", "")).to_lower(), titolo, ingredienti)
			_accoda(Callable(taglia, &"scalda").bind(cosa))


func _accoda(lavoro: Callable) -> void:
	coda.append(lavoro)
	set_process(true)


func _process(_delta: float) -> void:
	if _respiro > 0:
		_respiro -= 1
		return
	var inizio := Time.get_ticks_usec()
	while not coda.is_empty() and Time.get_ticks_usec() - inizio < BILANCIO_US:
		if coda[0].call():
			coda.pop_front()
	if Time.get_ticks_usec() - inizio > BILANCIO_US * 3:
		_respiro = RESPIRO
	if coda.is_empty():
		set_process(false)
