class_name Memoria
extends RefCounted
## Memoria di questo dispositivo. Sul web usa localStorage con le stesse chiavi del gioco three.js
## (stesso indirizzo, stessa memoria): preferite, quaderno e impostazioni passano da un gioco all'altro.
## Altrove scrive un file JSON per chiave in user://.


static func leggi(chiave: String, altrimenti: Variant = null) -> Variant:
	var testo := ""
	if OS.has_feature("web"):
		var deposito := JavaScriptBridge.get_interface("localStorage")
		if deposito == null:
			return altrimenti
		var v: Variant = deposito.getItem(chiave)
		testo = v if v is String else ""
	else:
		testo = FileAccess.get_file_as_string(_file(chiave)) if FileAccess.file_exists(_file(chiave)) else ""
	if testo == "":
		return altrimenti
	var letto: Variant = JSON.parse_string(testo)
	return altrimenti if letto == null else letto


static func scrivi(chiave: String, valore: Variant) -> void:
	var testo := JSON.stringify(valore)
	if OS.has_feature("web"):
		var deposito := JavaScriptBridge.get_interface("localStorage")
		if deposito:
			deposito.setItem(chiave, testo)
		return
	var f := FileAccess.open(_file(chiave), FileAccess.WRITE)
	if f:
		f.store_string(testo)


static func togli(chiave: String) -> void:
	if OS.has_feature("web"):
		var deposito := JavaScriptBridge.get_interface("localStorage")
		if deposito:
			deposito.removeItem(chiave)
	elif FileAccess.file_exists(_file(chiave)):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_file(chiave)))


static func _file(chiave: String) -> String:
	return "user://%s.json" % chiave.validate_filename()
