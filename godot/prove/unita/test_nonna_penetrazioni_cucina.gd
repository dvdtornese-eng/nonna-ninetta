extends GutTest
## I gesti di cucina (tavola, focolare, forno, tagliere) con la casa vera: avambracci, braccia, busto e testa non
## devono entrare in mobili, pentole, pasta, brocche (le mani toccano per forza ciò che usano: non si contano).
## Al focolare in più: viso di profilo per la camera del luogo (dava la schiena) e testa lontana dalle fiamme.
## Le misure sono quelle di nonna/penetrazioni.gd, con le maglie cercate in fretta (TriangleMesh).

const Luoghi := preload("res://nonna/luoghi.gd")
const Veduta := preload("res://camera/veduta.gd")
const DT := 1.0 / 30.0
const OGNI := 5
## parte → [osso da, osso a, raggio]
const PARTI := {
	"avambraccio S": ["LeftForeArm", "LeftHand", 0.028], "avambraccio D": ["RightForeArm", "RightHand", 0.028],
	"braccio S": ["LeftArm", "LeftForeArm", 0.035], "braccio D": ["RightArm", "RightForeArm", 0.035],
	"busto": ["Spine1", "Neck", 0.08], "testa": ["Neck", "HeadTop_End", 0.06],
}
const LAVORI: Array = [
	[&"tavola", &"knead"], [&"tavola", &"roll"], [&"tavola", &"shape"], [&"tavola", &"sprinkle"], [&"tavola", &"stir"],
	[&"focolare", &"stir"], [&"focolare", &"fry"], [&"focolare", &"taste"], [&"focolare", &"pour"], [&"focolare", &"wood"],
	[&"forno", &"oven"], [&"tagliere", &"cut"],
]
## quota dei campioni in cui si può sfiorare qualcosa (un punto di passaggio di un fotogramma o due)
const TETTO := 0.04
const POLSO := 0.04  ## m di avambraccio dalla parte della mano che non si contano
const PROFILO_MAX := 112.0  ## gradi fra dove guarda il viso e la camera del luogo (90 = di profilo; prima 127)
const FIAMMA_Y := 0.92  ## m: le fiamme del focolare arrivano circa qui
const FIAMMA_R := 0.2  ## m dall'asse della pentola
const TESTA_LONTANA := 0.24  ## m dall'asse della pentola mettendo la legna (accovacciata col busto chino erano 0,17)
const PENTOLA := Vector2(0.1, -2.25)  ## l'asse della pentola del focolare (x, z), casa/

var casa: Node3D
var nonna: Nonna
var _maglie: Dictionary = {}  ## Mesh → TriangleMesh


func before_all() -> void:
	casa = (load("res://casa/casa.tscn") as PackedScene).instantiate()
	add_child(casa)
	casa.position.y = Quote.INTERNI_Y
	await wait_seconds(0.5)


func after_all() -> void:
	casa.free()


func before_each() -> void:
	seed(11)
	Gioco.in_cucina = false
	nonna = (load("res://nonna/nonna.tscn") as PackedScene).instantiate()
	add_child(nonna)
	nonna.set_process(false)
	nonna.giro(false)


func after_each() -> void:
	nonna.free()


func _triangoli(mesh: Mesh) -> TriangleMesh:
	if not _maglie.has(mesh):
		_maglie[mesh] = mesh.generate_triangle_mesh()
	return _maglie[mesh]


## il punto del mondo dove il segmento entra nella maglia, o null
func _tocca(m: MeshInstance3D, da: Vector3, a: Vector3) -> Variant:
	var tm := _triangoli(m.mesh)
	if tm == null:
		return null
	var inv := m.global_transform.affine_inverse()
	var colpo := tm.intersect_segment(inv * da, inv * a)
	return null if colpo.is_empty() else m.global_transform * (colpo.position as Vector3)


## mobili e muri attorno a lei; fiamme, vapore e acqua non sono cose solide
func _fermi() -> Array[MeshInstance3D]:
	var zona := AABB(nonna.global_position - Vector3(1.4, -0.1, 1.4), Vector3(2.8, 2.0, 2.8))
	var out: Array[MeshInstance3D] = []
	for x in casa.find_children("*", "MeshInstance3D", true, false):
		var m := x as MeshInstance3D
		var padre := String(m.get_parent().name)
		if m.mesh == null or not m.visible or padre == "Fuoco" or padre == "Aria":
			continue
		if (m.global_transform * m.mesh.get_aabb()).intersects(zona):
			out.append(m)
	return out


func _mobili() -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for x in nonna.find_children("og_*", "MeshInstance3D", true, false):
		var m := x as MeshInstance3D
		if m.mesh == null or not m.is_visible_in_tree() or absf(m.global_transform.basis.determinant()) < 1e-6:
			continue
		if not m.name in [&"og_getto", &"og_filo", &"og_getto_vino"]:
			out.append(m)
	return out


func _osso(nome: String) -> Vector3:
	var sk: Skeleton3D = nonna._scheletro
	return sk.global_transform * sk.get_bone_global_pose(sk.find_bone("mixamorig_" + nome)).origin


## ogni parte è l'asse e quattro segmenti sul bordo, per contare lo spessore
func _segmenti(p: Array) -> Array:
	var da := _osso(p[0])
	var fino := _osso(p[1])
	if String(p[1]).ends_with("Hand"):
		fino = fino.move_toward(da, POLSO)  # il polso è della mano: affonda con lei in ciò che lavora
	var asse := (fino - da).normalized()
	var lato := asse.cross(Vector3.UP if absf(asse.y) < 0.9 else Vector3.RIGHT).normalized() * float(p[2])
	var out: Array = [[da, fino]]
	for k in 4:
		var via := lato.rotated(asse, k * PI / 2.0)
		out.append([da + via, fino + via])
	return out


## manda avanti un giro intero del gesto e chiama «campione» ogni OGNI passi
func _gira(luogo: StringName, atto: StringName, campione: Callable) -> int:
	nonna.salta(luogo, atto)
	for i in 30:
		nonna.passo_mondo(DT)
	var durata := clampf(nonna._anim.durata(nonna._anim.corrente()), 2.0, 16.0)
	var n := 0
	for i in int(durata / DT):
		nonna.attivita()
		nonna.passo_mondo(DT)
		if i % OGNI == 0:
			n += 1
			campione.call(i * DT)
	return n


func test_braccia_busto_e_testa_fuori_dalle_cose() -> void:
	var guasti: PackedStringArray = []
	for lavoro: Array in LAVORI:
		var colpi := {}  # "parte dentro cosa" → [campioni, primo istante]
		var fermi: Array = []
		var n := _gira(lavoro[0], lavoro[1], func(t: float) -> void:
			if fermi.is_empty():
				fermi.assign(_fermi())
			var cose: Array = fermi + _mobili()
			for parte: String in PARTI:
				var segmenti := _segmenti(PARTI[parte])
				for m: MeshInstance3D in cose:
					var box := (m.global_transform * m.mesh.get_aabb()).grow(0.01)
					for s: Array in segmenti:
						var dove: Variant = _tocca(m, s[0], s[1]) if box.intersects_segment(s[0], s[1]) != null else null
						if dove != null:
							var chiave := "%s dentro %s" % [parte, m.name]
							if not colpi.has(chiave):
								colpi[chiave] = [0, t]
							colpi[chiave][0] += 1
							if OS.has_environment("PEN_TEMPI"):
								# il punto, nelle misure delle scene (modello: +z davanti a lei)
								gut.p("      %s %s a %.2f s in %s" % [lavoro[1], chiave, t,
										nonna._scheletro.global_transform.affine_inverse() * (dove as Vector3)])
							break)
		assert_gt(fermi.size(), 0, "%s: i mobili ci sono" % [lavoro[0]])
		for chiave: String in colpi:
			var quota := float(colpi[chiave][0]) / n
			gut.p("    %s/%s %s: %d%% da %.1f s" % [lavoro[0], lavoro[1], chiave, roundi(quota * 100.0), colpi[chiave][1]])
			if quota > TETTO:
				guasti.append("%s/%s %s %d%%" % [lavoro[0], lavoro[1], chiave, roundi(quota * 100.0)])
	assert_eq(guasti.size(), 0, ", ".join(guasti))


## dalla camera del focolare il viso si vede almeno di profilo, e la testa non va nelle fiamme (con la legna ci finiva)
func test_al_focolare_il_viso_si_vede_e_la_testa_sta_fuori_dal_fuoco() -> void:
	var peggio := 0.0
	var sul_fuoco: PackedStringArray = []
	for atto: StringName in [&"stir", &"fry", &"taste", &"pour", &"wood"]:
		var somma := [0.0]
		var vicina := [9.0, 9.0]  # testa: distanza dall'asse della pentola e altezza, quando è più vicina
		var n := _gira(&"focolare", atto, func(t: float) -> void:
			var camera: Vector3 = nonna.global_position + Veduta.POSTO.get(&"focolare", Luoghi.stazioni()[&"focolare"].camera)
			var testa := _osso("Head")
			var viso := _verso_del_viso()
			somma[0] += absf(rad_to_deg(Vector2(viso.x, viso.z).angle_to(Vector2(camera.x - testa.x, camera.z - testa.z))))
			var centro := _osso("HeadTop_End").lerp(testa, 0.5)
			var via := Vector2(centro.x, centro.z).distance_to(PENTOLA)
			if via < vicina[0]:
				vicina[0] = via
				vicina[1] = centro.y - Quote.INTERNI_Y
			if centro.y - Quote.INTERNI_Y < FIAMMA_Y and via < FIAMMA_R:
				sul_fuoco.append("%s a %.1f s (%.2f m)" % [atto, t, centro.y - Quote.INTERNI_Y]))
		var medio: float = somma[0] / n
		gut.p("    focolare/%s: viso a %.0f° dalla camera, testa a %.0f cm dall'asse della pentola (alta %.2f m)"
				% [atto, medio, vicina[0] * 100.0, vicina[1]])
		peggio = maxf(peggio, medio)
		if atto == &"wood":
			assert_gte(float(vicina[0]), TESTA_LONTANA, "mettendo la legna la testa sta lontana dalla pentola")
	assert_lte(peggio, PROFILO_MAX, "il viso si vede")
	assert_eq(sul_fuoco.size(), 0, "la testa sta fuori dalle fiamme: " + ", ".join(sul_fuoco))


## dove guarda il viso, nel mondo: il +z del modello portato dall'osso della testa
func _verso_del_viso() -> Vector3:
	var sk: Skeleton3D = nonna._scheletro
	var i := sk.find_bone("mixamorig_Head")
	var giro := sk.get_bone_global_pose(i).basis * sk.get_bone_global_rest(i).basis.inverse()
	return (sk.global_transform.basis * giro * Vector3(0, 0, 1)).normalized()


## lo sportello del forno, quando è staccato dalla bocca (appoggiato la tocca per forza), passa sopra o davanti alla
## lastra di pietra e non attraverso (prima ci entrava in pieno)
func test_lo_sportello_del_forno_non_attraversa_la_pietra() -> void:
	var colpi := {}  # mobile → campioni
	var fermi: Array = []
	var fuori := [0]  # campioni con lo sportello staccato
	var posato := [Vector3.INF]
	_gira(&"forno", &"oven", func(t: float) -> void:
		if fermi.is_empty():
			fermi.assign(_fermi())
		var sportello := nonna.find_child("og_chiusino", true, false) as MeshInstance3D
		if posato[0] == Vector3.INF:
			posato[0] = sportello.global_position
		if sportello.global_position.distance_to(posato[0]) < 0.1:
			return
		fuori[0] += 1
		var spigoli := sportello.mesh.get_faces()
		if OS.has_environment("PEN_BOX"):
			var giu_ := nonna._scheletro.global_transform.affine_inverse() * sportello.global_transform
			var box_ := AABB(giu_ * spigoli[0], Vector3.ZERO)
			for q_ in spigoli:
				box_ = box_.expand(giu_ * q_)
			gut.p("  t %.2f %s..%s locale %s origine %s basi %s" % [t, box_.position, box_.end, sportello.mesh.get_aabb(), giu_.origin, giu_.basis])
		var box := sportello.global_transform * sportello.mesh.get_aabb()
		for m: MeshInstance3D in fermi:
			if not (m.global_transform * m.mesh.get_aabb()).intersects(box):
				continue
			for i in range(0, spigoli.size(), 3):
				var p := [sportello.global_transform * spigoli[i], sportello.global_transform * spigoli[i + 1],
						sportello.global_transform * spigoli[i + 2]]
				if _tocca(m, p[0], p[1]) != null or _tocca(m, p[1], p[2]) != null or _tocca(m, p[2], p[0]) != null:
					colpi[m.name] = colpi.get(m.name, 0) + 1
					if OS.has_environment("PEN_TEMPI"):
						gut.p("      sportello dentro %s a %.2f s" % [m.name, t])
					break)
	var guasti: PackedStringArray = []
	for nome: StringName in colpi:
		var quota: float = float(colpi[nome]) / fuori[0]
		gut.p("    forno/oven sportello dentro %s: %d%% di quando è staccato" % [nome, roundi(100.0 * quota)])
		if quota > 2.0 * TETTO:  # un fotogramma o due mentre lo stacca dalla bocca e ce lo rimette
			guasti.append("%s %d%%" % [nome, roundi(100.0 * quota)])
	assert_gt(fuori[0], 10, "lo sportello si apre davvero")
	assert_eq(guasti.size(), 0, "lo sportello attraversa: " + ", ".join(guasti))
