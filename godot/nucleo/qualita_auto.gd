extends Node
## A gioco avviato guarda quanto ci mette davvero un fotogramma e, se la scheda grafica non ce la fa, alleggerisce in
## silenzio: prima la scala del solo mondo 3D (100 → 85 → 70 per cento), poi le ombre. Scende soltanto, non risale mai
## (così non oscilla) e l'interfaccia resta sempre a piena misura. Dopo 60 secondi senza tocchi scende a 30 fotogrammi al
## secondo (batteria). A scheda nascosta il browser non chiama più il disegno: non serve altro.
## Attivo nel browser; altrove solo con --auto=1 (nelle prove senza scheda grafica falserebbe le foto).

const SCALE := [1.0, 0.85, 0.70, 0.70, 0.70]  ## per gradino
const ULTIMO := 4  ## 3 = ombre piccole e secche, 4 = senza ombre
const LENTO := 1.0 / 26.0  ## secondi per fotogramma oltre i quali si scende (mediana)
const FINESTRA := 4.0  ## secondi misurati per volta
const FINESTRE_LENTE := 2  ## di fila, per non farsi ingannare da un intoppo di caricamento
const ASSESTA := 3.0  ## secondi di attesa dopo il via e dopo ogni gradino
const FERMO_DOPO := 60.0  ## secondi senza tocchi
const FPS_FERMO := 30

var gradino := 0
var _campioni := PackedFloat32Array()
var _tempo := 0.0
var _attesa := ASSESTA
var _lente := 0
var _quieto := 0.0
var _scala_base := 1.0
var _misura := false
var _ultimo_usec := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var chiesto := Avvio.parametro("auto")
	if chiesto == "0" or (chiesto != "1" and not OS.has_feature("web")):
		set_process(false)
		set_process_input(false)
		return
	_scala_base = get_viewport().scaling_3d_scale
	Eventi.tutto_pronto.connect(func() -> void: _misura = true)
	# principale.gd rimette la sua scala quando cambiano le scelte: si ripassa dopo di lui
	Preferenze.cambiate.connect(func() -> void:
		_scala_base = get_viewport().scaling_3d_scale
		_applica.call_deferred())


func _input(_e: InputEvent) -> void:
	_quieto = 0.0
	if Engine.max_fps == FPS_FERMO:
		Engine.max_fps = 0
		_riparti()


func _process(_delta: float) -> void:
	# il tempo vero: il delta del motore è tagliato quando i fotogrammi sono lentissimi
	var adesso := Time.get_ticks_usec()
	var dt := (adesso - _ultimo_usec) / 1000000.0 if _ultimo_usec > 0 else 0.0
	_ultimo_usec = adesso
	_quieto += dt
	if _quieto > FERMO_DOPO:
		Engine.max_fps = FPS_FERMO
		return
	if _misura and gradino < ULTIMO and campione(dt):
		_applica()


## Un fotogramma durato `dt` secondi: torna vero quando si è appena sceso di un gradino. Sta a parte per le prove.
func campione(dt: float) -> bool:
	# oltre due secondi non è lentezza: la scheda era nascosta o il telefono in pausa
	if dt <= 0.0 or dt > 2.0:
		return false
	if _attesa > 0.0:
		_attesa -= dt
		return false
	_campioni.append(dt)
	_tempo += dt
	if _tempo < FINESTRA or _campioni.size() < 3:
		return false
	_campioni.sort()
	var mediana := _campioni[_campioni.size() / 2]
	_campioni.clear()
	_tempo = 0.0
	_lente = _lente + 1 if mediana > LENTO else 0
	if _lente < FINESTRE_LENTE or gradino >= ULTIMO:
		return false
	gradino += 1
	_lente = 0
	_riparti()
	return true


func _riparti() -> void:
	_campioni.clear()
	_tempo = 0.0
	_attesa = ASSESTA


func _applica() -> void:
	get_viewport().scaling_3d_scale = _scala_base * float(SCALE[gradino])
	if gradino >= 3:
		RenderingServer.directional_shadow_atlas_set_size(1024, true)
		RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_HARD)
	if gradino >= 4:
		for l: Node in get_tree().root.find_children("*", "DirectionalLight3D", true, false):
			(l as DirectionalLight3D).shadow_enabled = false
