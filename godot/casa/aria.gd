class_name AriaCasa
extends Node3D
## Il sole (o la luna) che entra da porta e finestre: fascio, macchia sul pavimento e polvere che galleggia dentro.

const RAGGIO := preload("res://materiali/interni/raggio.gdshader")
const CHIAZZA := preload("res://materiali/interni/chiazza.gdshader")
const POLVERE := preload("res://materiali/interni/polvere.gdshader")
## aperture nel muro sud: stanza, x0, x1, y0, y1, quanta crociera ha la macchia
const APERTURE := [
	[StanzeCasa.CUCINA, -2.55, -1.85, 1.3, 1.95, 1.0],
	[StanzeCasa.CUCINA, -0.62, 0.62, 0.05, 2.35, 0.0],
	[StanzeCasa.SALA, 6.15, 7.25, 0.85, 2.0, 1.0],
	[StanzeCasa.CANTINA, -6.5, -6.1, 1.6, 2.0, 1.0],
]
const Z := 2.78

var _fasci: Array[Dictionary] = []
var _ultima := Vector2(-9, -9)


func _init(leggera: bool) -> void:
	name = "Aria"
	var caso := RandomNumberGenerator.new()
	caso.seed = 7
	for a: Array in APERTURE:
		var f := {"stanza": a[0], "x0": a[1], "x1": a[2], "y0": a[3], "y1": a[4], "porta": a[5] == 0.0}
		f.fascio = _maglia(RAGGIO)
		f.chiazza = _maglia(CHIAZZA)
		f.chiazza.material_override.set_shader_parameter("croce", a[5])
		var quanti := 40 if leggera else 90
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		var q := QuadMesh.new()
		q.size = Vector2.ONE * 0.011
		mm.mesh = q
		mm.instance_count = quanti
		var semi: Array[Vector3] = []
		for i in quanti:
			semi.append(Vector3(caso.randf(), caso.randf(), caso.randf()))
		f.semi = semi
		var p := MultiMeshInstance3D.new()
		p.multimesh = mm
		var m := ShaderMaterial.new()
		m.shader = POLVERE
		m.render_priority = 3
		p.material_override = m
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(p)
		f.polvere = p
		_fasci.append(f)


func _maglia(shader: Shader) -> MeshInstance3D:
	var m := ShaderMaterial.new()
	m.shader = shader
	var n := MeshInstance3D.new()
	n.material_override = m
	n.mesh = ArrayMesh.new()
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	return n


## La direzione in cui scende la luce, dentro casa (sempre verso nord, -z, e verso il basso)
func _direzione() -> Vector3:
	var alto := clampf(absf(Ambiente.alto), 0.12, 1.0)
	var est := Ambiente.sole_dir.x if Ambiente.alto > -0.05 else Ambiente.luna_dir.x
	return Vector3(clampf(-est * 0.7, -0.6, 0.6), -(0.45 + alto * 0.75), -0.75).normalized()


func aggiorna(colore: Color, forza: float, visibili: Array[StringName]) -> void:
	var d := _direzione()
	var chiave := Vector2(snappedf(d.x, 0.02), snappedf(d.y, 0.02))
	if chiave != _ultima:
		_ultima = chiave
		for f in _fasci:
			_rifai(f, d)
	var sereno := 1.0 if Ambiente.tempo == &"sereno" else 0.25
	var sole := (Ambiente.giorno_k * 0.8 + Ambiente.crepuscolo_k * 0.7 + Ambiente.notte_k * 0.22) * sereno
	for f in _fasci:
		var si: bool = visibili.has(f.stanza)
		f.fascio.visible = si
		f.chiazza.visible = si
		f.polvere.visible = si and sole > 0.05
		var k := 0.55 if f.porta else 1.0
		f.fascio.material_override.set_shader_parameter("colore", colore)
		f.fascio.material_override.set_shader_parameter("forza", 0.17 * sole * k)
		f.chiazza.material_override.set_shader_parameter("colore", colore)
		f.chiazza.material_override.set_shader_parameter("forza", 0.3 * sole * forza)
		f.polvere.material_override.set_shader_parameter("colore", colore)
		f.polvere.material_override.set_shader_parameter("forza", 0.55 * sole)


func _rifai(f: Dictionary, d: Vector3) -> void:
	var bordo := [Vector3(f.x0, f.y0, Z), Vector3(f.x1, f.y0, Z), Vector3(f.x1, f.y1, Z), Vector3(f.x0, f.y1, Z)]
	var piedi: Array[Vector3] = []
	for p: Vector3 in bordo:
		var t := minf((p.y - 0.012) / -d.y, (p.z + 2.6) / -d.z)
		piedi.append(p + d * t)
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	for i in 4:
		var j := (i + 1) % 4
		var q := [bordo[i], bordo[j], piedi[j], piedi[i]]
		var u := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
		for k: int in [0, 1, 2, 0, 2, 3]:
			v.append(q[k])
			uv.append(u[k])
	_metti(f.fascio, v, uv)
	# la macchia: dove arrivano i quattro angoli (per la porta, i piedi stanno sulla soglia)
	v = PackedVector3Array()
	uv = PackedVector2Array()
	var su := Vector3(0, 0.008, 0)
	var q := [piedi[0] + su, piedi[1] + su, piedi[2] + su, piedi[3] + su]
	var u := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	for k: int in [0, 1, 2, 0, 2, 3]:
		v.append(Vector3(q[k].x, maxf(q[k].y, 0.012), q[k].z))
		uv.append(u[k])
	_metti(f.chiazza, v, uv)
	var mm: MultiMesh = f.polvere.multimesh
	for i in mm.instance_count:
		var s: Vector3 = f.semi[i]
		var a: Vector3 = bordo[0].lerp(bordo[1], s.x).lerp(bordo[3].lerp(bordo[2], s.x), s.y)
		var b: Vector3 = piedi[0].lerp(piedi[1], s.x).lerp(piedi[3].lerp(piedi[2], s.x), s.y)
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, a.lerp(b, s.z * 0.85 + 0.03)))


func _metti(n: MeshInstance3D, v: PackedVector3Array, uv: PackedVector2Array) -> void:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV] = uv
	var mesh := n.mesh as ArrayMesh
	mesh.clear_surfaces()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
