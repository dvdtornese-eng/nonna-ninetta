extends GutTest
## I gesti dei luoghi senza scatti e senza cose per aria: le braccia non si rivoltano per un fotogramma (il torso
## dell'avambraccio passava da +180° a −180°), e mandata via a metà posa ciò che ha in mano prima di andare.

const Luoghi := preload("res://nonna/luoghi.gd")
const DT := 1.0 / 60.0
const OSSA: Array[String] = ["LeftArm", "LeftForeArm", "LeftHand", "RightArm", "RightForeArm", "RightHand"]
const GIRO_OSSO_MAX := 1600.0  ## °/s: il gesto più svelto ne fa 1100; una rivoltata ne faceva 5000
const VOLA_M := 0.1  ## quanto può muoversi ancora un oggetto dopo che lei l'ha lasciato
const PRIMO_PASSO_S := 2.5

var nonna: Nonna


func before_each() -> void:
	seed(7)
	Gioco.in_cucina = false
	nonna = (load("res://nonna/nonna.tscn") as PackedScene).instantiate()
	add_child(nonna)
	nonna.set_process(false)
	nonna.giro(false)


func after_each() -> void:
	nonna.free()


func _clip_dei_luoghi() -> Array[StringName]:
	var out: Array[StringName] = []
	for g: Array in Luoghi.GESTO.values() + Luoghi.GESTO_ALTRO.values():
		out.append(g[0])
	for atti: Dictionary in Luoghi.GESTO_ATTO.values():
		for c: StringName in atti.values():
			if not out.has(c):
				out.append(c)
	return out


func test_le_braccia_non_si_rivoltano() -> void:
	var sk: Skeleton3D = nonna._scheletro
	var peggio := 0.0
	var dove := ""
	for clip: StringName in _clip_dei_luoghi():
		var prima := {}
		var dur: float = nonna._anim.durata(clip)
		var t := 0.0
		while t < dur:
			nonna.forza_clip(clip, t)
			for o: String in OSSA:
				var q := sk.get_bone_global_pose(sk.find_bone("mixamorig_" + o)).basis.get_rotation_quaternion()
				if prima.has(o):
					var v := rad_to_deg((prima[o] as Quaternion).angle_to(q)) / DT
					if v > peggio:
						peggio = v
						dove = "%s %s a %.2f s" % [clip, o, t]
				prima[o] = q
			t += DT
	nonna.forza_clip(&"")
	gut.p("    il giro più svelto di un osso del braccio: %.0f °/s (%s)" % [peggio, dove])
	assert_lte(peggio, GIRO_OSSO_MAX, dove)


func test_mandata_via_a_meta_niente_vola() -> void:
	var peggio := 0.0
	var dove := ""
	for luogo: StringName in Luoghi.GESTO:
		var clip: StringName = Luoghi.GESTO[luogo][0]
		var meta: StringName = &"cantina" if luogo == &"sala" else &"sala"
		var t := 1.0
		while t < nonna._anim.durata(clip) - 0.5:
			nonna.salta(luogo)
			for i in int(t / 0.1):
				nonna.passo_mondo(0.1)
			nonna.vai_a(meta)
			for i in int(2.4 / DT):  # finché posa; poi lascia il gesto
				nonna.passo_mondo(DT)
				if nonna.in_cammino or nonna.clip_corrente() != clip:
					break
			var da := {}
			for o: Node3D in nonna._oggetti._figli.get(luogo, []):
				# il portello del forno no: per scelta va a terra da sé quando lei non ci lavora (oggetti.riponi);
				# la fune neanche: segue le mani e torna tesa al gancio (fune.gd)
				if o.is_visible_in_tree() and o.name != &"og_chiusino" and not String(o.name).begins_with("og_corda"):
					da[o] = o.global_position
			for i in int(1.0 / DT):
				nonna.passo_mondo(DT)
				for o: Node3D in da:
					if o.is_visible_in_tree() and o.global_position.distance_to(da[o]) > peggio:
						peggio = o.global_position.distance_to(da[o])
						dove = "%s lasciato a %.1f s: %s" % [clip, t, o.name]
			t += 1.3
	gut.p("    l'oggetto che si muove di più da solo: %.0f cm (%s)" % [peggio * 100.0, dove])
	assert_lte(peggio, VOLA_M, dove)


## scelto un luogo, a mani vuote: quanto ci mette a essersi spostata di 30 cm (col mezzo giro erano 2,8 s)
func test_il_primo_passo_non_si_fa_aspettare() -> void:
	var peggio := 0.0
	var dove := ""
	for luogo: StringName in Luoghi.GESTO:
		for meta: StringName in [&"pozzo", &"sala", &"orto"]:
			if meta == luogo:
				continue
			nonna.salta(luogo)
			nonna.passo_mondo(DT)
			var parto := nonna.position
			nonna.vai_a(meta)
			var passato := 0.0
			while passato < 6.0 and Vector2(nonna.position.x - parto.x, nonna.position.z - parto.z).length() < 0.3:
				nonna.passo_mondo(DT)
				passato += DT
			if passato > peggio:
				peggio = passato
				dove = "%s → %s" % [luogo, meta]
	gut.p("    30 cm dopo %.2f s al più (%s)" % [peggio, dove])
	assert_lte(peggio, PRIMO_PASSO_S, dove)


## il cesto dell'orto nessuna clip lo muove: deve restare com'era anche dopo molte visite (prendeva a girare da solo,
## sommando a ogni fotogramma il granello di uno scarto nullo)
func test_il_cesto_non_gira_da_solo() -> void:
	var cesto := nonna._oggetti.nodo("og_cesto")
	var prima := cesto.quaternion
	for visita in 8:
		nonna.salta(&"orto")
		for i in 114:
			nonna.passo_mondo(0.1)
		nonna.vai_a(&"sala")
		for i in int(3.0 / DT):
			nonna.passo_mondo(DT)
	var girato := rad_to_deg(prima.angle_to(cesto.quaternion))
	gut.p("    il cesto dell'orto dopo otto visite: girato di %.3f°" % girato)
	assert_lte(girato, 0.5)
