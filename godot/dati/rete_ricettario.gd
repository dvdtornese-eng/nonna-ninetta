class_name RicettarioRete
extends Node
## Le richieste HTTP del ricettario. Sul web i cookie di accesso li manda il browser; nelle prove native
## si passano con `--cookie=NOME=valore` (mai salvati). Le prove sostituiscono questo nodo con uno finto.

const ATTESA_DATI := 20.0  ## secondi di gioco che scorre (vedi `_aspetta`)
const PASSO_MASSIMO := 0.5  ## secondi: un fotogramma più lungo (gioco bloccato) conta solo così
const PEZZO := 1 << 20  ## byte letti per fotogramma: con i 64 KB di Godot le ricette chiedevano tre fotogrammi in più


## Risposta: {rete: bool, codice: int, dati: Variant}. rete=false se il server non si è raggiunto
func richiesta(url: String, corpo: Variant = null, intestazioni: PackedStringArray = [], attesa: float = ATTESA_DATI) -> Dictionary:
	var h := HTTPRequest.new()
	h.timeout = 0.0  # la scadenza la conta `_aspetta`: quella di Godot scatta anche se è il gioco a essere fermo
	h.download_chunk_size = PEZZO
	h.use_threads = false
	h.accept_gzip = not OS.has_feature("web")  # sul web il browser decomprime da sé
	add_child(h)
	var testa := PackedStringArray(["Accept: application/json"])
	testa.append_array(intestazioni)
	if not OS.has_feature("web"):
		var cookie := Avvio.parametro("cookie")
		if cookie != "":
			testa.append("Cookie: " + cookie)
		if corpo != null:
			testa.append("Origin: " + url.substr(0, url.find("/", 8)))  # il server controlla l'origine delle scritture
	var metodo := HTTPClient.METHOD_GET
	var testo := ""
	if corpo != null:
		metodo = HTTPClient.METHOD_POST
		testo = JSON.stringify(corpo)
		testa.append("Content-Type: application/json")
	if h.request(url, testa, metodo, testo) != OK:
		h.queue_free()
		return {"rete": false, "codice": 0, "dati": null}
	var r: Array = await _aspetta(h, attesa)
	h.queue_free()
	if r.is_empty() or r[0] != HTTPRequest.RESULT_SUCCESS:
		return {"rete": false, "codice": 0, "dati": null}
	var parser := JSON.new()
	var ok := parser.parse((r[3] as PackedByteArray).get_string_from_utf8()) == OK
	return {"rete": true, "codice": int(r[1]), "dati": parser.data if ok else null}


## La risposta, o [] se è scaduta. Il tempo si conta a fotogrammi e ognuno al più PASSO_MASSIMO: con il gioco lento o
## bloccato (shader, pacchi) la richiesta non fa passi avanti, e non è colpa della rete
func _aspetta(h: HTTPRequest, attesa: float) -> Array:
	var esito: Array = []
	h.request_completed.connect(func(a: int, b: int, c: PackedStringArray, d: PackedByteArray) -> void: esito.assign([a, b, c, d]))
	var contati := 0.0
	var prima := Time.get_ticks_msec()
	while esito.is_empty() and contati < attesa:
		await h.get_tree().process_frame
		var ora := Time.get_ticks_msec()
		contati += minf((ora - prima) / 1000.0, PASSO_MASSIMO)
		prima = ora
	if esito.is_empty():
		h.cancel_request()
	return esito
