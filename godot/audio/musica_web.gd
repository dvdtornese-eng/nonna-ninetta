extends Node
## La musica nel browser: due <audio> fissi passati per WebAudio (così il volume si regola anche su iPhone).
## Il file passa da fetch → Blob → blob:, perché il cancello del sito non serve le richieste a pezzi (Range) e Safari
## senza quelle non suona un MP3 da un indirizzo normale (la CSP ammette media-src blob:). Niente codice scritto al volo.

signal finito()
signal mancato()  ## il brano non è arrivato (senza rete, accesso scaduto)

var _contesto: JavaScriptObject
var _lettori: Array[JavaScriptObject] = []
var _guadagni: Array[JavaScriptObject] = []
var _attivo := 0
var _giro := 0
var _volume := 0.0
var _suonava := false
var _indirizzi: Dictionary = {}  ## indirizzo del brano → indirizzo blob:
var _fissi: Array[JavaScriptObject] = []  ## ascolti di «ended»
var _richiami: Dictionary = {}  ## richiamate delle promesse, per giro
var _niente: JavaScriptObject  ## per le promesse di play() interrotte


func _ready() -> void:
	_niente = JavaScriptBridge.create_callback(func(_a: Array) -> void: pass)
	for i in 2:
		var el: JavaScriptObject = JavaScriptBridge.create_object("Audio")
		el.preload = "auto"
		var fine := JavaScriptBridge.create_callback(func(_a: Array) -> void:
			if i == _attivo and _suonava:
				finito.emit())
		el.addEventListener("ended", fine)
		_fissi.append(fine)
		_lettori.append(el)


## Il contesto nasce dentro un gesto; i due lettori passano da un guadagno ciascuno
func _apri() -> void:
	if _contesto:
		if str(_contesto.state) == "suspended" and not Suoni.nascosta:
			_contesto.resume()
		return
	_contesto = JavaScriptBridge.create_object("AudioContext")
	for el in _lettori:
		var guadagno: JavaScriptObject = _contesto.createGain()
		guadagno.gain.value = 0.0
		# «connect» è anche un metodo di Object: si chiama per nome, così arriva a quello di WebAudio
		var sorgente: JavaScriptObject = _contesto.createMediaElementSource(el)
		sorgente.call(&"connect", guadagno)
		guadagno.call(&"connect", _contesto.destination)
		_guadagni.append(guadagno)


## Regola di iOS: play() fuori da un gesto funziona solo su un lettore già avviato da un gesto
func gesto() -> void:
	_apri()
	for el in _lettori:
		if str(el.src) == "":
			el.src = _silenzio()
			_parti(el)


func suona(indirizzo: String, ripeti: bool, dissolvi: float, volume_ora: float) -> void:
	_apri()
	_giro += 1
	_volume = volume_ora
	_suonava = true
	var giro := _giro
	if indirizzo.begins_with("blob:"):  # la canzone di chi gioca è già in memoria (e la CSP non fa fetch di blob:)
		_attacca(indirizzo, ripeti, dissolvi)
		return
	if _indirizzi.has(indirizzo):
		_attacca(_indirizzi[indirizzo], ripeti, dissolvi)
		return
	var con_blob := JavaScriptBridge.create_callback(func(a: Array) -> void:
		_indirizzi[indirizzo] = str(JavaScriptBridge.get_interface("URL").createObjectURL(a[0]))
		if giro == _giro:
			_attacca(_indirizzi[indirizzo], ripeti, dissolvi))
	var con_risposta := JavaScriptBridge.create_callback(func(a: Array) -> void:
		# con l'accesso scaduto arriva la pagina d'ingresso, con «ok» vero: conta il tipo del contenuto
		# il tipo va dichiarato: su un valore senza tipo «call» sarebbe cercato fra i metodi JavaScript, e non esiste
		var intestazioni: JavaScriptObject = a[0].headers
		var tipo: Variant = intestazioni.call(&"get", "content-type")
		if bool(a[0].ok) and str(tipo).begins_with("audio"):
			a[0].blob().then(con_blob, _richiami.errore)
		elif giro == _giro:
			mancato.emit())
	var con_errore := JavaScriptBridge.create_callback(func(_a: Array) -> void:
		if giro == _giro:
			mancato.emit())
	_richiami = {"blob": con_blob, "risposta": con_risposta, "errore": con_errore}
	JavaScriptBridge.get_interface("window").fetch(indirizzo).then(con_risposta, con_errore)


func _attacca(blob: String, ripeti: bool, dissolvi: float) -> void:
	var vecchio := _attivo
	_sfuma(vecchio, 0.0, dissolvi)
	_attivo = 1 - _attivo
	_ferma_dopo(vecchio, dissolvi)
	var el: JavaScriptObject = _lettori[_attivo]
	el.loop = ripeti
	el.src = blob
	_parti(el)
	_sfuma(_attivo, _volume, dissolvi)


## play() torna una promessa: se nel frattempo cambia il brano (il silenzio di sblocco, di solito) viene rifiutata,
## e senza nessuno che la raccolga il browser la scrive fra gli errori della pagina
func _parti(el: JavaScriptObject) -> void:
	el.play().then(null, _niente)


func ripeti(si: bool) -> void:
	_lettori[_attivo].loop = si


func ferma(dissolvi: float) -> void:
	_giro += 1
	_suonava = false
	_sfuma(_attivo, 0.0, dissolvi)
	_ferma_dopo(_attivo, dissolvi)


## Finita la dissolvenza il lettore si mette in pausa (a volume zero continuerebbe a decodificare), se nel frattempo
## non è tornato a servire
func _ferma_dopo(i: int, secondi: float) -> void:
	get_tree().create_timer(secondi + 0.2).timeout.connect(func() -> void:
		if i != _attivo or not _suonava:
			_lettori[i].pause())


func volume(v: float) -> void:
	if is_equal_approx(v, _volume):
		return
	_volume = v
	if _suonava:
		_sfuma(_attivo, v, 0.15)


func pausa(si: bool) -> void:
	if _contesto == null:
		return
	if si:
		_lettori[0].pause()
		_lettori[1].pause()
		_contesto.suspend()
	else:
		_contesto.resume()
		if _suonava:
			_parti(_lettori[_attivo])


func _sfuma(i: int, v: float, secondi: float) -> void:
	if _guadagni.is_empty():
		return
	var g: JavaScriptObject = _guadagni[i].gain
	g.cancelScheduledValues(_contesto.currentTime)
	g.setTargetAtTime(v, _contesto.currentTime, secondi / 4.0)


## Un decimo di secondo di niente, come indirizzo blob:
func _silenzio() -> String:
	var wav := PackedByteArray()
	wav.resize(44 + 1600)
	var testa := "RIFF....WAVEfmt ".to_ascii_buffer()
	for i in testa.size():
		wav[i] = testa[i]
	wav.encode_u32(4, 36 + 1600)
	wav.encode_u32(16, 16)
	wav.encode_u16(20, 1)
	wav.encode_u16(22, 1)
	wav.encode_u32(24, 8000)
	wav.encode_u32(28, 16000)
	wav.encode_u16(32, 2)
	wav.encode_u16(34, 16)
	for i in 4:
		wav[36 + i] = "data".unicode_at(i)
	wav.encode_u32(40, 1600)
	var memoria: JavaScriptObject = JavaScriptBridge.create_object("ArrayBuffer", wav.size())
	var vista: JavaScriptObject = JavaScriptBridge.create_object("DataView", memoria)
	for i in wav.size():
		if wav[i] != 0:
			vista.setUint8(i, wav[i])
	var parti: JavaScriptObject = JavaScriptBridge.create_object("Array")
	parti.push(memoria)
	var tipo: JavaScriptObject = JavaScriptBridge.create_object("Object")
	tipo.type = "audio/wav"
	return str(JavaScriptBridge.get_interface("URL").createObjectURL(JavaScriptBridge.create_object("Blob", parti, tipo)))
