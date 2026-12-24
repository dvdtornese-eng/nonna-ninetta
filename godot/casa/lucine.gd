class_name LucineCasa
extends Node3D
## Le lucine di Natale in sala (dall'Immacolata all'Epifania, come nel gioco di prima): un festone sopra il cassettone
## e uno sopra il quadretto a ovest, che è il muro inquadrato quando la nonna sta a tavola. Lampadine in un
## MultiMesh, un filo per festone.

## [da, a, quanto pende a metà in m, lampadine]
const FESTONI := [
	[Vector3(5.1, 2.45, -2.68), Vector3(8.3, 2.45, -2.68), 0.25, 19],
	[Vector3(3.99, 2.2, 0.82), Vector3(3.99, 2.2, 2.7), 0.14, 12],
]
const TINTE := [Color(1.0, 0.82, 0.45), Color(1.0, 0.62, 0.28), Color(1.0, 0.95, 0.78)]


func _init() -> void:
	name = "Lucine"
	var vetro := StandardMaterial3D.new()
	vetro.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	vetro.vertex_color_use_as_albedo = true
	vetro.albedo_color = Color(1.7, 1.7, 1.7)  # oltre il bianco: il bagliore le allarga
	var palla := SphereMesh.new()
	palla.radius = 0.028
	palla.height = 0.068
	palla.radial_segments = 6
	palla.rings = 3
	palla.material = vetro
	var scuro := StandardMaterial3D.new()
	scuro.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	scuro.albedo_color = Color(0.07, 0.09, 0.06)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = palla
	var quante := 0
	for f: Array in FESTONI:
		quante += int(f[3])
	mm.instance_count = quante
	var n := 0
	for f: Array in FESTONI:
		var punti := PackedVector3Array()
		for i in int(f[3]):
			var t := float(i) / (int(f[3]) - 1)
			var p := (f[0] as Vector3).lerp(f[1], t) + Vector3.DOWN * sin(t * PI) * float(f[2])
			punti.append(p)
			mm.set_instance_transform(n, Transform3D(Basis.IDENTITY, p + Vector3.DOWN * 0.03))
			mm.set_instance_color(n, TINTE[n % TINTE.size()])
			n += 1
		var dati := []
		dati.resize(Mesh.ARRAY_MAX)
		dati[Mesh.ARRAY_VERTEX] = punti
		var cavo := ArrayMesh.new()
		cavo.add_surface_from_arrays(Mesh.PRIMITIVE_LINE_STRIP, dati)
		cavo.surface_set_material(0, scuro)
		var filo := MeshInstance3D.new()
		filo.mesh = cavo
		filo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(filo)
	var lampadine := MultiMeshInstance3D.new()
	lampadine.multimesh = mm
	lampadine.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lampadine)


## Le stesse feste del filo sul portale (mondo/cielo/luci_festa.gd)
static func di_festa(festa: StringName) -> bool:
	return festa == &"natale" or festa == &"immacolata"
