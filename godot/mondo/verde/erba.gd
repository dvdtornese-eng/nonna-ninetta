extends Node3D
## I ciuffi d'erba: a gruppi (un rumore decide dove è fitto e alto), quattro forme (materiali/vegetazione/basse.webp),
## fitti dove il suolo disegnato è prato, radi su terra e sterrato, niente su chianche e sentieri (stesse immagini
## che legge lo shader del suolo). In più i papaveri di primavera.

const G := preload("res://mondo/verde/geometrie.gd")
const Campagna := preload("res://mondo/verde/campagna.gd")
const Suolo := preload("res://mondo/verde/suolo_verde.gd")
const SHADER := preload("res://materiali/vegetazione/erba.gdshader")
const BASSE := "res://materiali/vegetazione/basse.webp"

var materiali: Array[ShaderMaterial] = []
var papaveri: MultiMeshInstance3D

var _caso := RandomNumberGenerator.new()
var _macchie := FastNoiseLite.new() ## dove l'erba fa gruppo (celle di circa 3 m)
var _specie := FastNoiseLite.new() ## quale forma domina (celle più larghe)


func monta(verdi: Array, secchi: Array, leggera: bool) -> void:
	_caso.seed = 3
	_macchie.seed = 8
	_macchie.frequency = 0.28
	_specie.seed = 21
	_specie.frequency = 0.11
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter(&"atlante", load(BASSE))
	mat.set_shader_parameter(&"distanze", Vector2(26, 62) if leggera else Vector2(48, 115))
	materiali.append(mat)
	var cartello := G.cartello(mat)
	var dove: Array[Transform3D] = []
	var dati := PackedColorArray()
	_plastico(verdi + secchi, leggera, dove, dati)
	_ciuffi(cartello, dove, dati, "erba")
	# la campagna, in due metà (est e ovest): quella fuori vista non si disegna
	var meta: Array = [[[] as Array[Transform3D], PackedColorArray()], [[] as Array[Transform3D], PackedColorArray()]]
	for x in Campagna.erba(leggera):
		var lato := int(x.origin.x > 4.0 and not leggera)
		var n := _macchie.get_noise_2d(x.origin.x, x.origin.z)
		var forma := _forma(x.origin, 0.3)
		meta[lato][0].append(Transform3D(x.basis * (1.0 + 0.6 * n), x.origin))
		meta[lato][1] = meta[lato][1] + PackedColorArray([Color(forma, _caso.randf(), _caso.randf_range(0.9, 1.4), 0.6)])
	for m: Array in meta:
		var parte: Array[Transform3D] = m[0]
		if not parte.is_empty():
			_ciuffi(cartello, parte, m[1], "erba_campagna")
	_papaveri(mat, dove, leggera)


func _forma(p: Vector3, terra: float) -> float:
	var s := _specie.get_noise_2d(p.x, p.z) + _caso.randf_range(-0.12, 0.12)
	if _caso.randf() < terra * 0.45:
		return 2.0 # secco con le spighe
	if s < -0.12:
		return 3.0 # erbe a foglia larga
	return 1.0 if s < 0.14 else 0.0


func _plastico(posti: Array, leggera: bool, dove: Array[Transform3D], dati: PackedColorArray) -> void:
	var suolo := Suolo.new()
	for x: Transform3D in posti:
		for giro in 3: # il posto del modello, più due compagni dove il prato è fitto
			var p := x.origin
			if giro > 0:
				p += Vector3(_caso.randf_range(-0.45, 0.45), 0, _caso.randf_range(-0.45, 0.45))
			# tolti quelli che finirebbero in mare (la riva ha cale e promontori, D-107)
			if Quote.altezza(p.x, p.z + 1.8) < Quote.MARE_Y + 1.2:
				continue
			var s := suolo.in_punto(p.x, p.z) # prato, terra+sterrato, duro (chianche e sentieri)
			if s.z > 0.22:
				continue
			var n := _macchie.get_noise_2d(p.x, p.z)
			var fitto := smoothstep(-0.25, 0.3, n)
			var voglia := s.x * (0.35 + 0.75 * fitto) + s.y * 0.25 * fitto
			if giro > 0:
				voglia = s.x * fitto * 0.55
			if _caso.randf() > voglia * (0.45 if leggera else 1.0):
				continue
			var alto := (0.17 + 0.27 * fitto * s.x + 0.08 * _caso.randf()) * _caso.randf_range(0.75, 1.3)
			if giro > 0:
				alto *= 0.7
			var forma := _forma(p, s.y)
			dove.append(Transform3D(Basis.from_scale(Vector3.ONE * alto), Vector3(p.x, x.origin.y - 0.015, p.z)))
			dati.append(Color(forma, _caso.randf(), _caso.randf_range(1.0, 1.6) * (1.3 if forma == 1.0 else 1.0), s.x))


func _papaveri(erba: ShaderMaterial, base: Array[Transform3D], leggera: bool) -> void:
	var rossi := erba.duplicate() as ShaderMaterial
	rossi.set_shader_parameter(&"papavero", true)
	rossi.set_shader_parameter(&"larghezza", 0.6)
	rossi.set_shader_parameter(&"piega", 0.09)
	materiali.append(rossi)
	var fiori: Array[Transform3D] = []
	var dati := PackedColorArray()
	var posti: Array = base + Campagna.erba(leggera)
	for i in posti.size():
		var x: Transform3D = posti[i]
		var macchia := sin(x.origin.x * 0.21) * sin(x.origin.z * 0.17 + 1.3)
		if macchia > 0.12 and i % (4 if leggera else 1) == 0:
			var alto := _caso.randf_range(0.32, 0.5)
			fiori.append(Transform3D(Basis.from_scale(Vector3.ONE * alto), x.origin + Vector3(_caso.randf_range(-0.3, 0.3), 0, _caso.randf_range(-0.3, 0.3))))
			dati.append(Color(0, _caso.randf(), 1, 1))
	papaveri = _ciuffi(G.cartello(rossi), fiori, dati, "papaveri")


func _ciuffi(mesh: Mesh, dove: Array[Transform3D], dati: PackedColorArray, nome: String) -> MultiMeshInstance3D:
	var n := MultiMeshInstance3D.new()
	n.name = nome
	n.multimesh = G.ripeti(mesh, dove, dati)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.extra_cull_margin = 0.5
	add_child(n, true)
	return n
