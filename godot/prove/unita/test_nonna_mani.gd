extends GutTest
## Le mani della nonna: sugli oggetti mentre lavora (distanza misurata fra la mano e la superficie dell'oggetto), le cose
## che restano dove le ha lasciate, il piatto senza comparse di colpo, le mani che parlano e le reazioni al tocco.

const Luoghi := preload("res://nonna/luoghi.gd")
const DT := 1.0 / 60.0
## m dal centro di un'articolazione della mano alla superficie: fino a qui la pelle tocca
const TOCCA := 0.042
## dove ha in mano che cosa: [luogo, atto, clip, oggetto, dal secondo, al secondo] (i tempi delle scene di Blender)
const PRESE := [
	[&"pozzo", &"water", &"Pozzo", "og_secchio", 11.0, 16.5],
	[&"orto", &"pick", &"Orto", "og_cicoria", 2.8, 5.9],
	[&"focolare", &"stir", &"Focolare", "og_mestolo", 2.0, 11.4],
	[&"tavola", &"knead", &"Tavola", "og_pasta", 1.5, 10.8],
	[&"sala", &"plate", &"Sala", "og_bicchiere", 2.0, 4.3],
	[&"forno", &"oven", &"Forno", "og_chiusino", 1.7, 9.6],
	[&"tagliere", &"cut", &"Taglia", "og_coltello_cucina", 1.8, 7.0],
	[&"cantina", &"pour", &"Cantina", "og_brocca", 1.8, 10.6],
	[&"dispensa", &"touch", &"Dispensa", "og_barattolo", 2.2, 10.6],
	[&"dispensa", &"touch", &"Dispensa", "og_coperchio", 4.2, 9.0],
	[&"uliveto", &"pick", &"Uliveto", "og_ramo", 2.0, 10.8],
	[&"focolare", &"wood", &"Legna", "og_legnetto", 2.3, 4.2],
	[&"tavola", &"roll", &"Stendi", "og_mattarello", 2.0, 8.0],
	[&"tavola", &"shape", &"Forma", "og_filone", 1.3, 4.3],
	[&"tavola", &"sprinkle", &"Spargi", "og_ciotola_farina", 1.3, 7.7],
	[&"tavola", &"stir", &"Ciotola", "og_cucchiaio", 1.7, 6.8],
	[&"focolare", &"taste", &"Assaggia", "og_mestolo", 1.6, 7.4],
	[&"focolare", &"fry", &"Friggi", "og_schiumarola", 2.0, 9.0],
	[&"focolare", &"fry", &"Friggi", "og_piatto_fritto", 1.2, 10.0],
	[&"focolare", &"pour", &"Aggiungi", "og_brocca_acqua", 1.3, 8.4],
]

var nonna: Nonna


func before_each() -> void:
	Gioco.in_cucina = false
	nonna = (load("res://nonna/nonna.tscn") as PackedScene).instantiate()
	add_child(nonna)
	nonna.set_process(false)
	nonna.giro(false)


func after_each() -> void:
	nonna.free()


func _passi(secondi: float) -> void:
	for i in int(secondi / DT):
		nonna.passo_mondo(DT)


func _articolazioni() -> Array[Vector3]:
	var sk: Skeleton3D = nonna._scheletro
	var out: Array[Vector3] = []
	for lato: String in ["Left", "Right"]:
		for dito: String in ["", "Index1", "Index3", "Middle1", "Middle3", "Thumb3", "Pinky1", "Pinky3"]:
			var i := sk.find_bone("mixamorig_%sHand%s" % [lato, dito])
			out.append(sk.global_transform * sk.get_bone_global_pose(i).origin)
	return out


## la distanza (m) fra le mani e la superficie di una maglia
func _dalle_mani(o: MeshInstance3D) -> float:
	var xf := o.global_transform
	var f: PackedVector3Array = o.mesh.get_faces()
	for i in f.size():
		f[i] = xf * f[i]
	var vicina := 9.0
	var scatola := (xf * o.mesh.get_aabb()).grow(0.15)
	for p: Vector3 in _articolazioni():
		if not scatola.has_point(p):
			continue
		for i in range(0, f.size(), 3):
			vicina = minf(vicina, p.distance_to(_punto_vicino(p, f[i], f[i + 1], f[i + 2])))
	return vicina


func _punto_vicino(p: Vector3, a: Vector3, b: Vector3, c: Vector3) -> Vector3:
	var n := (b - a).cross(c - a)
	if n.length_squared() > 1e-14:
		n = n.normalized()
		var q := p - n * (p - a).dot(n)
		var dentro := (b - a).cross(q - a).dot(n) >= 0.0 and (c - b).cross(q - b).dot(n) >= 0.0 and (a - c).cross(q - c).dot(n) >= 0.0
		if dentro:
			return q
	var meglio := Geometry3D.get_closest_point_to_segment(p, a, b)
	for l: Array in [[b, c], [c, a]]:
		var q := Geometry3D.get_closest_point_to_segment(p, l[0], l[1])
		if q.distance_squared_to(p) < meglio.distance_squared_to(p):
			meglio = q
	return meglio


func test_le_mani_sugli_oggetti() -> void:
	for presa: Array in PRESE:
		nonna.salta(presa[0], presa[1])
		var o := nonna._oggetti.nodo(presa[3]) as MeshInstance3D
		var peggio := 0.0
		var quando := 0.0
		var t: float = presa[4]
		while t <= presa[5]:
			nonna.forza_clip(presa[2], t)
			var d := _dalle_mani(o)
			if d > peggio:
				peggio = d
				quando = t
			t += 0.3
		gut.p("    %s in %s: al più %.1f cm dalle mani (a %.1f s)" % [presa[3], presa[2], peggio * 100.0, quando])
		assert_lte(peggio, TOCCA, "%s: la mano è sull'oggetto" % presa[3])
	nonna.forza_clip(&"", 0.0)


func test_la_cicoria_resta_nel_cesto() -> void:
	nonna.salta(&"orto", &"pick")
	_passi(8.0)
	var c := nonna._oggetti.nodo("og_cicoria")
	var nel_cesto := c.global_position
	assert_lt(nel_cesto.y - nonna.global_position.y, 0.4, "a 8 s è nel cesto")
	nonna.vai_a(&"pozzo", &"water")
	var spostata := 0.0
	for i in int(3.0 / DT):
		nonna.passo_mondo(DT)
		spostata = maxf(spostata, c.global_position.distance_to(nel_cesto))
	assert_eq(nonna.luogo, &"pozzo")
	assert_lt(spostata, 0.02, "andandosene non torna in volo al punto di partenza")
	nonna.salta(&"orto", &"pick")
	assert_lt(c.global_transform.basis.get_scale().x, 0.1, "dietro un salto ricomincia da capo")


func test_il_piatto_non_compare_di_colpo() -> void:
	nonna.salta(&"tavola", &"knead")
	nonna.servi(&"sala")
	var piatto: MeshInstance3D = nonna._piatto.piatto
	var prima := 0.0
	var peggio := 0.0
	for i in 60:
		nonna.passo_mondo(DT)
		var s := piatto.global_transform.basis.get_scale().x
		peggio = maxf(peggio, absf(s - prima))
		prima = s
	assert_almost_eq(prima, 1.0, 0.01, "dopo un secondo è intero")
	assert_lt(peggio, 0.1, "cresce poco per volta")
	var lontano := 0.0
	for i in 60 * 40:
		nonna.passo_mondo(DT)
		if nonna._piatto.fase == &"porta" and i % 20 == 0:
			lontano = maxf(lontano, _dalle_mani(piatto))
		if nonna._piatto.fase == &"servito":
			break
	gut.p("    piatto portato: al più %.1f cm dalle mani" % (lontano * 100.0))
	assert_lte(lontano, TOCCA, "portando il piatto lo tiene")
	nonna.vai_a(&"tavola", &"knead")
	nonna.passo_mondo(DT)
	assert_true(piatto.visible, "appena lei si volta il piatto è ancora in tavola")
	for i in 60 * 40:
		nonna.passo_mondo(DT)
		if not nonna.in_cammino:
			break
	assert_false(piatto.visible, "lontana, si sparecchia")
	assert_true(nonna._oggetti.nodo("og_piatto").visible, "torna il piatto apparecchiato")


func test_le_mani_accompagnano_le_parole() -> void:
	nonna.salta(&"belvedere", &"touch")
	var sk: Skeleton3D = nonna._scheletro
	var ossa: Array = ["mixamorig_RightHand", "mixamorig_LeftHand"].map(func(n: String) -> int: return sk.find_bone(n))
	var mani := func() -> Array: return ossa.map(func(o: int) -> Vector3: return sk.get_bone_global_pose(o).origin)
	nonna.vai_a(&"pozzo", &"water")
	_passi(1.0)
	var senza_parole := 0.0
	for i in int(1.6 / DT):
		nonna.passo_mondo(DT)
		senza_parole = maxf(senza_parole, (mani.call()[0] as Vector3).y)
	var usati: Array[StringName] = []
	var alta := 0.0
	var salto := 0.0
	var prima: Array = mani.call()
	for pagina in 3:
		nonna.di("Una frase abbastanza lunga da far gesticolare le mani.")
		for i in int(1.6 / DT):
			nonna.passo_mondo(DT)
			var ora: Array = mani.call()
			alta = maxf(alta, (ora[0] as Vector3).y)
			for k in 2:
				salto = maxf(salto, (ora[k] as Vector3).distance_to(prima[k]))
			prima = ora
		if not usati.has(nonna.mani.clip):
			usati.append(nonna.mani.clip)
	gut.p("    mano destra: %.2f m camminando zitta, %.2f m parlando; salto %.0f mm; %s" % [senza_parole, alta, salto * 1000.0, usati])
	assert_gt(alta, senza_parole + 0.12, "parlando alza le mani")
	assert_gt(usati.size(), 1, "gesti diversi da una pagina all'altra")
	assert_lt(salto, 0.06, "senza scatti")


func test_con_le_mani_occupate_non_gesticola() -> void:
	nonna.salta(&"tavola", &"knead")
	_passi(3.0)
	nonna.di("Una frase abbastanza lunga da far gesticolare le mani.")
	_passi(1.0)
	assert_eq(nonna.mani.peso, 0.0, "sta impastando")


func test_reazioni_varie_al_tocco() -> void:
	for caso: Array in [[&"belvedere", &"touch"], [&"uliveto", &"pick"]]:
		var scelti: Array[StringName] = []
		for volta in 6:
			nonna.salta(caso[0], caso[1])
			_passi(0.8)
			var nome := nonna.saluta()
			var sk: Skeleton3D = nonna._scheletro
			var mano := sk.find_bone("mixamorig_RightHand")
			var prima := sk.global_transform * sk.get_bone_global_pose(mano).origin
			var salto := 0.0
			for i in int(8.0 / DT):
				nonna.passo_mondo(DT)
				var ora := sk.global_transform * sk.get_bone_global_pose(mano).origin
				salto = maxf(salto, ora.distance_to(prima))
				prima = ora
			assert_lt(salto, 0.06, "%s senza scatti" % nome)
			if not scelti.has(nome):
				scelti.append(nome)
		gut.p("    %s: %s" % [caso[0], scelti])
		assert_gt(scelti.size(), 2, "almeno tre reazioni diverse")
	assert_eq(nonna._saluto.reazione("Eh, che c'è? Mi hai fatto spaventare!"), &"Spavento", "la frase chiede il suo gesto")


func test_i_due_lavori_di_focolare_e_orto() -> void:
	var visti: Array[StringName] = []
	var segni: Array[StringName] = []
	var su := func(nome: StringName, _p: Vector3) -> void:
		if nome == &"legna" or nome == &"semina":
			segni.append(nome)
	Eventi.gesto.connect(su)
	for caso: Array in [[&"focolare", &"wood", &"Legna"], [&"orto", &"sow", &"Semina"]]:
		nonna.salta(caso[0], caso[1])
		_passi(nonna._anim.durata(caso[2]))
		visti.append(nonna.clip_corrente())
		assert_not_null(nonna.gesti._dato("libera", null), "%s: ha i suoi intervalli a mani libere" % caso[2])
		nonna.vai_a(&"pozzo", &"water")
		var s := 0.0
		while not nonna.in_cammino and s < 12.0:
			nonna.passo_mondo(DT)
			s += DT
		assert_lt(s, 4.3, "%s: quando la si chiama parte presto" % caso[2])
	Eventi.gesto.disconnect(su)
	assert_eq(visti, [&"Legna", &"Semina"] as Array[StringName])
	assert_has(segni, &"legna")
	assert_eq(segni.count(&"semina"), 3, "tre manciate di semi")
	var atti: Array[StringName] = []
	for i in 4:
		atti.append(nonna._giro.atto_di(&"orto"))
	assert_eq(atti, [&"pick", &"sow", &"pick", &"sow"] as Array[StringName], "nel giro i lavori si alternano")
