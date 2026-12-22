extends SceneTree
## Scrive in un JSON le dipendenze di ogni risorsa e gli script con class_name: servono a strumenti/pacchi.mjs.
## Uso: godot --headless --path . -s res://strumenti/dipendenze.gd -- /tmp/dipendenze.json

const SALTA := ["res://.godot", "res://addons", "res://strumenti", "res://esporta", "res://web", "res://prove/unita"]


func _init() -> void:
	var dipendenze := {}
	_cartella("res://", dipendenze)
	var classi: Array[String] = []
	for c: Dictionary in ProjectSettings.get_global_class_list():
		classi.append(str(c.path).trim_prefix("res://"))
	var f := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	f.store_string(JSON.stringify({"dipendenze": dipendenze, "classi": classi}))
	f.close()
	quit(0)


func _cartella(percorso: String, esito: Dictionary) -> void:
	for nome in DirAccess.get_directories_at(percorso):
		var sotto := percorso.path_join(nome)
		if sotto not in SALTA:
			_cartella(sotto, esito)
	for nome in DirAccess.get_files_at(percorso):
		var file := percorso.path_join(nome)
		if not ResourceLoader.exists(file):
			continue
		var usati: Array[String] = []
		for d in ResourceLoader.get_dependencies(file):
			# «uid://…::Tipo::res://percorso»: serve il percorso; se c'è solo l'uid lo si traduce
			var pezzi := d.split("::")
			var dove := pezzi[pezzi.size() - 1]
			if dove.begins_with("uid://"):
				var id := ResourceUID.text_to_id(dove)
				dove = ResourceUID.get_id_path(id) if ResourceUID.has_id(id) else ""
			if dove.begins_with("res://"):
				usati.append(dove.trim_prefix("res://"))
		esito[file.trim_prefix("res://")] = usati
