extends GutTest
## La nonna che cucina con chi gioca: a ogni passo della ricetta arriva svelta alla stazione (se è lontana si spegne
## un istante e ricompare lì) e fa il gesto di quell'atto, non uno uguale per tutti; con la sinistra libera parla.

const DT := 1.0 / 60.0
## s: dal passo della ricetta a quando è al suo posto
const ARRIVA_S := 6.0
## [dov'era, che faceva, per quanti secondi, stazione del passo, atto, clip]
const PASSI := [
	[&"pozzo", &"water", 8.0, &"focolare", &"stir", &"Focolare"],
	[&"orto", &"pick", 3.0, &"focolare", &"fry", &"Friggi"],
	[&"belvedere", &"wait", 1.0, &"focolare", &"taste", &"Assaggia"],
	[&"tavola", &"knead", 4.0, &"focolare", &"pour", &"Aggiungi"],
	[&"focolare", &"stir", 4.0, &"focolare", &"shape", &"Friggi"],
	[&"pozzo", &"water", 8.0, &"tavola", &"knead", &"Tavola"],
	[&"sala", &"plate", 4.0, &"tavola", &"roll", &"Stendi"],
	[&"tavola", &"roll", 4.0, &"tavola", &"shape", &"Forma"],
	[&"cantina", &"pour", 6.0, &"tavola", &"sprinkle", &"Spargi"],
	[&"uliveto", &"pick", 2.0, &"tavola", &"stir", &"Ciotola"],
	[&"orto", &"pick", 3.0, &"tagliere", &"cut", &"Taglia"],
	[&"uliveto", &"pick", 2.0, &"forno", &"oven", &"Forno"],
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
	Gioco.in_cucina = false


func _passo() -> void:
	nonna.passo_mondo(DT)
	nonna._velo._process(DT)  # la dissolvenza va avanti con il mondo


func _passi(secondi: float) -> void:
	for i in int(secondi / DT):
		_passo()


## manda il passo della ricetta e torna i secondi che ci mette
func _al_passo(dove: StringName, atto: StringName) -> float:
	Gioco.in_cucina = true
	Eventi.passo_ricetta.emit("prova", 0, {"stazione": dove, "atto": atto})
	var s := 0.0
	while s < 30.0:
		_passo()
		s += DT
		if s > 0.2 and not nonna.in_cammino and nonna._cammino.voluto.is_empty():
			break
	return s


## dove passano le mani in sei secondi del gesto, nello spazio della nonna
func _mani_nel_gesto(clip: StringName) -> PackedVector3Array:
	var sk: Skeleton3D = nonna._scheletro
	var out := PackedVector3Array()
	for i in 12:
		nonna.forza_clip(clip, 1.5 + 0.5 * i)
		for lato: String in ["Left", "Right"]:
			out.append(sk.get_bone_global_pose(sk.find_bone("mixamorig_%sHand" % lato)).origin * 0.95)
	nonna.forza_clip(&"", 0.0)
	return out


## gli attrezzi in vista adesso
func _attrezzi() -> Array[String]:
	var out: Array[String] = []
	for o: MeshInstance3D in nonna._modello.find_children("og_*", "MeshInstance3D", true, false):
		if o.is_visible_in_tree() and o.global_transform.basis.get_scale().x > 0.1:
			out.append(String(o.name))
	out.sort()
	return out


func test_arriva_svelta_e_fa_il_gesto_del_passo() -> void:
	for caso: Array in PASSI:
		Gioco.in_cucina = false
		nonna.salta(caso[0], caso[1])
		_passi(caso[2])
		var s := _al_passo(caso[3], caso[4])
		_passi(2.5)
		gut.p("    %s → %s %s: %.1f s, gesto %s" % [caso[0], caso[3], caso[4], s, nonna.clip_corrente()])
		assert_lt(s, ARRIVA_S, "%s → %s: arriva svelta" % [caso[0], caso[3]])
		assert_eq(nonna.luogo, caso[3])
		assert_eq(nonna.clip_corrente(), caso[5], "%s alla stazione %s" % [caso[4], caso[3]])


func test_gesti_che_si_riconoscono() -> void:
	var visti: Array[Dictionary] = []
	for caso: Array in [[&"tavola", &"knead"], [&"tavola", &"roll"], [&"tavola", &"shape"], [&"tavola", &"sprinkle"],
			[&"tavola", &"stir"], [&"focolare", &"stir"], [&"focolare", &"fry"], [&"focolare", &"taste"], [&"focolare", &"pour"]]:
		nonna.salta(caso[0], caso[1])
		_passi(3.0)
		var clip := nonna.clip_corrente()
		var cose := _attrezzi()
		var mani := _mani_nel_gesto(clip)
		for altro: Dictionary in visti:
			if altro.luogo != caso[0]:
				continue
			var scarto := 0.0
			for i in mani.size():
				scarto += mani[i].distance_to(altro.mani[i])
			scarto /= mani.size()
			assert_ne(clip, altro.clip, "%s e %s: due clip" % [caso[1], altro.atto])
			assert_true(scarto > 0.06 or cose != altro.cose, "%s e %s alla stazione %s: si distinguono (%.0f cm)" % [caso[1], altro.atto, caso[0], scarto * 100.0])
		visti.append({"luogo": caso[0], "atto": caso[1], "clip": clip, "cose": cose, "mani": mani})


func test_alla_pentola_parla_con_la_sinistra() -> void:
	nonna.salta(&"focolare", &"stir")
	_passi(2.5)
	var sk: Skeleton3D = nonna._scheletro
	var mano := sk.find_bone("mixamorig_LeftHand")
	var zitta := sk.get_bone_global_pose(mano).origin
	nonna.di("Una frase abbastanza lunga da far gesticolare la mano mentre mescola.")
	var lontana := 0.0
	var salto := 0.0
	var prima := zitta
	for i in int(2.0 / DT):
		_passo()
		var ora := sk.get_bone_global_pose(mano).origin
		lontana = maxf(lontana, ora.distance_to(zitta))
		salto = maxf(salto, ora.distance_to(prima))
		prima = ora
	gut.p("    sinistra: si scosta di %.0f cm, salto %.0f mm; mescola: %s" % [lontana * 95.0, salto * 950.0, nonna.clip_corrente()])
	assert_eq(nonna.clip_corrente(), &"Focolare", "continua a mescolare")
	assert_gt(lontana, 0.12, "intanto la sinistra accompagna le parole")
	assert_lt(salto, 0.06, "senza scatti")
