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
	&"vapore", &"zappa", &"semina", &"soffia", &"passo_ghiaia", &"barattolo", &"olive", &"posa", &"impasto",
	&"coltello", &"spolvera", &"mattarello", &"orecchietta", &"piatto", &"bicchiere", &"cesto", &"tonfo", &"versa_fine",
	&"forno_apre", &"forno_chiude", &"pala"]
const ANIMALI: Array[StringName] = [&"asino", &"cane", &"gatto", &"gallina", &"gallo", &"pulcino"]
const ALTRI_NOMI := {&"secchio_acqua": &"secchio_su", &"versa": &"versa_acqua", &"impasta": &"impasto", &"forno_pala": &"pala"}
const INTERFACCIA: Array[StringName] = [&"tocco", &"pagina", &"timer", &"festa", &"bravo",
	&"foglio", &"voltapagina"]
const CASA: Array[StringName] = [&"porta"]  ## la porta, quando la nonna entra o esce
const CONTINUI: Array[StringName] = [&"mestolo", &"versa", &"friggere", &"secchiata"]  ## vedi continuo()
const SUOLI: Array[StringName] = [&"ghiaia", &"terra", &"erba", &"foglie", &"bagnato", &"pietra", &"cotto"]
const PIU_PIANO := {&"gallo": -4.0}  ## dB: il canto registrato usciva sopra la voce della nonna
const RIBATTUTA_MS := 90  ## lo stesso suono non riparte prima
const UNA_SOLA_MS := 700  ## timer e festa: li annunciano in due, si sentono una volta
const CICLO_SU_S := 0.12  ## un suono continuo entra in questo tempo…
const CICLO_GIU_S := 0.3  ## …e sfuma in questo
## gesto che apre un ciclo → [ciclo, intensità, dopo quanti secondi si chiude da sé se «versa_fine» non arriva (clip interrotta)]
const VERSATE := {
	&"versa_vino": [&"versa", 0.7, 4.5],  # in cantina si versa in 3,25 s
	&"versa_acqua": [&"secchiata", 0.85, 3.5],  # al pozzo il secchio si svuota in 2,4 s
}

var _varianti: Dictionary = {}  ## nome → Array[AudioStream]
var _ultima: Dictionary = {}
var _quando: Dictionary = {}
var _piani: Array[AudioStreamPlayer] = []
var _nello_spazio: Array[AudioStreamPlayer3D] = []
var _turno := 0
var _turno3 := 0
var _continui: Dictionary = {}  ## nome → {"p": lettore, "ora": 0…1, "meta": 0…1}
var _versate: Dictionary = {}  ## ciclo → quante volte è stato aperto (per non chiudere la versata dopo)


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
	# mandata via a metà la clip torna indietro senza «versa_fine»: quando parte, ciò che versava si chiude
	Eventi.nonna_partita.connect(func(_luogo: StringName) -> void:
		for v: Array in VERSATE.values():
			continuo(v[0], 0.0))
	Eventi.timer_finito.connect(func(_s: String) -> void: suona(&"timer"))
	Eventi.ricetta_finita.connect(func(_s: String) -> void: suona(&"festa"))
	# il passaggio è dietro il velo nero: la porta si sente soltanto, per questo senza posto nel mondo
	Eventi.dentro_fuori.connect(func(_dentro: bool) -> void: suona(&"porta"))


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
	var soglia := UNA_SOLA_MS if nome in [&"timer", &"festa", &"porta"] else RIBATTUTA_MS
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


## Un suono che dura (mestolo nella pentola, filo d'acqua): `quanto` 0…1 è l'intensità, 0 lo sfuma e lo ferma.
## Si può chiamare a ogni fotogramma. Con `dove` il suono sta nel mondo. Il file è <nome>_1.ogg, suonato in ciclo.
func continuo(nome: StringName, quanto: float, dove: Variant = null) -> void:
	quanto = clampf(quanto, 0.0, 1.0)
	var c: Dictionary = _continui.get(nome, {})
	if c.is_empty():
		var lista := _carica(nome) if quanto > 0.0 else []
		if lista.is_empty():
			return
		var stream := (lista[0] as AudioStreamOggVorbis).duplicate() as AudioStreamOggVorbis
		stream.loop = true
		var p: Node
		if dove is Vector3:
			var q := AudioStreamPlayer3D.new()
			q.unit_size = PORTATA_M
			q.max_distance = 45.0
			q.attenuation_filter_db = 0.0
			p = q
		else:
			p = AudioStreamPlayer.new()
		p.set("bus", &"Effetti")
		p.set("stream", stream)
		add_child(p)
		c = {"p": p, "ora": 0.0, "meta": 0.0}
		_continui[nome] = c
	c.meta = quanto
	if dove is Vector3 and c.p is AudioStreamPlayer3D:
		(c.p as AudioStreamPlayer3D).position = dove


## Intensità che si sente adesso (0 = fermo): serve alle prove
func quanto_continuo(nome: StringName) -> float:
	return _continui[nome].ora if _continui.has(nome) else 0.0


func _process(delta: float) -> void:
	var si_sente: bool = Suoni.canali.effetti.on and Suoni.sbloccato and not Suoni.nascosta
	for c: Dictionary in _continui.values():
		var meta: float = c.meta if si_sente else 0.0
		if c.ora == 0.0 and meta == 0.0:
			continue
		c.ora = move_toward(c.ora, meta, delta / (CICLO_SU_S if meta > c.ora else CICLO_GIU_S))
		var p: Node = c.p
		if c.ora == 0.0:
			p.call("stop")
			continue
		p.set("volume_db", linear_to_db(c.ora))
		p.set("pitch_scale", lerpf(0.92, 1.05, c.ora))  # più forte, un poco più chiaro
		if not p.get("playing"):
			p.call("play")


func gesto(nome: StringName, dove: Vector3) -> void:
	# il vino in cantina e il secchio al pozzo si sentono finché la clip non dice «versa_fine»
	if VERSATE.has(nome):
		_versa(nome, dove)
		return
	if nome == &"versa_fine":
		for v: Array in VERSATE.values():
			continuo(v[0], 0.0)
	suona_qui(ALTRI_NOMI.get(nome, nome), dove, PIU_PIANO.get(nome, 0.0))


func _versa(nome: StringName, dove: Vector3) -> void:
	var ciclo: StringName = VERSATE[nome][0]
	var questa: int = int(_versate.get(ciclo, 0)) + 1
	_versate[ciclo] = questa
	continuo(ciclo, VERSATE[nome][1], dove)
	get_tree().create_timer(VERSATE[nome][2]).timeout.connect(func() -> void:
		if questa == _versate[ciclo]:
			continuo(ciclo, 0.0))


func passo(dove: Vector3, in_casa: bool) -> void:
	var s := suolo(dove, in_casa, Ambiente.stagione, Ambiente.tempo)
	suona_qui(StringName("passo_" + s), dove, -4.0)
	# la clip può annunciare anche «passo_ghiaia» nello stesso istante: conta il passo vero. Si segna dopo averlo
	# suonato, sennò sulla ghiaia il passo vero si zittiva da sé
	_quando[&"passo_ghiaia"] = Time.get_ticks_msec()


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
