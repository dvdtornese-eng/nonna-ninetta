extends GestoMani
## Stendere: il mattarello segue il dito e la sfoglia si allarga nel verso in cui passa.

## la vista parte vicina alla pasta e si allarga una volta sola, quando la sfoglia è cresciuta
const VICINO := 0.235
const LARGO := 0.285
const ALTO_PANETTO := 3.4  ## quante volte il disco è più alto quando è ancora un panetto

var _sfoglia: MeshInstance3D
var _sotto: MeshInstance3D  ## l'ombra di contatto, che si allarga con la sfoglia
var _matterello := Node3D.new()
var _rullo: Node3D
var _verso := 0.0
var _tratto := 0.0
var _largo := Vector2(1.0, 1.0)
var _tagli: Node3D  ## le strisce, quando il passo dice di tagliare la sfoglia
var _tinta := Color.WHITE
var _pasta: StandardMaterial3D


func prepara() -> void:
	istruzione = "Stendi: mattarello su e giù"
	raggio = VICINO
	alto = 0.19
	piano = 0.04
	elevazione = 62.0
	spianatoia(0.66, 0.5)
	_tinta = (load("res://cucina/gesti/impasta.gd") as GDScript).call(&"tinte_pasta", self)[1]
	var pasta := Forme.materiale(Color.WHITE, 0.86)
	pasta.vertex_color_use_as_albedo = true
	pasta.vertex_color_is_srgb = true
	pasta.albedo_texture = Forme.grana("sfoglia")
	pasta.albedo_color = Color(1.06, 1.06, 1.08)  # la grana scurisce: si ridà luce e un filo di pallore
	pasta.roughness = 0.72
	pasta.uv1_triplanar = true
	pasta.uv1_scale = Vector3.ONE * 3.6
	pasta.cull_mode = BaseMaterial3D.CULL_DISABLED
	_sotto = Forme.ombra(self, 0.27, 0.27, Vector3(0.006, 0.0006, 0.006), 0.55)
	_sfoglia = Forme.pezzo(self, _foglio(_tinta), pasta, Vector3(0, 0.001, 0))
	_sfoglia.scale = Vector3(1.0, ALTO_PANETTO, 0.9)
	# la semola sulla sfoglia, che si allarga con lei
	var polvere := Forme.granelli(_sfoglia, 150, 0.075, 0.075, Color("fbf4e2"), 0.0017, 13, 0.0118)
	polvere.name = "Polvere"
	Forme.granelli(self, 240, 0.3, 0.23, Color("f3e7c8"), 0.0036, 17)
	_pasta = pasta
	add_child(_matterello)
	_rullo = Node3D.new()
	_matterello.add_child(_rullo)
	# corto quanto basta perché i manici, con le mani sopra, stiano nello schermo di un telefono
	var sagoma := [Vector2(0.001, -0.218), Vector2(0.012, -0.216), Vector2(0.0145, -0.18), Vector2(0.0095, -0.156), Vector2(0.026, -0.148), Vector2(0.0275, 0.0),
		Vector2(0.026, 0.148), Vector2(0.0095, 0.156), Vector2(0.0145, 0.18), Vector2(0.012, 0.216), Vector2(0.001, 0.218)]
	var m := Forme.pezzo(_rullo, Forme.tornio(sagoma, 24), Forme.legno())
	m.rotation.z = deg_to_rad(90.0)
	_matterello.position = Vector3(0, 0.07, 0.13)
	_mani_sul_mattarello(1.0)


## Le due mani sui manici: seguono il mattarello; finito, si posano ai lati della sfoglia
func _mani_sul_mattarello(delta: float) -> void:
	for lato: int in [1, -1]:
		if fatto >= 1.0:
			porta_mano(lato, &"conca", &"palmo", Vector3(0.255 * lato, 0.026, 0.14), ManiNonna.base_mano(lato, 34.0, 0.0, -22.0), delta, 7.0)
		else:
			# il pugno chiuso sul pomello, il pollice verso il rullo, le nocche avanti
			impugna(lato, _matterello.position + Vector3(0.188 * lato, 0.0, 0.0), Vector3(-lato, 0, 0), Vector3(-0.12 * lato, -0.5, -1.0), delta, 30.0)


## Quanto il bordo sta in fuori a quell'angolo: tirata a mano non è mai un cerchio
static func _orlo(a: float) -> float:
	return 1.0 + 0.045 * sin(a * 3.0 + 1.7) + 0.028 * sin(a * 7.0 + 0.4) + 0.012 * sin(a * 17.0)


## Il chiaro della sfoglia tirata: crema, ma la pasta verde resta verde
static func _chiaro(tinta: Color) -> Color:
	return tinta.lightened(0.3) if tinta.g > tinta.r else Color("f3e4b4")


## La sfoglia: piatta sopra, orlo tondo e irregolare; spessore che va e viene e un poco di farina rimasta
static func _foglio(tinta: Color) -> ArrayMesh:
	var r := FastNoiseLite.new()
	r.seed = 41
	r.frequency = 30.0
	var anelli := [0.0, 0.16, 0.31, 0.45, 0.58, 0.69, 0.78, 0.855, 0.915, 0.955, 0.98, 0.995, 1.0]
	var spicchi := 96
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in anelli.size():
		for j in spicchi:
			var a := TAU * j / spicchi
			var k: float = anelli[i]
			var raggio_pasta := 0.107 * lerpf(1.0, _orlo(a), k * k)
			var x := cos(a) * raggio_pasta * k
			var z := sin(a) * raggio_pasta * k
			var alta := 0.011 * sqrt(maxf(0.0, 1.0 - pow(k, 9.0))) + r.get_noise_2d(x, z) * 0.0016 * (1.0 - k * k) + 0.0006
			var farina := clampf((r.get_noise_2d(x * 2.6 + 3.0, z * 2.6) - 0.16) * 2.0, 0.0, 0.55)
			var c := tinta.lerp(_chiaro(tinta), 0.3 + 0.16 * (1.0 - k)).darkened(0.09 * smoothstep(0.86, 1.0, k))
			c = c.darkened(maxf(0.0, r.get_noise_2d(x * 0.9, z * 0.9 + 7.0)) * 0.16)
			st.set_color(c.lerp(Color("fbf3de"), farina))
			st.add_vertex(Vector3(x, alta, z))
	for i in anelli.size() - 1:
		for j in spicchi:
			var a := i * spicchi + j
			var b := i * spicchi + (j + 1) % spicchi
			for v: int in [a, a + spicchi, b, b, a + spicchi, b + spicchi]:
				st.add_index(v)
	st.generate_normals()
	return st.commit()


## Finita la sfoglia, se il passo dice «a strisce» la si taglia: le strisce si staccano una dall'altra
func _affetta() -> void:
	if _tagli != null or not ha_parola(["strisc", "tagliatell", "nastri", "quadr"]):
		return
	_tagli = Node3D.new()
	add_child(_tagli)
	var largo := 0.108 * _sfoglia.scale.x
	var fondo := 0.108 * _sfoglia.scale.z
	var strisce := 15
	var passo_x := 2.0 * largo / strisce
	for i in strisce:
		var x := -largo + passo_x * (i + 0.5)
		var lungo := 2.0 * fondo * sqrt(maxf(0.08, 1.0 - pow(x / largo, 2.0))) * 0.96
		var asse := func(t: float) -> Vector3:
			return Vector3(sin(t * 6.0 + i * 1.7) * 0.0022, 0.0032 + sin(t * 11.0 + i) * 0.0008, (t - 0.5) * lungo)
		var mezzo := func(t: float) -> Vector3:
			return Vector3(passo_x * 0.4 * (1.0 + 0.08 * sin(t * 23.0 + i * 2.9)), 0, 0)
		var m := Forme.pezzo(_tagli, Cibo.nastro(20, asse, mezzo, _tinta.lerp(_chiaro(_tinta), 0.35), _tinta.darkened(0.08), 0.06), _pasta)
		# si allargano un poco, come quando si passa la mano infarinata
		m.position.x = x * 1.04
		if not calmo and is_inside_tree():
			m.position.x = x
			m.create_tween().tween_property(m, "position:x", x * 1.1, 0.35).set_delay(0.025 * i).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_sfoglia.visible = false
	_sotto.visible = true
	suono(&"coltello", 100)


func muovi(p: Vector3) -> void:
	var d := Vector2(p.x - dito.x, p.z - dito.z)
	super(p)
	if not premuto or absf(p.x) > 0.24 or absf(p.z) > 0.2:
		return
	# il mattarello gira nel verso del passaggio; si allarga di più lungo quel verso
	var lungo := d.length()
	if lungo < 0.001:
		return
	avanza(lungo / 2.6)
	_tratto += lungo
	_largo += Vector2(absf(d.x), absf(d.y)) * 0.45
	_rullo.rotation.x += d.y / 0.029
	if _tratto > 0.22:
		_tratto = 0.0
		# la farina si alza da sotto il mattarello, ora da un capo ora dall'altro
		sbuffo(&"farina", Vector3(_matterello.position.x + randf_range(-0.13, 0.13), 0.02, _matterello.position.z), Color(1, 0.97, 0.9))
		suono(&"mattarello", 350)
		suono(&"spolvera", 900)
		vibra(8)


func guida(t: float) -> Vector3:
	return Vector3(sin(t * 0.9) * 0.05, piano, sin(t * 3.6) * 0.13)


func _process(delta: float) -> void:
	var meta := Vector3(dito.x, 0.0, dito.z) if premuto else Vector3(_matterello.position.x, 0, _matterello.position.z)
	meta.x = clampf(meta.x, -0.06, 0.06)
	meta.y = 0.0285 + 0.011 * _sfoglia.scale.y if premuto else 0.066
	_matterello.position = _matterello.position.lerp(meta, 1.0 - exp(-delta * 18.0))
	var k := 1.0 + fatto * 0.95
	var forma := _largo / maxf(_largo.x, _largo.y)
	# il panetto si abbassa subito sotto il mattarello e poi si assottiglia fino a un velo
	var alta := lerpf(ALTO_PANETTO, 0.34, sqrt(fatto))
	var voluta := Vector3(k * lerpf(forma.x, 1.0, 0.5 + fatto * 0.5), alta, k * lerpf(forma.y, 1.0, 0.5 + fatto * 0.5) * lerpf(0.9, 1.0, fatto))
	_sfoglia.scale = _sfoglia.scale.lerp(voluta, 1.0 - exp(-delta * 10.0))
	_sotto.scale = Vector3(_sfoglia.scale.x, 1.0, _sfoglia.scale.z)
	raggio = VICINO if fatto < 0.35 else LARGO
	if fatto >= 1.0:
		# si scosta e fa vedere la sfoglia (e le strisce, che arrivano più in giù)
		_matterello.position.z = minf(0.25 if _tagli else 0.235, _matterello.position.z + delta)
		_affetta()
	_mani_sul_mattarello(delta)
