extends GutTest
## Lo sguardo verso chi gioca non deve mai storcerle il collo (difetto IP-N1: china, la testa andava di lato fin quasi
## sottosopra). Si misurano, in gradi, su tutte le clip e con chi gioca tutto intorno e a più altezze: il rollio (quanto
## la linea delle orecchie si allontana dall'orizzontale), la testa rispetto al petto e il collo rispetto al petto.

const Sguardo := preload("res://nonna/sguardo.gd")
const ISTANTI := 8
const GIRI := 12  ## direzioni di chi gioca intorno a lei
const ALZATE := [-0.35, 0.0, 0.35, 0.8]  ## rad
const ROLLIO_MAX := 22.0  ## gradi: oltre quello che la clip ha già di suo
const TESTA_PETTO_MAX := 100.0
const COLLO_PETTO_MAX := 68.0

var nonna: Nonna
var sk: Skeleton3D
var testa: int
var collo: int
var petto: int


func before_all() -> void:
	nonna = (load("res://nonna/nonna.tscn") as PackedScene).instantiate()
	add_child(nonna)
	nonna.set_process(false)
	sk = nonna.scheletro()
	testa = sk.find_bone("mixamorig_Head")
	collo = sk.find_bone("mixamorig_Neck")
	petto = sk.get_bone_parent(collo)


func after_all() -> void:
	nonna.free()


## di quanto l'osso ha girato dal riposo, nello spazio dello scheletro (assi del modello: +X orecchio, +Y su, +Z avanti)
func _giro(osso: int) -> Quaternion:
	return sk.get_bone_global_pose(osso).basis.get_rotation_quaternion() * sk.get_bone_global_rest(osso).basis.get_rotation_quaternion().inverse()


func _rollio(q: Quaternion) -> float:
	return rad_to_deg(asin(clampf(absf((q * Vector3.RIGHT).y), 0.0, 1.0)))


func _fra(a: Quaternion, b: Quaternion) -> float:
	return rad_to_deg(2.0 * acos(clampf(absf(a.dot(b)), 0.0, 1.0)))


## «passo» = dt di un fotogramma: con 0,1 s lo sguardo è a metà strada, con 1 s è arrivato
func _misura(vuole: int, occupata: bool, passo: float) -> Dictionary:
	var peggio := {"rollio": 0.0, "testa": 0.0, "collo": 0.0, "su": 1.0, "dove_rollio": "", "dove_testa": "", "dove_collo": ""}
	var anim: RefCounted = nonna._anim
	for clip: StringName in anim.clip:
		for i in ISTANTI:
			var t: float = anim.durata(clip) * i / ISTANTI
			anim.ferma_su(clip, t)
			anim.applica()
			var rc := sk.get_bone_pose_rotation(collo)
			var rt := sk.get_bone_pose_rotation(testa)
			var rollio_clip := _rollio(_giro(testa))
			var testa_clip := _fra(_giro(testa), _giro(petto))
			var collo_clip := _fra(_giro(collo), _giro(petto))
			var su_clip := (_giro(testa) * Vector3.UP).y
			var occhi := sk.global_transform * sk.get_bone_global_pose(testa).origin
			for g in GIRI:
				for alza: float in ALZATE:
					sk.set_bone_pose_rotation(collo, rc)
					sk.set_bone_pose_rotation(testa, rt)
					var a := TAU * g / GIRI
					var occhio := occhi + Vector3(sin(a) * cos(alza), sin(alza), cos(a) * cos(alza)) * 2.5
					var s := Sguardo.new()
					s.prepara(sk)
					for giro in (3 if passo >= 1.0 else 1):
						sk.set_bone_pose_rotation(collo, rc)
						sk.set_bone_pose_rotation(testa, rt)
						s.applica(passo, vuole, occupata, occhio, 0.0, 0.0, false)
					var dove := "%s t=%.1f giro=%d alza=%d" % [clip, t, int(rad_to_deg(a)), int(rad_to_deg(alza))]
					var r := _rollio(_giro(testa)) - rollio_clip
					if r > peggio.rollio:
						peggio.rollio = r
						peggio.dove_rollio = dove
					var h := _fra(_giro(testa), _giro(petto)) - maxf(0.0, testa_clip - TESTA_PETTO_MAX)
					if h > peggio.testa:
						peggio.testa = h
						peggio.dove_testa = dove
					var c := _fra(_giro(collo), _giro(petto)) - maxf(0.0, collo_clip - COLLO_PETTO_MAX)
					if c > peggio.collo:
						peggio.collo = c
						peggio.dove_collo = dove
					peggio.su = minf(peggio.su, (_giro(testa) * Vector3.UP).y - minf(0.0, su_clip - 0.3))
	gut.p("vuole=%d occupata=%s passo=%.2f: %s" % [vuole, occupata, passo, peggio])
	return peggio


func test_testa_diritta_in_tutte_le_clip() -> void:
	for caso: Array in [[1, false, 1.0], [2, false, 1.0], [1, true, 1.0], [1, false, 0.1], [2, false, 0.1]]:
		var p := _misura(caso[0], caso[1], caso[2])
		assert_lt(p.rollio, ROLLIO_MAX, "rollio della testa (°) oltre la clip: %s" % p.dove_rollio)
		assert_lt(p.testa, TESTA_PETTO_MAX, "testa rispetto al petto (°): %s" % p.dove_testa)
		assert_lt(p.collo, COLLO_PETTO_MAX, "collo rispetto al petto (°): %s" % p.dove_collo)
		assert_gt(p.su, 0.3, "la testa non va sottosopra")


## con la testa diritta deve ancora guardare chi le sta davanti
func test_guarda_ancora_chi_gioca() -> void:
	var anim: RefCounted = nonna._anim
	for caso: Array in [[&"Idle", 0.0], [&"Orto", 4.0], [&"Focolare", 5.0], [&"Uliveto", 4.0]]:
		anim.ferma_su(caso[0], caso[1])
		anim.applica()
		var occhi := sk.global_transform * sk.get_bone_global_pose(testa).origin
		var verso := Vector3(0.9, 0.1, 2.0)  # davanti a lei e un po' di lato (assi del modello)
		var occhio := occhi + sk.global_transform.basis.orthonormalized() * verso
		var prima := rad_to_deg((_giro(testa) * Vector3.BACK).angle_to(verso))
		var s := Sguardo.new()
		s.prepara(sk)
		s.applica(1.0, 1, false, occhio, 0.0, 0.0, false)
		var dopo := rad_to_deg((_giro(testa) * Vector3.BACK).angle_to(verso))
		gut.p("%s: dallo sguardo a chi gioca %.0f° → %.0f°" % [caso[0], prima, dopo])
		assert_lt(dopo, maxf(prima * 0.55, 20.0), "%s guarda verso chi gioca" % caso[0])


## chi guarda dall'alto non le fa abbassare il viso: anche piegata fino a terra (orto) resta dov'era (al più 7°)
func test_non_abbassa_il_viso() -> void:
	var anim: RefCounted = nonna._anim
	for caso: Array in [[&"Orto", 3.2], [&"Orto", 2.2], [&"Cantina", 5.2], [&"Uliveto", 4.0]]:
		anim.ferma_su(caso[0], caso[1])
		anim.applica()
		var occhi := sk.global_transform * sk.get_bone_global_pose(testa).origin
		var prima := (_giro(testa) * Vector3.BACK).y
		var s := Sguardo.new()
		s.prepara(sk)
		s.applica(1.0, 1, false, occhi + sk.global_transform.basis.orthonormalized() * Vector3(0.3, 0.6, 2.0), 0.0, 0.0, false)
		assert_gt((_giro(testa) * Vector3.BACK).y, prima - 0.12, "%s t=%.1f: il viso non scende" % caso)


## Nell'orto e con la legna la clip teneva la testa coricata di 37°: vista dall'alto, un collo rotto
func test_al_lavoro_la_testa_non_sta_coricata() -> void:
	var anim: RefCounted = nonna._anim
	var inclinata := 0.0
	var dove := ""
	var s := Sguardo.new()
	s.prepara(sk)
	for clip: StringName in anim.clip:
		for i in ISTANTI * 4:
			var t: float = anim.durata(clip) * i / (ISTANTI * 4)
			anim.ferma_su(clip, t)
			anim.applica()
			var occhio := sk.global_transform * sk.get_bone_global_pose(testa).origin + Vector3(0, 0, 2)
			s.applica(0.1, 0, false, occhio, 0.0, 0.0, false)
			var r := _rollio(_giro(testa))
			if r > inclinata:
				inclinata = r
				dove = "%s t=%.1f" % [clip, t]
	gut.p("    inclinazione massima %.0f° (%s)" % [inclinata, dove])
	assert_lt(inclinata, 16.0, dove)


## Chinata nell'orto, con chi gioca di spalle e di fianco, era una palla di capelli (collaudo, giro 14)
func test_nell_orto_di_fianco_gira_il_capo_verso_chi_guarda() -> void:
	var camera := CameraNonna.new()
	add_child_autofree(camera)
	var prima: CameraNonna = Gioco.camera
	Gioco.camera = camera
	var anim: RefCounted = nonna._anim
	anim.ferma_su(&"Orto", anim.durata(&"Orto") * 0.5)
	anim.applica()
	var rc := sk.get_bone_pose_rotation(collo)
	var rt := sk.get_bone_pose_rotation(testa)
	var yaw: Array[float] = []
	# prima con chi gioca di fronte (il capo resta sul lavoro), poi di spalle e di fianco
	for dove: Vector3 in [Vector3(0.0, 2.0, 3.0), Vector3(3.0, 2.0, -1.5)]:
		sk.set_bone_pose_rotation(collo, rc)
		sk.set_bone_pose_rotation(testa, rt)
		camera.global_position = nonna.to_global(dove)
		nonna._guarda_t = 0.0
		nonna._guarda(5.0)
		var f := _giro(testa) * Vector3.BACK
		yaw.append(atan2(f.x, f.z))
	assert_gt(rad_to_deg(wrapf(yaw[1] - yaw[0], -PI, PI)), 20.0, "il viso va di almeno 20° dalla parte di chi guarda (+X)")
	sk.set_bone_pose_rotation(collo, rc)
	sk.set_bone_pose_rotation(testa, rt)
	anim.pila.clear()
	Gioco.camera = prima
