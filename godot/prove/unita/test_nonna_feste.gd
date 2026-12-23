extends GutTest
## Le due chiamate della cucina: «festeggia» a ricetta finita (batte le mani, poi porta il piatto) e «sprona»
## sull'aiuto (ci mette lena o alza il pugno). Si misura che il gesto si veda davvero: le mani che si toccano.

const DT := 1.0 / 60.0

var nonna: Nonna
var sk: Skeleton3D


func before_each() -> void:
	Gioco.in_cucina = false
	nonna = (load("res://nonna/nonna.tscn") as PackedScene).instantiate()
	add_child(nonna)
	nonna.set_process(false)
	nonna.giro(false)
	sk = nonna.scheletro()


func after_each() -> void:
	nonna.free()


func _osso(nome: String) -> Vector3:
	return sk.global_transform * sk.get_bone_global_pose(sk.find_bone("mixamorig_" + nome)).origin


## per «secondi»: quante volte le mani si battono e il punto più alto della destra rispetto alla testa
func _guarda(secondi: float) -> Dictionary:
	var out := {"battute": 0, "alta": -9.0, "vicine": 9.0}
	var unite := false
	for i in int(secondi / DT):
		nonna.passo_mondo(DT)
		var d := _osso("LeftHand").distance_to(_osso("RightHand"))
		out.vicine = minf(out.vicine, d)
		out.alta = maxf(out.alta, _osso("RightHand").y - _osso("Head").y)
		if d < 0.13 and not unite:
			out.battute += 1
		unite = d < (0.17 if unite else 0.13)
	return out


func test_festeggia_batte_le_mani_e_le_alza() -> void:
	nonna.salta(&"belvedere", &"wait")
	_guarda(0.5)
	nonna.festeggia()
	var m := _guarda(3.4)
	gut.p("festa: %s" % m)
	assert_gte(m.battute, 3, "batte le mani")
	assert_gt(m.alta, -0.05, "poi le alza, contenta")
	assert_ne(nonna.pagina_corrente(), "", "dice qualcosa")
	assert_false(nonna._saluto.attivo(), "e finisce")


func test_festeggia_non_toglie_la_frase_della_ricetta_e_porta_il_piatto() -> void:
	nonna.salta(&"tavola", &"knead")
	nonna.servi(&"sala")
	nonna.di("La frase della ricetta.")
	nonna.festeggia()
	assert_eq(nonna.pagina_corrente(), "La frase della ricetta.")
	assert_eq(nonna._piatto.fase, &"", "il piatto aspetta: ha le mani per festeggiare")
	_guarda(4.0)
	assert_true(nonna._piatto.fase in [&"porta", &"serve", &"servito"], "poi lo porta (%s)" % nonna._piatto.fase)
	_guarda(40.0)
	assert_eq(nonna._piatto.fase, &"servito", "e lo serve in sala")


func test_festeggia_prima_di_servire() -> void:
	nonna.salta(&"tavola", &"knead")
	nonna.festeggia()
	nonna.servi(&"sala")
	assert_eq(nonna._piatto.fase, &"", "anche chiamata prima, il piatto aspetta")
	_guarda(45.0)
	assert_eq(nonna._piatto.fase, &"servito")


func test_sprona_al_lavoro_ci_mette_lena() -> void:
	nonna.salta(&"tavola", &"knead")
	_guarda(1.0)
	var t: float = nonna.voce_clip().t
	_guarda(1.0)
	var normale: float = nonna.voce_clip().t - t
	nonna.sprona()
	t = nonna.voce_clip().t
	_guarda(1.0)
	assert_eq(nonna.clip_corrente(), &"Tavola", "non smette di lavorare")
	assert_gt(nonna.voce_clip().t - t, normale * 1.5, "va più svelta")
	_guarda(2.0)
	assert_almost_eq(float(nonna.voce_clip().vel), 1.0, 0.01, "poi torna al suo passo")


func test_sprona_da_libera_alza_il_pugno() -> void:
	nonna.salta(&"belvedere", &"touch")
	_guarda(0.5)
	var prima := _osso("RightHand").y - nonna.position.y
	nonna.sprona()
	assert_eq(nonna._saluto.in_corso.get("nome", &""), &"Forza")
	var alta := 0.0
	for i in 90:
		nonna.passo_mondo(DT)
		alta = maxf(alta, _osso("RightHand").y - nonna.position.y)
	assert_gt(alta, prima + 0.2, "il pugno va su")


func test_passo_riuscito_batte_le_mani_appena_ricompare() -> void:
	nonna.salta(&"tavola", &"wait")
	nonna.visible = false  # mentre chi gioca fa il gesto con le mani
	nonna.di("Brava.", {"perche": "gesto compiuto"})
	assert_eq(_guarda(2.2).battute, 0, "nascosta non fa niente")
	nonna.visible = true
	var m := _guarda(3.4)
	gut.p("applauso: %s" % m)
	assert_gte(m.battute, 3, "batte le mani")
	assert_eq(_guarda(4.0).battute, 0, "una volta sola")
