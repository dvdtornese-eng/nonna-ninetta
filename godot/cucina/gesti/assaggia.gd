extends GestoMani
## Assaggiare: il cucchiaio pesca dal tegame, si soffia passando il dito, e si porge alla nonna.

const Mescola := preload("res://cucina/gesti/mescola.gd")
const R := 0.14
const SOFFIO := Vector3(0, 0.15, 0.03)  ## dove il cucchiaio aspetta che si soffi

var _liquido: ShaderMaterial
var _cucchiaio := Node3D.new()
var _sugo: MeshInstance3D
var _manico: MeshInstance3D
var _vapore: CPUParticles3D
var _fase := 0  ## 0 pesca, 1 soffia, 2 porgi
var _strada := 0.0


func prepara() -> void:
	istruzione = "Gira piano il cucchiaio"
	raggio = 0.23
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
	# la pasta si assaggia dall'acqua salata, non dal sugo
	var in_acqua := ha_parola(["acqua"]) and Cibo.quali(testo_passo(), [&"sagne", &"orecchietta", &"gnocchi", &"tria"]).size() > 0
	var colori := [Color("d9d2ae"), Color("c9bd8c")] if in_acqua or Cibo.dice(ricetta_nome, "lesso\\b") else Mescola.colori(self)
	_liquido.set_shader_parameter(&"chiaro", colori[0])
	_liquido.set_shader_parameter(&"denso", colori[1])
	_liquido.set_shader_parameter(&"addensato", 0.6)
	var disco := PlaneMesh.new()
	disco.size = Vector2.ONE * R * 2.04
	disco.subdivide_width = 30
	disco.subdivide_depth = 30
	Forme.pezzo(self, disco, _liquido, Vector3(0, 0.062, 0))
	var pasta: StringName = cibo([&"sagne", &"orecchietta", &"gnocchi", &"tria"]) if in_acqua else &""
	if pasta == &"sagne":  # lunghe e attorcigliate: poche e distese, sennò parevano scaglie
		var mm := Cibo.mucchio(self, pasta, 4).multimesh
		for i in 4:
			var a := TAU * i / 4.0 + 0.6
			var giro := Basis(Vector3.UP, -a - PI / 2.0 + 0.15).scaled_local(Vector3(1.05, 1.3, 1.3))
			mm.set_instance_transform(i, Transform3D(giro, Vector3(cos(a) * R * 0.56, 0.065, sin(a) * R * 0.56)))
			mm.set_instance_color(i, Color(1.02, 0.86, 0.62))
	elif pasta != &"":
		Cibo.spargi(Cibo.mucchio(self, pasta, 9), R * 0.72, 0.064)
	# il pesce che si sta cuocendo si vede anche quando si assaggia
	var mare := Cibo.quali("%s, %s, %s" % [testo_passo(), ricetta_nome, ingredienti], Cibo.PESCI)
	if pasta == &"" and not mare.is_empty():
		Cibo.spargi(Cibo.mucchio(self, mare[0], 3), R * 0.6, 0.066)
	add_child(_cucchiaio)
	var legno := Forme.legno()
	var coppa := Forme.pezzo(_cucchiaio, Forme.tornio([Vector2(0.001, -0.014), Vector2(0.026, -0.01), Vector2(0.039, 0.006), Vector2(0.033, 0.007), Vector2(0.022, 0.0), Vector2(0.001, -0.002)], 24), legno)
	coppa.scale.z = 1.25
	_manico = Forme.pezzo(_cucchiaio, Forme.lastra(0.018, 0.19, 0.015, 0.008, 0.005), legno, Vector3(0.038, 0.038, 0.096))
	_manico.rotation = Vector3(deg_to_rad(-18.0), deg_to_rad(22.0), 0)
	# il boccone sta colmo nel cucchiaio, più chiaro del tegame: si vede che è pieno
	_sugo = Forme.pezzo(_cucchiaio, Forme.tornio(Forme.sagoma_palla(0.031, 0.012, 8), 20), Forme.materiale((colori[0] as Color).lightened(0.18), 0.2), Vector3(0, 0.005, 0))
	if pasta != &"":
		var boccone := Forme.pezzo(_sugo, Cibo.maglia(pasta), Cibo.materiale(0.5), Vector3(0, 0.012, 0))
		boccone.scale = Vector3.ONE * 0.6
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
				istruzione = "Porgilo alla nonna: trascina in su"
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
				meta = Vector3(q.x, 0.071, q.z)  # l'orlo e il fondo stanno sopra il sugo, sennò pare un anello
		1:
			meta = SOFFIO + Vector3(0, sin(Time.get_ticks_msec() * 0.004) * 0.004, 0)
		2:
			var k := clampf((fatto - 0.8) / 0.2, 0.0, 1.0)
			meta = SOFFIO.lerp(Vector3(0, 0.2, -0.17), k)
	_cucchiaio.position = _cucchiaio.position.lerp(meta, 1.0 - exp(-delta * 12.0))
	# la destra tiene il cucchiaio per il manico, anche mentre lo porge
	var lungo := _manico.basis.z
	impugna(1, _cucchiaio.position + _manico.position + lungo * 0.055, -lungo, Vector3(-0.9, -0.35, -0.25), delta, 20.0)
	_liquido.set_shader_parameter(&"mestolo", Vector2(_cucchiaio.position.x, _cucchiaio.position.z))
	_liquido.set_shader_parameter(&"mosso", 0.6 if premuto and _fase == 0 else 0.0)
	_liquido.set_shader_parameter(&"gira", Time.get_ticks_msec() * 0.0002)
