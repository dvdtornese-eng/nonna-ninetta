extends GutTest
## Facendosi da parte al focolare non finisce dentro lo sgabello (23/12: «collidono male»). Con la casa vera, perché
## il lato lo sceglie anche la camera delle mani.

const Accanto := preload("res://nonna/accanto.gd")
const Luoghi := preload("res://nonna/luoghi.gd")


func test_al_focolare_non_entra_nello_sgabello() -> void:
	var casa: Node3D = (load("res://casa/casa.tscn") as PackedScene).instantiate()
	add_child(casa)
	await wait_seconds(0.5)
	assert_not_null(Casa.attiva, "la casa c'è")
	for x: float in [-0.6, -0.35, 0.0, 0.35, 0.6]:
		var lei := Accanto.posto(Vector3(x, 0.9, -1.85), Vector2(0.0, -1.74), &"focolare", PI, true)
		assert_false(Luoghi.SGABELLO.grow(Accanto.PIEDI - 0.05).has_point(lei), "mani a x %.2f: lei in %s" % [x, lei])
	casa.free()
