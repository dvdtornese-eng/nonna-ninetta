class_name RicettarioRete
extends Node
## Le richieste HTTP del ricettario. Sul web i cookie di accesso li manda il browser; nelle prove native
## si passano con `--cookie=NOME=valore` (mai salvati). Le prove sostituiscono questo nodo con uno finto.

const ATTESA_DATI := 20.0  ## secondi


## Risposta: {rete: bool, codice: int, dati: Variant}. rete=false se il server non si è raggiunto
func richiesta(url: String, corpo: Variant = null, intestazioni: PackedStringArray = [], attesa: float = ATTESA_DATI) -> Dictionary:
	var h := HTTPRequest.new()
	h.timeout = attesa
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
	var r: Array = await h.request_completed
	h.queue_free()
	if r[0] != HTTPRequest.RESULT_SUCCESS:
		return {"rete": false, "codice": 0, "dati": null}
	var parser := JSON.new()
	var ok := parser.parse((r[3] as PackedByteArray).get_string_from_utf8()) == OK
	return {"rete": true, "codice": int(r[1]), "dati": parser.data if ok else null}


## Immagine grezza (foto delle ricette); PackedByteArray vuoto se non arriva
func scarica(url: String) -> PackedByteArray:
	var h := HTTPRequest.new()
	h.timeout = ATTESA_DATI
	h.use_threads = false
	h.accept_gzip = false
	add_child(h)
	var testa := PackedStringArray()
	if not OS.has_feature("web") and Avvio.parametro("cookie") != "":
		testa.append("Cookie: " + Avvio.parametro("cookie"))
	if h.request(url, testa) != OK:
		h.queue_free()
		return PackedByteArray()
	var r: Array = await h.request_completed
	h.queue_free()
	return r[3] if r[0] == HTTPRequest.RESULT_SUCCESS and r[1] == 200 else PackedByteArray()
