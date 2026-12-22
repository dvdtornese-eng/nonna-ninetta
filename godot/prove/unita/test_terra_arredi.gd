extends GutTest
## La terra senza schermo: le cose della masseria non stanno sulle strade della nonna e poggiano dove devono,
## cambiano con la stagione e la pioggia; il ciglio della scogliera resta cucito al terreno; i muretti usano le
## pietre cotte qui.

const Arredi := preload("res://mondo/terra/arredi.gd")
const Forme := preload("res://mondo/terra/forme.gd")
const Oggetti := preload("res://mondo/terra/oggetti.gd")
const Costa := preload("res://mondo/terra/costa.gd")
const Strade := preload("res://nonna/luoghi.gd")
const SPALLE := 0.35  ## metri liberi ai lati della strada

var arredi: Node3D
var _prima: Array[StringName] = []


func before_all() -> void:
	_prima = [Ambiente.stagione, Ambiente.tempo, Ambiente.festa]
	arredi = Arredi.new()
	add_child(arredi)


func after_all() -> void:
	arredi.free()
	Ambiente.imposta(_prima[0], _prima[1], _prima[2])


func test_le_strade_della_nonna_sono_libere() -> void:
	var punti := {}
	for n: StringName in Strade.FUORI:
		punti[String(n)] = Vector2(Strade.FUORI[n][0], Strade.FUORI[n][1])
	for n: StringName in Strade.SNODI_FUORI:
		punti[String(n)] = Strade.SNODI_FUORI[n]
	var ingombri := Arredi.impronte()
	assert_gt(ingombri.size(), 40, "le impronte degli arredi")
	var strade := 0
	for arco: Array in Strade.ARCHI:
		if not (punti.has(arco[0]) and punti.has(arco[1])):
			continue  # dentro casa, o il passaggio della porta
		strade += 1
		var a: Vector2 = punti[arco[0]]
		var b: Vector2 = punti[arco[1]]
		var urti: Array[String] = []
		var passi := ceili(a.distance_to(b) / 0.1)
		for i in passi + 1:
			var p := a.lerp(b, float(i) / passi)
			for r in ingombri:
				if r.grow(SPALLE).has_point(p):
					urti.append("%s in %s" % [r, p])
					break
		assert_eq(urti.size(), 0, "strada %s - %s: %s" % [arco[0], arco[1], "" if urti.is_empty() else urti[0]])
	assert_gt(strade, 5, "le strade di fuori")


func test_ogni_cosa_poggia_dove_deve() -> void:
	var provate := 0
	for p: Array in Arredi.POSTI:
		var cosa: StringName = p[1]
		var extra: Dictionary = p[5]
		if cosa == &"appeso":
			continue  # sta appeso al muro
		var f := Forme.new()
		arredi.call(&"_posa", f, cosa, Vector2(p[2], p[3]), float(p[4]), extra)
		if cosa == &"rete":
			_segue_il_suolo(f.mesh(null), "olive cadute")
			_segue_il_suolo(Oggetti.rete(Vector3(p[2], 0, p[3]), extra.r, Quote.altezza), "rete")
			continue
		var fondo: float = f.mesh(null).get_aabb().position.y
		var piano := Quote.altezza(p[2], p[3])
		if extra.has("h"):
			# sul sedile (il cesto) o sul terrazzo (i graticci, che hanno la quota del tetto)
			piano = float(extra.h) if cosa == &"graticcio" else piano + float(extra.h)
		assert_between(fondo - piano, -0.14, 0.05, "%s a (%s, %s)" % [cosa, p[2], p[3]])
		provate += 1
	assert_gt(provate, 50)


## Ciò che sta steso su un terreno in pendio si misura punto per punto, non dal centro
func _segue_il_suolo(mesh: Mesh, che: String) -> void:
	var peggio := 0.0
	for v: Vector3 in mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		var d := v.y - Quote.altezza(v.x, v.z)
		if d < -0.05 or d > 0.12:
			peggio = d if absf(d) > absf(peggio) else peggio
	assert_eq(peggio, 0.0, che + " a filo del suolo")


func test_con_le_stagioni_e_la_pioggia() -> void:
	var bucati := arredi.find_children("Bucato*", "", true, false)
	assert_gt(bucati.size(), 0, "almeno un filo steso")
	Ambiente.imposta(&"estate", &"sereno", &"")
	assert_true((arredi.get_node("Estate") as Node3D).visible, "d'estate i graticci sui terrazzi")
	assert_false((arredi.get_node("Raccolto") as Node3D).visible, "d'estate non si raccolgono le olive")
	for b: Node in bucati:
		assert_true((b.get(&"_panni") as Node3D).visible, "col sereno i panni sono fuori")
	Ambiente.imposta(&"autunno", &"pioggia", &"")
	assert_false((arredi.get_node("Estate") as Node3D).visible)
	assert_true((arredi.get_node("Raccolto") as Node3D).visible, "in autunno la rete sotto l'ulivo")
	for b: Node in bucati:
		assert_false((b.get(&"_panni") as Node3D).visible, "con la pioggia i panni si ritirano")


func test_le_cose_stanno_nel_tetto() -> void:
	var triangoli := 0
	var chiamate := 0
	for n: Node in arredi.find_children("*", "MeshInstance3D", true, false):
		var mesh := (n as MeshInstance3D).mesh
		for s in mesh.get_surface_count():
			var dati := mesh.surface_get_arrays(s)
			var indici: Variant = dati[Mesh.ARRAY_INDEX]
			var quanti: int = indici.size() if indici != null and indici.size() > 0 else dati[Mesh.ARRAY_VERTEX].size()
			@warning_ignore("integer_division")
			triangoli += quanti / 3
			chiamate += 1
	gut.p("arredi: %d triangoli in %d maglie" % [triangoli, chiamate])
	assert_lt(triangoli, 45000, "triangoli degli arredi")
	assert_lt(chiamate, 24, "maglie degli arredi")


func test_il_ciglio_della_scogliera_non_si_muove() -> void:
	for x: float in [-30.0, 0.0, 6.5, 17.5, 40.0]:
		var p := Vector3(x, Costa.SOTTO + 0.001, 35.2)
		assert_eq(Costa.spezza_punto(p), p, "sopra la quota del ciglio niente si sposta")
	var sotto := Vector3(3.0, -2.2, 35.5)
	assert_ne(Costa.spezza_punto(sotto), sotto, "sotto, la parete è spezzata")
	assert_lt(Costa.spezza_punto(sotto).distance_to(sotto), 2.0)


func test_i_massi_al_piede_stanno_in_acqua() -> void:
	var forme: Array = Costa.posti_massi(func(_x: float) -> float: return Quote.COSTA_Z, 48)
	for k in 2:
		var punti: PackedVector3Array = Costa.masso(11 + k * 6).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for t: Transform3D in forme[k]:
			var fondo := INF
			var cima := -INF
			for v in punti:
				var y := (t * v).y
				fondo = minf(fondo, y)
				cima = maxf(cima, y)
			# sotto il cavo dell'onda (circa 0,2 m) e con la testa fuori
			assert_lt(fondo, Quote.MARE_Y - 0.25, "un masso al piede non resta sospeso sul mare")
			assert_gt(cima, Quote.MARE_Y + 0.05, "e non finisce sott'acqua")


func test_i_muretti_usano_le_pietre_cotte() -> void:
	for nome: String in ["res://materiali/muri/muro.tres", "res://materiali/muri-leggera/muro.tres"]:
		var m := load(nome) as ShaderMaterial
		for coppia: Array in [["pietre", "res://materiali/muri/pietre.webp"], ["pietre_n", "res://materiali/muri/pietre-n.webp"]]:
			var img := m.get_shader_parameter(coppia[0]) as Texture2D
			assert_not_null(img, nome)
			assert_eq(img.resource_path, coppia[1], nome)
