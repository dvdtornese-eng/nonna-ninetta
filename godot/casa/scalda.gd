class_name ScaldaCasa
extends RefCounted
## Disegna una volta i pezzi della casa, con le sue lampade, in un mondo a parte e in un riquadro nascosto: gli shader
## si compilano qui e al primo ingresso non c'è lo scatto. Niente sole (in casa non c'è) e pochi pezzi per volta:
## le stanze intere, sopra la vista di fuori e con le ombre del sole, sfondavano il tetto dei triangoli.

const PER_VOLTA := 9000  ## triangoli disegnati insieme (un pezzo più grande va da solo)


static func fai(casa: Casa) -> void:
	if DisplayServer.get_name() == "headless" or not casa.is_inside_tree():
		return
	# la casa, chi ci sta dentro (il gatto) e la nonna: tutto ciò che si vedrà entrando
	var pezzi := (Gioco.dentro if Gioco.dentro != null else casa).find_children("*", "GeometryInstance3D", true, false)
	if Gioco.nonna != null:
		pezzi.append_array(Gioco.nonna.find_children("*", "GeometryInstance3D", true, false))
	var vista := SubViewport.new()
	vista.size = Vector2i(96, 96)
	vista.own_world_3d = true
	vista.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vista.msaa_3d = casa.get_viewport().msaa_3d
	vista.scaling_3d_scale = casa.get_viewport().scaling_3d_scale  # con la scala ridotta lo shader è un altro
	var cam := Camera3D.new()
	cam.environment = casa.ambiente
	cam.fov = 55.0
	vista.add_child(cam)
	casa.add_child(vista)
	# dall'alto, tutta la casa in un colpo d'occhio
	cam.look_at_from_position(casa.global_position + Vector3(0.4, 22.0, 0.1), casa.global_position + Vector3(0.4, 0.0, 0.0))
	for luce: Light3D in casa.find_children("*", "Light3D", true, false):
		var copia := luce.duplicate(0) as Light3D
		copia.visible = true
		vista.add_child(copia)
		copia.global_transform = luce.global_transform
	var copie: Array[Node3D] = []
	var insieme := 0
	for i in pezzi.size():
		var pezzo := pezzi[i] as GeometryInstance3D
		var copia := pezzo.duplicate(0) as GeometryInstance3D
		copia.visible = true
		vista.add_child(copia)
		copia.global_transform = pezzo.global_transform
		copie.append(copia)
		insieme += _triangoli(pezzo)
		var dopo := _triangoli(pezzi[i + 1]) if i + 1 < pezzi.size() else PER_VOLTA
		if insieme + dopo <= PER_VOLTA:
			continue
		await casa.get_tree().process_frame
		await casa.get_tree().process_frame
		for c in copie:
			c.queue_free()
		copie.clear()
		insieme = 0
	vista.queue_free()


static func _triangoli(g: Node) -> int:
	var m := (g as MeshInstance3D).mesh as ArrayMesh if g is MeshInstance3D else null
	if m == null:
		return 0
	var n := 0
	for i in m.get_surface_count():
		n += m.surface_get_array_index_len(i)
	@warning_ignore("integer_division")
	return n / 3
