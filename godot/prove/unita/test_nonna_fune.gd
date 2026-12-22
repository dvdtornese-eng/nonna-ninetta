extends GutTest
## La fune del pozzo: di canapa (non un bastone chiaro), nelle mani mentre tira, tesa finché il secchio le sta appeso
## e molle quando lei lo prende per versare, e mai dentro la pietra del pozzo. Misure in metri sulla clip «Pozzo».

var nonna: Nonna
var fune: RefCounted


func before_each() -> void:
	Gioco.in_cucina = false
	nonna = (load("res://nonna/nonna.tscn") as PackedScene).instantiate()
	add_child(nonna)
	nonna.set_process(false)
	nonna.giro(false)
	fune = nonna._oggetti.fune


func after_each() -> void:
	nonna.free()


## quanto il tratto fra secchio e carrucola si scosta dalla corda tesa
func _freccia() -> float:
	var a: Vector3 = fune.punti[0]
	var b: Vector3 = fune.punti[fune.tratto_secchio - 1]
	var out := 0.0
	for i in fune.tratto_secchio:
		out = maxf(out, fune.punti[i].distance_to(Geometry3D.get_closest_point_to_segment(fune.punti[i], a, b)))
	return out


func _presa(lato: String) -> Vector3:
	var sk: Skeleton3D = nonna._scheletro
	var punto := func(osso: String) -> Vector3:
		return sk.global_transform * sk.get_bone_global_pose(sk.find_bone("mixamorig_%sHand%s" % [lato, osso])).origin
	return ((punto.call("Middle1") as Vector3) + (punto.call("Thumb3") as Vector3)) / 2.0


func _dalla_fune(p: Vector3) -> float:
	var g: Node3D = nonna._oggetti.gruppi[&"pozzo"]
	var out := 9.0
	for i in fune.punti.size() - 1:
		var vicino := Geometry3D.get_closest_point_to_segment(p, g.to_global(fune.punti[i]), g.to_global(fune.punti[i + 1]))
		out = minf(out, p.distance_to(vicino))
	return out


func test_e_di_canapa() -> void:
	var m := (fune.maglia as MeshInstance3D).material_override as StandardMaterial3D
	assert_not_null(m.albedo_texture, "i trefoli sono disegnati")
	var img := m.albedo_texture.get_image()
	img.decompress()
	var media := Color(0, 0, 0)
	var chiaro := 0.0
	var scuro := 1.0
	for x in img.get_width():
		for y in img.get_height():
			var c := img.get_pixel(x, y)
			media += c / float(img.get_width() * img.get_height())
			chiaro = maxf(chiaro, c.get_luminance())
			scuro = minf(scuro, c.get_luminance())
	assert_lt(media.get_luminance(), 0.5, "non è un bastone bianco")
	assert_gt(media.r, media.b * 1.5, "è color canapa")
	assert_gt(chiaro - scuro, 0.25, "si vedono i solchi fra i trefoli")


func test_tesa_col_secchio_appeso_e_molle_in_mano() -> void:
	for t: float in [1.0, 4.0, 8.0, 10.0]:
		nonna.forza_clip(&"Pozzo", t)
		assert_lt(_freccia(), 0.01, "secchio appeso, fune tesa a %.1f s" % t)
	for t: float in [13.0, 14.0, 15.0]:
		nonna.forza_clip(&"Pozzo", t)
		assert_gt(_freccia(), 0.05, "secchio in mano, fune molle a %.1f s" % t)


func test_passa_nelle_mani_mentre_tira() -> void:
	for t: float in [2.5, 3.0, 4.0, 4.5, 5.5, 6.0]:
		nonna.forza_clip(&"Pozzo", t)
		for lato: String in ["Right", "Left"]:
			assert_lt(_dalla_fune(_presa(lato)), 0.035, "mano %s sulla fune a %.1f s" % [lato, t])
	for t: float in [7.0, 9.5, 11.0, 14.0]:
		nonna.forza_clip(&"Pozzo", t)
		assert_lt(minf(_dalla_fune(_presa("Right")), _dalla_fune(_presa("Left"))), 0.035, "almeno una mano a %.1f s" % t)


func test_parte_dal_secchio_e_non_entra_nella_pietra() -> void:
	var g: Node3D = nonna._oggetti.gruppi[&"pozzo"]
	var cimasa: float = g.get_meta("acqua").cimasa
	var asse: Array = g.get_meta("corda").ruota
	var t := 0.0
	while t < 20.0:
		nonna.forza_clip(&"Pozzo", t)
		var manico: Vector3 = nonna._oggetti.nodo("og_corda_s").global_position
		assert_lt(g.to_global(fune.punti[0]).distance_to(manico), 0.01, "attaccata al secchio a %.1f s" % t)
		var sotto := 0
		for i in range(fune.tratto_secchio + 8, fune.punti.size() - 8):
			var p: Vector3 = fune.punti[i]
			if p.y < cimasa and Vector2(p.x - asse[0], p.z - asse[2]).length() < 0.52:
				sotto += 1
		assert_eq(sotto, 0, "punti dentro la pietra a %.1f s" % t)
		t += 0.5
