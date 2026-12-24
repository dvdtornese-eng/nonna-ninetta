extends Node3D
## L'erba: vicino alla camera ciuffi di fili veri (maglie di 3 triangoli a filo, due forme), lontano cartelli.
## A gruppi (un rumore decide dove è fitto e alto), quattro forme (materiali/vegetazione/basse.webp),
## fitti dove il suolo disegnato è prato, radi su terra e sterrato, niente su chianche e sentieri (stesse immagini
## che legge lo shader del suolo). In più i papaveri di primavera.

const G := preload("res://mondo/verde/geometrie.gd")
const Campagna := preload("res://mondo/verde/campagna.gd")
const Suolo := preload("res://mondo/verde/suolo_verde.gd")
const Arredi := preload("res://mondo/terra/arredi.gd")
const Orto := preload("res://mondo/verde/orto.gd")
const Macchia := preload("res://mondo/verde/macchia.gd")
const SHADER := preload("res://materiali/vegetazione/erba.gdshader")
const BASSE := "res://materiali/vegetazione/basse.webp"
const FILI := preload("res://materiali/vegetazione/erba_fili.gdshader")
const TERRENO := "res://materiali/terreno/terreno.tres"
const ORTO := Rect2(-21.0, -2.5, 11.2, 7.0) ## m: l'orto accanto alla nonna
const CELLA := 3.0 ## m: i ciuffi vicini si scelgono a riquadri

var materiali: Array[ShaderMaterial] = []
var papaveri: MultiMeshInstance3D
var raggio := 12.0 ## m: entro qui fili veri

var _celle := {} ## Vector2i → [PackedFloat32Array (forme sottili), PackedFloat32Array (forme basse)]
var _vicini: Array[MultiMeshInstance3D] = []
var _capienza := 0
var _occhio := Vector3(1e9, 0, 0)
var _guarda := Vector3.ZERO
var _attesa := 0.0

var _caso := RandomNumberGenerator.new()
var _macchie := FastNoiseLite.new() ## dove l'erba fa gruppo (celle di circa 3 m)
var _specie := FastNoiseLite.new() ## quale forma domina (celle più larghe)


## `respiro`: chiamato fra un pezzo e l'altro per passare al fotogramma dopo (vuoto: tutto subito)
func monta(verdi: Array, secchi: Array, leggera: bool, respiro := Callable()) -> void:
	_caso.seed = 3
	_macchie.seed = 8
	_macchie.frequency = 0.28
	_specie.seed = 21
	_specie.frequency = 0.11
	raggio = 7.5 if leggera else 12.0
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter(&"atlante", load(BASSE))
	mat.set_shader_parameter(&"distanze", Vector2(26, 62) if leggera else Vector2(48, 115))
	mat.set_shader_parameter(&"raggio_fili", raggio)
	_suolo(mat)
	materiali.append(mat)
	var cartello := G.cartello(mat)
	var dove: Array[Transform3D] = []
	var dati := PackedColorArray()
	# a manciate: è il pezzo più lungo del montaggio
	var suolo := Suolo.new()
	var posti: Array = verdi + secchi
	for i in range(0, posti.size(), 500):
		if respiro.is_valid():
			await respiro.call()
		_plastico(suolo, posti.slice(i, i + 500), leggera, dove, dati)
	for c: Array in Macchia.CIUFFI:
		var p := Vector3(c[0], Quote.altezza(c[0], c[1]) - 0.015, c[1])
		var forma := _forma(p, 0.6)
		dove.append(Transform3D(Basis.from_scale(Vector3.ONE * float(c[2])), p))
		dati.append(Color(forma, _caso.randf(), _caso.randf_range(1.0, 1.5), 0.55))
	_ciuffi(cartello, dove, dati, "erba")
	_riquadra(dove, dati)
	if respiro.is_valid():
		await respiro.call()
	# la campagna
	var lontani: Array[Transform3D] = []
	var dati_lontani := PackedColorArray()
	for x in Campagna.erba(leggera):
		var n := _macchie.get_noise_2d(x.origin.x, x.origin.z)
		var forma := _forma(x.origin, 0.3)
		lontani.append(Transform3D(x.basis * (1.0 + 0.6 * n), x.origin))
		dati_lontani.append(Color(forma, _caso.randf(), _caso.randf_range(0.9, 1.4), 0.6))
	_ciuffi(cartello, lontani, dati_lontani, "erba_campagna")
	_riquadra(lontani, dati_lontani)
	if respiro.is_valid():
		await respiro.call()
	_monta_fili(leggera)
	_papaveri(mat, dove, leggera)


## Il colore del suolo: le stesse tessiture del terreno
func _suolo(mat: ShaderMaterial) -> void:
	var terra := load(TERRENO) as ShaderMaterial
	for k: StringName in [&"s_prato", &"s_terra", &"rumore"]:
		mat.set_shader_parameter(k, terra.get_shader_parameter(k))


## Mette ogni ciuffo nel suo riquadro, già scritto come lo vuole il MultiMesh (12 numeri di posto, 4 di dati)
func _riquadra(dove: Array[Transform3D], dati: PackedColorArray) -> void:
	var b := PackedFloat32Array()
	b.resize(16)
	for i in dove.size():
		var x := dove[i]
		var c := dati[i]
		var chiave := Vector2i(floori(x.origin.x / CELLA), floori(x.origin.z / CELLA))
		if not _celle.has(chiave):
			_celle[chiave] = [PackedFloat32Array(), PackedFloat32Array()]
		var giro := Basis(Vector3.UP, c.g * TAU * 3.0)
		G.scrivi(b, 0, Transform3D(giro.scaled(Vector3.ONE * x.basis.get_scale().x), x.origin))
		b[12] = c.r
		b[13] = c.g
		b[14] = c.b
		b[15] = c.a
		var forma := int(c.r) % 2
		var lista: PackedFloat32Array = _celle[chiave][forma]
		lista.append_array(b)
		_celle[chiave][forma] = lista


func _monta_fili(leggera: bool) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = FILI
	mat.set_shader_parameter(&"raggio", raggio)
	_suolo(mat)
	materiali.append(mat)
	_capienza = 700 if leggera else 1800
	for forma in 2:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = G.fili(mat, 40 + forma, (11 if leggera else 16) if forma == 0 else (9 if leggera else 13), forma)
		mm.instance_count = _capienza
		mm.visible_instance_count = 0
		var n := MultiMeshInstance3D.new()
		n.name = "fili%d" % forma
		n.multimesh = mm
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.custom_aabb = AABB(Vector3(-320, -5, -320), Vector3(640, 16, 640))
		add_child(n)
		_vicini.append(n)


func _process(delta: float) -> void:
	_attesa -= delta
	var cam := get_viewport().get_camera_3d()
	if cam == null or _attesa > 0.0 or not is_visible_in_tree() or _vicini.size() < 2:  # ancora in montaggio
		return
	var p := cam.global_position
	var g := -cam.global_basis.z
	if p.distance_squared_to(_occhio) < 0.25 and g.dot(_guarda) > 0.98:
		return
	_attesa = 0.15
	_occhio = p
	_guarda = g
	riempi(p, g)


## Raccoglie nei due MultiMesh i riquadri entro `raggio` e davanti alla camera, dal più vicino
func riempi(p: Vector3, g: Vector3) -> void:
	var piano := Vector2(p.x, p.z)
	var avanti := Vector2(g.x, g.z).normalized()
	var scelte: Array[Vector3] = [] # x, y = riquadro, z = distanza
	# dall'alto i fili non si vedono: il raggio in piano si stringe con l'altezza della camera
	var in_piano := sqrt(maxf(raggio * raggio - pow(maxf(p.y - 0.5, 0.0), 2.0), 0.0))
	var n := ceili(in_piano / CELLA) + 1 if in_piano > 0.0 else -1
	var mio := Vector2i(floori(p.x / CELLA), floori(p.z / CELLA))
	for i in range(-n, n + 1):
		for k in range(-n, n + 1):
			var c := mio + Vector2i(i, k)
			if not _celle.has(c):
				continue
			var verso := (Vector2(c) + Vector2(0.5, 0.5)) * CELLA - piano
			var d := verso.length()
			# guardando quasi dritto in giù contano tutti i riquadri intorno
			if d > in_piano + CELLA * 0.7 or (d > CELLA * 1.6 and g.y > -0.8 and verso.dot(avanti) < d * 0.2):
				continue
			scelte.append(Vector3(c.x, c.y, d))
	scelte.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.z < b.z)
	for forma in 2:
		var buf := PackedFloat32Array()
		for s in scelte:
			buf.append_array(_celle[Vector2i(int(s.x), int(s.y))][forma])
			if buf.size() >= _capienza * 16:
				break
		@warning_ignore("integer_division")
		var quanti := mini(buf.size() / 16, _capienza)
		buf.resize(_capienza * 16)
		var mm := _vicini[forma].multimesh
		mm.buffer = buf
		mm.visible_instance_count = quanti
		_vicini[forma].visible = quanti > 0


func _forma(p: Vector3, terra: float) -> float:
	var s := _specie.get_noise_2d(p.x, p.z) + _caso.randf_range(-0.12, 0.12)
	if _caso.randf() < terra * 0.45:
		return 2.0 # secco con le spighe
	if s < -0.12:
		return 3.0 # erbe a foglia larga
	return 1.0 if s < 0.14 else 0.0


func _plastico(suolo: Suolo, posti: Array, leggera: bool, dove: Array[Transform3D], dati: PackedColorArray) -> void:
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
				voglia = s.x * fitto * 0.3
			if _caso.randf() > voglia * (0.45 if leggera else 1.0) or nelle_cose(p.x, p.z) or Orto.sulla_porca(p.x, p.z):
				continue
			var alto := (0.17 + 0.27 * fitto * s.x + 0.08 * _caso.randf()) * _caso.randf_range(0.75, 1.3)
			if giro > 0:
				alto *= 0.7
			if ORTO.has_point(Vector2(p.x, p.z)): # fra le verdure l'erba resta bassa
				alto *= 0.6
			var forma := _forma(p, s.y)
			dove.append(Transform3D(Basis.from_scale(Vector3.ONE * alto), Vector3(p.x, x.origin.y - 0.015, p.z)))
			dati.append(Color(forma, _caso.randf(), _caso.randf_range(1.0, 1.6) * (1.3 if forma == 1.0 else 1.0), s.x))


## Vero dove sta una cosa posata a terra (cesti, cassette, giare, la rete delle olive: mondo/terra/arredi.gd):
## lì l'erba non nasce, sennò la buca. Il margine è la mezza larghezza di un ciuffo.
static func nelle_cose(x: float, z: float) -> bool:
	for c: Array in Arredi.POSTI:
		# prima la distanza: chiamata per migliaia di ciuffi, il resto su tutte le cose costava un decimo di secondo
		var d := Vector2(x - float(c[2]), z - float(c[3]))
		if d.length_squared() > 4.0:
			continue
		var cosa: StringName = c[1]
		if cosa == &"appeso" or cosa == &"graticcio" or cosa == &"sassi":  # fra i sassi l'erba cresce
			continue
		if cosa == &"rete":
			if d.length() < float(c[5].r) * 0.8:
				return true
			continue
		var mezzo: Vector2 = Arredi.INGOMBRI.get(cosa, Vector2(0.5, 0.5)) * 0.5 + Vector2(0.22, 0.22)
		if cosa == &"panca":
			mezzo.x = float(c[5].get("lunga", 1.5)) * 0.5 + 0.22
		var qui := Basis(Vector3.UP, float(c[4])).inverse() * Vector3(d.x, 0, d.y)
		if absf(qui.x) < mezzo.x and absf(qui.z) < mezzo.y:
			return true
	return false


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
		if absf(macchia) > 0.1 and i % (4 if leggera else 3) == 0:
			var margherita := macchia < 0.0 or _caso.randf() < 0.1 # a chiazze: bianche di qua, rosse di là
			var alto := _caso.randf_range(0.22, 0.34) if margherita else _caso.randf_range(0.36, 0.54)
			fiori.append(Transform3D(Basis.from_scale(Vector3.ONE * alto), x.origin + Vector3(_caso.randf_range(-0.3, 0.3), 0, _caso.randf_range(-0.3, 0.3))))
			dati.append(Color(float(margherita), _caso.randf(), 1, 1))
	papaveri = _ciuffi(G.cartello(rossi), fiori, dati, "papaveri")


func _ciuffi(mesh: Mesh, dove: Array[Transform3D], dati: PackedColorArray, nome: String) -> MultiMeshInstance3D:
	var n := MultiMeshInstance3D.new()
	n.name = nome
	n.multimesh = G.ripeti(mesh, dove, dati)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.extra_cull_margin = 0.5
	add_child(n, true)
	return n
