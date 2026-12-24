extends GutTest
## Le mani vivono col gesto: hanno la forma «stretta», le dita si chiudono mentre si preme e, mollando, tornano
## con un piccolo rimbalzo; il polso segue il dito e a mano ferma la maglia non si tocca più.

const ManiNonna := preload("res://cucina/mani_nonna.gd")
const ManoViva := preload("res://cucina/mano_viva.gd")


func test_ogni_posa_ha_la_sua_stretta() -> void:
	for posa: StringName in ManiNonna.POSE:
		var m: MeshInstance3D = autofree(ManiNonna.nuova(1, posa))
		assert_eq(m.mesh.get_blend_shape_count(), 1, str(posa))
		ManiNonna.stringi(m, 0.8)
		assert_almost_eq(m.get_blend_shape_value(0), 0.8, 0.01, str(posa))


func test_le_dita_stringono_e_tornano_con_un_rimbalzo() -> void:
	var v: ManoViva = ManoViva.new()
	var massimo := 0.0
	for i in 60:
		v.passo(Vector3.ZERO, 1.0, 1.0 / 60.0)
		massimo = maxf(massimo, v.stretta)
	assert_almost_eq(v.stretta, 1.0, 0.02)
	assert_gt(massimo, 1.05, "un filo oltre, poi torna")
	assert_lt(massimo, 1.35, "senza sbattere")
	var minimo := 1.0
	for i in 60:
		v.passo(Vector3.ZERO, 0.0, 1.0 / 60.0)
		minimo = minf(minimo, v.stretta)
	assert_lt(minimo, -0.05, "mollando si apre un poco")
	assert_almost_eq(v.stretta, 0.0, 0.02)


func test_il_polso_segue_il_dito_e_un_fotogramma_lungo_non_lo_fa_volare() -> void:
	var v: ManoViva = ManoViva.new()
	v.passo(Vector3.ZERO, 0.0, 1.0 / 60.0)
	for i in 20:
		v.passo(Vector3((i + 1) * 0.005, 0, 0), 1.0, 1.0 / 60.0)  # 0,3 m/s verso destra
	assert_gt(v.piega.x, 0.05)
	v.passo(Vector3(5, 0, 0), 1.0, 2.0)  # due secondi di intoppo
	assert_lt(v.piega.length(), 0.3)
	assert_between(v.stretta, -0.5, 1.5)


func test_il_pugno_sta_sul_manico() -> void:
	var g: GestoMani = autofree(GestoMani.new())
	add_child(g)
	g.calmo = true
	for lato: int in [1, -1]:
		var dove := Vector3(0.1 * lato, 0.08, 0.05)
		var asse := Vector3(-0.3 * lato, 0.2, -0.93).normalized()
		g.impugna(lato, dove, asse, Vector3(-0.8 * lato, -0.35, -0.5), 1.0)
		var m: MeshInstance3D = g.mano(lato, &"presa")
		assert_almost_eq(m.transform * ManiNonna.punto(m, &"presa"), dove, Vector3.ONE * 0.001, "il manico passa nel pugno")
		assert_almost_eq(m.transform.basis * ManiNonna.punto(m, &"asse"), asse, Vector3.ONE * 0.01, "e le dita ci girano attorno")
	remove_child(g)
