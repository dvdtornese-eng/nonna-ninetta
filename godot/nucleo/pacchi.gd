extends Node
## Il gioco arriva a pezzi: prima l'interfaccia con le ricette, poi la masseria, la casa, le piante, le voci.
## Ogni pacco è uno o più file .pck (parte comune + parte della qualità scelta) elencati in res://pacchi.json,
## che scrive strumenti/pubblica.sh (la divisione sta in pacchi.cfg). Nell'editor e nelle prove native i pacchi
## non esistono: è già tutto dentro. Il pacco «base» è quello con cui parte il motore e non sta nell'elenco.
## Finché la masseria non si vede, è da qui che avanza la schermata d'attesa della pagina (web/avvio.js).

signal avanzamento(nome: StringName, quota: float)

const ELENCO := "res://pacchi.json"
## I pacchi che servono prima di vedere la masseria, nell'ordine in cui arrivano, e la barra che riempiono
const PRIMA_DEL_MONDO: Array[StringName] = [&"fuori", &"nonna"]
const QUOTA_MOTORE := 0.55  ## la parte di barra già riempita da web/avvio.js
const TENTATIVI := 3

var _elenco: Dictionary = {}
var _aperti: Dictionary[String, bool] = {}  ## file .pck già caricati
var _in_arrivo: Dictionary[StringName, bool] = {}
var _chiesti: Dictionary[StringName, bool] = {}  ## pacchi aperti almeno una volta
var _mondo_visto := false


func _enter_tree() -> void:
	if FileAccess.file_exists(ELENCO):
		var letto: Variant = JSON.parse_string(FileAccess.get_file_as_string(ELENCO))
		if letto is Dictionary:
			_elenco = letto
	Eventi.mondo_pronto.connect(_mondo_pronto, CONNECT_ONE_SHOT)


func _ready() -> void:
	Preferenze.cambiate.connect(_cambiate)


## I file che servono a questo pacco con la qualità di adesso e non ancora caricati
func mancanti(nome: StringName) -> Array:
	var voce: Dictionary = _elenco.get(String(nome), {})
	var tutti: Array = voce.get("comune", []) + voce.get(String(Preferenze.qualita()), [])
	return tutti.filter(func(f: Dictionary) -> bool: return not _aperti.has(str(f.nome)))


func pronto(nome: StringName) -> bool:
	return mancanti(nome).is_empty()


## Scarica e apre il pacco; torna true quando i suoi file si possono caricare.
## Uso: `if await Pacchi.apri(&"fuori"): add_child(load("res://mondo/terra/terra.tscn").instantiate())`
func apri(nome: StringName) -> bool:
	while _in_arrivo.get(nome, false):
		await get_tree().process_frame
	_chiesti[nome] = true
	var file := mancanti(nome)
	if file.is_empty():
		return true
	_in_arrivo[nome] = true
	var riuscito := true
	for i in file.size():
		if not await _scarica(nome, file[i], i, file.size()):
			riuscito = false
			break
	_in_arrivo[nome] = false
	if riuscito:
		Eventi.pacco_pronto.emit(nome)
	elif not _mondo_visto and nome in PRIMA_DEL_MONDO:
		# senza la masseria si gioca comunque con le ricette: via la schermata d'attesa
		_mondo_visto = true
		Ponte.attesa(1.0)
	return riuscito


## Cambiata la qualità: ciò che è già aperto va completato con l'altra metà
func _cambiate() -> void:
	for nome: StringName in _chiesti.keys():
		if not pronto(nome):
			apri(nome)


func _mondo_pronto() -> void:
	_mondo_visto = true
	# un fotogramma disegnato dietro il velo, poi il velo si toglie
	for i in 2:
		await get_tree().process_frame
	Ponte.attesa(1.0)


func _barra(nome: StringName, quota: float) -> void:
	avanzamento.emit(nome, quota)
	var i := PRIMA_DEL_MONDO.find(nome)
	if _mondo_visto or i < 0:
		return
	var testo := "Apro la masseria…" if nome == &"fuori" else "La nonna sta arrivando…"
	Ponte.attesa(minf(0.99, QUOTA_MOTORE + (1.0 - QUOTA_MOTORE) * (i + quota) / PRIMA_DEL_MONDO.size()), testo)


func _scarica(nome: StringName, file: Dictionary, indice: int, quanti: int) -> bool:
	# Nella cartella temporanea: sul web è solo in memoria. In user:// finirebbe nell'archivio del browser due volte.
	var destinazione := OS.get_temp_dir().path_join(str(file.nome))
	var http := HTTPRequest.new()
	http.download_file = destinazione
	http.use_threads = false
	http.accept_gzip = false
	add_child(http)
	for tentativo in TENTATIVI:
		var esito: Array = []
		var fatto := func(r: int, codice: int, _i: PackedStringArray, _c: PackedByteArray) -> void: esito.append_array([r, codice])
		http.request_completed.connect(fatto, CONNECT_ONE_SHOT)
		if http.request(Rete.vicino(str(file.nome) + "?v=" + str(file.versione))) != OK:
			http.request_completed.disconnect(fatto)
			break
		while esito.is_empty():
			_barra(nome, (indice + clampf(http.get_downloaded_bytes() / maxf(1.0, float(file.peso)), 0.0, 1.0)) / quanti)
			await get_tree().process_frame
		# il peso si controlla: una pagina d'accesso scaduto o un file a metà non devono passare per un pacco
		if esito[0] == HTTPRequest.RESULT_SUCCESS and esito[1] == 200 and _peso(destinazione) == int(file.peso):
			http.queue_free()
			if not ProjectSettings.load_resource_pack(destinazione):
				push_error("Pacco non leggibile: " + str(file.nome))
				return false
			_aperti[str(file.nome)] = true
			return true
		if tentativo < TENTATIVI - 1:
			await get_tree().create_timer(1.0 + tentativo * 2.0).timeout
	push_warning("Pacco non scaricato: " + str(file.nome))
	http.queue_free()
	return false


func _peso(percorso: String) -> int:
	var f := FileAccess.open(percorso, FileAccess.READ)
	return -1 if f == null else int(f.get_length())
