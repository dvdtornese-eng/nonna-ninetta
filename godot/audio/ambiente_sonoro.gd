class_name AmbienteSonoro
extends Node
## Il suono della masseria: cicli sintetici (sintesi.py) il cui livello segue ora, stagione, tempo, vento e dentro/fuori,
## più voci sparse (uccelli, galline, asino) ognuna dal suo posto. Ciò che ha un posto suona da lì: il mare a sud,
## il focolare in casa, il pollaio a est. Un ciclo che non si sente è fermo.

const CARTELLA := "res://audio/effetti/"
const OGNI_S := 0.2  ## ogni quanto si ricalcolano i livelli
const SFUMA_S := 1.5
## nome → [dB al massimo, posti (vuoto = tutt'attorno), portata in metri]
const CICLI := {
	&"mare": [-6.0, [Vector3(-14, -2.0, 38), Vector3(16, -2.0, 38)], 22.0],
	&"vento": [-12.0, [], 0.0],
	&"cicale": [-19.0, [], 0.0],
	&"grilli": [-21.0, [], 0.0],
	&"pioggia": [-9.0, [], 0.0],
	&"fuoco": [-5.0, [Vector3(0.09, Quote.INTERNI_Y + 0.5, -2.25)], 2.5],
}
## voci sparse: [varianti, attesa minima, massima (s), posto, sparpagliamento (m), dB]
const SPARSE := {
	&"uccello": [4, 4.0, 14.0, Vector3(-4, 4.0, -8), 16.0, -12.0],
	&"gallina": [3, 7.0, 25.0, Vector3(7, 0.4, 0), 3.0, -10.0],
	&"asino": [2, 70.0, 200.0, Vector3(16, 1.2, 28.5), 0.5, -4.0],
}

var _cicli: Dictionary = {}  ## nome → Array di lettori
var _adesso: Dictionary = {}  ## nome → livello lineare attuale
var _attese: Dictionary = {}
var _conto := 0.0
var _sparse: AudioStreamPlayer3D


func _ready() -> void:
	_sparse = AudioStreamPlayer3D.new()
	_sparse.bus = &"Ambiente"
	_sparse.unit_size = 8.0
	_sparse.max_distance = 70.0
	add_child(_sparse)
	for nome: StringName in SPARSE:
		_attese[nome] = randf_range(2.0, SPARSE[nome][2])
	for segnale: Signal in [Eventi.fase_cambiata, Eventi.ambiente_cambiato]:
		segnale.connect(func(_a: Variant = null) -> void: aggiorna())


func acceso() -> bool:
	return Suoni.sbloccato and Suoni.canali.ambiente.on


func aggiorna() -> void:
	_conto = OGNI_S


## Quanto si deve sentire ogni ciclo (0…1) in queste condizioni
static func livelli(fase: StringName, stagione: StringName, tempo: StringName, vento: float, in_casa: bool) -> Dictionary:
	var piove := tempo == &"pioggia"
	var caldo: float = {&"estate": 1.0, &"primavera": 0.35, &"autunno": 0.2, &"inverno": 0.0}[stagione]
	var chiaro: float = {&"alba": 0.25, &"giorno": 1.0, &"tramonto": 0.5, &"notte": 0.0}[fase]
	var buio: float = {&"alba": 0.2, &"giorno": 0.0, &"tramonto": 0.45, &"notte": 1.0}[fase]
	var fuori := 0.12 if in_casa else 1.0  # i muri di tufo lasciano passare poco
	return {
		&"mare": (0.8 + 0.2 * vento) * fuori,
		&"vento": clampf(0.15 + vento * 0.8 + (0.2 if stagione == &"inverno" else 0.0), 0.0, 1.0) * fuori,
		&"cicale": (0.0 if piove else caldo * chiaro) * fuori,
		&"grilli": (0.0 if piove or stagione == &"inverno" else buio * maxf(caldo, 0.4)) * fuori,
		&"pioggia": (1.0 if piove else 0.0) * (0.3 if in_casa else 1.0),
		&"fuoco": 1.0 if in_casa else 0.0,
	}


func _process(delta: float) -> void:
	_conto += delta
	if _conto < OGNI_S:
		return
	var dt := _conto
	_conto = 0.0
	var si := acceso() and not Suoni.nascosta
	var mete := livelli(Ambiente.fase, Ambiente.stagione, Ambiente.tempo, Ambiente.vento_forza, Suoni.dentro) if si else {}
	for nome: StringName in CICLI:
		var meta: float = mete.get(nome, 0.0)
		var v := move_toward(float(_adesso.get(nome, 0.0)), meta, dt / SFUMA_S)
		_adesso[nome] = v
		_regola(nome, v)
	if si and not Suoni.dentro:
		_voci_sparse(dt)


func _regola(nome: StringName, v: float) -> void:
	if v <= 0.005:
		for p: Node in _cicli.get(nome, []):
			if p.playing:
				p.stop()
		return
	if not _cicli.has(nome):
		var nuovi := _crea(nome)
		if nuovi.is_empty():
			return  # il pacco deve ancora arrivare: non si ricorda il vuoto
		_cicli[nome] = nuovi
	for p: Node in _cicli[nome]:
		p.volume_db = float(CICLI[nome][0]) + linear_to_db(v)
		if not p.playing:
			# non tutti dallo stesso punto, sennò due sorgenti uguali si sommano in modo strano
			p.play(randf() * maxf(0.0, p.stream.get_length() - 0.5))


func _crea(nome: StringName) -> Array:
	var percorso := "%samb_%s.ogg" % [CARTELLA, nome]
	if not ResourceLoader.exists(percorso):
		return []
	var stream := load(percorso) as AudioStreamOggVorbis
	stream.loop = true
	var posti: Array = CICLI[nome][1]
	var lettori: Array = []
	for i in maxi(1, posti.size()):
		var p: Node
		if posti.is_empty():
			p = AudioStreamPlayer.new()
		else:
			p = AudioStreamPlayer3D.new()
			p.unit_size = CICLI[nome][2]
			p.position = posti[i]
			p.attenuation_filter_db = 0.0
		p.stream = stream
		p.bus = &"Ambiente"
		add_child(p)
		lettori.append(p)
	return lettori


func _voci_sparse(dt: float) -> void:
	for nome: StringName in SPARSE:
		_attese[nome] -= dt
		if _attese[nome] > 0.0:
			continue
		var s: Array = SPARSE[nome]
		_attese[nome] = randf_range(s[1], s[2])
		var zitti: bool = Ambiente.tempo == &"pioggia" or Ambiente.fase == &"notte"
		var percorso := "%s%s_%d.ogg" % [CARTELLA, nome, randi_range(1, s[0])]
		if zitti or _sparse.playing or not ResourceLoader.exists(percorso):
			continue
		var largo: float = s[4]
		_sparse.stream = load(percorso)
		_sparse.position = s[3] + Vector3(randf_range(-largo, largo), 0, randf_range(-largo, largo))
		_sparse.pitch_scale = randf_range(0.93, 1.08)
		_sparse.volume_db = s[5] + randf_range(-3.0, 1.0)
		_sparse.play()
