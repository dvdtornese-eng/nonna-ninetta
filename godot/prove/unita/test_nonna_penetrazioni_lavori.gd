extends GutTest
## I gesti dei lavori (pozzo, orto, uliveto, dispensa, cantina, sala, belvedere) su tutto il tempo: avambracci, braccia,
## busto e testa non entrano negli oggetti né nei mobili; ciò che porta al viso non ci entra; in cantina non è più
## accovacciata; di notte o con la pioggia non si ripara dal sole; le sagne ci sono solo quando asciugano.

const Penetrazioni := preload("res://nonna/penetrazioni.gd")
const DT := 1.0 / 30.0
const LAVORI := [[&"pozzo", &"water"], [&"orto", &"pick"], [&"orto", &"sow"], [&"uliveto", &"pick"], [&"dispensa", &"touch"],
	[&"sala", &"plate"], [&"belvedere", &"wait"], [&"cantina", &"pour"], [&"cantina", &"wait"]]
const QUOTA_MAX := 0.03  ## del tempo: sotto è un istante di sfioro
## nella posa di riposo (metri dello scheletro, dalla testa): occhi, punta del naso, bocca, fronte, mento
const VISO := [Vector3(0, 0.127, 0.134), Vector3(0, 0.087, 0.149), Vector3(0, 0.047, 0.13), Vector3(0, 0.19, 0.115), Vector3(0, 0.0, 0.115)]

var casa: Node3D
var nonna: Nonna
var pen: Node
var _tempo_prima: Array


func before_all() -> void:
	seed(7)
	_tempo_prima = [Ambiente.stagione, Ambiente.tempo, Ambiente.festa, Ambiente.ora]
	Ambiente.imposta(&"estate", &"sereno", &"")
	Ambiente.imposta_ora(0.45)
	Gioco.in_cucina = false
	casa = (load("res://casa/casa.tscn") as PackedScene).instantiate()
	add_child(casa)
	nonna = (load("res://nonna/nonna.tscn") as PackedScene).instantiate()
	add_child(nonna)
	nonna.set_process(false)
	nonna.giro(false)
	pen = Penetrazioni.new()  # fuori dall'albero: serve solo il suo conto, non la sua scansione
	await wait_seconds(0.5)


func after_all() -> void:
	pen.free()
	nonna.free()
	casa.free()
	Ambiente.imposta(_tempo_prima[0], _tempo_prima[1], _tempo_prima[2])
	Ambiente.imposta_ora(_tempo_prima[3])


func test_braccia_busto_e_testa_fuori_da_oggetti_e_mobili() -> void:
	nonna.gesti.sagne = true
	for l: Array in LAVORI:
		var colpi: Dictionary = pen.conta(nonna, l[0], l[1], casa)
		var peggio := 0.0
		var dove := "niente"
		for chiave: String in colpi:
			if chiave.begins_with("mano"):
				continue  # la mano che stringe l'attrezzo lo tocca per forza
			if colpi[chiave][0] > peggio:
				peggio = colpi[chiave][0]
				dove = chiave.replace("|", " dentro ")
		gut.p("    %s/%s (%s): %d%% %s" % [l[0], l[1], nonna._anim.corrente(), roundi(peggio * 100.0), dove])
		assert_lte(peggio, QUOTA_MAX, "%s/%s: %s" % [l[0], l[1], dove])
	nonna.gesti.sagne = false


## la distanza più piccola, in metri, fra la maglia di un oggetto e i punti del viso, lungo tutto il gesto
func _dal_viso(luogo: StringName, atto: StringName, oggetto: String) -> float:
	nonna.attivita()
	nonna.salta(luogo, atto)
	for i in 30:
		nonna._process(DT)
	var sk: Skeleton3D = nonna._scheletro
	var testa := sk.find_bone("mixamorig_Head")
	var riposo := sk.get_bone_global_rest(testa)
	var scala := riposo.origin.y / 1.443  # lo scheletro può essere in centimetri
	var locali: Array[Vector3] = []
	for v: Vector3 in VISO:
		locali.append(riposo.affine_inverse() * (riposo.origin + v * scala))
	var n: MeshInstance3D = nonna._oggetti.nodo(oggetto)
	var facce := n.mesh.get_faces()
	var peggio := INF
	var quando := 0.0
	var durata: float = nonna._anim.durata(nonna._anim.corrente())
	for i in int(durata / DT):
		nonna.attivita()
		nonna._process(DT)
		if i % 4 or not n.is_visible_in_tree():
			continue
		var punti: Array[Vector3] = []
		for p: Vector3 in locali:
			punti.append(sk.global_transform * (sk.get_bone_global_pose(testa) * p))
		var mondo: PackedVector3Array = n.global_transform * facce
		for p: Vector3 in punti:
			for k in range(0, mondo.size(), 3):
				var d := p.distance_to(Geometry3D.get_closest_point_to_segment(p, mondo[k], mondo[k + 1]))
				d = minf(d, p.distance_to(Geometry3D.get_closest_point_to_segment(p, mondo[k + 1], mondo[k + 2])))
				if d < peggio:
					peggio = d
					quando = i * DT
	gut.p("    %s al viso: %.1f cm (%.1f s)" % [oggetto, peggio * 100.0, quando])
	return peggio


func test_ciò_che_porta_al_viso_non_ci_entra() -> void:
	assert_gt(_dal_viso(&"dispensa", &"touch", "og_barattolo"), 0.03, "il vaso si annusa da sotto il naso, non si infila in fronte")
	assert_gt(_dal_viso(&"cantina", &"pour", "og_brocca"), 0.012, "la brocca si ferma sotto il naso")
	assert_gt(_dal_viso(&"sala", &"plate", "og_bicchiere"), 0.05, "il bicchiere si guarda controluce, non si beve")


func test_in_cantina_spilla_china_e_non_accovacciata() -> void:
	nonna.salta(&"cantina", &"pour")
	var sk: Skeleton3D = nonna._scheletro
	var testa := sk.find_bone("mixamorig_Head")
	nonna.forza_clip(&"Cantina", 0.0)
	var in_piedi := (sk.global_transform * sk.get_bone_global_pose(testa).origin).y
	var bassa := INF
	for i in 36:  # da 3 a 6,6 s: la brocca si riempie
		nonna.forza_clip(&"Cantina", 3.0 + i * 0.1)
		bassa = minf(bassa, (sk.global_transform * sk.get_bone_global_pose(testa).origin).y)
	nonna.forza_clip(&"")
	gut.p("    testa: in piedi %.2f m, mentre spilla %.2f m" % [in_piedi, bassa])
	assert_gt(in_piedi - bassa, 0.15, "si china")
	assert_lt(in_piedi - bassa, 0.55, "ma non si raggomitola dietro la botte")


func test_senza_sole_al_belvedere_non_si_ripara_gli_occhi() -> void:
	nonna.salta(&"belvedere", &"wait")
	assert_eq(nonna.gesti.qui(), &"Belvedere", "col sole")
	Ambiente.imposta(&"estate", &"pioggia", &"")
	assert_eq(nonna.gesti.qui(), &"Sera", "con la pioggia")
	Ambiente.imposta(&"estate", &"sereno", &"")
	Ambiente.imposta_ora(0.93)
	assert_eq(nonna.gesti.qui(), &"Sera", "di notte")
	Ambiente.imposta_ora(0.45)


func test_le_sagne_stese_solo_quando_asciugano() -> void:
	nonna.salta(&"cantina", &"wait")
	assert_eq(nonna.gesti.qui(), &"", "un'attesa qualsiasi: aspetta e basta")
	nonna._su_passo_ricetta("orecchiette", 3, {"luogo": "cantina", "azione": "wait", "testo": "Lasciale asciugare per tutta la notte."})
	nonna.salta(&"cantina", &"wait")
	assert_eq(nonna.gesti.qui(), &"Asciuga")
	for i in 60:
		nonna._process(DT)
	var sagne: MeshInstance3D = nonna._oggetti.nodo("og_sagne")
	assert_true(sagne.is_visible_in_tree(), "le sagne sono sul telo")
	assert_gt(sagne.global_transform.basis.get_scale().x, 0.5)
	nonna.gesti.sagne = false
