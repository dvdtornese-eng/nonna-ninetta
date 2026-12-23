extends GutTest
## I polsi della nonna non si spezzano: in ogni clip si misura la piega, cioè l'angolo fra l'avambraccio (gomito → polso)
## e la mano (polso → nocca del medio). Un polso vero non va oltre 80-90 gradi; friggendo si arrivava a 141. Con la
## schiumarola in un pezzo solo e il cucchiaio che, a riposo, non sta più ritto da solo.

## in nessuna clip, per nessuna mano (le clip non ancora rifatte arrivano a 85: pozzo e orto)
const PIEGA_MAX := 87.0
## le clip rifatte, ciascuna col suo tetto (misurato: 67, 30, 53, 74, 55, 80, 75, 59)
const RIFATTE := {&"Friggi": 72.0, &"Spargi": 60.0, &"Ciotola": 60.0, &"Assaggia": 78.0, &"Forno": 62.0,
	&"Cantina": 82.0, &"Sala": 78.0, &"DiceS2": 65.0}
const PASSO := 0.1

var nonna: Nonna
var sk: Skeleton3D


func before_all() -> void:
	Gioco.in_cucina = false
	nonna = (load("res://nonna/nonna.tscn") as PackedScene).instantiate()
	add_child(nonna)
	nonna.set_process(false)
	sk = nonna.scheletro()


func after_all() -> void:
	nonna.free()


func _punto(osso: String) -> Vector3:
	return sk.get_bone_global_pose(sk.find_bone("mixamorig_" + osso)).origin


func _piega(lato: String) -> float:
	var polso := _punto(lato + "Hand")
	return rad_to_deg((polso - _punto(lato + "ForeArm")).angle_to(_punto(lato + "HandMiddle1") - polso))


## la piega massima di una clip: {gradi, dove}
func _peggiore(clip: StringName) -> Dictionary:
	var anim: RefCounted = nonna._anim
	var peggio := {"gradi": 0.0, "dove": ""}
	sk.reset_bone_poses()
	var n := int(ceil(anim.durata(clip) / PASSO))
	for i in n + 1:
		var t := minf(i * PASSO, anim.durata(clip))
		anim.ferma_su(clip, t)
		anim.applica()
		for lato: String in ["Left", "Right"]:
			var g := _piega(lato)
			if g > float(peggio.gradi):
				peggio = {"gradi": g, "dove": "%s %s t=%.1f" % [clip, "sinistro" if lato == "Left" else "destro", t]}
	return peggio


func test_nessuna_clip_spezza_i_polsi() -> void:
	var anim: RefCounted = nonna._anim
	assert_gt(anim.clip.size(), 40, "le clip della nonna")
	var peggio := {"gradi": 0.0, "dove": ""}
	for clip: StringName in anim.clip:
		var p := _peggiore(clip)
		assert_lt(float(p.gradi), float(RIFATTE.get(clip, PIEGA_MAX)), "polso: %s a %.0f gradi" % [p.dove, p.gradi])
		if float(p.gradi) > float(peggio.gradi):
			peggio = p
	gut.p("piega massima: %.1f gradi (%s)" % [peggio.gradi, peggio.dove])


func _oggetto(nome: String, clip: StringName, t: float) -> MeshInstance3D:
	var anim: RefCounted = nonna._anim
	anim.ferma_su(clip, t)
	anim.applica()
	return nonna.find_child(nome, true, false) as MeshInstance3D


func _distanza(p: Vector3, a: Vector3, b: Vector3, c: Vector3) -> float:
	var n := (b - a).cross(c - a).normalized()
	var q := p - n * (p - a).dot(n)
	if (b - a).cross(q - a).dot(n) >= 0.0 and (c - b).cross(q - b).dot(n) >= 0.0 and (a - c).cross(q - c).dot(n) >= 0.0:
		return p.distance_to(q)
	var d := 9.0
	for l: Array in [[a, b], [b, c], [c, a]]:
		d = minf(d, p.distance_to(Geometry3D.get_closest_point_to_segment(p, l[0], l[1])))
	return d


## la schiumarola: ogni pezzo della maglia (triangoli che si toccano per i vertici) sta attaccato a un altro
func test_la_schiumarola_e_un_pezzo_solo() -> void:
	var o := _oggetto("og_schiumarola", &"Friggi", 3.0)
	assert_not_null(o, "la schiumarola")
	var f := o.mesh.get_faces()
	var capo := {}
	var trova := func(k: Vector3i) -> Vector3i:
		while capo[k] != k:
			capo[k] = capo[capo[k]]
			k = capo[k]
		return k
	for i in range(0, f.size(), 3):
		var k: Array[Vector3i] = []
		for j in 3:
			k.append(Vector3i((f[i + j] * 2000.0).round()))
			if not capo.has(k[j]):
				capo[k[j]] = k[j]
		capo[trova.call(k[1])] = trova.call(k[0])
		capo[trova.call(k[2])] = trova.call(k[0])
	var pezzi := {}  # capo del pezzo → indici dei triangoli
	for i in range(0, f.size(), 3):
		var c: Vector3i = trova.call(Vector3i((f[i] * 2000.0).round()))
		if not pezzi.has(c):
			pezzi[c] = []
		pezzi[c].append(i)
	# si parte dal pezzo più grande (la paletta) e si aggiunge ciò che la tocca (entro 4 mm)
	var chiavi := pezzi.keys()
	chiavi.sort_custom(func(a: Vector3i, b: Vector3i) -> bool: return pezzi[a].size() > pezzi[b].size())
	var uniti: Array = [chiavi.pop_front()]
	var cresce := true
	while cresce:
		cresce = false
		for c: Vector3i in chiavi.duplicate():
			var tocca := false
			for i: int in pezzi[c]:
				for j in 3:
					for u: Vector3i in uniti:
						for t: int in pezzi[u]:
							if not tocca and _distanza(f[i + j], f[t], f[t + 1], f[t + 2]) < 0.004:
								tocca = true
					if tocca:
						break
				if tocca:
					break
			if tocca:
				uniti.append(c)
				chiavi.erase(c)
				cresce = true
	assert_eq(chiavi.size(), 0, "pezzi staccati dalla paletta: %d" % chiavi.size())


## quanto è inclinato il cucchiaio di legno sull'orizzontale (dall'impugnatura al centro della maglia)
func _inclinato(t: float) -> float:
	var o := _oggetto("og_cucchiaio", &"Ciotola", t)
	var v := o.global_transform * o.mesh.get_aabb().get_center() - o.global_position
	return rad_to_deg(asin(clampf(absf(v.normalized().y), 0.0, 1.0)))


func test_a_riposo_il_cucchiaio_sta_appoggiato() -> void:
	for t: float in [0.0, 0.3, 1.0, 7.5]:
		assert_lt(_inclinato(t), 30.0, "a riposo il cucchiaio non sta ritto (t=%.1f)" % t)
		# la paletta dentro la ciotola: il capo basso del cucchiaio entro il suo giro
		var o := _oggetto("og_cucchiaio", &"Ciotola", t)
		var ciotola := _oggetto("og_ciotola_farina", &"Ciotola", t)
		var dentro := ciotola.global_transform * ciotola.mesh.get_aabb()
		var f := o.mesh.get_faces()
		var giu := Vector3(0, 9e9, 0)
		for p: Vector3 in f:
			var w := o.global_transform * p
			if w.y < giu.y:
				giu = w
		assert_true(dentro.grow(0.005).has_point(giu), "la paletta nella ciotola (t=%.1f): %s fuori da %s" % [t, giu, dentro])
	assert_gt(_inclinato(3.0), 45.0, "mescolando è ritto, in mano")
