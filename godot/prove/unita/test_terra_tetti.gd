extends GutTest
## La terra sta nei tetti: pochi pezzi (ogni superficie è una chiamata di disegno), terreno e pozzo semplificati
## all'importazione, e ciò che guarda il mare non si disegna da terra.

var terra: Node3D
var camera: Camera3D


func before_all() -> void:
	terra = (load("res://mondo/terra/terra.tscn") as PackedScene).instantiate()
	add_child(terra)
	camera = Camera3D.new()
	add_child(camera)
	camera.make_current()


func after_all() -> void:
	camera.free()
	terra.free()


func _triangoli(mesh: Mesh) -> int:
	var n := 0
	for s in mesh.get_surface_count():
		var dati := mesh.surface_get_arrays(s)
		var indici: Variant = dati[Mesh.ARRAY_INDEX]
		@warning_ignore("integer_division")
		n += (indici.size() if indici != null and indici.size() > 0 else dati[Mesh.ARRAY_VERTEX].size()) / 3
	return n


func test_pochi_pezzi() -> void:
	var superfici := 0
	var ombre := 0
	for g: GeometryInstance3D in terra.find_children("*", "GeometryInstance3D", true, false):
		if g.is_queued_for_deletion() or str(g.name).begins_with("Coperture"):
			continue  # le pietre di copertura si vedono solo da vicino (visibility_range)
		var mesh: Mesh = (g as MeshInstance3D).mesh if g is MeshInstance3D else (g as MultiMeshInstance3D).multimesh.mesh
		if g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			superfici += mesh.get_surface_count()
		if g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			ombre += mesh.get_surface_count()
	gut.p("terra: %d superfici, %d nelle ombre" % [superfici, ombre])
	assert_lt(superfici, 42, "pezzi della terra (erano più di cento)")
	assert_lt(ombre, 16, "pezzi che entrano nella passata delle ombre")


func test_terreno_e_pozzo_semplificati_all_importazione() -> void:
	for coppia: Array in [["terreno", 11500], ["terreno-leggera", 7500], ["pozzo", 4200]]:
		var scena := (load("res://modelli/%s.glb" % coppia[0]) as PackedScene).instantiate()
		var n := 0
		for m: MeshInstance3D in scena.find_children("*", "MeshInstance3D", true, false):
			n += _triangoli(m.mesh)
		scena.free()
		assert_between(n, 2000, coppia[1], "%s: l'importazione passa da mondo/terra/banco_importa.gd" % coppia[0])


## Da terra la parete e i massi al piede li copre il ciglio; dal mare e dal ciglio si vedono
func test_la_scogliera_si_disegna_solo_quando_si_vede() -> void:
	var parete := terra.get_node("Scogliera_0") as Node3D
	var lontana := terra.get_node("CostaLontana") as Node3D
	for caso: Array in [
			[Vector3(-9.0, 4.2, -1.0), Vector3(8.0, 2.2, -0.9), false, "dal pozzo, all'arrivo"],
			[Vector3(24.0, 20.0, 30.7), Vector3(0.0, 1.6, 0.7), false, "in discesa, di spalle al mare"],
			[Vector3(8.2, 1.9, 30.6), Vector3(5.0, 1.5, 31.5), true, "dal belvedere"],
			[Vector3(5.0, 3.0, 60.0), Vector3(5.0, 0.0, 30.0), true, "dal mare"]]:
		camera.look_at_from_position(caso[0], caso[1])
		terra.call(&"_dal_mare")
		assert_eq(parete.visible, caso[2], "parete %s" % caso[3])
		assert_eq(lontana.visible, caso[2], "costa lontana %s" % caso[3])


func test_le_ombre_della_raccolta_seguono_la_stagione() -> void:
	var prima: Array[StringName] = [Ambiente.stagione, Ambiente.tempo, Ambiente.festa]
	var mm := (terra.get_node("Arredi/Ombre") as MultiMeshInstance3D).multimesh
	Ambiente.imposta(&"estate", &"sereno", &"")
	var estate := mm.visible_instance_count
	Ambiente.imposta(&"autunno", &"sereno", &"")
	assert_eq(mm.visible_instance_count, -1, "in autunno ci sono tutte")
	assert_between(estate, 40, mm.instance_count - 1, "d'estate mancano quelle della raccolta")
	Ambiente.imposta(prima[0], prima[1], prima[2])


func test_la_striscia_di_costa_lontana_si_vede_da_terra() -> void:
	var campagna := (terra.get_node("Campagna") as MeshInstance3D).mesh
	var oltre := 0
	for v: Vector3 in campagna.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		if v.z > Quote.COSTA_Z + 0.5:
			oltre += 1
	assert_gt(oltre, 30, "dove la costa sporge oltre la campagna il piano arriva fino al ciglio")


## Di sera le finestre basse buttano un chiarore caldo a terra (nessuna luce vera in più)
func test_le_finestre_accese_rischiarano_il_suolo() -> void:
	var suolo: Array = (terra.get(&"_materiali") as Array).filter(
		func(m: ShaderMaterial) -> bool: return m.shader.resource_path.contains("suolo"))
	assert_eq(suolo.size(), 1, "un solo materiale del suolo")
	var m := suolo[0] as ShaderMaterial
	var n: int = m.get_shader_parameter(&"chiarori_n")
	assert_between(n, 5, 12, "davanti alle finestre basse")
	for v: Vector4 in (m.get_shader_parameter(&"chiarori") as PackedVector4Array).slice(0, n):
		assert_between(v.w, 0.1, 1.0, "finestra accesa")
		assert_between(v.z, 1.0, 4.0, "un chiarore raccolto, in metri")


## MAC-07: ogni muro (13, in muri.py) finisce con due testate di pietre vere, non col taglio piatto da tronco segato.
## Testate e muri storti arrivano già pronti dall'importazione (banco_importa.gd).
func test_le_testate_dei_muretti_hanno_le_pietre() -> void:
	var muretti := preload("res://mondo/terra/muretti.gd")
	for suf: String in ["", "-leggera"]:
		var scena := (load("res://modelli/muri%s.glb" % suf) as PackedScene).instantiate()
		assert_eq(int(scena.get_meta(&"testate", 0)), 26, "testate trovate in muri%s" % suf)
		var pietre: Array[Transform3D] = []
		pietre.assign(scena.get_meta(&"teste", []))
		assert_between(pietre.size(), 26 * 5, 26 * 14, "pietre delle testate in muri%s" % suf)
		scena.free()
		if suf == "-leggera":
			# senza sassi di copertura: le pietre entrano nella maglia del muro, una chiamata come prima
			scena = (load("res://modelli/muri%s.glb" % suf) as PackedScene).instantiate()
			var muro := (scena.find_child("muri", true, false) as MeshInstance3D).mesh
			var con: ArrayMesh = muretti.con_pietre(muro, pietre)
			assert_eq(con.get_surface_count(), 1)
			assert_eq(_triangoli(con), _triangoli(muro) + pietre.size() * 20, "venti triangoli a pietra")
			scena.free()
