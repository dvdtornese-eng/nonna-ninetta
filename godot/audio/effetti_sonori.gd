class_name EffettiSonori
extends Node
## Gli effetti: interfaccia, gesti della nonna, passi secondo il terreno, versi degli animali.
## Ogni nome ha una o più varianti (audio/effetti/<nome>_<n>.ogg): escono tutte prima di ripetersi e mai due volte
## di fila, con un filo di differenza di tono e volume; ripetuto fitto si abbassa, così niente suona a macchina.

const CARTELLA := "res://audio/effetti/"
const PORTATA_M := 6.0  ## entro questa distanza un effetto si sente pieno
const TONO := 0.06  ## ± variazione
const TONO_PASSI := 0.09  ## il suono più ripetuto del gioco varia un poco di più
const INTONATI: Array[StringName] = [&"timer", &"festa", &"bravo"]  ## note suonate: il tono non si tocca
const VOLUME_DB := 2.0  ## ± variazione
const FITTO_MS := 300  ## lo stesso suono ripetuto entro questo tempo…
const FITTO_DB := -3.0  ## …esce più piano (coltello, orecchiette, pezzi nell'olio)
const GESTI: Array[StringName] = [&"farina", &"taglio", &"secchio_giu", &"secchio_su", &"versa_acqua", &"legna", &"mescola",
	&"vapore", &"zappa", &"semina", &"soffia", &"passo_ghiaia", &"barattolo", &"olive", &"posa", &"impasto",
	&"coltello", &"spolvera", &"mattarello", &"orecchietta", &"piatto", &"bicchiere", &"cesto", &"tonfo", &"versa_fine",
	&"forno_apre", &"forno_chiude", &"pala", &"sfrigolio"]
const ANIMALI: Array[StringName] = [&"asino", &"cane", &"gatto", &"gallina", &"gallo", &"pulcino"]
const ALTRI_NOMI := {&"secchio_acqua": &"secchio_su", &"versa": &"versa_acqua", &"impasta": &"impasto", &"forno_pala": &"pala"}
const INTERFACCIA: Array[StringName] = [&"tocco", &"pagina", &"timer", &"festa", &"bravo",
	&"foglio", &"voltapagina"]
const CASA: Array[StringName] = [&"porta"]  ## la porta, quando la nonna entra o esce
const CONTINUI: Array[StringName] = [&"mestolo", &"versa", &"friggere", &"secchiata"]  ## vedi continuo()
const SUOLI: Array[StringName] = [&"ghiaia", &"terra", &"erba", &"foglie", &"bagnato", &"pietra", &"cotto"]
## dB aggiunti a ogni nome (o a una sola variante, «nome_n») perché ogni famiglia si senta pari: i file hanno picchi
## simili ma forza molto diversa. `python misura.py` legge questa tabella e controlla il risultato file per file.
const LIVELLO_DB := {
	# passi
	&"passo_ghiaia": -5.0, &"passo_foglie": -3.0, &"passo_erba": -2.0, &"passo_bagnato": -1.5, &"passo_terra": -1.0,
	&"passo_pietra": -0.5, &"passo_cotto": 1.0,
	# gesti
	&"barattolo": 4.0, &"cesto": 4.0, &"posa": 3.5, &"coltello": 3.0, &"olive": 2.5, &"forno_chiude": 2.0,
	&"porta": 1.0, &"semina": 2.5, &"versa_fine": 2.0, &"mattarello": 1.0, &"mescola": 1.0, &"bicchiere": -0.5, &"soffia": -1.5,
	&"secchio_su": -2.0, &"impasto": -2.0, &"forno_apre": -2.0, &"vapore": -2.0, &"farina": -3.0, &"secchio_giu": -3.5,
	&"sfrigolio": -5.0,
	# versi degli animali (le fusa sono la terza voce del gatto: da sole si sentivano appena)
	&"asino": -4.0, &"gallo": -7.5, &"gatto": -3.0, &"gatto_3": 5.0, &"gallina": -1.5, &"pulcino": -1.5, &"cane": -1.0,
	# interfaccia e avvisi
	&"tocco": -2.0, &"pagina": -4.0, &"voltapagina": 2.0, &"foglio": 1.0, &"timer": -2.0, &"festa": -1.0, &"bravo": -0.5,
	# suoni continui
	&"mestolo": 7.0, &"friggere": 5.0, &"versa": 3.0, &"secchiata": -2.0,
}
const RIBATTUTA_MS := 90  ## lo stesso suono non riparte prima
const UNA_SOLA_MS := 700  ## timer e festa li annunciano in due: si sentono una volta. La porta e lo «tsss» pure
const UNA_SOLA: Array[StringName] = [&"timer", &"festa", &"porta", &"sfrigolio"]
const SFRIGOLA := 0.03  ## di quanto deve crescere «friggere» perché si senta che qualcosa è calato nell'olio
const CICLO_SU_S := 0.12  ## un suono continuo entra in questo tempo…
const CICLO_GIU_S := 0.3  ## …e sfuma in questo
## gesto che apre un ciclo → [ciclo, intensità, dopo quanti secondi si chiude da sé se «versa_fine» non arriva (clip interrotta)]
const VERSATE := {
	&"versa_vino": [&"versa", 0.7, 4.5],  # in cantina si versa in 3,25 s
	&"versa_acqua": [&"secchiata", 0.85, 3.5],  # al pozzo il secchio si svuota in 2,4 s
}

var _caso := RandomNumberGenerator.new()  ## suo: non sposta le scelte del gioco (le prove fissano il seme)
var _varianti: Dictionary = {}  ## nome → Array[AudioStream]
var _ultima: Dictionary = {}
var _sacco: Dictionary = {}  ## nome → varianti ancora da suonare in questo giro
var _db := 0.0  ## livello del suono scelto per ultimo da _prendi
var _letto: Array = ["", -1]  ## ricetta e passo che si stanno leggendo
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
	# da un passo all'altro della ricetta si gira la pagina (la prima si apre già col cambio di schermata)
	Eventi.passo_ricetta.connect(_su_passo_ricetta)
	Eventi.vista_cambiata.connect(func(vista: StringName, _slug: String) -> void:
		if vista != &"cucina":
			_letto = ["", -1])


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
	var stream := _prendi(nome)
	if stream == null:
		return
	_turno = (_turno + 1) % _piani.size()
	var p := _piani[_turno]
	p.stream = stream
	p.pitch_scale = _tono(nome)
	p.volume_db = _db + _caso.randf_range(-VOLUME_DB, 0.0)
	p.play()


## Un suono nel mondo, al punto dato
func suona_qui(nome: StringName, dove: Vector3, volume_db: float = 0.0) -> void:
	var stream := _prendi(nome)
	if stream == null:
		return
	_turno3 = (_turno3 + 1) % _nello_spazio.size()
	var p := _nello_spazio[_turno3]
	p.stream = stream
	p.pitch_scale = _tono(nome)
	p.volume_db = _db + volume_db + _caso.randf_range(-VOLUME_DB, 0.0)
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
	# più roba nell'olio (o l'olio che attacca adesso): sopra il ciclo, lo «tsss» di ciò che cala
	if nome == &"friggere" and quanto > maxf(c.meta, c.ora) + SFRIGOLA:
		if dove is Vector3:
			suona_qui(&"sfrigolio", dove)
		else:
			suona(&"sfrigolio")
	c.meta = quanto
	if dove is Vector3 and c.p is AudioStreamPlayer3D:
		(c.p as AudioStreamPlayer3D).position = dove


## Intensità che si sente adesso (0 = fermo): serve alle prove
func quanto_continuo(nome: StringName) -> float:
	return _continui[nome].ora if _continui.has(nome) else 0.0


func _process(delta: float) -> void:
	var si_sente: bool = Suoni.canali.effetti.on and Suoni.sbloccato and not Suoni.nascosta
	for nome: StringName in _continui:
		var c: Dictionary = _continui[nome]
		var meta: float = c.meta if si_sente else 0.0
		if c.ora == 0.0 and meta == 0.0:
			continue
		c.ora = move_toward(c.ora, meta, delta / (CICLO_SU_S if meta > c.ora else CICLO_GIU_S))
		var p: Node = c.p
		if c.ora == 0.0:
			p.call("stop")
			continue
		p.set("volume_db", linear_to_db(c.ora) + livello(nome))
		p.set("pitch_scale", lerpf(0.92, 1.05, c.ora))  # più forte, un poco più chiaro
		if not p.get("playing"):
			# ogni volta da un punto diverso del ciclo, sennò attacca sempre uguale
			p.call("play", _caso.randf() * maxf(0.0, (p.get("stream") as AudioStream).get_length() - 0.5))


func gesto(nome: StringName, dove: Vector3) -> void:
	# il vino in cantina e il secchio al pozzo si sentono finché la clip non dice «versa_fine»
	if VERSATE.has(nome):
		_versa(nome, dove)
		return
	if nome == &"versa_fine":
		for v: Array in VERSATE.values():
			continuo(v[0], 0.0)
	suona_qui(ALTRI_NOMI.get(nome, nome), dove)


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


## Il livello di un nome, o di una sua variante (da 1)
static func livello(nome: StringName, variante: int = 0) -> float:
	if variante > 0:  # i cicli chiedono il livello a ogni fotogramma: la chiave con la variante si compone solo se serve
		var chiave := StringName("%s_%d" % [nome, variante])
		if LIVELLO_DB.has(chiave):
			return LIVELLO_DB[chiave]
	return LIVELLO_DB.get(nome, 0.0)


func _tono(nome: StringName) -> float:
	if nome in INTONATI:
		return 1.0
	var quanto := TONO_PASSI if nome.begins_with("passo_") else TONO
	return _caso.randf_range(1.0 - quanto, 1.0 + quanto)


## La variante da suonare adesso (null = si tace); lascia in `_db` il suo livello
func _prendi(nome: StringName) -> AudioStream:
	if not Suoni.canali.effetti.on or not Suoni.sbloccato or Suoni.nascosta:
		return null
	var ora := Time.get_ticks_msec()
	var da := ora - int(_quando.get(nome, -100000))
	if da < (UNA_SOLA_MS if nome in UNA_SOLA else RIBATTUTA_MS):
		return null
	var lista := _carica(nome)
	if lista.is_empty():
		return null
	_quando[nome] = ora
	var i := _variante(nome, lista.size())
	# i passi sono fitti di natura: non si abbassano
	var fitto := da < FITTO_MS and not nome.begins_with("passo_")
	_db = livello(nome, i + 1) + (FITTO_DB if fitto else 0.0)
	return lista[i]


## Si pesca da un sacchetto mescolato: ogni variante esce una volta a giro, e a cavallo di due giri non si ripete
func _variante(nome: StringName, quante: int) -> int:
	var sacco: Array = _sacco.get(nome, [])
	if sacco.is_empty():
		sacco = range(quante)
		for j in range(quante - 1, 0, -1):  # mescolata col suo generatore (shuffle() usa quello comune)
			var altro := _caso.randi_range(0, j)
			var tenuta: int = sacco[j]
			sacco[j] = sacco[altro]
			sacco[altro] = tenuta
		if quante > 1 and sacco.back() == _ultima.get(nome, -1):
			sacco.reverse()
		_sacco[nome] = sacco
	var i: int = sacco.pop_back()
	_ultima[nome] = i
	return i


func _su_passo_ricetta(ricetta: String, indice: int, _passo: Dictionary) -> void:
	if ricetta == _letto[0] and indice != _letto[1]:
		suona(&"pagina")
	_letto = [ricetta, indice]
