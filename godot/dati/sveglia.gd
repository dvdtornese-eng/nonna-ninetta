class_name Sveglia
extends RefCounted
## Il timer di cucina quando la scheda del browser è nascosta: il gioco allora è fermo, perciò si chiede alla pagina
## (web/ponte.js: sveglia e togliSveglia) di avvisare lei. Fuori dal browser non fa niente.

static var chiesta := {}  ## {ms, testo} dell'ultima sveglia messa: serve alle prove


static func metti(secondi: float, testo: String) -> void:
	chiesta = {"ms": int(ceilf(secondi * 1000.0)), "testo": testo}
	var p := _ponte()
	if p:
		p.sveglia(chiesta.ms, testo)


static func togli() -> void:
	chiesta = {}
	var p := _ponte()
	if p:
		p.togliSveglia()


static func _ponte() -> JavaScriptObject:
	return JavaScriptBridge.get_interface("NinettaPonte") if OS.has_feature("web") else null
