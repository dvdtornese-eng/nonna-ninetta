class_name FuocoCasa
extends Node3D
## Il focolare e il forno: lingue di fiamma, bagliore, faville, e le fiammelle delle lampade.

const FIAMMA := preload("res://materiali/interni/fiamma.gdshader")
const ALONE := preload("res://materiali/interni/alone.gdshader")

var intensita := {&"focolare": 1.0, &"forno": 0.85}
var tremolio := 1.0
var _fiamme: Array[Dictionary] = []  ## {mat, nodo, quale, base}
var _aloni: Array[Dictionary] = []  ## {mat, quale, forza}
var _faville: CPUParticles3D


func _init(brace: Vector3, bocca: Vector3, fuori_forno: Vector3, leggera: bool) -> void:
	name = "Fuoco"
	# focolare: un fuoco vero che abbraccia la pentola, alto dietro e basso davanti (in leggera tre lingue). Le punte
	# restano sotto l'orlo: più alte arrivavano alla mano della nonna che mescola e pareva nel fuoco
	var posti := [Vector3(0.0, 0.0, 0.08), Vector3(-0.13, -0.005, 0.02), Vector3(0.14, -0.01, 0.0), Vector3(0.02, 0.0, -0.11),
		Vector3(-0.08, 0.0, -0.08), Vector3(0.1, 0.0, -0.07)]
	var alti := [0.22, 0.26, 0.24, 0.36, 0.3, 0.28]
	for i in (3 if leggera else 6):
		_lingua(brace + posti[i], Vector2(0.27, alti[i]), &"focolare", i * 0.37 + 0.1)
	_alone(brace + Vector3(0, 0.08, 0.1), 0.95, Color(1.0, 0.42, 0.1), &"focolare", 0.34)
	if not leggera:
		_alone(brace + Vector3(0, 0.3, -0.3), 1.7, Color(1.0, 0.33, 0.07), &"focolare", 0.13)  # il riverbero sul fondo nero
	# forno: il fuoco sta in fondo alla camera, visto dalla bocca
	var dentro := bocca - fuori_forno * 0.36
	for i in (2 if leggera else 3):
		var lato := fuori_forno.cross(Vector3.UP) * (i - 1) * 0.09
		_lingua(Vector3(dentro.x, 0.96, dentro.z) + lato, Vector2(0.16, 0.18 + 0.05 * (i % 2)), &"forno", i * 0.53 + 0.4)
	_alone(Vector3(dentro.x, 1.03, dentro.z), 0.55, Color(1.0, 0.4, 0.08), &"forno", 0.9)
	_alone(bocca - fuori_forno * 0.1 + Vector3(0, 0.02, 0), 0.6, Color(1.0, 0.45, 0.12), &"forno", 0.22)
	if not leggera:
		_faville = _fai_faville(brace)


func _lingua(dove: Vector3, misura: Vector2, quale: StringName, seme: float) -> void:
	var q := QuadMesh.new()
	q.size = misura
	q.center_offset = Vector3(0, misura.y * 0.5, 0)
	var m := ShaderMaterial.new()
	m.shader = FIAMMA
	m.set_shader_parameter("seme", seme)
	m.render_priority = 2
	var n := MeshInstance3D.new()
	n.mesh = q
	n.material_override = m
	n.position = dove
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	_fiamme.append({"mat": m, "nodo": n, "quale": quale})


func _alone(dove: Vector3, lato: float, colore: Color, quale: StringName, forza: float) -> void:
	var q := QuadMesh.new()
	q.size = Vector2.ONE * lato
	var m := ShaderMaterial.new()
	m.shader = ALONE
	m.set_shader_parameter("colore", colore)
	m.render_priority = 1
	var n := MeshInstance3D.new()
	n.mesh = q
	n.material_override = m
	n.position = dove
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	_aloni.append({"mat": m, "quale": quale, "forza": forza, "nodo": n})


## un puntino tondo e sfumato (senza, da vicino le faville sono quadratini)
func _punto_di_luce() -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.35, Color(1, 0.9, 0.7, 0.75))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = 16
	t.height = 16
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	return t


func _fai_faville(dove: Vector3) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.009, 0.009)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(1.0, 0.55, 0.15)
	m.vertex_color_use_as_albedo = true  # senza, non si spengono salendo
	m.albedo_texture = _punto_di_luce()
	q.material = m
	p.mesh = q
	p.amount = 14
	p.lifetime = 1.3
	p.position = dove + Vector3(0, 0.05, 0.02)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.09
	p.direction = Vector3.UP
	p.spread = 18.0
	p.initial_velocity_min = 0.25
	p.initial_velocity_max = 0.7
	p.gravity = Vector3(0, 0.15, -0.1)
	p.scale_amount_min = 0.4
	p.scale_amount_max = 1.3
	var sfuma := Gradient.new()
	sfuma.set_color(0, Color(1, 1, 1, 1))
	sfuma.set_color(1, Color(1, 0.3, 0.1, 0))
	p.color_ramp = sfuma
	p.randomness = 0.6
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-0.5, -0.1, -0.5), Vector3(1, 1.6, 1))
	add_child(p)
	return p


func aggiorna(t: float, calmo: bool) -> void:
	tremolio = 1.0 if calmo else 0.93 + 0.11 * sin(t * 17.0) * sin(t * 5.3 + 1.0) + 0.06 * sin(t * 29.0) + 0.05 * sin(t * 7.7)
	for f in _fiamme:
		var k: float = intensita[f.quale]
		(f.nodo as MeshInstance3D).visible = k > 0.02
		f.mat.set_shader_parameter("tempo", fmod(t, 600.0))
		f.mat.set_shader_parameter("forza", (0.55 + 0.55 * k) * tremolio * minf(1.0, k * 3.0))
	for a in _aloni:
		var k: float = intensita[a.quale]
		(a.nodo as MeshInstance3D).visible = k > 0.02
		a.mat.set_shader_parameter("forza", a.forza * k * tremolio)
	if _faville:
		_faville.emitting = intensita[&"focolare"] > 0.1
