class_name EffettiSonori
extends Node
## Gli effetti: interfaccia, gesti della nonna, passi secondo il terreno, versi degli animali.
## Ogni nome ha una o più varianti (audio/effetti/<nome>_<n>.ogg): mai due volte di fila la stessa,
## con un filo di differenza di tono e volume, così niente suona ripetuto a macchina.

const CARTELLA := "res://audio/effetti/"
const PORTATA_M := 6.0  ## entro questa distanza un effetto si sente pieno
const TONO := 0.06  ## ± variazione
const VOLUME_DB := 2.0  ## ± variazione
const GESTI: Array[StringName] = [&"farina", &"taglio", &"secchio_giu", &"secchio_su", &"versa_acqua", &"legna", &"mescola",
	&"vapore", &"zappa", &"semina", &"soffia", &"passo_ghiaia"]
const ANIMALI: Array[StringName] = [&"asino", &"cane", &"gatto", &"gallina", &"gallo", &"pulcino"]
const ALTRI_NOMI := {&"secchio_acqua": &"secchio_su", &"versa": &"versa_acqua"}
const INTERFACCIA: Array[StringName] = [&"tocco", &"pagina", &"timer", &"festa", &"sfrigolio"]
const SUOLI: Array[StringName] = [&"ghiaia", &"terra", &"erba", &"foglie", &"bagnato", &"pietra", &"cotto"]
const RIBATTUTA_MS := 90  ## lo stesso suono non riparte prima
const UNA_SOLA_MS := 700  ## timer e festa: li annunciano in due, si sentono una volta

var _varianti: Dictionary = {}  ## nome → Array[AudioStream]
var _ultima: Dictionary = {}
var _quando: Dictionary = {}
var _piani: Array[AudioStreamPlayer] = []
var _nello_spazio: Array[AudioStreamPlayer3D] = []
var _turno := 0
var _turno3 := 0


func _ready() -> void:
	for i in 6:
		var p := AudioStreamPlayer.new()
		p.bus = &"Effetti"
		add_child(p)
		_piani.append(p)
		var q := AudioStreamPlayer3D.new()
		q.bus = &"Effetti"
		q.unit_size = PORTATA_M
		q.max_distance = 45.0
		q.attenuation_filter_db = 0.0
		add_child(q)
		_nello_spazio.append(q)
	Eventi.gesto.connect(gesto)
	Eventi.passo_nonna.connect(passo)
	Eventi.timer_finito.connect(func(_s: String) -> void: suona(&"timer"))
	Eventi.ricetta_finita.connect(func(_s: String) -> void: suona(&"festa"))
	Eventi.passo_ricetta.connect(func(_s: String, _i: int, p: Dictionary) -> void:
		if str(p.get("azione", "")) == "fry":
			suona(&"sfrigolio"))


## Che suolo c'è sotto un piede (metri, origine al pozzo): l'aia di pietra attorno al pozzo, la ghiaia verso il mare,
## il cotto in casa, altrove terra e un poco d'erba; con la pioggia è bagnato, d'autunno ci sono le foglie.
static func suolo(dove: Vector3, in_casa: bool, stagione: StringName, tempo: StringName) -> StringName:
	if in_casa:
		return &"cotto"
	if tempo == &"pioggia":
		return &"bagnato"
	var piano := Vector2(dove.x, dove.z)
	if piano.length() < 6.5:
		return &"pietra"
	if dove.z > 24.0:
		return &"ghiaia"
	if stagione == &"autunno":
		return &"foglie"
	return &"erba" if dove.x < -12.0 else &"terra"


## Un suono senza posto (interfaccia, timer, festa)
func suona(nome: StringName) -> void:
	var soglia := UNA_SOLA_MS if nome in [&"timer", &"festa", &"sfrigolio"] else RIBATTUTA_MS
	var stream := _prendi(nome, soglia)
	if stream == null:
		return
	_turno = (_turno + 1) % _piani.size()
	var p := _piani[_turno]
	p.stream = stream
	p.pitch_scale = 1.0 if nome in [&"timer", &"festa"] else randf_range(1.0 - TONO, 1.0 + TONO)
	p.volume_db = randf_range(-VOLUME_DB, 0.0)
	p.play()


## Un suono nel mondo, al punto dato
func suona_qui(nome: StringName, dove: Vector3, volume_db: float = 0.0) -> void:
	var stream := _prendi(nome, RIBATTUTA_MS)
	if stream == null:
		return
	_turno3 = (_turno3 + 1) % _nello_spazio.size()
	var p := _nello_spazio[_turno3]
	p.stream = stream
	p.pitch_scale = randf_range(1.0 - TONO, 1.0 + TONO)
	p.volume_db = volume_db + randf_range(-VOLUME_DB, 0.0)
	p.position = dove
	p.play()
	Suoni.riflessi(stream, &"Effetti", p.volume_db, p.pitch_scale, dove)


func gesto(nome: StringName, dove: Vector3) -> void:
	suona_qui(ALTRI_NOMI.get(nome, nome), dove)


func passo(dove: Vector3, in_casa: bool) -> void:
	var s := suolo(dove, in_casa, Ambiente.stagione, Ambiente.tempo)
	# la clip può annunciare anche «passo_ghiaia» nello stesso istante: conta il passo vero
	_quando[&"passo_ghiaia"] = Time.get_ticks_msec()
	suona_qui(StringName("passo_" + s), dove, -4.0)


## Quante varianti ha un nome (0 = nessun suono)
func quante(nome: StringName) -> int:
	return _carica(nome).size()


func _carica(nome: StringName) -> Array:
	if not _varianti.has(nome):
		var lista: Array = []
		var n := 1
		while ResourceLoader.exists("%s%s_%d.ogg" % [CARTELLA, nome, n]):
			lista.append(load("%s%s_%d.ogg" % [CARTELLA, nome, n]))
			n += 1
		if lista.is_empty():
			return lista  # il pacco può arrivare dopo: non si ricorda il vuoto
		_varianti[nome] = lista
	return _varianti[nome]


func _prendi(nome: StringName, soglia_ms: int) -> AudioStream:
	if not Suoni.canali.effetti.on or not Suoni.sbloccato or Suoni.nascosta:
		return null
	var ora := Time.get_ticks_msec()
	if _quando.has(nome) and ora - int(_quando[nome]) < soglia_ms:
		return null
	var lista := _carica(nome)
	if lista.is_empty():
		return null
	_quando[nome] = ora
	var i := randi() % lista.size()
	if lista.size() > 1 and i == int(_ultima.get(nome, -1)):
		i = (i + 1) % lista.size()
	_ultima[nome] = i
	return lista[i]
