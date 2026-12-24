extends GutTest
## Il verde senza schermo: la campagna nei campi giusti, niente erba sui sentieri né sul lastricato, l'orto dove
## raccoglie la nonna e il numero di piante dentro i tetti.

const G := preload("res://mondo/verde/geometrie.gd")
const Campagna := preload("res://mondo/verde/campagna.gd")
const Suolo := preload("res://mondo/verde/suolo_verde.gd")

var verde: Node3D


func before_all() -> void:
	verde = (load("res://mondo/verde/verde.tscn") as PackedScene).instantiate()
	add_child(verde)


func after_all() -> void:
	verde.free()


## Il tipo dell'appezzamento sotto un punto del mondo (l'inverso di Campagna.mondo)
func _tipo(x: float, z: float) -> float:
	var a := (0.98 * x + 0.2 * z) / 1.0004
	var qy := (-0.2 * x + 0.98 * z) / 1.0004
	var ck := floori(qy / Campagna.PASSO.y)
	var qx := a + posmod(ck, 2) * 11.0 + ck * 3.7
	return Campagna.tipo(floori(qx / Campagna.PASSO.x), ck)


func test_ulivi_negli_uliveti_ed_erba_fuori_dall_arato() -> void:
	for x in Campagna.ulivi(false):
		assert_gte(_tipo(x.origin.x, x.origin.z), 0.72, "ulivo fuori dall'uliveto in %s" % x.origin)
		if is_failing():
			return
	for x in Campagna.erba(false):
		assert_gte(_tipo(x.origin.x, x.origin.z), 0.38, "erba sull'arato in %s" % x.origin)
		if is_failing():
			return


func test_niente_erba_su_chianche_e_sentieri() -> void:
	var suolo := Suolo.new()
	var mm := (verde.get_node("Erba/erba") as MultiMeshInstance3D).multimesh
	var sopra := 0
	for x in G.trasformazioni(mm):
		if suolo.in_punto(x.origin.x, x.origin.z).z > 0.22:
			sopra += 1
	assert_gt(mm.instance_count, 500, "il prato della masseria c'è")
	assert_eq(sopra, 0, "ciuffi sul duro")


func test_tetti_di_istanze() -> void:
	var erba := verde.get_node("Erba")
	assert_lte((erba.get_node("erba") as MultiMeshInstance3D).multimesh.instance_count, 9000, "prato della masseria")
	var fuori := 0
	for n: Node in erba.get_children():
		if str(n.name).begins_with("erba_campagna"):
			fuori += (n as MultiMeshInstance3D).multimesh.instance_count
	assert_lte(fuori, 3800, "erba di campagna")
	assert_lte((erba.get_node("papaveri") as MultiMeshInstance3D).multimesh.instance_count, 5000, "papaveri")
	assert_lte(Campagna.ulivi(false).size(), 800)
	assert_lte(Campagna.ulivi(true).size(), 300)


## Quanti punti rossi da pomodoro (o peperone) ci sono nella maglia
func _rossi(mesh: Mesh) -> int:
	var quanti := 0
	for c: Color in mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]:
		if c.r > 0.65 and c.g < 0.2 and c.b < 0.15:
			quanti += 1
	return quanti


func test_orto_dove_raccoglie_la_nonna() -> void:
	var solidi := verde.get_node("unite_orto_solidi") as MeshInstance3D
	var foglie := verde.get_node("unite_orto_foglie") as MeshInstance3D
	for stagione: String in ["primavera", "estate", "autunno", "inverno"]:
		verde.call("_rifai_unite", stagione)
		assert_gt(solidi.mesh.get_surface_count(), 0, "l'orto c'è in " + stagione)
		assert_gt(foglie.mesh.get_surface_count(), 0, "le verdure ci sono in " + stagione)
		assert_between(solidi.mesh.get_aabb().end.x, -10.6, -9.5, "l'orto arriva intorno al punto di raccolta, fino alle sue spalle")
	verde.call("_rifai_unite", "estate")
	assert_gt(_rossi(solidi.mesh), 100, "d'estate i pomodori sono rossi")
	verde.call("_rifai_unite", "inverno")
	assert_eq(_rossi(solidi.mesh), 0, "d'inverno niente pomodori")
	verde.call("_rifai_unite", str(Ambiente.stagione))


func test_le_aiuole_vicine_lasciano_libera_la_strada() -> void:
	var strade := load("res://nonna/luoghi.gd")
	var da: Vector2 = strade.SNODI_FUORI[&"verso_orto"]
	var orto: Array = strade.FUORI[&"orto"]
	var a := Vector2(orto[0], orto[1])
	var Orto := load("res://mondo/verde/orto.gd")
	for i in 101:
		var p := da.lerp(a, i / 100.0)
		for lato: float in [-0.2, 0.0, 0.2]:
			assert_false(Orto.sulla_porca(p.x, p.y + lato), "aiuola sulla strada in %s" % p)
		if is_failing():
			return


func test_fili_veri_solo_vicino_alla_camera() -> void:
	var erba := verde.get_node("Erba")
	erba.call("riempi", Vector3(8, 1.6, 16), Vector3(0, -0.3, -1).normalized())
	for forma in 2:
		var mm := (erba.get_node("fili%d" % forma) as MultiMeshInstance3D).multimesh
		assert_between(mm.visible_instance_count, 1, mm.instance_count, "ciuffi di fili vicini")
		var lontani := 0
		var b := mm.buffer
		for i in mm.visible_instance_count:
			if Vector2(b[i * 16 + 3] - 8.0, b[i * 16 + 11] - 16.0).length() > 12.0 + 6.0:
				lontani += 1
		assert_eq(lontani, 0, "fili lontani dalla camera")
