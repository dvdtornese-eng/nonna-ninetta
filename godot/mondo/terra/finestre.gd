extends MultiMeshInstance3D
## Le finestre che si accendono di sera: un riquadro davanti al vetro cotto, dietro il telaio a croce. Qui stanno anche
## le posizioni delle porte, che lo shader dell'intonaco ridipinge.
## Posizioni e misure sono quelle di app-sorgenti/nonna-ninetta-3d/case.py.

## [muro («x» o «z»), coordinata del muro, verso (±1), u lungo il muro, larghezza, davanzale, altezza, quanto è accesa]
const FINESTRE := [
	["x", -9.75, -1, -34.5, 1.1, 1.16, 1.28, 0.7], ["x", -9.75, -1, -13.0, 1.1, 1.1, 1.2, 1.0],
	["z", -9.65, 1, -5.0, 1.1, 1.28, 1.2, 1.0], ["z", -38.0, -1, -4.9, 1.1, 1.34, 1.28, 0.0],
	["z", -38.0, -1, 5.0, 1.1, 1.4, 1.36, 0.6], ["z", -38.0, -1, 16.0, 1.1, 5.0, 1.25, 0.8],
	["z", -27.2, 1, 8.0, 1.0, 5.1, 1.2, 0.9], ["z", -27.2, 1, 16.5, 1.0, 5.1, 1.2, 0.0],
	["z", -38.1, -1, 25.7, 1.1, 1.5, 1.36, 0.7], ["z", -2.8, 1, 25.6, 1.2, 1.4, 1.45, 1.0],
	["x", 21.4, -1, -5.7, 0.9, 1.4, 1.1, 0.85], ["x", 31.6, 1, -4.4, 0.9, 1.28, 1.28, 0.0],
	["x", 31.6, 1, -9.6, 0.9, 1.28, 1.28, 0.7], ["x", 31.6, 1, -30.0, 0.9, 1.28, 1.28, 0.6],
	["x", 32.2, 1, -17.1, 1.0, 4.9, 1.2, 0.9], ["z", -11.9, 1, 29.75, 1.0, 4.9, 1.2, 0.5],
]
const DIETRO := 0.246  ## metri dentro il muro: subito davanti al vetro, dietro il telaio
## Le porte di legno (stesso case.py): [muro, coordinata del muro, verso, u, larghezza, altezza, quanto è arretrata].
## Il colore cotto era una macchia di cartone: le ridipinge lo shader dell'intonaco, con la geometria che c'è.
const PORTE := [
	["x", -9.75, -1, -26.6, 1.3, 2.3, 0.22], ["x", -9.75, -1, -21.0, 1.5, 2.4, 0.22], ["x", 0.2, 1, -21.1, 1.3, 2.3, 0.22],
	["z", -27.2, 1, 4.9, 1.6, 2.6, 0.22], ["z", -27.2, 1, 11.4, 2.0, 2.75, 0.22],
	["x", 0.2, 1, -12.5, 1.6, 2.45, 2.3], ["x", 21.4, -1, -16.5, 2.0, 2.45, 2.5],  # in fondo ai due porticati
]

var _centri := PackedVector4Array()
var _normali := PackedVector3Array()


func _init() -> void:
	var quadro := QuadMesh.new()
	quadro.size = Vector2.ONE
	var m := ShaderMaterial.new()
	m.shader = preload("res://materiali/masseria-edifici/finestra.gdshader")
	quadro.material = m
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quadro
	mm.instance_count = FINESTRE.size()
	for i in FINESTRE.size():
		var f: Array = FINESTRE[i]
		var verso := float(f[2])
		var n := Vector3(verso, 0, 0) if f[0] == "x" else Vector3(0, 0, verso)
		var y: float = f[5] + f[6] / 2.0
		var fuori: float = f[1] - verso * DIETRO
		var p := Vector3(fuori, y, f[3]) if f[0] == "x" else Vector3(f[3], y, fuori)
		var base := Basis(Vector3.UP.cross(n), Vector3.UP, n)
		mm.set_instance_transform(i, Transform3D(base.scaled_local(Vector3(f[4], f[6], 1.0)), p))
		mm.set_instance_custom_data(i, Color(f[7], fposmod(i * 0.618, 1.0), 0, 0))
		_centri.append(Vector4(p.x + n.x * 0.3, p.y - 0.15, p.z + n.z * 0.3, f[7]))
		_normali.append(n)
	multimesh = mm
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false


## Passa al suolo il chiarore caldo davanti alle finestre basse accese (nessuna luce vera in più: lo dipinge lo shader)
func rischiara(materiale: ShaderMaterial) -> void:
	var v := PackedVector4Array()
	for f: Array in FINESTRE:
		if f[5] > 2.0 or f[7] <= 0.0 or v.size() >= 12:
			continue
		var n := Vector2(f[2], 0) if f[0] == "x" else Vector2(0, f[2])
		var dove := Vector2(f[1], f[3]) if f[0] == "x" else Vector2(f[3], f[1])
		var p := dove + n * 1.0
		v.append(Vector4(p.x, p.y, 2.6, f[7]))
	materiale.set_shader_parameter(&"chiarori", v)
	materiale.set_shader_parameter(&"chiarori_n", v.size())


## Passa all'intonaco dove stanno le finestre, perché la loro luce tinga il muro intorno
func racconta(materiale: ShaderMaterial) -> void:
	materiale.set_shader_parameter(&"finestre", _centri)
	materiale.set_shader_parameter(&"finestre_n", _normali)
	var porte := PackedVector4Array()
	var versi := PackedVector4Array()
	for p: Array in PORTE:
		var n := Vector3(p[2], 0, 0) if p[0] == "x" else Vector3(0, 0, p[2])
		var sul: float = p[1] - p[2] * p[6]
		var c := Vector3(sul, 0.0, p[3]) if p[0] == "x" else Vector3(p[3], 0.0, sul)
		porte.append(Vector4(c.x, c.y, c.z, p[4] * 0.5))
		versi.append(Vector4(n.x, n.y, n.z, p[5]))
	materiale.set_shader_parameter(&"porte", porte)
	materiale.set_shader_parameter(&"porte_n", versi)


func accendi(quanto: float) -> void:
	visible = quanto > 0.02
	(multimesh.mesh.surface_get_material(0) as ShaderMaterial).set_shader_parameter(&"lampade", quanto)
