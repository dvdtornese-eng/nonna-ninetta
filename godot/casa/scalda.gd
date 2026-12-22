class_name ScaldaCasa
extends RefCounted
## Disegna una volta le parti della casa in un riquadro nascosto, da dentro ogni stanza: gli shader si compilano
## qui e al primo ingresso non c'è lo scatto.


static func fai(casa: Casa) -> void:
	if DisplayServer.get_name() == "headless" or not casa.is_inside_tree():
		return
	var vista := SubViewport.new()
	vista.size = Vector2i(96, 96)
	vista.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vista.msaa_3d = casa.get_viewport().msaa_3d
	var cam := Camera3D.new()
	cam.environment = casa.ambiente
	cam.fov = 100.0
	vista.add_child(cam)
	casa.add_child(vista)
	cam.make_current()
	# la radice «Dentro» è spenta finché si sta fuori: si accende per questi pochi fotogrammi (la camera vera non la vede)
	var spente: Array[Node3D] = []
	var su: Node = casa
	while su is Node3D:
		if not (su as Node3D).visible:
			spente.append(su)
			(su as Node3D).visible = true
		su = su.get_parent()
	for stanza: StringName in StanzeCasa.ORDINE:
		var v := StanzeCasa.volume(stanza)
		var centro := casa.global_position + v.get_center() * Vector3(1, 0, 1)
		cam.look_at_from_position(centro + Vector3(0.0, 2.2, 2.6), centro + Vector3(0.0, 0.8, -1.0))
		await casa.get_tree().process_frame
		await casa.get_tree().process_frame
	# se intanto la nonna è entrata, la radice resta accesa
	if not (Gioco.nonna != null and Gioco.nonna.dentro):
		for n in spente:
			if is_instance_valid(n):
				n.visible = false
	vista.queue_free()
