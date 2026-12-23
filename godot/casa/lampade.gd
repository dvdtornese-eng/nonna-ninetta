class_name LampadeCasa
extends Node3D
## Le lampade a olio appese (cucina, cantina) e quella della sala: rame, catene e una fiammella che si accende la sera.

const FIAMMA := preload("res://materiali/interni/fiamma.gdshader")
const ALONE := preload("res://materiali/interni/alone.gdshader")

var _fiammelle: Array[ShaderMaterial] = []
var _aloni: Array[ShaderMaterial] = []
var per_stanza: Dictionary = {}
var _leggera := false
var _nodi_alone: Array[MeshInstance3D] = []


## posti: stanza -> [posizione della lampada, altezza del soffitto a cui è appesa]
func _init(posti: Dictionary, rame: Material, leggera: bool = false) -> void:
	name = "Lampade"
	_leggera = leggera
	for stanza: StringName in posti:
		var p: Vector3 = posti[stanza][0]
		var cima: float = posti[stanza][1]
		var nodo := Node3D.new()
		nodo.position = p
		add_child(nodo)
		per_stanza[stanza] = nodo
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_tornio(st, [Vector2(0.0, -0.1), Vector2(0.02, -0.085), Vector2(0.035, -0.055), Vector2(0.1, -0.03), Vector2(0.13, 0.012),
			Vector2(0.12, 0.018), Vector2(0.085, -0.008), Vector2(0.0, -0.012)], 14)
		var alto := cima - p.y
		for k in 3:
			var a := TAU * k / 3.0
			_asta(st, Vector3(cos(a) * 0.12, 0.012, sin(a) * 0.12), Vector3(0, 0.34, 0), 0.004)
		_asta(st, Vector3(0, 0.34, 0), Vector3(0, alto, 0), 0.005)
		st.generate_normals()
		var m := MeshInstance3D.new()
		m.mesh = st.commit()
		m.material_override = rame
		nodo.add_child(m)
		var q := QuadMesh.new()
		q.size = Vector2(0.04, 0.085)
		q.center_offset = Vector3(0, 0.0425, 0)
		var f := ShaderMaterial.new()
		f.shader = FIAMMA
		f.set_shader_parameter("seme", float(_fiammelle.size()) * 0.7 + 0.2)
		f.render_priority = 2
		var fm := MeshInstance3D.new()
		fm.mesh = q
		fm.material_override = f
		fm.position.y = 0.0
		fm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		nodo.add_child(fm)
		_fiammelle.append(f)
		var aq := QuadMesh.new()
		aq.size = Vector2.ONE * 0.5
		var al := ShaderMaterial.new()
		al.shader = ALONE
		al.render_priority = 1
		var am := MeshInstance3D.new()
		am.mesh = aq
		am.material_override = al
		am.position.y = 0.045
		am.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		nodo.add_child(am)
		_aloni.append(al)
		_nodi_alone.append(am)


func aggiorna(t: float, tremolio: float) -> void:
	var lk := Ambiente.lampade_k
	for f in _fiammelle:
		f.set_shader_parameter("tempo", fmod(t * 0.45, 600.0))
		f.set_shader_parameter("forza", 0.35 + 0.65 * lk)
	for a in _aloni:
		a.set_shader_parameter("forza", (0.06 + 0.3 * lk) * (0.9 + 0.1 * tremolio))
	# di giorno l'alone sul muro chiaro non si vede: in leggera è un disegno risparmiato
	for n in _nodi_alone:
		n.visible = not _leggera or lk > 0.05


static func _tornio(st: SurfaceTool, profilo: Array, n: int) -> void:
	for i in profilo.size() - 1:
		for k in n:
			var a := TAU * k / n
			var b := TAU * (k + 1) / n
			var p: Vector2 = profilo[i]
			var q: Vector2 = profilo[i + 1]
			var v := [Vector3(cos(a) * p.x, p.y, sin(a) * p.x), Vector3(cos(b) * p.x, p.y, sin(b) * p.x),
				Vector3(cos(b) * q.x, q.y, sin(b) * q.x), Vector3(cos(a) * q.x, q.y, sin(a) * q.x)]
			for j: int in [0, 1, 2, 0, 2, 3]:
				st.set_uv(Vector2(float(k) / n, float(i) / profilo.size()))
				st.add_vertex(v[j])


static func _asta(st: SurfaceTool, da: Vector3, a: Vector3, r: float) -> void:
	var asse := (a - da).normalized()
	var u := asse.cross(Vector3.RIGHT if absf(asse.x) < 0.9 else Vector3.BACK).normalized() * r
	var w := asse.cross(u).normalized() * r
	var giro := [u, w, -u, -w]
	for k in 4:
		var p: Vector3 = giro[k]
		var q: Vector3 = giro[(k + 1) % 4]
		for v: Vector3 in [da + p, da + q, a + q, da + p, a + q, a + p]:
			st.set_uv(Vector2.ZERO)
			st.add_vertex(v)
