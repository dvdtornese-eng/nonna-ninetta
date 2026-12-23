extends Node
## Cuoce `riva.res`, la mappa della riva letta dal mare. Si rilancia quando cambiano la scogliera (muri.glb), la
## costa lontana (mondo/terra/terra.gd) o gli scogli (scogli.gd):
##   godot --headless --path . res://mondo/mare/cuoci_riva.tscn


func _ready() -> void:
	var terra := (load("res://mondo/terra/terra.tscn") as PackedScene).instantiate()
	add_child(terra)
	await get_tree().process_frame
	var maglie := RivaMare.maglie(terra)
	if maglie.size() < 2:  # almeno un riquadro di scogliera e la costa lontana
		push_error("cuoci_riva: non trovo scogliera e CostaLontana dentro terra.tscn")
		get_tree().quit(1)
		return
	var img := RivaMare.distanze(RivaMare.linea(maglie), ScogliMare.SCOGLI)
	var esito := ResourceSaver.save(ImageTexture.create_from_image(img), RivaMare.FILE, ResourceSaver.FLAG_COMPRESS)
	print("riva cotta: ", img.get_size(), " ", error_string(esito))
	get_tree().quit(0 if esito == OK else 1)
