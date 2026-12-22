extends GutTest
## La riva del belvedere e dell'uliveto, le foglie secche e l'erba che non buca le cose posate a terra.

const G := preload("res://mondo/verde/geometrie.gd")
const Erba := preload("res://mondo/verde/erba.gd")
const Macchia := preload("res://mondo/verde/macchia.gd")


func test_erba_fuori_da_cesti_cassette_e_giare() -> void:
	var verde: Node3D = (load("res://mondo/verde/verde.tscn") as PackedScene).instantiate()
	add_child_autofree(verde)
	var sopra := 0
	for x in G.trasformazioni((verde.get_node("Erba/erba") as MultiMeshInstance3D).multimesh):
		if Erba.nelle_cose(x.origin.x, x.origin.z):
			sopra += 1
	assert_eq(sopra, 0, "ciuffi dentro le cose")
	assert_true(Erba.nelle_cose(0.25, 30.7), "il cesto delle olive al belvedere")


func test_foglie_secche_in_ogni_stagione() -> void:
	var ulivi: Array = Macchia.posti(Macchia.ULIVI)
	var maglia := Macchia.secche(ulivi, 80)
	var v: PackedVector3Array = maglia.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	assert_gt(v.size(), 400, "le foglie ci sono")
	var sospese := 0
	for p in v:
		if absf(p.y - Quote.altezza(p.x, p.z)) > 0.12:
			sospese += 1
	assert_eq(sospese, 0, "foglie appoggiate al suolo")


func test_piante_della_riva_sulla_terra_e_fuori_dalle_strade() -> void:
	var tutte: Array = Macchia.posti(Macchia.ULIVI) + Macchia.posti(Macchia.FICHI) + Macchia.posti(Macchia.AGAVI)
	tutte.append_array(Macchia.cespugli(0))
	tutte.append_array(Macchia.cespugli(1))
	var strade := [[Vector2(6.5, 27.5), Vector2(5.0, 31.5)], [Vector2(6.5, 27.5), Vector2(2.75, 28.0)]]
	for x: Transform3D in tutte:
		var p := Vector2(x.origin.x, x.origin.z)
		assert_gt(x.origin.y, Quote.MARE_Y + 1.2, "in mare: %s" % p)
		for s: Array in strade:
			assert_gt(Geometry2D.get_closest_point_to_segment(p, s[0], s[1]).distance_to(p), 0.9, "sulla strada: %s" % p)
