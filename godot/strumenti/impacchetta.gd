extends SceneTree
## Scrive i file .pck elencati in un JSON { "pacco.pck": [["res://percorso", "/file/di/partenza"], …] }.
## Uso: godot --headless --path . -s res://strumenti/impacchetta.gd -- /tmp/elenco.json /cartella/di/uscita


func _init() -> void:
	var argomenti := OS.get_cmdline_user_args()
	var elenco: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(argomenti[0]))
	for nome: String in elenco:
		var p := PCKPacker.new()
		var esito := p.pck_start(argomenti[1].path_join(nome))
		for coppia: Array in elenco[nome]:
			if esito == OK:
				esito = p.add_file(coppia[0], coppia[1])
		if esito == OK:
			esito = p.flush()
		if esito != OK:
			printerr("ERRORE pacco ", nome, ": ", error_string(esito))
			quit(1)
			return
	quit(0)
