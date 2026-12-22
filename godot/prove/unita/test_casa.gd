extends GutTest
## La casa senza schermo: ancore dei luoghi, posti per le mani, stanze, oggetti che si tolgono, muri che si richiudono.

var casa: Casa


func before_all() -> void:
	casa = (load("res://casa/casa.tscn") as PackedScene).instantiate()
	add_child(casa)


func after_all() -> void:
	casa.free()


func test_ancore_nella_stanza_giusta() -> void:
	var attese := {&"tavola": StanzeCasa.CUCINA, &"focolare": StanzeCasa.CUCINA, &"forno": StanzeCasa.CUCINA,
		&"sala": StanzeCasa.SALA, &"cantina": StanzeCasa.CANTINA}
	for luogo: StringName in attese:
		var p := casa.ancora(luogo).origin
		assert_eq(casa.stanza_di(p), attese[luogo], str(luogo))
		assert_almost_eq(p.y, casa.global_position.y, 0.01, "a terra: " + str(luogo))


func test_posti_per_le_mani() -> void:
	for nome: StringName in ManiCasa.POSTI:
		var p := casa.punto(nome)
		assert_between(p.y - casa.global_position.y, 0.7, 0.95, "altezza del piano: " + str(nome))
		assert_eq(casa.posto(nome).origin, p)
		var cam := casa.camera_mani(nome)
		assert_gt((-cam.basis.z).dot((p - cam.origin).normalized()), 0.99, "la camera guarda il piano")


func test_si_tolgono_e_tornano() -> void:
	var gruppi := casa._modello.arredi.filter(func(d: Dictionary) -> bool: return d.gruppo == &"panini")
	assert_gt(gruppi.size(), 0)
	casa.nascondi(&"SPIANATOIA", true)
	assert_false((gruppi[0].nodo as Node3D).visible)
	casa.nascondi(&"SPIANATOIA", false)
	assert_true((gruppi[0].nodo as Node3D).visible)


func test_muri_aperti_solo_con_la_camera_oltre() -> void:
	var a := Vector3(-3.6, 0.0, -2.8)
	var b := Vector3(3.6, 4.15, 2.8)
	assert_eq(Casa.pareti_volute(Vector3(0, 1.6, 1.0), a, b), Vector4.ZERO, "dentro la stanza tutto chiuso")
	assert_eq(Casa.pareti_volute(Vector3(0, 1.6, 3.5), a, b), Vector4(0, 0, 1, 0))
	assert_eq(Casa.pareti_volute(Vector3(-5.0, 1.6, 0.0), a, b), Vector4(0, 1, 0, 0))
