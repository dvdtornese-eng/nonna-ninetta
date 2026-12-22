class_name Avvio
extends RefCounted
## I parametri di partenza: dall'indirizzo della pagina sul web (?giorno=2026-12-07&qualita=leggera&prova=1),
## dopo «--» sulla riga di comando altrove (godot --path . -- --giorno=2026-12-07 --prova=/tmp/passi.json).

static var _letti: Dictionary = {}
static var _fatto := false


static func parametro(nome: String, altrimenti: String = "") -> String:
	if not _fatto:
		_leggi()
	return _letti.get(nome, altrimenti)


static func _leggi() -> void:
	_fatto = true
	for a in OS.get_cmdline_user_args():
		var pezzi := a.trim_prefix("--").split("=", true, 1)
		_letti[pezzi[0]] = pezzi[1] if pezzi.size() > 1 else "1"
	if OS.has_feature("web"):
		var luogo := JavaScriptBridge.get_interface("location")
		for coppia in str(luogo.search).trim_prefix("?").split("&", false):
			var pezzi := coppia.split("=", true, 1)
			_letti[pezzi[0]] = pezzi[1].uri_decode() if pezzi.size() > 1 else "1"
