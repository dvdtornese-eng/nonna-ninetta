extends GutTest
## Scelto un luogo risponde subito (IP-N5: aspettava anche 3 s): entro mezzo secondo parte, si volta o, se ha qualcosa
## in mano, comincia a posarlo; da qualunque istante di ogni lavoro, senza scatti delle mani. E non taglia mai a mani vuote.

const Luoghi := preload("res://nonna/luoghi.gd")
const DT := 1.0 / 60.0
const AVANTI_DT := 0.1  ## s: per arrivare all'istante da provare senza misurare, a passi lunghi
const SUBITO_S := 0.5
const VIA_S := 2.2  ## con qualcosa in mano, il più che ci mette a posarlo e a voltarsi (la tirata del pozzo)
const SALTO_M := 0.06  ## spostamento di una mano in un fotogramma (o quanto fa la clip da sola, se è di più)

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


func _mani() -> Array[Vector3]:
	var sk: Skeleton3D = nonna._scheletro
	var out: Array[Vector3] = []
	for n: String in ["mixamorig_LeftHand", "mixamorig_RightHand"]:
		out.append(sk.global_transform * sk.get_bone_global_pose(sk.find_bone(n)).origin - nonna.position)
	return out


## il passo più lungo di una mano mentre la clip va da sé, senza che nessuno la chiami
func _da_sola(luogo: StringName, clip: StringName) -> float:
	nonna.salta(luogo)
	var prima := _mani()
	var peggio := 0.0
	for i in int(nonna._anim.durata(clip) / DT):
		nonna.passo_mondo(DT)
		var ora := _mani()
		for k in 2:
			peggio = maxf(peggio, ora[k].distance_to(prima[k]))
		prima = ora
	return peggio


func test_da_ogni_lavoro_risponde_entro_mezzo_secondo() -> void:
	var lenta := 0.0
	var via_vuote := 0.0  ## s per lasciare il posto, a mani vuote
	var via_piene := 0.0  ## e con qualcosa da posare
	var salto := -1.0  ## m oltre il lecito
	var dove := ""
	for luogo: StringName in Luoghi.GESTO:
		var clip: StringName = Luoghi.GESTO[luogo][0]
		var meta: StringName = &"cantina" if luogo == &"sala" else &"sala"
		var lecito := maxf(SALTO_M, _da_sola(luogo, clip) * 1.05)
		var t := 1.0
		while t < nonna._anim.durata(clip) - 0.5:
			nonna.salta(luogo)
			for i in int((t - 0.2) / AVANTI_DT):
				nonna.passo_mondo(AVANTI_DT)
			for i in int(0.2 / DT):
				nonna.passo_mondo(DT)
			var piene: bool = nonna.gesti.in_mano()
			nonna.vai_a(meta)
			var prima := _mani()
			var passato := 0.0
			var risposta := 9.0
			var via := 9.0
			for i in int(2.4 / DT):
				nonna.passo_mondo(DT)
				passato += DT
				var andata: bool = nonna.in_cammino or nonna.clip_corrente() != clip
				# posare si vede: la clip si porta svelta (avanti o indietro) verso il punto in cui le mani lasciano
				if risposta > 8.0 and (andata or (piene and absf(float(nonna.voce_clip().vel) - 1.0) > 0.5)):
					risposta = passato
				if via > 8.0 and andata:
					via = passato
				var ora := _mani()
				for k in 2:
					var s := ora[k].distance_to(prima[k])
					if s - lecito > salto:
						salto = s - lecito
						dove = "%s a %.1f s: %.0f mm, la clip da sola %.0f" % [clip, t, s * 1000.0, lecito * 1000.0]
				prima = ora
			lenta = maxf(lenta, risposta)
			if piene:
				via_piene = maxf(via_piene, via)
			else:
				via_vuote = maxf(via_vuote, via)
			t += 2.1  # otto-sei istanti per lavoro: l'inizio, il mezzo e la fine
	gut.p("    risposta più lenta %.2f s; via in %.2f s a mani vuote, %.2f posando; %s" % [lenta, via_vuote, via_piene, dove])
	assert_lte(lenta, SUBITO_S, "parte, si volta o comincia a posare entro mezzo secondo")
	assert_lte(via_vuote, SUBITO_S, "a mani vuote parte o si volta entro mezzo secondo")
	assert_lte(via_piene, VIA_S, "con qualcosa in mano lo posa e va")
	assert_lte(salto, 0.0, "senza scatti: " + dove)


## Il saluto a tutto corpo invece finisce (tagliarlo farebbe uno scatto): poi va
func test_il_saluto_intero_non_si_taglia() -> void:
	nonna.salta(&"belvedere")
	nonna._saluto.comincia(nonna._anim, nonna._cammino.piano, &"SalutoT", {})
	nonna.passo_mondo(DT)
	nonna.vai_a(&"pozzo")
	for i in int(1.0 / DT):
		nonna.passo_mondo(DT)
	assert_eq(nonna.luogo, &"belvedere", "sta ancora salutando")
	for i in int(6.0 / DT):
		nonna.passo_mondo(DT)
	assert_eq(nonna.luogo, &"pozzo")


## MAC-27: col movimento ridotto compariva alla tavola e tagliava senza coltello
func test_a_tagliare_compare_al_tagliere() -> void:
	nonna.salta(&"tavola", &"cut")
	assert_eq(nonna.luogo, &"tagliere")
	for i in int(3.0 / DT):
		nonna.passo_mondo(DT)
	assert_eq(nonna.clip_corrente(), &"Taglia", "col coltello")


## IP-N3: al pozzo una sola acqua (quella degli effetti); senza effetti resta il filo del modello, sottile
func test_al_pozzo_un_acqua_sola() -> void:
	var getto := nonna._oggetti.nodo("og_getto") as MeshInstance3D
	var scatola := getto.mesh.get_aabb()
	assert_lt(maxf(scatola.size.x, scatola.size.z), 0.025, "un filo, non una stecca")
	nonna.salta(&"pozzo")
	for i in int(14.0 / DT):
		nonna.passo_mondo(DT)
	assert_true(getto.visible, "senza effetti si vede il getto del modello")
	var fx: Node = (load("res://effetti/effetti.tscn") as PackedScene).instantiate()
	add_child_autofree(fx)
	fx.set_process(false)
	nonna.passo_mondo(DT)
	assert_false(getto.visible, "con gli effetti c'è solo la loro")
