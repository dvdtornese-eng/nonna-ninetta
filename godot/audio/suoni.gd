extends Node
## Quattro canali indipendenti: musica, ambiente, effetti, voce (dossier 8.8). Qui stanno le scelte di chi gioca,
## i bus, il primo gesto, la scheda nascosta e l'attenuazione mentre parla la nonna; i suoni veri sono nei figli:
## `VoceNonna` (voce.gd), `Musica` (musica.gd), `AmbienteSonoro` (ambiente_sonoro.gd), `Effetti` (effetti_sonori.gd).
## Il gioco funziona senza audio: niente parte prima di un gesto, niente dipende da un suono.

signal cambiati()

const CHIAVE := "ninetta-audio"  ## la stessa memoria (e lo stesso formato) del gioco three.js
const BASE := {
	"musica": {"on": false, "vol": 0.45, "modo": "auto"},
	"ambiente": {"on": false, "vol": 0.5},
	"effetti": {"on": true, "vol": 0.6},
	"voce": {"on": false, "vol": 1.0, "fornitore": "browser", "velocita": 0.95},
}
const BUS := {"musica": &"Musica", "ambiente": &"Ambiente", "effetti": &"Effetti", "voce": &"Voce"}
## quanto resta di musica e ambiente mentre parla la nonna
const SOTTO_VOCE := {"musica": 0.3, "ambiente": 0.55}
const GIU_S := 0.25  ## secondi per abbassare
const SU_S := 0.9    ## secondi per rialzare
## ritardi (s) e perdita (dB) delle due prime riflessioni di una stanza di tufo
const RIFLESSI := [[0.047, -13.0], [0.093, -19.0]]
## la voce sta un poco sotto il tetto: il ricampionamento del browser alzava i picchi fin quasi al taglio
const MARGINE_DB := {"voce": -2.0}

var canali: Dictionary = {}
var sbloccato := false  ## c'è già stato un gesto di chi gioca
var nascosta := false
var dentro := false
var attenuazione := 0.0  ## 0 = volume pieno, 1 = tutto abbassato per la voce

var voce: VoceNonna
var musica: Musica
var ambiente: AmbienteSonoro
var effetti: EffettiSonori

var _richiami: Array = []  ## le richiamate JavaScript vanno tenute vive
var _applicata := -1.0


func _enter_tree() -> void:
	canali = unisci(Memoria.leggi(CHIAVE, {}))
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus: StringName in BUS.values():
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)


func _ready() -> void:
	voce = VoceNonna.new()
	musica = Musica.new()
	ambiente = AmbienteSonoro.new()
	effetti = EffettiSonori.new()
	for figlio: Node in [voce, musica, ambiente, effetti]:
		add_child(figlio)
	Eventi.discorso.connect(parla)
	# sul web effetti, ambiente e voce stanno nel pacco «voci», che nessun altro apre: lo si chiede a gioco arrivato
	Eventi.tutto_pronto.connect(func() -> void:
		# con la rete lenta le voci aspettano la prima frase da dire (web/avvio.js mette rete=lenta)
		if Avvio.parametro("rete") != "lenta" and await Pacchi.apri(&"voci"):
			ambiente.aggiorna())
	Eventi.dentro_fuori.connect(func(si: bool) -> void:
		dentro = si
		ambiente.aggiorna())
	_ascolta_pagina()
	_volumi()


## Le scelte salvate sopra quelle di partenza, canale per canale; le voci sconosciute restano (le scrive il gioco di prima)
static func unisci(salvate: Variant) -> Dictionary:
	var esito := BASE.duplicate(true)
	if salvate is Dictionary:
		for canale: String in esito:
			if salvate.get(canale) is Dictionary:
				esito[canale].merge(salvate[canale], true)
	if esito.musica.modo != "auto" and not Musica.BRANI.has(esito.musica.modo):
		esito.musica.modo = "auto"  # un brano che non c'è più (o la canzone caricata nel gioco di prima)
	return esito


# ---------- ciò che usano gli altri reparti ----------

func effetto(nome: StringName) -> void:
	if nome == &"sblocca":
		sblocca()
	elif effetti:
		effetti.suona(nome)


## Suono che dura, con intensità 0…1 (0 = sfuma e si ferma): &"mestolo", &"versa", &"friggere"
func continuo(nome: StringName, quanto: float, dove: Variant = null) -> void:
	if effetti:
		effetti.continuo(nome, quanto, dove)


func parla(testo: String) -> void:
	if voce and canali.voce.on and sbloccato and not nascosta:
		voce.parla(testo)


func zitta() -> void:
	if voce:
		voce.zitta()


func sta_parlando() -> bool:
	return voce != null and voce.sta_parlando()


## Quanto è aperta la bocca adesso, 0…1 (dal volume della voce)
func bocca() -> float:
	return voce.bocca() if voce else 0.0


func imposta(canale: String, chiave: String, valore: Variant) -> void:
	if not canali.has(canale):
		return
	canali[canale][chiave] = valore
	Memoria.scrivi(CHIAVE, canali)
	# scegliere nelle impostazioni è un gesto
	sbloccato = true
	_volumi()
	if canale == "musica":
		musica.aggiorna(chiave == "modo")
	elif canale == "ambiente":
		ambiente.aggiorna()
	elif canale == "voce" and not canali.voce.on:
		zitta()
	cambiati.emit()


## Il brano che sta suonando: {"nome", "autore"} oppure {}
func traccia() -> Dictionary:
	return musica.traccia() if musica else {}


## Il primo gesto: da qui in poi il browser lascia suonare
func sblocca() -> void:
	if sbloccato:
		return
	sbloccato = true
	musica.aggiorna(false)
	ambiente.aggiorna()


## Scheda nascosta o schermo spento: niente suona. Al ritorno riparte solo ciò che suonava
func scheda(e_nascosta: bool) -> void:
	if e_nascosta == nascosta:
		return
	nascosta = e_nascosta
	AudioServer.set_bus_mute(0, nascosta)
	voce.pausa(nascosta)
	musica.pausa(nascosta)


## Ripete un effetto con le prime riflessioni della stanza, quando si è in casa.
## In modalità «campioni» (web senza thread) gli effetti di riverbero dei bus non esistono: due copie in ritardo sì.
func riflessi(stream: AudioStream, bus: StringName, volume_db: float, tono: float, dove: Vector3) -> void:
	if not dentro:
		return
	for r: Array in RIFLESSI:
		get_tree().create_timer(r[0]).timeout.connect(_copia.bind(stream, bus, volume_db + r[1], tono, dove))


func _copia(stream: AudioStream, bus: StringName, volume_db: float, tono: float, dove: Vector3) -> void:
	if nascosta:
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = stream
	p.bus = bus
	p.volume_db = volume_db
	p.pitch_scale = tono
	p.unit_size = EffettiSonori.PORTATA_M
	p.position = dove
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


func _process(delta: float) -> void:
	var meta := 1.0 if sta_parlando() else 0.0
	attenuazione = move_toward(attenuazione, meta, delta / (GIU_S if meta > attenuazione else SU_S))
	if not is_equal_approx(attenuazione, _applicata):
		_volumi()


## Volume di un canale in scala lineare, con acceso/spento e attenuazione
func livello(canale: String) -> float:
	if not canali[canale].on:
		return 0.0
	return clampf(canali[canale].vol, 0.0, 1.0) * lerpf(1.0, SOTTO_VOCE.get(canale, 1.0), attenuazione)


func _volumi() -> void:
	_applicata = attenuazione
	for canale: String in BUS:
		var i := AudioServer.get_bus_index(BUS[canale])
		var v := livello(canale)
		AudioServer.set_bus_mute(i, v <= 0.001)
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 0.001)) + MARGINE_DB.get(canale, 0.0))
	if musica:
		musica.volume(livello("musica"))


func _input(evento: InputEvent) -> void:
	if not sbloccato and evento.is_pressed() and (evento is InputEventMouseButton or evento is InputEventScreenTouch or evento is InputEventKey):
		sblocca()


func _notification(cosa: int) -> void:
	if voce == null:
		return
	if cosa == NOTIFICATION_APPLICATION_PAUSED:
		scheda(true)
	elif cosa == NOTIFICATION_APPLICATION_RESUMED:
		scheda(false)


## Sul web si ascolta la pagina: la visibilità (Godot nascosto non disegna più, ma il suono andrebbe avanti) e i gesti,
## dentro i quali il browser permette di avviare l'audio
func _ascolta_pagina() -> void:
	if not OS.has_feature("web"):
		return
	var documento := JavaScriptBridge.get_interface("document")
	var visibilita := JavaScriptBridge.create_callback(func(_a: Array) -> void: scheda(bool(documento.hidden)))
	var gesto := JavaScriptBridge.create_callback(func(_a: Array) -> void:
		sblocca()
		musica.gesto())
	_richiami = [visibilita, gesto]
	documento.addEventListener("visibilitychange", visibilita)
	for tipo: String in ["click", "keydown", "pointerup", "touchend"]:
		documento.addEventListener(tipo, gesto, true)
