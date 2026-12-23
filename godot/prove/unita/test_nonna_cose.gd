extends GutTest
## Le cose che la nonna ha in mano devono esserci e stare dove stanno le mani: le olive nella pinza e poi nella cesta,
## il sacco dei semi sul palmo, il ciocco che resta sul fuoco, il cesto dell'orto senza cicorie che lo bucano.

const DT := 1.0 / 60.0

var nonna: Nonna


func before_each() -> void:
	Gioco.in_cucina = false
	nonna = (load("res://nonna/nonna.tscn") as PackedScene).instantiate()
	add_child(nonna)
	nonna.set_process(false)
	nonna.giro(false)


func after_each() -> void:
	nonna.free()


func _osso(nome: String) -> Vector3:
	var sk: Skeleton3D = nonna._scheletro
	return sk.global_transform * sk.get_bone_global_pose(sk.find_bone("mixamorig_" + nome)).origin


func _cosa(nome: String) -> MeshInstance3D:
	return nonna._oggetti.nodo(nome) as MeshInstance3D


func _a(clip: StringName, t: float) -> void:
	nonna.forza_clip(clip, t)


func test_le_olive_si_vedono_fra_le_dita_e_cadono_nella_cesta() -> void:
	nonna.salta(&"uliveto", &"pick")
	_a(&"Uliveto", 3.9)
	var oliva := _cosa("og_oliva_1")
	var presa := oliva.global_position
	assert_true(oliva.is_visible_in_tree(), "l'oliva staccata si vede")
	assert_lt(presa.distance_to(_osso("RightHandIndex3")), 0.09, "sta fra i polpastrelli della destra")
	_a(&"Uliveto", 4.6)
	var cesta := _cosa("og_cesta_u")
	var giu := oliva.global_position
	assert_lt(giu.y, presa.y - 0.08, "cade dalle dita")
	assert_lt(Vector2(giu.x - cesta.global_position.x, giu.z - cesta.global_position.z).length(), 0.16, "cade sopra la cesta")
	assert_gt(cesta.global_position.y - nonna.global_position.y, 0.3, "la cesta sta sullo sgabello, non per terra")


func test_il_sacco_dei_semi_sta_sul_palmo_e_a_riposo_non_c_e() -> void:
	nonna.salta(&"orto", &"sow")
	_a(&"Semina", 0.05)
	var sacco := _cosa("og_sacchetto")
	assert_false(sacco.is_visible_in_tree(), "a riposo il sacco è in tasca")
	var lontano := 0.0
	for t: float in [1.0, 2.5, 4.0, 5.5, 6.8]:
		_a(&"Semina", t)
		assert_true(sacco.is_visible_in_tree(), "a %.1f s ha il sacco in mano" % t)
		lontano = maxf(lontano, sacco.global_position.distance_to(_osso("LeftHandMiddle1")))
	gut.p("sacco: al più %.3f m dal palmo" % lontano)
	assert_lt(lontano, 0.11, "il sacco non le scappa di mano")
	assert_true(nonna.gesti.tiene(&"Semina", 3.0), "e finché l'ha in mano non parte")


func test_il_ciocco_messo_sul_fuoco_resta_li_e_intero() -> void:
	nonna.salta(&"focolare", &"wood")
	var ciocco := _cosa("og_legnetto")
	_a(&"Legna", 4.5)
	var messo := ciocco.global_position
	var piccolo := 1.0
	var via := 0.0
	for i in 8:
		_a(&"Legna", 4.5 + i * 0.5)
		piccolo = minf(piccolo, ciocco.global_transform.basis.get_scale().x)
		via = maxf(via, ciocco.global_position.distance_to(messo))
	gut.p("ciocco: scala minima %.2f, si assesta di %.3f m" % [piccolo, via])
	assert_gt(piccolo, 0.9, "non si rimpicciolisce")
	assert_lt(via, 0.1, "si assesta di pochi centimetri, non sparisce")


func test_la_forza_alza_il_pugno_accanto_al_viso() -> void:
	nonna.salta(&"belvedere", &"wait")
	var alta := -9.0
	for i in 14:
		_a(&"Forza", 0.4 + i * 0.1)
		alta = maxf(alta, _osso("RightHand").y - _osso("RightArm").y)
	gut.p("forza: la destra sale %.3f m sopra la spalla" % alta)
	assert_gt(alta, 0.05, "il pugno arriva sopra la spalla")


func test_senza_brocca_non_mima_di_versare() -> void:
	for atto: StringName in [&"pour", &"water"]:
		nonna.salta(&"tavola", atto)
		for i in 60:
			nonna.passo_mondo(DT)
		assert_eq(nonna._anim.corrente(), &"Idle", "con %s alla tavola aspetta" % atto)


func test_le_cicorie_stanno_dentro_il_cesto_dell_orto() -> void:
	nonna.salta(&"orto", &"pick")
	var cesto := _cosa("og_cesto")
	var bordo := 0.17
	var raggio := 0.0
	var fondo := 9.0
	for t: float in [0.0, 6.2, 8.0]:
		_a(&"Orto", t)
		for nome: String in ["og_cicoria_c1", "og_cicoria_c2", "og_cicoria"]:
			var m := _cosa(nome)
			if not m.is_visible_in_tree():
				continue
			var xf: Transform3D = cesto.global_transform.affine_inverse() * m.global_transform
			for v: Vector3 in m.mesh.get_faces():
				var p := xf * v
				fondo = minf(fondo, p.y)
				if p.y < bordo:
					raggio = maxf(raggio, Vector2(p.x, p.z).length())
	gut.p("cesto: foglie sotto l'orlo fino a %.3f m dall'asse, la più bassa a %.3f" % [raggio, fondo])
	assert_lt(raggio, 0.18, "non escono dal fianco")
	assert_gt(fondo, 0.0, "e non dal fondo")
