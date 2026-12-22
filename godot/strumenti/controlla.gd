extends SceneTree
## Apre ogni script, scena, shader e materiale del progetto: chi non si apre viene elencato.


func _initialize() -> void:
	await process_frame
	_cartella("res://")
	quit.call_deferred(0)


func _cartella(dove: String) -> void:
	for d in DirAccess.get_directories_at(dove):
		if not d.begins_with(".") and d != "addons" and d != "esporta":
			_cartella(dove.path_join(d))
	for f in DirAccess.get_files_at(dove):
		if f.get_extension() in ["gd", "tscn", "tres", "gdshader"] and dove + f != "res://strumenti/controlla.gd":
			var r := load(dove.path_join(f))
			if r == null or (r is GDScript and not (r as GDScript).can_instantiate() and not (r as GDScript).is_abstract()):
				print("ROTTO ", dove.path_join(f))
