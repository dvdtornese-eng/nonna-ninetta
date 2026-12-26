class_name AmbienteSonoro
extends Node
## Il suono della masseria: cicli sintetici (sintesi.py) il cui livello segue ora, stagione, tempo, vento e dentro/fuori,
## più voci sparse (uccelli, rondini, civetta, gallo, galline, asino, gregge, raganelle, un cane lontano) ognuna dal suo
## posto e al suo tempo, le onde che frangono, le campane del paese e il tuono. Ciò che ha un posto suona da lì: il mare
## a sud, il focolare in casa, il pollaio a est. Un ciclo che non si sente è fermo.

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
	&"tetto": [-11.0, [], 0.0],  # la pioggia da dentro, già ovattata nel file (sul web niente filtri sui bus)
	&"fuoco": [-5.0, [Vector3(0.09, Quote.INTERNI_Y + 0.5, -2.25)], 2.5],
}
## voci sparse (animali): [varianti, attesa minima, massima (s), posto, sparpagliamento (m), dB,
## portata in metri (solo per chi sta lontano: si sente anche oltre i 70 m)]
const SPARSE := {
	&"uccello": [4, 4.0, 14.0, Vector3(-4, 4.0, -8), 16.0, -12.0],
	&"gallina": [3, 7.0, 25.0, Vector3(7, 0.4, 0), 3.0, -10.0],
	&"asino": [2, 70.0, 200.0, Vector3(2.3, 1.2, 31.3), 0.5, -4.0],
	&"rondine": [3, 7.0, 20.0, Vector3(5, 8.0, -9), 8.0, -10.0],  # dove volano le rondini (animali/volanti.gd)
	&"civetta": [2, 30.0, 80.0, Vector3(3, 4.0, 30), 8.0, -3.0],  # fra gli ulivi
	&"gallo": [1, 12.0, 40.0, Vector3(-30, 1.5, 12), 4.0, -5.0],  # uno lontano risponde a quello dell'aia
	&"gregge": [2, 9.0, 26.0, Vector3(-24, 1.0, -20), 6.0, -9.0, 24.0],  # i campanacci, oltre i campi
	&"raganella": [3, 3.0, 9.0, Vector3(0.6, 0.3, -0.8), 1.2, -11.0],  # al pozzo (l'origine del mondo)
	&"cane_lontano": [2, 18.0, 55.0, Vector3(34, 1.5, -14), 8.0, -9.0, 24.0],  # di un'altra masseria
}
## le onde che frangono una per volta sopra il ciclo del mare: attesa fra due (s), col vento più fitte e più forti
const ONDA_S := Vector2(4.0, 12.0)
const ONDA_DB := -9.0
## le campane del paese: [ora di Ambiente, rintocchi, toni che si alternano]. Mattina una campana, a mezzogiorno due,
## al tramonto quella grave
const CAMPANE := [[7.0 / 24.0, 3, [1.0]], [0.5, 6, [1.0, 1.19]], [0.74, 3, [0.89]]]
const RINTOCCO_S := 2.3
const CAMPANE_DB := -8.0
const CAMPANE_DA := Vector3(-38, 9.0, -34)
const CAMPANE_IN_CASA_DB := -14.0  ## quanto tolgono i muri
const TUONO_DB := -3.0
const TUONO_IN_CASA_DB := -4.0  ## in più: il file è già ovattato
const VICINO_S := 1.5  ## un tuono che arriva prima di così ha lo schiocco; più tardi è solo brontolio

var _caso := RandomNumberGenerator.new()  ## suo: non sposta le scelte del gioco (le prove fissano il seme)
var _caricati: Dictionary = {}  ## percorso → suono singolo già caricato
var _cicli: Dictionary = {}  ## nome → Array di lettori
var _adesso: Dictionary = {}  ## nome → livello lineare attuale
var _mete: Dictionary = {}  ## i livelli a cui si sta andando
var _attese: Dictionary = {}
var _conto := 0.0
var _nel_mondo: Array[AudioStreamPlayer3D] = []  ## suoni singoli con un posto: voci sparse, onde, campane
var _in_cielo: Array[AudioStreamPlayer] = []  ## il tuono, che è dappertutto
var _attesa_onda := 3.0
var _ora_prima := -1.0  ## l'ora letta l'ultima volta, per le campane
var _rintocchi: Array = []  ## i toni dei rintocchi ancora da battere
var _al_rintocco := 0.0
var _tuoni: Array = []  ## [secondi che mancano, forza, vicino]


func _ready() -> void:
	for i in 6:
		var p := AudioStreamPlayer3D.new()
		p.bus = &"Ambiente"
		add_child(p)
		_nel_mondo.append(p)
	for i in 3:
		var q := AudioStreamPlayer.new()
		q.bus = &"Ambiente"
		add_child(q)
		_in_cielo.append(q)
	for nome: StringName in SPARSE:
		_attese[nome] = _caso.randf_range(2.0, SPARSE[nome][2])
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
		&"pioggia": 1.0 if piove and not in_casa else 0.0,
		&"tetto": 1.0 if piove and in_casa else 0.0,
		&"fuoco": 1.0 if in_casa else 0.0,
	}


## Chi può farsi sentire adesso: con la pioggia tacciono tutti; le rondini solo quando in scena si vedono
## (animali/volanti.gd), la civetta di notte, il gallo lontano all'alba, il gregge di giorno, le raganelle nelle notti
## di primavera ed estate, il cane lontano la sera.
static func puo_cantare(nome: StringName, fase: StringName, stagione: StringName, tempo: StringName, giorno_k: float) -> bool:
	if tempo == &"pioggia":
		return false
	match nome:
		&"rondine":
			return giorno_k > 0.25 and stagione in [&"primavera", &"estate"]
		&"civetta":
			return fase == &"notte"
		&"gallo":
			return fase == &"alba"
		&"gregge":
			return giorno_k > 0.25
		&"raganella":
			return fase == &"notte" and stagione in [&"primavera", &"estate"]
		&"cane_lontano":
			return fase in [&"tramonto", &"notte"]
		_:
			return fase != &"notte"


## La campana che scocca fra due letture dell'orologio (una riga di CAMPANE), o niente. Se l'ora salta o corre
## (il pulsante della fase) non suona niente.
static func campane(prima: float, adesso: float) -> Array:
	var passo := fposmod(adesso - prima, 1.0)
	for c: Array in CAMPANE:
		var manca := fposmod(float(c[0]) - prima, 1.0)
		if passo <= 0.01 and manca > 0.0 and manca <= passo:
			return c
	return []


## Il tuono di un lampo: lo chiama chi disegna il lampo (Suoni.ambiente.tuono). Arriva dopo `ritardo_s` secondi: presto
## è vicino e schiocca, tardi è solo un brontolio; `forza` 1 = pieno, meno di 1 più piano.
func tuono(ritardo_s: float, forza := 1.0) -> void:
	if forza > 0.0:
		_tuoni.append([maxf(0.0, ritardo_s), minf(forza, 1.5), ritardo_s < VICINO_S])


func _process(delta: float) -> void:
	var si := acceso() and not Suoni.nascosta
	_tuoni_in_arrivo(delta, si)
	_batti(delta, si)
	_conto += delta
	var giro := _conto >= OGNI_S
	if giro:
		var dt := _conto
		_conto = 0.0
		_guarda_l_ora(si)
		_mete = livelli(Ambiente.fase, Ambiente.stagione, Ambiente.tempo, Ambiente.vento_forza, Suoni.dentro) if si else {}
		if si and not Suoni.dentro:
			_voci_sparse(dt)
			_onde(dt)
	# le sfumature (fuori/dentro, pioggia) avanzano a ogni fotogramma: a scatti di 0,2 s si sentivano i gradini
	for nome: StringName in CICLI:
		var meta: float = _mete.get(nome, 0.0)
		var v: float = _adesso.get(nome, 0.0)
		if v != meta:
			v = move_toward(v, meta, delta / SFUMA_S)
			_adesso[nome] = v
		elif not giro:
			continue
		_regola(nome, v)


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
			p.play(_caso.randf() * maxf(0.0, p.stream.get_length() - 0.5))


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
		if not puo_cantare(nome, Ambiente.fase, Ambiente.stagione, Ambiente.tempo, Ambiente.giorno_k):
			continue  # l'attesa resta ferma: conta solo il tempo in cui potrebbe cantare
		_attese[nome] -= dt
		if _attese[nome] > 0.0:
			continue
		var s: Array = SPARSE[nome]
		_attese[nome] = _caso.randf_range(s[1], s[2])
		var largo: float = s[4]
		var dove: Vector3 = s[3] + Vector3(_caso.randf_range(-largo, largo), 0, _caso.randf_range(-largo, largo))
		_suono(nome, _caso.randi_range(1, s[0]), s[5] + _caso.randf_range(-3.0, 1.0), _caso.randf_range(0.93, 1.08), dove,
			s[6] if s.size() > 6 else 0.0)


## Un'onda che frange, da un punto qualunque della riva
func _onde(dt: float) -> void:
	_attesa_onda -= dt
	if _attesa_onda > 0.0:
		return
	var vento := Ambiente.vento_forza
	_attesa_onda = _caso.randf_range(ONDA_S.x, ONDA_S.y) * lerpf(1.3, 0.7, clampf(vento, 0.0, 1.0))
	_suono(&"onda", _caso.randi_range(1, 3), ONDA_DB + _caso.randf_range(-4.0, 1.0) + 4.0 * (vento - 0.5), _caso.randf_range(0.88, 1.08),
		Vector3(_caso.randf_range(-14.0, 16.0), -2.0, _caso.randf_range(35.0, 39.0)), 22.0)


func _guarda_l_ora(si: bool) -> void:
	var scocca := campane(_ora_prima, Ambiente.ora) if _ora_prima >= 0.0 else []
	_ora_prima = Ambiente.ora
	if not si or scocca.is_empty():
		return
	var toni: Array = scocca[2]
	_rintocchi = range(int(scocca[1])).map(func(i: int) -> float: return toni[i % toni.size()])
	_al_rintocco = 0.0


## I rintocchi si contano a ogni fotogramma: ogni 0,2 s si sentirebbero zoppicare
func _batti(delta: float, si: bool) -> void:
	if _rintocchi.is_empty():
		return
	if not si:
		_rintocchi.clear()
		return
	_al_rintocco -= delta
	if _al_rintocco > 0.0:
		return
	_al_rintocco += RINTOCCO_S
	_suono(&"campana", 1, CAMPANE_DB + (CAMPANE_IN_CASA_DB if Suoni.dentro else 0.0), _rintocchi.pop_front(),
		CAMPANE_DA + Vector3(0.0, Quote.INTERNI_Y if Suoni.dentro else 0.0, 0.0), 40.0)  # in casa la camera è sotto


func _tuoni_in_arrivo(delta: float, si: bool) -> void:
	for i in range(_tuoni.size() - 1, -1, -1):
		_tuoni[i][0] -= delta
		if _tuoni[i][0] <= 0.0:
			var t: Array = _tuoni.pop_at(i)
			if si:
				_scoppia(t[1], t[2])


func _scoppia(forza: float, vicino: bool) -> void:
	var volume := TUONO_DB + linear_to_db(forza)
	if Suoni.dentro:
		_suono(&"tuono_casa", 1, volume + TUONO_IN_CASA_DB, _caso.randf_range(0.85, 1.0))
	elif vicino:
		_suono(&"tuono", 1, volume, _caso.randf_range(0.9, 1.02))
		tuono(1.8, forza * 0.4)  # la coda che rotola via: oltre VICINO_S, quindi non ne genera un'altra
	else:
		_suono(&"tuono", 2, volume - 2.0, _caso.randf_range(0.8, 0.95))


## Un suono singolo, <nome>_<n>.ogg: nel mondo se ha un posto, altrimenti dappertutto. Si prende il lettore usato da più
## tempo (come in effetti_sonori.gd, senza contare su `playing`). Con la `portata` il suono viene da lontano e non ha il
## taglio dei 70 m.
func _suono(nome: StringName, n: int, volume_db: float, tono: float, dove: Variant = null, portata := 0.0) -> void:
	var percorso := "%s%s_%d.ogg" % [CARTELLA, nome, n]
	if not _caricati.has(percorso):
		if not ResourceLoader.exists(percorso):
			return  # il pacco deve ancora arrivare
		_caricati[percorso] = load(percorso)  # tenuti: sul web ogni ricarica si decodifica da capo
	var fila: Array = _in_cielo if dove == null else _nel_mondo
	var p: Node = fila.pop_front()
	fila.push_back(p)
	p.stream = _caricati[percorso]
	p.volume_db = volume_db
	p.pitch_scale = tono
	if dove != null:
		p.position = dove
		p.unit_size = portata if portata > 0.0 else 8.0
		p.max_distance = 0.0 if portata > 0.0 else 70.0
		p.attenuation_filter_db = 0.0 if portata > 0.0 else -24.0
	p.play()
