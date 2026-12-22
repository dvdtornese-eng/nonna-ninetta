extends GutTest
## Il movimento della nonna senza schermo: i piedi a terra (punta e tallone) lungo i percorsi peggiori, i salti di posa
## quando cambia clip, il voltarsi senza scatti. I numeri sono quelli dello standard
## (ARCHITETTURA.md §4): un piede appoggiato non striscia più di 3 cm.

const Luoghi := preload("res://nonna/luoghi.gd")
const DT := 1.0 / 60.0
const SCIVOLO := 0.03  ## m
const APPOGGIATO := 0.015  ## m sopra l'altezza di riposo: sotto, il punto tocca terra
## i tratti che scivolavano di più (fino a 32 cm) quando i piedi tornavano al posto strisciando
const TRATTI := [
	[&"forno", &"tavola"], [&"tagliere", &"orto"], [&"belvedere", &"orto"], [&"cantina", &"forno"],
	[&"tagliere", &"belvedere"], [&"tavola", &"sala"], [&"dispensa", &"tagliere"], [&"belvedere", &"pozzo"],
]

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


func _osso(nome: String) -> Transform3D:
	var sk: Skeleton3D = nonna._scheletro
	return sk.global_transform * sk.get_bone_global_pose(sk.find_bone("mixamorig_" + nome))


## punta e tallone dei due piedi; il tallone è un punto solidale al piede, sotto e un poco dietro la caviglia
func _suole() -> Array[Vector3]:
	var sk: Skeleton3D = nonna._scheletro
	var out: Array[Vector3] = []
	for lato: String in ["Left", "Right"]:
		var riposo := sk.get_bone_global_rest(sk.find_bone("mixamorig_%sFoot" % lato))
		var punta := sk.get_bone_global_rest(sk.find_bone("mixamorig_%sToeBase" % lato))
		var tacco := riposo.affine_inverse() * Vector3(riposo.origin.x, punta.origin.y, riposo.origin.z - 0.03)
		out.append(_osso(lato + "ToeBase").origin)
		out.append(_osso(lato + "Foot") * tacco)
	return out


## guarda la nonna per «quanti» fotogrammi al massimo; rende [scivolo (m), salto di mani e piedi (m), giro in un
## fotogramma (rad)]. «finito» ferma prima.
func _misura(quanti: int, finito: Callable = func() -> bool: return false) -> Array[float]:
	var appoggi: Array = [null, null, null, null]
	var prima: Array[Vector3] = []
	var peggio: Array[float] = [0.0, 0.0, 0.0]
	var dentro := nonna.dentro
	var verso := nonna.rotation.y
	var alto: float = nonna._piedi._gambe[0].riposo_punta + APPOGGIATO
	for n in quanti:
		nonna.passo_mondo(DT)
		if nonna.dentro != dentro:  # la porta: il mondo cambia dietro il velo
			dentro = nonna.dentro
			appoggi = [null, null, null, null]
			prima = []
			verso = nonna.rotation.y
		var ora: Array[Vector3] = []
		for o: String in ["LeftHand", "RightHand", "LeftFoot", "RightFoot"]:
			ora.append(_osso(o).origin - nonna.position)  # senza il cammino: conta solo la posa
		for i in prima.size():
			peggio[1] = maxf(peggio[1], ora[i].distance_to(prima[i]))
		prima = ora
		peggio[2] = maxf(peggio[2], absf(angle_difference(verso, nonna.rotation.y)))
		verso = nonna.rotation.y
		var suole := _suole()
		for i in 4:
			var p := suole[i]
			var suolo := nonna.position.y if nonna.dentro else Quote.altezza(p.x, p.z)
			if p.y - suolo < alto:
				if appoggi[i] == null:
					appoggi[i] = p
				peggio[0] = maxf(peggio[0], Vector2(p.x - appoggi[i].x, p.z - appoggi[i].z).length())
			else:
				appoggi[i] = null
		if finito.call():
			break
	return peggio


func _aspetta(secondi: float) -> void:
	for i in int(secondi / DT):
		nonna.passo_mondo(DT)


func _arrivata() -> bool:
	return not nonna.in_cammino and nonna._cammino.voluto.is_empty()


func test_piedi_fermi_dal_gesto_di_partenza_a_quello_di_arrivo() -> void:
	for t: Array in TRATTI:
		nonna.salta(t[0], Luoghi.ATTO_GIRO[t[0]])
		_aspetta(1.5)
		nonna.vai_a(t[1], Luoghi.ATTO_GIRO[t[1]])
		var strada := _misura(60 * 100, _arrivata)
		assert_true(_arrivata(), "%s → %s arriva" % t)
		var poi := _misura(150)  # la fusione col gesto e i passetti per assestarsi
		var scivolo := maxf(strada[0], poi[0])
		gut.p("    %s → %s: scivolo %.1f cm, giro %.1f°" % [t[0], t[1], scivolo * 100.0, rad_to_deg(maxf(strada[2], poi[2]))])
		assert_lte(scivolo, SCIVOLO + 0.001, "%s → %s: i piedi non scivolano" % t)
		assert_lte(rad_to_deg(maxf(strada[2], poi[2])), 4.0, "%s → %s: si volta senza scatti" % t)
		assert_false(nonna._piedi.passetto(), "ferma, non resta con un piede alzato")


func test_salutando_e_guardando_le_mani_i_piedi_restano() -> void:
	for c: Array in [[&"pozzo", 6.0], [&"uliveto", 1.0], [&"belvedere", 1.0], [&"orto", 0.3]]:
		nonna.salta(c[0], Luoghi.ATTO_GIRO[c[0]])
		_aspetta(c[1])
		nonna.saluta()
		var m := _misura(60 * 8)
		assert_lte(m[0], SCIVOLO, "saluto a %s: i piedi non scivolano" % c[0])
	for k: StringName in [&"tavola", &"focolare"]:
		nonna.salta(k, Luoghi.ATTO_GIRO[k])
		_aspetta(1.0)
		nonna.guarda_mani(nonna.position + Vector3(0, 0.95, -0.45))
		var lato := _misura(60 * 5)
		nonna.lascia_mani()
		var torna := _misura(60 * 6)
		assert_lte(maxf(lato[0], torna[0]), SCIVOLO, "%s: si fa di lato muovendo i piedi" % k)


func test_cambiando_idea_per_strada_i_piedi_non_scivolano() -> void:
	for c: Array in [[&"belvedere", &"pozzo", &"uliveto", 0.8], [&"pozzo", &"orto", &"belvedere", 2.5]]:
		nonna.salta(c[0], &"wait")
		_aspetta(0.5)
		nonna.vai_a(c[1], &"wait")
		var prima := _misura(int(float(c[3]) / DT))
		nonna.vai_a(c[2], &"wait")
		var poi := _misura(60 * 40, _arrivata)
		assert_lte(maxf(prima[0], poi[0]), SCIVOLO, "%s → %s → %s" % [c[0], c[1], c[2]])


func test_arrivando_le_mani_non_saltano() -> void:
	# prima il corpo si voltava di colpo all'arrivo e la mano saltava di 18 cm in un fotogramma
	for t: Array in [[&"cantina", &"forno"], [&"focolare", &"dispensa"]]:
		nonna.salta(t[0], Luoghi.ATTO_GIRO[t[0]])
		_aspetta(1.5)
		nonna.vai_a(t[1], Luoghi.ATTO_GIRO[t[1]])
		var m := _misura(60 * 100, _arrivata)
		var poi := _misura(120)
		gut.p("    %s → %s: salto %.0f mm" % [t[0], t[1], maxf(m[1], poi[1]) * 1000.0])
		assert_lte(maxf(m[1], poi[1]), 0.055, "%s → %s: nessuno scatto (il braccio che dondola fa 4 cm)" % t)
