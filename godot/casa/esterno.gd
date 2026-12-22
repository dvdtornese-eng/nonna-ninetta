class_name PortaAccesa
extends Node3D
## La casa vista da fuori la sera: l'arco del portale e quello del porticato a est pieni di luce calda, un chiarore
## sulla soglia e due lanterne ai lati del portale. La casa lo mette sotto «Fuori» (coordinate del mondo).
## Sono luci sommate: l'intonaco di notte diventa azzurro e una lampada da sola non si vedrebbe. La luce vera vicino
## alla porta è la lanterna del cielo (luci_festa). Le misure sono quelle di app-sorgenti/nonna-ninetta-3d/case.py.

const ALONE := preload("res://materiali/interni/alone.gdshader")
const CALDO := Color(1.0, 0.64, 0.28)
## arco: [centro (x, z) a terra, asse lungo il muro, mezza luce, imposta, freccia, metà spessore, forza]
const ARCHI := [
	[Vector3(13.0, 0.0, -7.75), Vector3.RIGHT, 1.8, 2.6, 1.8, 0.45, 0.9],
	[Vector3(21.45, 0.0, -16.5), Vector3.BACK, 4.2, 2.5, 1.7, 0.1, 0.6],
]
## chiarori a terra: [centro (x, z), larghezza, profondità, forza]
const SOGLIE := [[Vector3(13.0, 0.0, -7.0), 6.0, 5.0, 0.45], [Vector3(20.6, 0.0, -16.5), 4.0, 9.0, 0.3]]
## il vano del portale visto di fronte: la luce del cortile che trabocca (mezza luce, imposta, freccia, forza)
const VANO := [Vector3(13.0, 0.0, -7.75), 1.78, 2.6, 1.78, 0.22]
const LANTERNE := [Vector3(10.62, 2.45, -7.2), Vector3(15.38, 2.45, -7.2)]

var _mat: Array[ShaderMaterial] = []
var _forze: PackedFloat32Array = []
var _vetro: StandardMaterial3D
var _k := -1.0


func _ready() -> void:
	name = "PortaAccesa"
	for a: Array in ARCHI:
		_pezzo(_volta(a[0], a[1], a[2], a[3], a[4], a[5]), _alone(a[6], false), Transform3D.IDENTITY)
	_pezzo(_vano(VANO[0], VANO[1], VANO[2], VANO[3]), _alone(VANO[4], false), Transform3D.IDENTITY)
	for s: Array in SOGLIE:
		var piano := PlaneMesh.new()
		piano.size = Vector2(s[1], s[2])
		var c: Vector3 = s[0]
		c.y = Quote.altezza(c.x, c.z) + 0.16
		_pezzo(piano, _alone(s[3], false), Transform3D(Basis.IDENTITY, c))
	_vetro = StandardMaterial3D.new()
	_vetro.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var ferro := StandardMaterial3D.new()
	ferro.albedo_color = Color(0.06, 0.05, 0.045)
	for p: Vector3 in LANTERNE:
		var vetro := BoxMesh.new()
		vetro.size = Vector3(0.17, 0.26, 0.15)
		_pezzo(vetro, _vetro, Transform3D(Basis.IDENTITY, p))
		var cappello := CylinderMesh.new()
		cappello.top_radius = 0.02
		cappello.bottom_radius = 0.16
		cappello.height = 0.1
		cappello.radial_segments = 4
		_pezzo(cappello, ferro, Transform3D(Basis(Vector3.UP, PI / 4.0), p + Vector3(0.0, 0.18, 0.0)))
		var q := QuadMesh.new()
		q.size = Vector2.ONE
		_pezzo(q, _alone(1.1, true), Transform3D(Basis.from_scale(Vector3.ONE * 1.3), p + Vector3(0.0, 0.0, 0.06)))


func _process(_delta: float) -> void:
	var k := Ambiente.lampade_k
	if absf(k - _k) < 0.01:
		return
	_k = k
	visible = k > 0.02
	for i in _mat.size():
		_mat[i].set_shader_parameter("forza", _forze[i] * k)
	_vetro.albedo_color = Color(2.2, 1.45, 0.7) * maxf(k, 0.2)


func _alone(forza: float, gira: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = ALONE
	m.set_shader_parameter("colore", CALDO)
	m.set_shader_parameter("gira", gira)
	_mat.append(m)
	_forze.append(forza)
	return m


func _pezzo(maglia: Mesh, materiale: Material, dove: Transform3D) -> void:
	var n := MeshInstance3D.new()
	n.mesh = maglia
	n.material_override = materiale
	n.transform = dove
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)


## L'intradosso dell'arco (stipiti e volta), 2 cm dentro il vano. La luce è più viva all'imposta e sfuma in chiave
## e a terra: nello shader dell'alone la forza dipende dalla distanza di UV dal centro.
static func _volta(centro: Vector3, asse: Vector3, mezza: float, imposta: float, freccia: float, spessore: float) -> ArrayMesh:
	var raggio := (mezza * mezza + freccia * freccia) / (2.0 * freccia)
	var cy := imposta + freccia - raggio
	var apertura := asin(clampf(mezza / raggio, -1.0, 1.0))
	if freccia > mezza:
		apertura = PI - apertura
	var profilo: Array = [[-mezza + 0.02, 0.1, 0.5]]  # [u, y, distanza dal pieno]
	for i in 17:
		var t := -apertura + 2.0 * apertura * i / 16.0
		var chiave := 1.0 - absf(i - 8) / 8.0
		profilo.append([sin(t) * (raggio - 0.02), cy + cos(t) * (raggio - 0.02), 0.12 + 0.42 * chiave])
	profilo.append([mezza - 0.02, 0.1, 0.5])
	var dentro := asse.cross(Vector3.UP).normalized() * spessore
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in profilo.size() - 1:
		var a: Array = profilo[i]
		var b: Array = profilo[i + 1]
		var pa := centro + asse * (a[0] as float) + Vector3.UP * (a[1] as float)
		var pb := centro + asse * (b[0] as float) + Vector3.UP * (b[1] as float)
		for v: Array in [[pa - dentro, a], [pb - dentro, b], [pb + dentro, b], [pa - dentro, a], [pb + dentro, b], [pa + dentro, a]]:
			st.set_uv(Vector2(0.5, 0.5 + (v[1] as Array)[2] * 0.5))
			st.add_vertex(v[0])
	return st.commit()


## Il riquadro ad arco che chiude il vano: più chiaro in basso al centro, sfuma verso la ghiera
static func _vano(centro: Vector3, mezza: float, imposta: float, freccia: float) -> ArrayMesh:
	var orlo: Array = [Vector2(mezza, 0.1)]
	for i in 13:
		var t := PI * i / 12.0
		orlo.append(Vector2(cos(t) * mezza, imposta + sin(t) * freccia))
	orlo.append(Vector2(-mezza, 0.1))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in orlo.size() - 1:
		for p: Vector2 in [Vector2(0.0, 0.1), orlo[i], orlo[i + 1]]:
			var lontano := 0.0 if p == Vector2(0.0, 0.1) else 0.8
			st.set_uv(Vector2(0.5, 0.5 + lontano * 0.5))
			st.add_vertex(centro + Vector3(p.x, p.y, 0.0))
	return st.commit()
