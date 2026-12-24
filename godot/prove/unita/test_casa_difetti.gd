extends GutTest
## I difetti del secondo giro in casa: la pizza senza piatto, il secondo sportello del forno, i battenti lisci, la
## dispensa che inquadrava il forno; e i disegni uniti (porta e finestre, fasci di luce), che non devono tornare tanti.


func test_niente_pizza_e_un_solo_sportello_al_forno() -> void:
	for leggera: bool in [false, true]:
		var m := ModelloCasa.new(leggera)
		assert_null(m.radice.find_child("piatto_pizza-margherita", true, false))
		assert_null(m.radice.find_child("forno_ferro", true, false), "lo sportello è quello della nonna")
		assert_not_null(m.radice.find_child("forno_pietra", true, false), "il forno resta")
		m.radice.free()


func test_porta_e_finestre_sono_un_disegno_solo() -> void:
	var m := ModelloCasa.new(true)
	m.unisci_arredi()
	var vedute := m.radice.find_children("*", "MeshInstance3D", true, false).filter(
		func(n: MeshInstance3D) -> bool: return n.material_override == m.pannelli or n.get_surface_override_material(0) == m.pannelli)
	assert_eq(vedute.size(), 1)
	assert_eq((vedute[0] as MeshInstance3D).mesh.get_surface_count(), 1)
	m.radice.free()


func test_i_battenti_lisci_si_tolgono() -> void:
	for nome: String in ["interni", "interni-leggera"]:
		var modello := (load("res://modelli/%s.glb" % nome) as PackedScene).instantiate() as Node3D
		var guscio := modello.find_child("casa", true, false) as MeshInstance3D
		var a := guscio.mesh.surface_get_arrays(0)
		var via := PuliziaCasa.da_togliere(a[Mesh.ARRAY_VERTEX], a[Mesh.ARRAY_INDEX], guscio.transform).values()
		assert_eq(via.count("anta_ovest"), 10, nome)
		assert_eq(via.count("anta_est"), 10, nome)
		modello.free()


func test_la_dispensa_non_inquadra_il_forno() -> void:
	var casa: Casa = (load("res://casa/casa.tscn") as PackedScene).instantiate()
	add_child_autofree(casa)
	var da := casa.to_local(casa.camera_di(&"dispensa"))
	var lei := casa.to_local(casa.ancora(&"dispensa").origin) + Vector3(0, 1.2, 0)
	var forno := casa.to_local(casa.punto(&"TOCCO_forno_bocca"))
	# in pianta: un telefono in verticale vede circa 14° per parte dall'asse che va verso di lei
	var verso_lei := Vector2(lei.x - da.x, lei.z - da.z)
	var verso_forno := Vector2(forno.x - da.x, forno.z - da.z)
	assert_gt(rad_to_deg(absf(verso_lei.angle_to(verso_forno))), 25.0, "il forno sta fuori dall'inquadratura da telefono")
	assert_lt(da.x, -1.0, "non dietro il battente della porta")


func test_lo_sportello_ha_le_misure_di_prima() -> void:
	var mesh := ChiusinoCasa.maglia()
	assert_eq(mesh.get_surface_count(), 1, "un disegno solo, non lamiera e ferro")
	var a := mesh.get_aabb()
	assert_almost_eq(a.position.y, 0.0, 0.015, "poggia sulla sua origine, come il pezzo delle clip")
	assert_almost_eq(a.end.y, 0.36, 0.015)
	assert_almost_eq(a.size.x, 0.37, 0.03)
	assert_lt(a.size.z, 0.1)


func test_i_fasci_sono_tre_disegni_e_solo_delle_stanze_viste() -> void:
	var aria := AriaCasa.new(true)
	add_child_autofree(aria)
	assert_eq(aria.get_child_count(), 3, "fasci, macchie, polvere")
	# a tutte le ore: col sole basso i fasci si allungano (con l'ora vera la prova passava o no secondo quando girava)
	var ora := Ambiente.ora
	for k in 24:
		Ambiente.imposta_ora(k / 24.0)
		aria.aggiorna(Color.WHITE, 1.0, [StanzeCasa.SALA] as Array[StringName])
		assert_gt(aria._fasci.mesh.get_aabb().position.x, StanzeCasa.MISURE[StanzeCasa.CUCINA].x1,
			"alle %d della cucina e della cantina non resta niente" % k)
	Ambiente.imposta_ora(0.5)
	assert_eq(aria._polvere.multimesh.visible_instance_count, 40)
	aria.aggiorna(Color.WHITE, 1.0, [StanzeCasa.CUCINA, StanzeCasa.CANTINA] as Array[StringName])
	assert_lt(aria._fasci.mesh.get_aabb().position.x, -6.0)
	assert_eq(aria._polvere.multimesh.visible_instance_count, 120)
	Ambiente.imposta_ora(ora)


func test_la_porta_accesa_fuori_e_quattro_disegni() -> void:
	var porta := PortaAccesa.new()
	add_child_autofree(porta)
	assert_eq(porta.get_child_count(), 4, "chiarori, vetri, cappelli, aloni")


func test_in_leggera_niente_fasci_con_la_pioggia_e_niente_aloni_di_giorno() -> void:
	var tempo := Ambiente.tempo
	var lk := Ambiente.lampade_k
	Ambiente.tempo = &"pioggia"
	Ambiente.lampade_k = 0.0
	var aria := AriaCasa.new(true)
	add_child_autofree(aria)
	aria.aggiorna(Color.WHITE, 1.0, [StanzeCasa.SALA] as Array[StringName])
	assert_false(aria._fasci.visible)
	assert_true(aria._chiazze.visible, "la luce a terra resta")
	var lampade := LampadeCasa.new({StanzeCasa.SALA: [Vector3(6.7, 2.3, -0.3), 3.75]}, StandardMaterial3D.new(), true)
	add_child_autofree(lampade)
	lampade.aggiorna(1.0, 1.0)
	assert_false(lampade._nodi_alone[0].visible)
	Ambiente.lampade_k = 1.0
	lampade.aggiorna(1.0, 1.0)
	assert_true(lampade._nodi_alone[0].visible, "la sera l'alone c'è")
	Ambiente.tempo = tempo
	Ambiente.lampade_k = lk


func test_di_notte_la_casa_e_piu_buia_che_di_giorno() -> void:
	var ora := Ambiente.ora
	var env := Environment.new()
	var luci := LuciCasa.new(env)
	add_child_autofree(luci)
	var tutte: Array[StringName] = [StanzeCasa.CUCINA]
	Ambiente.imposta_ora(0.5)
	luci.aggiorna(1.0, 1.0, tutte)
	var giorno := env.ambient_light_energy * env.ambient_light_color.get_luminance()
	var fuoco_giorno := luci.fuoco.light_energy
	Ambiente.imposta_ora(0.0)
	luci.aggiorna(1.0, 1.0, tutte)
	var notte := env.ambient_light_energy * env.ambient_light_color.get_luminance()
	assert_lt(notte, giorno * 0.45, "buio, non una stanza illuminata pari")
	assert_gt(notte, 0.08, "ma non nera")
	assert_gt(luci.fuoco.light_energy, fuoco_giorno * 1.8, "di notte la luce la fa il fuoco")
	assert_gt(luci.porta.light_color.b, luci.porta.light_color.r * 2.0, "dalla porta entra la luna")
	Ambiente.imposta_ora(ora)


## L'ombra a terra (canale R della piantina) nel punto (x, z) della casa
func _ombra_a(img: Image, x: float, z: float) -> float:
	var p := (Vector2(x, z) - ContattoCasa.DA) / ContattoCasa.LATI * Vector2(ContattoCasa.PUNTI)
	return img.get_pixel(int(p.x), int(p.y)).r


func test_anche_i_pezzi_fatti_a_mano_hanno_l_ombra_di_contatto() -> void:
	var m := ModelloCasa.new(true)
	var img := ContattoCasa.disegna(m.radice).get_image()
	assert_gt(_ombra_a(img, 3.18, 2.42), 0.7, "l'orcio")
	assert_gt(_ombra_a(img, -2.2, 2.56), 0.7, "la pila sotto la finestra")
	assert_lt(_ombra_a(img, 0.0, 2.1), 0.1, "davanti alla porta il pavimento resta chiaro")
	m.radice.free()


func test_in_tavola_pane_e_olive_al_posto_dei_panini() -> void:
	const Pane := preload("res://casa/dettagli_pane.gd")
	for leggera: bool in [false, true]:
		var m := ModelloCasa.new(leggera)
		for nome: StringName in Pane.POSTI:
			var nodo := m.radice.find_child(nome, true, false) as Node3D
			assert_not_null(nodo, str(nome))
			var maglie := nodo.find_children("*", "MeshInstance3D", true, false)
			if nodo is MeshInstance3D:
				maglie.append(nodo)
			assert_eq(maglie.size(), 1, "un disegno solo: " + str(nome))
			var maglia := maglie[0] as MeshInstance3D
			var c := m._verso_radice(maglia) * maglia.mesh.get_aabb()
			var posto: Vector3 = Pane.POSTI[nome]
			assert_lt(Vector2(c.get_center().x - posto.x, c.get_center().z - posto.z).length(), 0.12, "sul tavolo al suo posto")
			assert_almost_eq(c.position.y, Pane.PIANO, 0.02, "posato sul piano")
		m.radice.free()


func test_montata_a_rate_la_casa_e_la_stessa() -> void:
	var casa: Casa = (load("res://casa/casa.tscn") as PackedScene).instantiate()
	casa.a_rate = true
	add_child_autofree(casa)
	assert_false(casa.pronta, "non tutto in un fotogramma")
	# ciò che gli altri reparti chiedono appena la casa è in scena
	assert_eq(casa.stanza_di(casa.ancora(&"sala").origin), StanzeCasa.SALA)
	assert_gt(casa.to_local(casa.punto(&"brace_cima")).length(), 0.1)
	casa.nascondi(&"SPIANATOIA", true)
	casa.fuoco(&"forno", 0.25)
	var fotogrammi := 0
	while not casa.pronta and fotogrammi < 90:
		await get_tree().process_frame
		fotogrammi += 1
	assert_true(casa.pronta)
	assert_between(fotogrammi, 25, 60, "passi brevi, uno per fotogramma")
	assert_eq(casa._fuoco.intensita[&"forno"], 0.25)
	assert_true(casa._modello.radice.visible)
	assert_eq(casa._dettagli.pezzi.size(), 6)
	for d in casa._modello.arredi.filter(func(d: Dictionary) -> bool: return d.gruppo == &"panini"):
		assert_false((d.nodo as Node3D).visible, "ciò che era stato tolto resta tolto")


## A casa non ancora montata chi entra la trova intera: sennò vedrebbe la nonna sul nero
func test_chi_entra_mentre_si_monta_trova_la_casa_intera() -> void:
	var casa: Casa = (load("res://casa/casa.tscn") as PackedScene).instantiate()
	casa.a_rate = true
	add_child_autofree(casa)
	var volte := [0]
	casa.montata.connect(func() -> void: volte[0] += 1)
	Eventi.dentro_fuori.emit(true)
	assert_true(casa.pronta)
	for i in 3:
		await get_tree().process_frame
	assert_eq(volte[0], 1, "montata una volta sola")
	Eventi.dentro_fuori.emit(false)


## Ciò che l'importazione prepara nel modello è quello che il gioco si aspetta: senza, lo rifà da sé (lento)
func test_guscio_e_muretti_sono_pronti_nel_modello() -> void:
	for suf: String in ["", "-leggera"]:
		var modello := (load("res://modelli/interni%s.glb" % suf) as PackedScene).instantiate() as Node3D
		var guscio := modello.find_child("casa", true, false) as MeshInstance3D
		var a := guscio.mesh.surface_get_arrays(0)
		var fatto: Dictionary = guscio.get_meta(&"guscio", {})
		var punti := (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		assert_eq(fatto.get("chiave", 0), StanzeCasa.chiave_guscio(punti, (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size()),
			"interni%s: si reimporta il modello" % suf)
		assert_eq(fatto, StanzeCasa.prepara_guscio(a[Mesh.ARRAY_VERTEX], a[Mesh.ARRAY_INDEX], guscio.transform), "interni%s" % suf)
		modello.free()
		var muri := (load("res://modelli/muri%s.glb" % suf) as PackedScene).instantiate()
		assert_eq((muri.get_meta(&"teste", []) as Array).size() > 26 * 5, true, "muri%s: le testate" % suf)
		muri.free()
