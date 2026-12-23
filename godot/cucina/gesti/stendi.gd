extends GestoMani
## Stendere: il mattarello segue il dito e la sfoglia si allarga nel verso in cui passa.

## la vista parte vicina alla pasta e si allarga una volta sola, quando la sfoglia è cresciuta
const VICINO := 0.235
const LARGO := 0.285

var _sfoglia: MeshInstance3D
var _sotto: MeshInstance3D  ## l'ombra di contatto, che si allarga con la sfoglia
var _matterello := Node3D.new()
var _rullo: Node3D
var _verso := 0.0
var _tratto := 0.0
var _largo := Vector2(1.0, 1.0)
var _tagli: Node3D  ## le strisce, quando il passo dice di tagliare la sfoglia


func prepara() -> void:
	istruzione = "Stendi: mattarello su e giù"
	raggio = VICINO
	alto = 0.19
	piano = 0.04
	elevazione = 62.0
	spianatoia(0.66, 0.5)
	var bordo: Array = [Vector2(0.001, 0.016), Vector2(0.06, 0.016), Vector2(0.09, 0.013), Vector2(0.104, 0.007), Vector2(0.108, 0.0005)]
	bordo.reverse()
	var st := Forme.tornio(bordo, 48)
	var pasta := Forme.materiale((load("res://cucina/gesti/impasta.gd") as GDScript).call(&"tinte_pasta", self)[1], 0.82)
	pasta.albedo_texture = Forme.tessitura("sfoglia", Color("d9c9a8"), Color.WHITE, Vector2.ONE, 0.1)
	pasta.uv1_triplanar = true
	pasta.uv1_scale = Vector3.ONE * 5.0
	pasta.cull_mode = BaseMaterial3D.CULL_DISABLED
	_sotto = Forme.ombra(self, 0.27, 0.27, Vector3(0.006, 0.0006, 0.006), 0.5)
	_sfoglia = Forme.pezzo(self, st, pasta, Vector3(0, 0.001, 0))
	_sfoglia.scale = Vector3(1.0, 1.8, 0.85)
	add_child(_matterello)
	_rullo = Node3D.new()
	_matterello.add_child(_rullo)
	var sagoma := [Vector2(0.001, -0.25), Vector2(0.011, -0.248), Vector2(0.013, -0.21), Vector2(0.009, -0.18), Vector2(0.027, -0.172), Vector2(0.029, 0.0),
		Vector2(0.027, 0.172), Vector2(0.009, 0.18), Vector2(0.013, 0.21), Vector2(0.011, 0.248), Vector2(0.001, 0.25)]
	var m := Forme.pezzo(_rullo, Forme.tornio(sagoma, 24), Forme.legno())
	m.rotation.z = deg_to_rad(90.0)
	_matterello.position = Vector3(0, 0.07, 0.13)


## Finita la sfoglia, se il passo dice «a strisce» si vedono i tagli
func _affetta() -> void:
	if _tagli != null or not ha_parola(["strisc", "tagliatell", "nastri", "quadr"]):
		return
	_tagli = Node3D.new()
	add_child(_tagli)
	var solco := Forme.materiale(Color("8a6a35"), 0.9)
	var largo := 0.108 * _sfoglia.scale.x
	var fondo := 0.108 * _sfoglia.scale.z
	for i in range(-3, 4):
		var x := i * largo / 4.0
		var lungo := 2.0 * fondo * sqrt(maxf(0.0, 1.0 - pow(x / largo, 2.0))) * 0.94
		Forme.pezzo(_tagli, Forme.lastra(0.004, lungo, 0.002, 0.0015, 0.0005), solco, Vector3(x, 0.0095, 0))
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
	meta.y = 0.029 + 0.022 * (1.0 - fatto) if premuto else 0.07
	_matterello.position = _matterello.position.lerp(meta, 1.0 - exp(-delta * 18.0))
	var k := 1.0 + fatto * 0.95
	var forma := _largo / maxf(_largo.x, _largo.y)
	var voluta := Vector3(k * lerpf(forma.x, 1.0, 0.5 + fatto * 0.5), lerpf(1.8, 0.45, fatto), k * lerpf(forma.y, 1.0, 0.5 + fatto * 0.5) * lerpf(0.85, 1.0, fatto))
	_sfoglia.scale = _sfoglia.scale.lerp(voluta, 1.0 - exp(-delta * 10.0))
	_sotto.scale = Vector3(_sfoglia.scale.x, 1.0, _sfoglia.scale.z)
	raggio = VICINO if fatto < 0.35 else LARGO
	if fatto >= 1.0:
		_matterello.position.z = minf(0.19, _matterello.position.z + delta)  # si scosta e fa vedere la sfoglia
		_affetta()
