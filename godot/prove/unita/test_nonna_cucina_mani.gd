extends GutTest
## «Lo faccio io»: mentre chi gioca ha le mani sul piano, lei non deve entrarci. Si misura, sulle ossa di braccia e
## corpo (con lo spessore della carne), che niente stia sopra il tavolo e, sul telefono, che niente di lei entri
## nell'inquadratura delle mani (un braccio tagliato dal bordo pareva un moncone piantato nel piano).

const PIANO_X := 1.35  ## il tavolo di cucina, nella casa: metà larghezza…
const PIANO_Z := Vector2(-0.29, 0.69)  ## …e dove comincia e finisce
const TELEFONO := Vector2i(390, 844)
## [osso, raggio della carne (m)]; i punti a metà fra un osso e il seguente coprono braccio e avambraccio
const OSSA := [["Hips", 0.16], ["Spine1", 0.16], ["Spine2", 0.17], ["Head", 0.13], ["LeftArm", 0.06], ["LeftForeArm", 0.045],
	["LeftHand", 0.035], ["LeftHandMiddle3", 0.012], ["RightArm", 0.06], ["RightForeArm", 0.045], ["RightHand", 0.035], ["RightHandMiddle3", 0.012]]

var casa: Casa
var nonna: Nonna
var mani: CucinaMani
var camera: Camera3D
var _misura_prima: Vector2i


func before_all() -> void:
	_misura_prima = get_tree().root.size
	get_tree().root.size = TELEFONO
	casa = (load("res://casa/casa.tscn") as PackedScene).instantiate()
	casa.position.y = Quote.INTERNI_Y  # nel gioco la casa sta lì: la scena ha il pavimento a zero
	add_child(casa)


func after_all() -> void:
	casa.free()
	get_tree().root.size = _misura_prima


func before_each() -> void:
	nonna = (load("res://nonna/nonna.tscn") as PackedScene).instantiate()
	add_child(nonna)
	nonna.set_process(false)
	nonna.giro(false)
	camera = (load("res://camera/camera.tscn") as PackedScene).instantiate()
	add_child(camera)
	camera.set_process(false)
	camera.call("inquadra_libero", Rect2(0, 52, 390, 700))  # il riquadro libero col pannello chiuso
	mani = (load("res://cucina/cucina.tscn") as PackedScene).instantiate()
	add_child(mani)
	mani.set_process(false)


func after_each() -> void:
	mani.lascia()
	mani.free()
	camera.free()
	nonna.free()


func _punti() -> Array:
	var sk := nonna.scheletro()
	var out: Array = []
	var prima: Variant = null
	for o: Array in OSSA:
		var p := sk.global_transform * sk.get_bone_global_pose(sk.find_bone("mixamorig_" + o[0])).origin
		out.append([o[0], p, o[1]])
		if prima != null and (str(o[0]).ends_with("ForeArm") or str(o[0]).ends_with("Hand")):
			out.append(["fino a " + o[0], p.lerp(prima, 0.5), o[1]])
		prima = p
	return out


## di quanto (m) sporge sopra il tavolo il punto messo peggio (≤0 = niente)
func _sul_tavolo() -> Array:
	var peggio := [-9.0, ""]
	for x: Array in _punti():
		var p: Vector3 = casa.to_local(x[1])
		var r: float = x[2]
		var dentro := minf(minf(PIANO_X + r - absf(p.x), p.z - (PIANO_Z.x - r)), PIANO_Z.y + r - p.z)
		if dentro > peggio[0]:
			peggio = [dentro, x[0]]
	return peggio


## le parti di lei che cadono nell'inquadratura della camera del gioco (quella vera, col centro spostato)
func _inquadrate() -> Array[String]:
	var out: Array[String] = []
	var piani := camera.get_frustum()
	for x: Array in _punti():
		var fuori := false
		for piano: Plane in piani:
			fuori = fuori or piano.distance_to(x[1]) > float(x[2])
		if not fuori:
			out.append(x[0])
	return out


func _passi(secondi: float) -> void:
	for i in int(secondi * 60.0):
		nonna.passo_mondo(1.0 / 60.0)


func test_alle_mani_non_entra_nel_piano_ne_nell_inquadratura() -> void:
	for azione: String in ["knead", "roll", "shape", "cut", "stir", "plate", "pick"]:
		mani.prova_gesto(azione)
		mani.set_process(false)
		for i in 40:
			camera.call("passo_camera", 0.05)
		var peggio := [-9.0, ""]
		for i in 6:  # per strada, mentre si fa da parte
			_passi(0.25)
			var s := _sul_tavolo()
			if s[0] > peggio[0]:
				peggio = s
		_passi(4.0)
		var fermo := -9.0
		var viste: Array[String] = []
		for i in 24:  # e poi mentre guarda e approva, un minuto scarso
			_passi(0.4)
			fermo = maxf(fermo, _sul_tavolo()[0])
			for v in _inquadrate():
				if not viste.has(v):
					viste.append(v)
		gut.p("%s: sul tavolo per strada %.2f m (%s), poi %.2f m; inquadrate %s; lei %s camera %s" % [azione, peggio[0], peggio[1],
			fermo, viste, casa.to_local(nonna.global_position).snappedf(0.01), casa.to_local(camera.global_position).snappedf(0.01)])
		assert_lt(fermo, 0.0, "%s: niente di lei sopra il tavolo" % azione)
		assert_lt(peggio[0], 0.03, "%s: nemmeno mentre si sposta" % azione)
		assert_eq(viste, [] as Array[String], "%s: fuori dall'inquadratura delle mani" % azione)
		mani.lascia()
		camera.call("passo_camera", 1.0)
