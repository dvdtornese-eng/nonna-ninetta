class_name LucineCasa
extends Node3D
## Le lucine di Natale in sala, sopra il cassettone (dall'Immacolata all'Epifania, come nel gioco di prima):
## un filo che pende a festoni lungo il muro di fondo. Due disegni in tutto: lampadine (MultiMesh) e filo.

const DA := Vector3(5.1, 2.45, -2.68)
const A := Vector3(8.3, 2.45, -2.68)
const CALATA := 0.25  ## m, quanto pende il filo a metà
const LAMPADINE := 19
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
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = palla
	mm.instance_count = LAMPADINE
	var punti := PackedVector3Array()
	for i in LAMPADINE:
		var t := float(i) / (LAMPADINE - 1)
		var p := DA.lerp(A, t) + Vector3.DOWN * sin(t * PI) * CALATA
		punti.append(p)
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, p + Vector3.DOWN * 0.03))
		mm.set_instance_color(i, TINTE[i % TINTE.size()])
	var lampadine := MultiMeshInstance3D.new()
	lampadine.multimesh = mm
	lampadine.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lampadine)
	var dati := []
	dati.resize(Mesh.ARRAY_MAX)
	dati[Mesh.ARRAY_VERTEX] = punti
	var cavo := ArrayMesh.new()
	cavo.add_surface_from_arrays(Mesh.PRIMITIVE_LINE_STRIP, dati)
	var scuro := StandardMaterial3D.new()
	scuro.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	scuro.albedo_color = Color(0.07, 0.09, 0.06)
	cavo.surface_set_material(0, scuro)
	var filo := MeshInstance3D.new()
	filo.mesh = cavo
	filo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(filo)


## Le stesse feste del filo sul portale (mondo/cielo/luci_festa.gd)
static func di_festa(festa: StringName) -> bool:
	return festa == &"natale" or festa == &"immacolata"
