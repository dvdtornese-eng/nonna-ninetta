extends GutTest
## Le strade della nonna contro la bacinella del pozzo (MAC-12: ci camminava dentro). Si guarda lei intera, con i piedi
## veri: ogni coppia di luoghi che passa di lì, i cambi d'idea a metà strada, il lavoro al pozzo e il farsi da parte.

const Luoghi := preload("res://nonna/luoghi.gd")
const DT := 1.0 / 30.0
const SUOLA := 0.045  ## m: mezza suola attorno ai punti delle ossa del piede
## i nodi vicini al pozzo: una strada che non ne tocca nessuno passa a metri di distanza
const VICINI: Array[StringName] = [&"pozzo", &"piazza", &"verso_orto", &"sud_pozzo"]

var nonna: Nonna
var centro := Vector2.ZERO  ## della bacinella, nel mondo
var raggio := 0.0
var _peggio := 9.0  ## m fra il punto del piede più vicino (con la suola) e il bordo
var _dove := ""


func before_each() -> void:
	seed(7)
	Gioco.in_cucina = false
	nonna = (load("res://nonna/nonna.tscn") as PackedScene).instantiate()
	add_child(nonna)
	nonna.set_process(false)
	nonna.giro(false)
	# il tempo viene dalla data e con la pioggia la nonna fa altro (test_nonna_pioggia.gd): qui col sereno
	Ambiente.imposta(Ambiente.stagione, &"sereno", Ambiente.festa)
	var conca := nonna._oggetti.nodo("og_conca") as MeshInstance3D
	var scatola := conca.global_transform * conca.mesh.get_aabb()
	centro = Vector2(scatola.get_center().x, scatola.get_center().z)
	raggio = scatola.size.x / 2.0
	_peggio = 9.0
	_dove = ""


func after_each() -> void:
	nonna.free()


func _guarda_piedi(che: String) -> void:
	if nonna.dentro:
		return
	var sk: Skeleton3D = nonna._scheletro
	for lato: String in ["Left", "Right"]:
		for osso: String in ["Foot", "ToeBase", "Toe_End"]:
			var i := sk.find_bone("mixamorig_%s%s" % [lato, osso])
			if i < 0:
				continue
			var p := sk.global_transform * sk.get_bone_global_pose(i).origin
			var d := Vector2(p.x, p.z).distance_to(centro) - raggio - SUOLA
			if d < _peggio:
				_peggio = d
				_dove = che


func _finche_arriva(che: String, secondi: float = 60.0) -> void:
	for i in int(secondi / DT):
		nonna.passo_mondo(DT)
		_guarda_piedi(che)
		if i > 30 and not nonna.in_cammino and nonna._cammino.voluto.is_empty():
			break


func _passa_vicino(da: StringName, a: StringName) -> bool:
	if da in VICINI or a in VICINI:
		return true
	return Luoghi.percorso(da, a).any(func(n: StringName) -> bool: return n in VICINI)


func test_la_bacinella_e_dove_la_credono_i_luoghi() -> void:
	assert_almost_eq(centro.distance_to(Luoghi.BACINELLA), 0.0, 0.02)
	assert_almost_eq(raggio, Luoghi.BACINELLA_R, 0.02)


func test_tutti_i_percorsi_girano_attorno_alla_bacinella() -> void:
	var quanti := 0
	for da: StringName in Luoghi.stazioni():
		for a: StringName in Luoghi.stazioni():
			if da == a or not _passa_vicino(da, a):
				continue
			quanti += 1
			nonna.attivita()  # sennò dopo un po' di prova senza tocchi va a riposare e cambia meta da sola
			nonna.salta(da)
			nonna.vai_a(a)
			_finche_arriva("%s → %s" % [da, a])
			assert_eq(nonna.luogo, a, "%s → %s arriva" % [da, a])
	gut.p("    %d percorsi: il piede più vicino resta a %.1f cm dal bordo (%s)" % [quanti, _peggio * 100.0, _dove])
	assert_gt(_peggio, 0.0, "nessun piede nella bacinella: " + _dove)


func test_anche_cambiando_idea_a_meta_strada() -> void:
	var mete: Array[StringName] = [&"pozzo", &"orto", &"belvedere", &"sala"]
	for da: StringName in mete:
		for a: StringName in mete:
			for poi: StringName in mete:
				if da == a or poi == a:
					continue
				for dopo: float in [2.5]:
					nonna.salta(da)
					nonna.vai_a(a)
					for i in int(dopo / DT):
						nonna.passo_mondo(DT)
						_guarda_piedi("%s → %s" % [da, a])
					nonna.vai_a(poi)
					_finche_arriva("%s → %s, dopo %.1f s → %s" % [da, a, dopo, poi])
	gut.p("    cambi d'idea: al più vicino %.1f cm (%s)" % [_peggio * 100.0, _dove])
	assert_gt(_peggio, 0.0, "nessun piede nella bacinella: " + _dove)


func test_al_pozzo_lavorando_salutando_e_facendosi_da_parte() -> void:
	nonna.salta(&"pozzo", &"water")
	for i in int(nonna._anim.durata(&"Pozzo") / DT):
		nonna.passo_mondo(DT)
		_guarda_piedi("lavoro al pozzo")
	for volta in 6:
		nonna.salta(&"pozzo", &"water")
		nonna.saluta()
		_finche_arriva("saluto al pozzo", 6.0)
	for dove: Vector3 in [Vector3(-0.2, 0.9, 0.35), Vector3(0.2, 0.9, 0.35), Vector3(0.0, 0.9, 0.2)]:
		nonna.salta(&"pozzo", &"water")
		nonna.guarda_mani(Vector3(dove.x, Quote.altezza(dove.x, dove.z) + dove.y, dove.z))
		_finche_arriva("si fa da parte, mani in %s" % dove, 6.0)
		nonna.lascia_mani()
		_finche_arriva("torna al pozzo, mani in %s" % dove, 6.0)
	gut.p("    al pozzo: al più vicino %.1f cm (%s)" % [_peggio * 100.0, _dove])
	assert_gt(_peggio, 0.0, "nessun piede nella bacinella: " + _dove)
