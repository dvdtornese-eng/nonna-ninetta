extends Node3D
## Il fuoco sotto la pentola del gesto: lingue basse tutt'attorno al fondo, più alte dietro, che non entrano mai
## nella pentola (quelle del focolare di casa, alte, la attraversavano: durante il gesto si spengono).

const LINGUE := 11

var _spente: Array[VisualInstance3D] = []  ## le lingue e le faville di casa tolte dalla vista
var _lingue: Array[MeshInstance3D] = []


## Più o meno alto (1 = com'è di solito): riscalda.gd lo alza sventolando
func ravviva(quanto: float) -> void:
	for n in _lingue:
		n.scale.y = quanto


## `raggio` della pentola; il fondo sta in y = 0 del gesto
func prepara(raggio: float, calmo: bool) -> void:
	var sh: Shader = load("res://cucina/fiamma_bassa.gdshader")
	var caso := RandomNumberGenerator.new()
	caso.seed = 5
	for i in LINGUE:
		# il davanti è verso chi guarda (+z): lì le lingue restano basse per non coprire la pentola
		var a := TAU * (i + 0.5) / LINGUE + caso.randf_range(-0.12, 0.12)
		var davanti := clampf(sin(a), -1.0, 1.0)
		var alta := lerpf(0.19, 0.105, (davanti + 1.0) / 2.0) * caso.randf_range(0.85, 1.15)
		var q := QuadMesh.new()
		q.size = Vector2(0.085, alta)
		q.center_offset = Vector3(0, alta * 0.5, 0)
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter(&"seme", caso.randf())
		m.set_shader_parameter(&"mosso", 0.0 if calmo else 1.0)
		var n := Forme.pezzo(self, q, m, Vector3(cos(a), 0, sin(a)) * raggio * 1.08)
		n.position.y = -0.085
		n.custom_aabb = AABB(Vector3(-0.1, -0.02, -0.1), Vector3(0.2, 0.3, 0.2))
		_lingue.append(n)
	# il riverbero della brace sotto
	var alone := Forme.ombra(self, raggio * 3.3, raggio * 3.3, Vector3(0, -0.082, 0), 1.0)
	var mat := alone.material_override as StandardMaterial3D
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	(mat.albedo_texture as GradientTexture2D).gradient.colors = PackedColorArray([Color(1.0, 0.42, 0.06, 0.75), Color(0.9, 0.24, 0.02, 0.45), Color(0.6, 0.1, 0.0, 0.0)])


## Toglie dalla vista le lingue del focolare vicine alla pentola (non si tocca la casa: tornano com'erano)
func spegni_casa(casa: Node, vicino: Vector3) -> void:
	var fuoco := casa.find_child("Fuoco", true, false)
	if fuoco == null:
		return
	for n: Node in fuoco.get_children():
		var m := n as VisualInstance3D
		if m == null or m.global_position.distance_to(vicino) >= 0.8:
			continue
		# le lingue, e le faville che salivano davanti al tegame: parevano fiammelle sopra l'olio
		var lingua := m is MeshInstance3D and (m as MeshInstance3D).material_override is ShaderMaterial \
			and ((m as MeshInstance3D).material_override as ShaderMaterial).shader == FuocoCasa.FIAMMA
		if lingua or m is CPUParticles3D:
			m.layers = 0
			_spente.append(m)


func _exit_tree() -> void:
	for m in _spente:
		if is_instance_valid(m):
			m.layers = 1
