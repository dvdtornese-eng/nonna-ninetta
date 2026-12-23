extends GutTest
## Scogli e gozzi si disegnano solo se almeno uno è nel campo visivo: davanti sì, alle spalle no.


func test_in_vista_solo_quello_che_la_camera_guarda() -> void:
	var camera := Camera3D.new()
	add_child_autofree(camera)
	camera.look_at_from_position(Vector3(0, 4, 0), Vector3(10, 4, 0))
	var piani := camera.get_frustum()
	var davanti := PackedVector3Array([Vector3(30, 0, 0)])
	var dietro := PackedVector3Array([Vector3(-30, 0, 0)])
	var raggio := PackedFloat32Array([3.0])
	assert_true(ScogliMare.in_vista(piani, davanti, raggio), "davanti si vede")
	assert_false(ScogliMare.in_vista(piani, dietro, raggio), "alle spalle non si disegna")
	var due := PackedVector3Array([Vector3(-30, 0, 0), Vector3(30, 0, 0)])
	assert_true(ScogliMare.in_vista(piani, due, PackedFloat32Array([3.0, 3.0])), "ne basta uno")
