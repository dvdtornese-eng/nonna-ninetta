extends GutTest
## Il gatto nero sulla vigna si deve leggere: pelo scuro ma non un buco, pancia, petto e zampe chiari a forte
## contrasto, occhi che si vedono anche in ombra.

var animali: Node3D


func before_all() -> void:
	animali = (load("res://animali/animali.tscn") as PackedScene).instantiate()
	add_child(animali)
	animali.set_process(false)


func after_all() -> void:
	animali.free()


func _nero() -> Gatto:
	return animali.bestie.filter(func(b: Bestia) -> bool: return b is Gatto and b.nel_mondo)[0]


func _maglia() -> MeshInstance3D:
	return _nero().corpo.find_children("*", "MeshInstance3D", true, false)[0]


func _manto() -> ShaderMaterial:
	var m := _maglia()
	for s in m.mesh.get_surface_count():
		var mat := m.get_surface_override_material(s) as ShaderMaterial
		if mat:
			return mat
	return null


## Luminanza come la vede l'occhio (dai colori sRGB)
func _luce(c: Color) -> float:
	return c.srgb_to_linear().get_luminance()


func test_pettorina_e_calzini_a_contrasto() -> void:
	var mat := _manto()
	var fondo := _luce(mat.get_shader_parameter(&"fondo"))
	var chiaro := _luce(mat.get_shader_parameter(&"chiaro"))
	var contrasto := (chiaro + 0.05) / (fondo + 0.05)
	gut.p("fondo %.3f, chiaro %.3f, contrasto %.1f" % [fondo, chiaro, contrasto])
	assert_gt(fondo, 0.03, "il pelo non è un nero pieno: la luce ci disegna le forme")
	assert_gt(contrasto, 6.0, "pancia e zampe si staccano dal resto")


## I colori servono solo se la maglia li mette al posto giusto: in fondo alle zampe e sotto la pancia
func test_zampe_e_pancia_prendono_il_chiaro() -> void:
	var m := _maglia()
	var zampe := [0, 0]
	var pancia := [0, 0]
	for s in m.mesh.get_surface_count():
		var a := m.mesh.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
		for i in v.size():
			if c[i].a < 0.5:
				continue
			if v[i].y < 0.025:
				zampe[0] += int(c[i].g > 0.5)
				zampe[1] += 1
			elif v[i].y > 0.11 and v[i].y < 0.18 and absf(v[i].z) < 0.07 and absf(v[i].x) < 0.04 and n[i].y < -0.85:
				pancia[0] += int(c[i].g > 0.5)
				pancia[1] += 1
	gut.p("zampe chiare %d/%d, pancia chiara %d/%d" % [zampe[0], zampe[1], pancia[0], pancia[1]])
	assert_gt(zampe[1], 50, "le zampe si trovano")
	assert_gt(pancia[1], 5, "la pancia si trova")
	assert_gt(float(zampe[0]) / maxi(zampe[1], 1), 0.9, "i calzini")
	assert_gt(float(pancia[0]) / maxi(pancia[1], 1), 0.9, "la pancia")


func test_gli_occhi_si_vedono_anche_in_ombra() -> void:
	var mat := _manto()
	assert_gt(float(mat.get_shader_parameter(&"acceso")), 0.2, "l'iride si vede di suo")
	assert_gt(_luce(mat.get_shader_parameter(&"iride")), 0.5, "giallo chiaro, non ambra spenta")
	# il rosso di casa resta com'era
	var rosso: Gatto = animali.bestie.filter(func(b: Bestia) -> bool: return b is Gatto and not b.nel_mondo)[0]
	var maglia: MeshInstance3D = rosso.corpo.find_children("*", "MeshInstance3D", true, false)[0]
	for s in maglia.mesh.get_surface_count():
		var altro := maglia.get_surface_override_material(s) as ShaderMaterial
		if altro:
			assert_eq(float(altro.get_shader_parameter(&"acceso")), 0.0)
