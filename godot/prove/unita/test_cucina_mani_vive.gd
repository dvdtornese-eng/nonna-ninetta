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


func test_le_faville_finali_nascono_fuori_e_vanno_in_fuori() -> void:
	var cucina: CucinaMani = (load("res://cucina/cucina.tscn") as PackedScene).instantiate()
	add_child_autofree(cucina)
	cucina.prova_gesto("plate", "Impiatta le fave")
	var g := cucina.gesto
	g.calmo = false
	g.fatto = 1.0
	cucina._process(0.02)
	var faville := g.find_children("Faville*", "CPUParticles3D", false, false)
	assert_gt(faville.size(), 0)
	for n: CPUParticles3D in faville:
		for i in n.emission_points.size():
			var p := n.emission_points[i]
			assert_gte(Vector2(p.x, p.z).length(), g.raggio * 0.8, "fuori dal lavoro")
			assert_gt(n.emission_normals[i].dot(p), 0.0, "e via di lì")
	cucina.lascia()


func test_la_mano_sta_dalla_parte_del_pezzo() -> void:
	var g: GestoMani = autofree(GestoMani.new())
	assert_eq(g.dalla_parte(-0.1, 1), -1)
	assert_eq(g.dalla_parte(0.1, -1), 1)
	assert_eq(g.dalla_parte(0.0, -1), -1, "nel mezzo non cambia mano")


func test_lessando_bolle_acqua_e_non_olio() -> void:
	var cucina: CucinaMani = (load("res://cucina/cucina.tscn") as PackedScene).instantiate()
	add_child_autofree(cucina)
	cucina.prova_gesto("stir", "Lessa la pasta in abbondante acqua")
	var pelo: MeshInstance3D = cucina.gesto.get_node(^"Pelo")
	assert_eq((pelo.material_override as ShaderMaterial).shader.resource_path, "res://cucina/bollore.gdshader")
	assert_gt(pelo.mesh.surface_get_array_len(0), 800, "fitto quanto basta perché le bolle lo gonfino")
	cucina.lascia()


func test_le_mani_aspettano_che_la_camera_sia_arrivata() -> void:
	var arrivo: RefCounted = (load("res://camera/mani.gd") as GDScript).new()
	assert_true(arrivo.arrivata(), "ferma conta come arrivata")
	arrivo.inizia(Transform3D.IDENTITY, Transform3D(Basis.IDENTITY, Vector3(0, 0, 1)), 40.0, 30.0, 0.7)
	arrivo.passo(0.3)
	assert_false(arrivo.arrivata(), "a mezza strada la manica riempiva lo schermo")
	arrivo.passo(0.4)
	assert_true(arrivo.arrivata())
	var gesto: Node3D = autofree((load("res://cucina/gesto.gd") as GDScript).new())
	gesto.mostra_mani(false)
	gesto.mano(1, &"presa")
	assert_false(gesto._braccia.visible)
	gesto.mostra_mani(true)
	assert_true(gesto._braccia.visible)
