extends GutTest
## Le piante fatte in codice: niente che galleggi, ulivi col tronco da secolari, frutti e fiori solo nella loro
## stagione, carte che si possono sfoltire e maglie dentro i tetti di triangoli.

const Frutteto := preload("res://mondo/verde/frutteto.gd")
const FicoIndia := preload("res://mondo/verde/fico_india.gd")
const Orto := preload("res://mondo/verde/orto.gd")
const STAGIONI: Array[String] = ["primavera", "estate", "autunno", "inverno"]


func _vertici(m: Mesh) -> PackedVector3Array:
	return m.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]


func _triangoli(m: Mesh) -> int:
	if m.get_surface_count() == 0:
		return 0
	var idx: PackedInt32Array = m.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
	@warning_ignore("integer_division")
	return idx.size() / 3


func test_ogni_porca_dell_orto_tocca_terra() -> void:
	for stagione in STAGIONI:
		var parti := Orto.stagione(stagione, false)
		var punti := _vertici(parti.terra) + _vertici(parti.solidi) + _vertici(parti.foglie)
		for z: float in Orto.RIGHE:
			for tratto: Vector2 in Orto.TRATTI:
				var basso := 1e9
				for p in punti:
					if absf(p.z - z) < 0.5 and p.x >= tratto.x and p.x <= tratto.y:
						basso = minf(basso, p.y - Quote.altezza(p.x, p.z))
				if basso < 1e9: # un'aiuola può restare a riposo
					assert_between(basso, -0.2, 0.0, "%s: aiuola a z %s, x %s" % [stagione, z, tratto])
		if is_failing():
			return


## Le maglie di vegetazione.glb per nome
func _modello() -> Dictionary:
	var scena: Node = (load("res://modelli/vegetazione.glb") as PackedScene).instantiate()
	var maglie := {}
	for n: Node in scena.find_children("*", "GeometryInstance3D", true, false):
		maglie[str(n.name)] = (n as MultiMeshInstance3D).multimesh.mesh if n is MultiMeshInstance3D else (n as MeshInstance3D).mesh
	scena.free()
	return maglie


func test_tronchi_e_pale_partono_da_sotto_terra() -> void:
	var maglie := _modello()
	for nome: String in ["fico_tronco", "mandorlo_tronco", "melograno_tronco_0"]:
		assert_lt((maglie[nome] as Mesh).get_aabb().position.y, -0.1, nome)
	for seme: int in [31, 48]:
		var pale: Mesh = FicoIndia.pianta(seme).pale
		assert_lt(pale.get_aabb().position.y, -0.02, "fico d'India %d" % seme)


func test_frutti_appesi_fra_le_foglie() -> void:
	var maglie := _modello()
	var chiome := {"fico_frutti": "fico_foglie", "mandorlo_frutti": "mandorlo_foglie", "melograno_fiori": "melograno_foglie_0"}
	for cosa: String in Frutteto.QUANTI:
		var foglie: Mesh = maglie[chiome[cosa]]
		var v := _vertici(foglie)
		var centri := PackedVector3Array()
		@warning_ignore("integer_division")
		for c in v.size() / 4:
			centri.append((v[c * 4] + v[c * 4 + 1] + v[c * 4 + 2] + v[c * 4 + 3]) * 0.25)
		var lontano := 0.0
		for p in _vertici(Frutteto.appesi(cosa, foglie)):
			var vicino := 1e9
			for c in centri:
				vicino = minf(vicino, p.distance_to(c))
			lontano = maxf(lontano, vicino)
		assert_lt(lontano, 0.3, cosa + ": niente per aria")
		assert_lte(_triangoli(Frutteto.appesi(cosa, foglie)), 1500, cosa)


func test_ulivi_secolari() -> void:
	var scena: Node = (load("res://modelli/vegetazione-ulivi.glb") as PackedScene).instantiate()
	var quanti := 0
	for n: Node in scena.find_children("*_tronco", "MeshInstance3D", true, false):
		var mesh := (n as MeshInstance3D).mesh
		var lo := Vector2(1e9, 1e9)
		var hi := -lo
		for p in _vertici(mesh):
			if p.y > -0.1 and p.y < 0.4:
				lo = lo.min(Vector2(p.x, p.z))
				hi = hi.max(Vector2(p.x, p.z))
		assert_gt(minf(hi.x - lo.x, hi.y - lo.y), 1.5, "piede largo in %s" % n.name)
		assert_lte(_triangoli(mesh), 2600, str(n.name))
		quanti += 1
	for n: Node in scena.find_children("*_foglie", "MeshInstance3D", true, false):
		assert_lte(_triangoli((n as MeshInstance3D).mesh), 1800, str(n.name))
	scena.free()
	assert_eq(quanti, 3, "i tre ulivi")


func test_tetti_di_triangoli() -> void:
	var fico := FicoIndia.pianta(31)
	assert_lte(_triangoli(fico.pale), 3400, "pale")
	assert_lte(_triangoli(fico.lontane), 800, "pale lontane")
	assert_lte(_triangoli(fico.frutti), 2200, "frutti del fico d'India")
	assert_lte(_triangoli(fico.fiori), 1400, "fiori del fico d'India")
	for stagione in STAGIONI:
		var piena := Orto.stagione(stagione, false)
		var leggera := Orto.stagione(stagione, true)
		assert_lte(_triangoli(piena.solidi) + _triangoli(piena.foglie) + _triangoli(piena.terra), 38000, "orto, " + stagione)
		assert_lte(_triangoli(leggera.solidi) + _triangoli(leggera.foglie) + _triangoli(leggera.terra), 28000, "orto leggero, " + stagione)


func test_frutti_e_fiori_solo_in_stagione() -> void:
	var verde: Node3D = (load("res://mondo/verde/verde.tscn") as PackedScene).instantiate()
	add_child_autofree(verde)
	var frutti := verde.get_node("unite_frutti") as MeshInstance3D
	verde.call("_rifai_unite", "inverno")
	assert_false(frutti.visible, "d'inverno niente frutti né fiori")
	for stagione: String in ["primavera", "estate", "autunno"]:
		verde.call("_rifai_unite", stagione)
		assert_true(frutti.visible, "qualcosa in " + stagione)
