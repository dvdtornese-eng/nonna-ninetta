extends GutTest
## L'aspetto degli animali, senza schermo: un disegno solo a testa, occhi presenti, venature del pelo agganciate alla
## posizione di riposo, zampe intere (la maglia rada le spezzava: zoccoli che galleggiano) e triangoli nel tetto.

const SPECIE := ["asino", "gatto", "cane", "gallina", "gallo", "pulcino"]
## triangoli al massimo: piena, leggera
const TETTO := {"asino": [13500, 10000], "gatto": [9000, 5500], "cane": [12000, 7500], "gallina": [9000, 7000],
	"gallo": [13000, 11000], "pulcino": [3500, 2500]}
## pezzi di zampa fra due ossa (il secondo può essere un punto) e quanto al massimo può distare la pelle dall'asse (m)
const ZAMPE := {
	"asino": [0.055, [["ant_giu_L", "ant_pie_L"], ["post_giu_L", "post_cannone_L"], ["post_cannone_L", "post_pie_L"],
			["ant_giu_R", "ant_pie_R"], ["post_cannone_R", "post_pie_R"]]],
	"gatto": [0.033, [["ant_su_L", "ant_giu_L"], ["ant_giu_L", "ant_pie_L"], ["post_giu_L", "post_cannone_L"], ["post_cannone_L", "post_pie_L"],
			["ant_giu_R", "ant_pie_R"], ["post_cannone_R", "post_pie_R"]]],
	"cane": [0.046, [["FrontLowerLeg.L", Vector3(0.085, 0.04, 0.23)], ["BackUpperLeg.L", "BackLowerLeg.L"], ["BackLowerLeg.L", Vector3(0.086, 0.045, -0.25)],
			["FrontLowerLeg.R", Vector3(-0.085, 0.04, 0.23)]]],
	"gallina": [0.02, [["Bone_008", "Bone_007"], ["Bone_007", "Bone_006"], ["Bone_013", "Bone_012"], ["Bone_012", "Bone_011"]]],
	"gallo": [0.024, [["Leg_L.001", "Leg_L.002"], ["Leg_R.001", "Leg_R.002"]]],
	"pulcino": [0.009, [["gamba_R", "piede_R"], ["gamba_L", "piede_L"]]],
}


func _modello(specie: String, leggera: bool) -> Node3D:
	var coda := "-leggera" if leggera else ""
	return add_child_autofree((load("res://animali/modelli/%s%s.glb" % [specie, coda]) as PackedScene).instantiate()) as Node3D


func _maglia(n: Node) -> MeshInstance3D:
	var tutte := n.find_children("*", "MeshInstance3D", true, false)
	assert_eq(tutte.size(), 1, "una maglia sola")
	return tutte[0]


## posizione di riposo (nello spazio della maglia) di un osso della pelle; Godot cambia i punti in «_»
func _osso(m: MeshInstance3D, nome: String) -> Vector3:
	for i in m.skin.get_bind_count():
		var n := String(m.skin.get_bind_name(i))
		if n == nome or n == nome.replace(".", "_"):
			return m.skin.get_bind_pose(i).affine_inverse().origin
	fail_test("osso mancante: " + nome)
	return Vector3.ZERO


func test_un_disegno_occhi_venature_e_tetto() -> void:
	for specie: String in SPECIE:
		for leggera: bool in [false, true]:
			var chi := "%s %s" % [specie, "leggera" if leggera else "piena"]
			var m := _maglia(_modello(specie, leggera))
			assert_eq(m.mesh.get_surface_count(), 1, chi + ": una superficie sola")
			var a := m.mesh.surface_get_arrays(0)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
			var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
			var occhi := 0
			var fuori := 0
			for i in v.size():
				if c[i].a < 0.16:
					occhi += 1
				# i ciuffi (triangolini staccati) hanno le venature della radice: basta che siano vicine
				elif Vector2(v[i].x, v[i].y).distance_to(uv[i]) > 0.06:
					fuori += 1
			assert_gt(occhi, 60, chi + ": gli occhi")
			assert_lt(float(fuori) / v.size(), 0.01, chi + ": venature sulla posizione di riposo")
			var triangoli := (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
			assert_lt(triangoli, TETTO[specie][1 if leggera else 0] + 1, chi + ": triangoli")


func test_le_zampe_sono_intere() -> void:
	for specie: String in ZAMPE:
		for leggera: bool in [false, true]:
			var m := _maglia(_modello(specie, leggera))
			var v: PackedVector3Array = m.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			var buco := 0.0
			var dove := ""
			for tratto: Array in ZAMPE[specie][1]:
				var da := _osso(m, tratto[0])
				var a: Vector3 = tratto[1] if tratto[1] is Vector3 else _osso(m, tratto[1])
				for k in 9:
					var p := da.lerp(a, k / 8.0)
					var vicino := INF
					for q in v:
						vicino = minf(vicino, p.distance_squared_to(q))
					if sqrt(vicino) > buco:
						buco = sqrt(vicino)
						dove = "%s %d/8" % [tratto[0], k]
			assert_lt(buco, float(ZAMPE[specie][0]), "%s%s: zampa intera (%s)" % [specie, " leggera" if leggera else "", dove])


func test_il_manto_delle_galline_non_rifa_la_maglia() -> void:
	var bianca := add_child_autofree(Modelli.gallina(Color.WHITE, Color.GRAY)) as Node3D
	var nera := add_child_autofree(Modelli.gallina(Color.BLACK, Color.BLACK)) as Node3D
	var a := _maglia(bianca)
	var b := _maglia(nera)
	assert_same(a.mesh, b.mesh, "una maglia per tutte, con i suoi livelli di dettaglio")
	assert_ne(a.get_surface_override_material(0), b.get_surface_override_material(0), "un manto ciascuna")
