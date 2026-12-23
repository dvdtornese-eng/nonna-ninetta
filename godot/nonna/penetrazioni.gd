extends Node
## Solo per le prove: cerca, gesto per gesto, braccia, mani, busto e testa della nonna che entrano in oggetti e
## mobili («il braccio che entra nelle brocche»). Gira dentro il gioco vero, col regista:
##   {"attendi":"tutto"},{"mostra":"res://nonna/penetrazioni.tscn"},{"aspetta":1},{"esci":0}
## Stampa righe «PEN luogo/atto parte dentro oggetto: quota del tempo, istante». La mano che stringe un attrezzo lo
## tocca per forza: conta come difetto il resto (avambraccio, braccio, busto, testa) e la mano in ciò che non tiene.

const Luoghi := preload("res://nonna/luoghi.gd")
const DT := 1.0 / 30.0
const OGNI := 5  ## un campione ogni tanti passi
const VICINO := 1.4  ## m attorno alla nonna: il resto non lo può toccare
## parte → [osso da, osso a, raggio]
const PARTI := {
	"avambraccio S": ["LeftForeArm", "LeftHand", 0.028], "avambraccio D": ["RightForeArm", "RightHand", 0.028],
	"braccio S": ["LeftArm", "LeftForeArm", 0.035], "braccio D": ["RightArm", "RightForeArm", 0.035],
	"mano S": ["LeftHand", "LeftHandMiddle3", 0.012], "mano D": ["RightHand", "RightHandMiddle3", 0.012],
	"busto": ["Spine1", "Neck", 0.08], "testa": ["Neck", "HeadTop_End", 0.06],
}

var _facce: Dictionary = {}  ## Mesh → PackedVector3Array


func _ready() -> void:
	var n := Gioco.nonna
	var lavori: Array = []
	for luogo: StringName in Luoghi.stazioni():
		for atto: StringName in _atti(luogo):
			lavori.append([luogo, atto])
	var solo := OS.get_environment("PEN_LUOGHI")
	n.set_process(false)
	for l: Array in lavori:
		if solo != "" and not String(l[0]) in solo.split(","):
			continue
		_prova(n, l[0], l[1])
	n.set_process(true)
	print("PEN fine")


func _atti(luogo: StringName) -> Array:
	var esito: Array = []
	for tabella: Dictionary in [Luoghi.GESTO, Luoghi.GESTO_ALTRO]:
		if tabella.has(luogo):
			esito.append_array(tabella[luogo][1])
	return esito


func _prova(n: Nonna, luogo: StringName, atto: StringName) -> void:
	var colpi := conta(n, luogo, atto, get_tree().root)
	var clip: StringName = n._anim.corrente()
	for chiave: String in colpi:
		if colpi[chiave][0] >= 0.04:
			var p := chiave.split("|")
			print("PEN %s/%s (%s) %s dentro %s: %d%% del tempo, da %.1f s" % [luogo, atto, clip, p[0], p[1], roundi(colpi[chiave][0] * 100.0), colpi[chiave][1]])


## un gesto intero: {"parte|oggetto": [quota del tempo, primo istante]}. «radice» è dove cercare i mobili: la usa
## anche la prova GUT (test_nonna_penetrazioni_lavori.gd), che non fa girare questa scena.
func conta(n: Nonna, luogo: StringName, atto: StringName, radice: Node) -> Dictionary:
	n.attivita()
	n.salta(luogo, atto)
	for i in 30:
		n._process(DT)
	var durata := clampf(n._anim.durata(n._anim.corrente()), 2.0, 16.0)
	var fissi := _intorno(n, radice)
	var colpi := {}  # "parte|oggetto" → [campioni, primo istante]
	var campioni := 0
	var passi := int(durata / DT)
	for i in passi:
		n.attivita()
		n._process(DT)
		if i % OGNI:
			continue
		campioni += 1
		var presi := {}
		var segmenti := _segmenti(n)
		var mobili := _oggetti(n)
		for parte: String in segmenti:
			for s: Array in segmenti[parte]:
				for gruppo: Array in [fissi, mobili]:
					for o: Array in gruppo:  # [nome, AABB, triangoli nel mondo]
						var chiave := parte + "|" + String(o[0])
						if presi.has(chiave) or not (o[1] as AABB).intersects_segment(s[0], s[1]):
							continue
						var t: PackedVector3Array = o[2]
						for k in range(0, t.size(), 3):
							if Geometry3D.segment_intersects_triangle(s[0], s[1], t[k], t[k + 1], t[k + 2]) != null:
								presi[chiave] = true
								break
		for chiave: String in presi:
			if not colpi.has(chiave):
				colpi[chiave] = [0, i * DT]
			colpi[chiave][0] += 1
	for chiave: String in colpi:
		colpi[chiave][0] = float(colpi[chiave][0]) / campioni
	return colpi


## ogni parte è un fascio di cinque segmenti: l'asse e quattro sul bordo, per contare lo spessore
func _segmenti(n: Nonna) -> Dictionary:
	var sk: Skeleton3D = n._scheletro
	var esito := {}
	for parte: String in PARTI:
		var p: Array = PARTI[parte]
		var a := sk.find_bone("mixamorig_" + String(p[0]))
		var b := sk.find_bone("mixamorig_" + String(p[1]))
		if a < 0 or b < 0:
			continue
		var da := sk.global_transform * sk.get_bone_global_pose(a).origin
		var fino := sk.global_transform * sk.get_bone_global_pose(b).origin
		var asse := (fino - da).normalized()
		var lato := asse.cross(Vector3.UP if absf(asse.y) < 0.9 else Vector3.RIGHT).normalized() * float(p[2])
		var lista: Array = [[da, fino]]
		for k in 4:
			var via := lato.rotated(asse, k * PI / 2.0)
			lista.append([da + via, fino + via])
		esito[parte] = lista
	return esito


func _triangoli(m: MeshInstance3D) -> PackedVector3Array:
	if not _facce.has(m.mesh):
		_facce[m.mesh] = m.mesh.get_faces()
	return m.global_transform * (_facce[m.mesh] as PackedVector3Array)


## mobili, muri e cose ferme attorno a lei (una volta per gesto)
func _intorno(n: Nonna, radice: Node) -> Array:
	var zona := AABB(n.global_position - Vector3(VICINO, -0.15, VICINO), Vector3(VICINO * 2.0, 2.0, VICINO * 2.0))
	var esito: Array = []
	for x in radice.find_children("*", "MeshInstance3D", true, false):
		var m := x as MeshInstance3D
		if m.mesh == null or not m.is_visible_in_tree() or n.is_ancestor_of(m) or String(m.name).begins_with("og_"):
			continue
		if not (m.global_transform * m.mesh.get_aabb()).intersects(zona):
			continue
		var tutti := _triangoli(m)
		var vicini := PackedVector3Array()
		var box := AABB()
		for k in range(0, tutti.size(), 3):
			var t := AABB(tutti[k], Vector3.ZERO).expand(tutti[k + 1]).expand(tutti[k + 2])
			if not zona.intersects(t.grow(0.001)):
				continue
			box = t if vicini.is_empty() else box.merge(t)
			vicini.append_array([tutti[k], tutti[k + 1], tutti[k + 2]])
		if not vicini.is_empty():
			var c := box.get_center()
			esito.append(["%s/%s@(%.1f,%.1f,%.1f)" % [m.get_parent().name, m.name, c.x, c.y, c.z], box.grow(0.01), vicini])
	return esito


## i suoi oggetti di scena, che si muovono con la clip
func _oggetti(n: Nonna) -> Array:
	var esito: Array = []
	for x in n.find_children("og_*", "MeshInstance3D", true, false):
		var m := x as MeshInstance3D
		if m.mesh == null or not m.is_visible_in_tree() or absf(m.global_transform.basis.determinant()) < 1e-6:
			continue
		esito.append([String(m.name), (m.global_transform * m.mesh.get_aabb()).grow(0.01), _triangoli(m)])
	return esito
