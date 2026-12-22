class_name VoceNonna
extends Node
## La nonna che parla. Ogni testo ha una chiave (il suo hash): se c'è la registrazione fatta con voci/genera.py
## si usa quella, altrimenti (chat, testi cambiati dalla redazione) la voce del browser. Mai una registrazione vecchia:
## un testo cambiato ha un'altra chiave.

const INDICE := preload("res://audio/indice_voce.gd")
const FISSE := "res://audio/voci_fisse.mp3"
const LOCALI := "res://voci/ricette/%s.mp3"  ## solo fuori dal web (prove): sul web stanno accanto alla pagina
const PAUSA_S := 0.18  ## respiro fra due frasi
const PASSO_BOCCA_S := 0.05
const VELOCITA_BASE := 0.95  ## la velocità salvata che corrisponde alla registrazione com'è

signal _pronta()

var _lettore: AudioStreamPlayer
var _eco: Array[AudioStreamPlayer] = []  ## le riflessioni della stanza: si fermano insieme alla voce
var _giro := 0  ## cambia a ogni discorso: ciò che arriva tardi si butta
var _coda: Array = []  ## [AudioStreamMP3, voce dell'indice]
var _bocca := ""
var _tempo := 0.0  ## secondi dentro la frase in corso
var _parla := false
var _browser := false
var _scadenza := 0.0  ## la voce del browser a volte non dice «fine»
var _ripresa := -1.0  ## dove riprendere dopo una scheda nascosta
var _ricetta := ""
var _dati: Dictionary = {}  ## ricetta → byte del suo file ("" = frasi fisse)
var _in_arrivo: Dictionary = {}


func _ready() -> void:
	_lettore = AudioStreamPlayer.new()
	_lettore.bus = &"Voce"
	add_child(_lettore)
	_lettore.finished.connect(_prossima)
	for r: Array in Suoni.RIFLESSI:
		var e := AudioStreamPlayer.new()
		e.bus = &"Voce"
		e.volume_db = r[1]
		add_child(e)
		_eco.append(e)
	Eventi.passo_ricetta.connect(func(slug: String, _i: int, _p: Dictionary) -> void: prepara(slug))
	Eventi.vista_cambiata.connect(func(_v: StringName, slug: String) -> void:
		if slug != "":
			prepara(slug))


## La stessa regola di voci/testi.py: se cambia una, cambia l'altra
static func normalizza(testo: String) -> String:
	var t := testo
	for segno: String in ["«", "»", "\"", "“", "”"]:
		t = t.replace(segno, "")
	return RegEx.create_from_string("[\\s\\x{00A0}]+").sub(t, " ", true).strip_edges()


static func chiave(testo: String) -> String:
	return normalizza(testo).md5_text().left(12)


## Le registrazioni che dicono questo testo, in ordine; vuoto se anche solo un pezzo manca.
## Un discorso può essere fatto di più frasi registrate a parte (il saluto, poi la stagione).
static func cerca(testo: String, ricetta: String = "") -> Array:
	var intera := _voce(normalizza(testo), ricetta)
	if not intera.is_empty():
		return [intera]
	var frasi := RegEx.create_from_string("[^.!?]+(?:[.!?]+(?=\\s|$)|[.!?]*$)|[^.!?]*[.!?]").search_all(normalizza(testo))
	var pezzi: Array[String] = []
	var accumulo := ""
	for m in frasi:  # un punto seguito da una lettera («1.5») non chiude la frase
		accumulo += m.get_string()
		if m.get_end() >= normalizza(testo).length() or normalizza(testo)[m.get_end()] == " ":
			pezzi.append(accumulo.strip_edges())
			accumulo = ""
	if accumulo.strip_edges() != "":
		pezzi.append(accumulo.strip_edges())
	var esito: Array = []
	var i := 0
	while i < pezzi.size():
		var trovata: Array = []
		var j := pezzi.size()
		while j > i:  # prima il gruppo più lungo: una frase fissa può averne due dentro
			trovata = _voce(" ".join(pezzi.slice(i, j)), ricetta)
			if not trovata.is_empty():
				break
			j -= 1
		if trovata.is_empty():
			return []
		esito.append(trovata)
		i = j
	return esito


static func _voce(testo: String, ricetta: String) -> Array:
	var k := testo.md5_text().left(12)
	var frasi: Dictionary = INDICE.FRASI
	if ricetta != "" and frasi.has(k + "@" + ricetta):
		return frasi[k + "@" + ricetta]
	return frasi.get(k, [])


## Scarica in anticipo la voce di una ricetta
func prepara(slug: String) -> void:
	_ricetta = slug
	if Suoni.canali.voce.on and INDICE.VERSIONI.has(slug):
		_byte(slug)


func parla(testo: String) -> void:
	zitta()
	_giro += 1
	var giro := _giro
	if normalizza(testo) == "":
		return
	_parla = true
	var trovate := cerca(testo, _ricetta)
	var coda: Array = []
	for v: Array in trovate:
		var dati: PackedByteArray = await _byte(v[0])
		if giro != _giro:
			return
		if dati.size() < v[1] + v[2]:
			coda.clear()
			break
		var s := AudioStreamMP3.new()
		s.data = dati.slice(v[1], v[1] + v[2])
		coda.append([s, v])
	if coda.is_empty():
		_parla_browser(testo, giro)
		return
	_coda = coda
	_prossima()


func zitta() -> void:
	_giro += 1
	_coda.clear()
	_ripresa = -1.0
	_parla = false
	_bocca = ""
	if _lettore:
		_lettore.stop()
	for e in _eco:
		e.stop()
	if _browser:
		_browser = false
		Ponte.zitta()


func sta_parlando() -> bool:
	return _parla


func bocca() -> float:
	if not _parla or _ripresa >= 0.0:
		return 0.0
	if _browser:  # della voce del browser non si sente il volume: un movimento di sillabe
		return 0.25 + 0.6 * absf(sin(_tempo * 11.0)) * (0.6 + 0.4 * sin(_tempo * 3.1))
	var i := _tempo / PASSO_BOCCA_S
	var a := int(i)
	if a >= _bocca.length():
		return 0.0
	var b := mini(a + 1, _bocca.length() - 1)
	return lerpf(float(_bocca.unicode_at(a) - 48), float(_bocca.unicode_at(b) - 48), i - a) / 9.0


func pausa(si: bool) -> void:
	if _browser and si:
		zitta()
	elif si and _lettore.playing:
		# in modalità «campioni» stream_paused non ferma il suono: si ferma e si riparte dal punto
		_ripresa = _lettore.get_playback_position()
		_lettore.stop()
		for e in _eco:
			e.stop()
	elif not si and _ripresa >= 0.0:
		_lettore.play(_ripresa)
		_ripresa = -1.0


func _prossima() -> void:
	if _coda.is_empty():
		_parla = false
		_bocca = ""
		return
	var voce: Array = _coda.pop_front()
	var giro := _giro
	_lettore.stream = voce[0]
	_bocca = voce[1][5]
	_tempo = 0.0
	_lettore.pitch_scale = clampf(float(Suoni.canali.voce.velocita) / VELOCITA_BASE, 0.85, 1.2)
	if _lettore.playing or _ripresa >= 0.0 or giro != _giro:
		return
	_lettore.play()
	if Suoni.dentro:
		for i in _eco.size():
			get_tree().create_timer(Suoni.RIFLESSI[i][0]).timeout.connect(_riflesso.bind(i, voce[0], giro))


func _riflesso(i: int, stream: AudioStream, giro: int) -> void:
	if giro != _giro or _ripresa >= 0.0:
		return
	_eco[i].stream = stream
	_eco[i].pitch_scale = _lettore.pitch_scale
	_eco[i].play()


func _process(delta: float) -> void:
	if not _parla or _ripresa >= 0.0:
		return
	_tempo += delta * (_lettore.pitch_scale if not _browser else 1.0)
	if _browser and _tempo > _scadenza:
		_browser = false
		_parla = false


func _parla_browser(testo: String, giro: int) -> void:
	_browser = true
	_tempo = 0.0
	_scadenza = 4.0 + testo.length() * 0.09  # circa 11 lettere al secondo
	Ponte.parla(normalizza(testo), float(Suoni.canali.voce.velocita), Suoni.livello("voce"), func(stato: Variant) -> void:
		if giro == _giro and str(stato) != "inizio":
			_browser = false
			_parla = false)


## I byte del file di un gruppo di frasi ("" = fisse). Vuoto se non si riesce: parlerà il browser
func _byte(nome: String) -> PackedByteArray:
	if _dati.has(nome):
		return _dati[nome]
	if _in_arrivo.has(nome):
		while _in_arrivo.has(nome):
			await _pronta
		return _dati.get(nome, PackedByteArray())
	_in_arrivo[nome] = true
	var dati := PackedByteArray()
	if nome == "":
		if await Pacchi.apri(&"voci") and ResourceLoader.exists(FISSE):
			dati = (load(FISSE) as AudioStreamMP3).data
	elif not OS.has_feature("web") and FileAccess.file_exists(LOCALI % nome):
		dati = FileAccess.get_file_as_bytes(LOCALI % nome)
	else:
		var http := HTTPRequest.new()
		http.accept_gzip = false
		http.timeout = 12.0
		add_child(http)
		if http.request(Rete.vicino("voci/ricette/%s.mp3?v=%s" % [nome, INDICE.VERSIONI.get(nome, "")])) == OK:
			var r: Array = await http.request_completed
			if r[0] == HTTPRequest.RESULT_SUCCESS and r[1] == 200:
				dati = r[3]
		http.queue_free()
	_in_arrivo.erase(nome)
	if not dati.is_empty():
		for vecchia: String in _dati.keys():  # in memoria: le fisse e l'ultima ricetta
			if vecchia != "" and nome != "":
				_dati.erase(vecchia)
		_dati[nome] = dati
	_pronta.emit()
	return dati
