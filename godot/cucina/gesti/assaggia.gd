extends GestoMani
## Assaggiare: il cucchiaio pesca dal tegame, si soffia passando il dito, e si porge alla nonna.

const Mescola := preload("res://cucina/gesti/mescola.gd")
const R := 0.14
const SOFFIO := Vector3(0, 0.15, 0.03)  ## dove il cucchiaio aspetta che si soffi

var _liquido: ShaderMaterial
var _cucchiaio := Node3D.new()
var _sugo: MeshInstance3D
var _vapore: CPUParticles3D
var _fase := 0  ## 0 pesca, 1 soffia, 2 porgi
var _strada := 0.0


func prepara() -> void:
	istruzione = "Affonda il cucchiaio nel tegame e gira piano"
	raggio = 0.22
	alto = 0.19
	piano = 0.08
	centro = Vector3(0, 0.07, -0.01)
	elevazione = 52.0
	frase_fine = "Fammi sentire… Mmh. Mi fido del tuo naso: assaggia anche tu."
	Forme.ombra(self, 0.46, 0.46, Vector3(0, -0.012, 0), 0.6)
	Forme.pezzo(self, Forme.tornio(Mescola.tegame(R), 48), Forme.coccio())
	_liquido = ShaderMaterial.new()
	_liquido.shader = load("res://cucina/liquido.gdshader")
	_liquido.set_shader_parameter(&"raggio", R * 1.02)
	var colori := Mescola.colori(self)
	_liquido.set_shader_parameter(&"chiaro", colori[0])
	_liquido.set_shader_parameter(&"denso", colori[1])
	_liquido.set_shader_parameter(&"addensato", 0.6)
	var disco := PlaneMesh.new()
	disco.size = Vector2.ONE * R * 2.04
	disco.subdivide_width = 30
	disco.subdivide_depth = 30
	Forme.pezzo(self, disco, _liquido, Vector3(0, 0.062, 0))
	add_child(_cucchiaio)
	var legno := Forme.legno()
	var coppa := Forme.pezzo(_cucchiaio, Forme.tornio([Vector2(0.001, -0.012), Vector2(0.024, -0.009), Vector2(0.036, 0.006), Vector2(0.031, 0.006), Vector2(0.02, -0.004), Vector2(0.001, -0.006)], 24), legno)
	coppa.scale.z = 1.25
	var manico := Forme.pezzo(_cucchiaio, Forme.lastra(0.015, 0.2, 0.009, 0.006, 0.002), legno, Vector3(0.078, 0.038, 0.075))
	manico.rotation = Vector3(deg_to_rad(-18.0), deg_to_rad(48.0), 0)
	_sugo = Forme.pezzo(_cucchiaio, Forme.tornio(Forme.sagoma_palla(0.028, 0.006, 6), 20), Forme.materiale(colori[0].lerp(colori[1], 0.5), 0.15), Vector3(0, 0.003, 0))
	_sugo.scale.z = 1.25
	_sugo.visible = false
	_cucchiaio.position = Vector3(-0.07, 0.12, 0.07)
	_vapore = Forme.nuvola(self, 16, 1.4, 0.06, Color(1, 0.97, 0.92, 0.3), Vector3(0, 0.02, 0), 0.08, 14.0, true)
	_vapore.position = SOFFIO + Vector3(0, 0.03, 0)
	_vapore.emitting = false


func muovi(p: Vector3) -> void:
	var d := Vector2(p.x - dito.x, p.z - dito.z)
	super(p)
	if not premuto:
		return
	match _fase:
		0:
			if Vector2(p.x, p.z).length() > R:
				return
			_strada += d.length()
			fatto = maxf(fatto, 0.3 * minf(1.0, _strada / 0.55))
			if _strada >= 0.55:
				_fase = 1
				_strada = 0.0
				_sugo.visible = true
				_vapore.emitting = not calmo
				istruzione = "Scotta! Soffia: passa il dito di qua e di là"
				vibra(20)
		1:
			_strada += absf(d.x)
			fatto = maxf(fatto, 0.3 + 0.5 * minf(1.0, _strada / 1.4))
			if absf(d.x) > 0.004:
				suono(&"soffia", 900)
			_vapore.scale_amount_max = lerpf(1.3, 0.25, minf(1.0, _strada / 1.4))
			if _strada >= 1.4:
				_fase = 2
				_vapore.emitting = false
				istruzione = "Ora porgi il cucchiaio alla nonna: trascina in su"
				vibra(20)
		2:
			fatto = maxf(fatto, 0.8 + 0.2 * clampf((SOFFIO.z + 0.08 - p.z) / 0.24, 0.0, 1.0))
			if fatto >= 0.999:
				suono(&"bicchiere")
				vibra(30)


func guida(t: float) -> Vector3:
	if _fase == 0:
		return Vector3(cos(t * 3.0) * 0.07, piano, sin(t * 3.0) * 0.07)
	if _fase == 1:
		return Vector3(sin(t * 7.0) * 0.1, piano, 0.06)
	return Vector3(0, piano, 0.06 - fmod(t, 1.2) * 0.3)


func _process(delta: float) -> void:
	var meta := _cucchiaio.position
	match _fase:
		0:
			if premuto:
				var q := Vector3(dito.x, 0, dito.z).limit_length(R * 0.65)
				meta = Vector3(q.x, 0.062, q.z)
		1:
			meta = SOFFIO + Vector3(0, sin(Time.get_ticks_msec() * 0.004) * 0.004, 0)
		2:
			var k := clampf((fatto - 0.8) / 0.2, 0.0, 1.0)
			meta = SOFFIO.lerp(Vector3(0, 0.2, -0.17), k)
	_cucchiaio.position = _cucchiaio.position.lerp(meta, 1.0 - exp(-delta * 12.0))
	_liquido.set_shader_parameter(&"mestolo", Vector2(_cucchiaio.position.x, _cucchiaio.position.z))
	_liquido.set_shader_parameter(&"mosso", 0.6 if premuto and _fase == 0 else 0.0)
	_liquido.set_shader_parameter(&"gira", Time.get_ticks_msec() * 0.0002)
