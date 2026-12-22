class_name BoccaForno
extends Node3D
## La bocca del forno del banco di ripiego (quando la casa non è ancora arrivata): arco di conci e bagliore del fuoco.

const FIAMMA := "shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float forza = 0.85;
float h(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
float r(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	float n = r(vec2(UV.x * 9.0, UV.y * 5.0 + TIME * 2.6)) * 0.65 + r(vec2(UV.x * 21.0, UV.y * 13.0 + TIME * 4.3)) * 0.35;
	float basso = 1.0 - UV.y;
	float f = clamp((n + 0.15 - basso * 1.15) * 1.8, 0.0, 1.0) * forza;
	float brace = smoothstep(0.84, 0.97, UV.y) * (0.5 + 0.5 * r(vec2(UV.x * 30.0, TIME))) * forza;
	vec3 c = mix(vec3(0.035, 0.015, 0.008), vec3(0.85, 0.2, 0.02), f);
	c = mix(c, vec3(1.0, 0.72, 0.22), clamp(f * f * f + brace, 0.0, 1.0));
	ALBEDO = c;
}"
const MEZZO := 0.17   ## metri, mezza larghezza della bocca
const DRITTO := 0.17  ## altezza dei piedritti, poi il mezzo tondo
const CONCIO := 0.07

var _fuoco := ShaderMaterial.new()


## `bocca` = soglia (coordinate della casa), `fuori` = verso la stanza
func _init(bocca: Vector3, fuori: Vector3) -> void:
	name = "BoccaForno"
	position = bocca + fuori * 0.013
	position.y = 0.952
	basis = Basis(Vector3.UP.cross(fuori), Vector3.UP, fuori)
	var sh := Shader.new()
	sh.code = FIAMMA
	_fuoco.shader = sh
	_metti(_apertura(), _fuoco)
	var pietra := StandardMaterial3D.new()
	pietra.vertex_color_use_as_albedo = true
	pietra.roughness = 0.95
	_metti(_arco(), pietra)


func forza(k: float) -> void:
	_fuoco.set_shader_parameter("forza", k)


func _metti(mesh: Mesh, m: Material) -> void:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)


func _apertura() -> ArrayMesh:
	var bordo := PackedVector2Array([Vector2(MEZZO, 0.0), Vector2(MEZZO, DRITTO)])
	for i in range(1, 12):
		var a := PI * i / 12.0
		bordo.append(Vector2(cos(a) * MEZZO, DRITTO + sin(a) * MEZZO))
	bordo.append_array([Vector2(-MEZZO, DRITTO), Vector2(-MEZZO, 0.0)])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in bordo.size():
		for p: Vector2 in [Vector2.ZERO, bordo[(i + 1) % bordo.size()], bordo[i]]:
			st.set_uv(Vector2(p.x / (MEZZO * 2.0) + 0.5, 1.0 - p.y / (DRITTO + MEZZO)))
			st.add_vertex(Vector3(p.x, p.y, 0.0))
	return st.commit()


## I conci: piedritti e ghiera, ognuno di un tono un po' diverso, con la fuga fra l'uno e l'altro
func _arco() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var caso := RandomNumberGenerator.new()
	caso.seed = 12
	var posti: Array[Transform3D] = []
	for lato: float in [-1.0, 1.0]:
		for i in 2:
			posti.append(Transform3D(Basis.IDENTITY, Vector3(lato * (MEZZO + CONCIO * 0.5), DRITTO * (i + 0.5) / 2.0, 0.0)))
	var alti := [0.079, 0.079, 0.079, 0.079]
	for i in 9:
		var a := PI * (i + 0.5) / 9.0
		var dir := Vector3(cos(a), sin(a), 0.0)
		posti.append(Transform3D(Basis(Vector3.BACK, a - PI * 0.5), Vector3(0.0, DRITTO, 0.0) + dir * (MEZZO + CONCIO * 0.5)))
		alti.append(CONCIO)
	for k in posti.size():
		var cubo := BoxMesh.new()
		cubo.size = Vector3(CONCIO, alti[k], 0.045) if k < 4 else Vector3(0.07, CONCIO, 0.045)
		var a := cubo.get_mesh_arrays()
		var tono := Color(0.74, 0.6, 0.4) * caso.randf_range(0.8, 1.08)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var nn: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		for i: int in a[Mesh.ARRAY_INDEX]:
			st.set_color(tono)
			st.set_normal(posti[k].basis * nn[i])
			st.add_vertex(posti[k] * v[i])
	return st.commit()
