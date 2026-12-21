extends Node
## Il gioco arriva a pezzi: prima l'interfaccia con le ricette, poi la masseria, la casa, le piante, le voci.
## Ogni pacco è uno o due file .pck (parte comune + parte della qualità scelta) elencati in res://pacchi.json,
## che scrive strumenti/pubblica.py. Nell'editor e nelle prove native i pacchi non esistono: è già tutto dentro.

signal avanzamento(nome: StringName, quota: float)

const ELENCO := "res://pacchi.json"

var _elenco: Dictionary = {}
var _stato: Dictionary[StringName, int] = {}  ## 0 da aprire, 1 in arrivo, 2 pronto, 3 non riuscito


func _enter_tree() -> void:
	if FileAccess.file_exists(ELENCO):
		_elenco = JSON.parse_string(FileAccess.get_file_as_string(ELENCO))


func pronto(nome: StringName) -> bool:
	return not _elenco.has(nome) or _stato.get(nome, 0) == 2


## Scarica e apre il pacco; torna true quando i suoi file si possono caricare.
## Uso: `if await Pacchi.apri(&"fuori"): add_child(load("res://mondo/terra/terra.tscn").instantiate())`
func apri(nome: StringName) -> bool:
	if pronto(nome):
		_stato[nome] = 2
		return true
	if _stato.get(nome, 0) == 1:
		while _stato[nome] == 1:
			await get_tree().process_frame
		return _stato[nome] == 2
	_stato[nome] = 1
	var file: Array = _elenco[nome].get("comune", []) + _elenco[nome].get(String(Preferenze.qualita()), [])
	for i in file.size():
		if not await _scarica(nome, file[i], i, file.size()):
			_stato[nome] = 3
			return false
	_stato[nome] = 2
	Eventi.pacco_pronto.emit(nome)
	return true


func _scarica(nome: StringName, file: Dictionary, indice: int, quanti: int) -> bool:
	# Nella cartella temporanea: sul web è solo in memoria. In user:// finirebbe nell'archivio del browser due volte.
	var destinazione := OS.get_temp_dir().path_join(str(file.nome))
	var http := HTTPRequest.new()
	http.download_file = destinazione
	http.use_threads = false
	http.accept_gzip = false
	add_child(http)
	for tentativo in 3:
		if http.request(Rete.vicino(str(file.nome) + "?v=" + str(file.versione))) != OK:
			break
		var esito: Array = []
		var fatto := func(r: int, codice: int, _i: PackedStringArray, _c: PackedByteArray) -> void: esito.append_array([r, codice])
		http.request_completed.connect(fatto, CONNECT_ONE_SHOT)
		while esito.is_empty():
			avanzamento.emit(nome, (indice + clampf(http.get_downloaded_bytes() / maxf(1.0, float(file.peso)), 0.0, 1.0)) / quanti)
			await get_tree().process_frame
		if esito[0] == HTTPRequest.RESULT_SUCCESS and esito[1] == 200:
			http.queue_free()
			return ProjectSettings.load_resource_pack(destinazione)
		await get_tree().create_timer(1.0 + tentativo * 2.0).timeout
	http.queue_free()
	return false
