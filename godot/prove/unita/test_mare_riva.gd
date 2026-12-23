extends GutTest
## Il mare senza schermo: la mappa della riva è quella della scogliera di oggi (se la terra sposta la costa la schiuma
## finirebbe per aria o sotto la roccia), scogli e gozzi stanno in acqua e la qualità leggera usa lo shader leggero.

var terra: Node3D
var mare: Mare


func before_all() -> void:
	terra = (load("res://mondo/terra/terra.tscn") as PackedScene).instantiate()
	add_child(terra)
	mare = (load("res://mondo/mare/mare.tscn") as PackedScene).instantiate()
	add_child(mare)


func after_all() -> void:
	mare.free()
	terra.free()


func _mappa() -> Image:
	return (load(RivaMare.FILE) as Texture2D).get_image()


## Metri dalla roccia scritti nella mappa in (x, z)
func _dalla_roccia(img: Image, x: float, z: float) -> float:
	var r := RivaMare.RETT
	return img.get_pixel(int((x - r.position.x) / RivaMare.PASSO), int((z - r.position.y) / RivaMare.PASSO)).r * RivaMare.DISTANZA_MASSIMA


func test_la_mappa_cotta_segue_la_costa_vera() -> void:
	var maglie := RivaMare.maglie(terra)
	var nomi := maglie.map(func(m: MeshInstance3D) -> String: return String(m.name))
	assert_true(nomi.has("CostaLontana"), "c'è la costa lontana")
	assert_true(nomi.any(func(n: String) -> bool: return n.begins_with("Scogliera")), "c'è la scogliera, anche a riquadri")
	var cotta := _mappa()
	var oggi := RivaMare.distanze(RivaMare.linea(maglie), ScogliMare.SCOGLI)
	assert_eq(cotta.get_size(), oggi.get_size())
	var a := cotta.get_data()
	var b := oggi.get_data()
	var diverse := 0
	for i in a.size():
		if absi(a[i] - b[i]) > 3:  # più di 40 cm
			diverse += 1
	assert_lt(diverse, a.size() / 500, "rifare la mappa: godot --headless --path . res://mondo/mare/cuoci_riva.tscn")


func test_in_riva_c_e_la_roccia_e_al_largo_l_acqua() -> void:
	var img := _mappa()
	var linea := RivaMare.linea(RivaMare.maglie(terra))
	for x: float in [-90.0, -30.0, 5.0, 30.0, 110.0]:
		var z := linea[roundi((x - RivaMare.RETT.position.x) / RivaMare.PASSO_LINEA)]
		assert_between(z, 30.0, 45.0, "riva in x=%d" % x)
		assert_lt(_dalla_roccia(img, x, z - 0.6), 0.2, "sotto la scogliera è terra, x=%d" % x)
		assert_gt(_dalla_roccia(img, x, 85.0), 20.0, "al largo, x=%d" % x)


func test_gli_scogli_affiorano_in_mare() -> void:
	var img := _mappa()
	var linea := RivaMare.linea(RivaMare.maglie(terra))
	var scogli := mare.get_node("Scogli") as MeshInstance3D
	for s: Array in ScogliMare.SCOGLI:
		assert_gt(s[1], linea[roundi((s[0] - RivaMare.RETT.position.x) / RivaMare.PASSO_LINEA)], "scoglio in terra: %s" % [s])
		assert_lt(_dalla_roccia(img, s[0], s[1]), 0.3, "scoglio senza schiuma: %s" % [s])
	var scatola := scogli.get_aabb()
	assert_gt(scatola.end.y, Quote.MARE_Y + 0.5, "le cime escono dall'acqua")
	assert_lt(scatola.end.y, Quote.MARE_Y + 2.0, "ma restano scogli, non faraglioni")


func test_i_gozzi_galleggiano_al_largo_coi_loro_colori() -> void:
	var img := _mappa()
	var barche := mare.get_node("Barche") as MultiMeshInstance3D
	assert_eq(barche.multimesh.instance_count, BarcheMare.BARCHE.size())
	# senza colori d'istanza il renderer Compatibility azzera i colori dei vertici: tutto il gozzo di una tinta
	assert_true(barche.multimesh.use_colors)
	for i in BarcheMare.BARCHE.size():
		var b: Array = BarcheMare.BARCHE[i]
		assert_gt(_dalla_roccia(img, b[0], b[1]), 6.0, "gozzo contro la roccia: %s" % [b])
		for istante in 20:
			var t := BarcheMare.posa(i, istante * 0.7, 1.0)
			assert_almost_eq(t.origin.y, Quote.MARE_Y, 0.12, "a pelo d'acqua anche col mare grosso")
	var scatola := barche.multimesh.mesh.get_aabb()
	assert_lt(scatola.position.y, -0.2, "lo scafo pesca")
	assert_between(scatola.size.z, 4.0, 6.0, "un gozzo è lungo circa cinque metri")


func test_la_maglia_del_mare_sta_nei_tetti() -> void:
	var quanti: int = (mare.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	assert_lt(quanti, 12000, "triangoli dell'acqua")
	var scogli := (mare.get_node("Scogli") as MeshInstance3D).mesh
	assert_lt((scogli.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3, 12000, "triangoli degli scogli")
	var atteso: Shader = Mare.LEGGERA if Preferenze.leggera() else Mare.PIENA
	assert_eq((mare.material_override as ShaderMaterial).shader, atteso)
