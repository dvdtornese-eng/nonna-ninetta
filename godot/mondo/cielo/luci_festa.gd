class_name LuciFesta
extends Node3D
## La lanterna accanto al portale del cortile e, dall'Immacolata all'Epifania, il filo di lucine sotto il cornicione
## (stesse misure del gioco di prima). Si accendono con Ambiente.lampade_k.

const FILO_DA := Vector3(10.35, 5.24, -7.15)
const FILO_A := Vector3(15.65, 5.24, -7.15)
const CALATA := 0.32  ## m, quanto pende il filo a metà
const LAMPADINE := 23
const LANTERNA := Vector3(14.95, 2.45, -6.85)  ## dentro la lanterna appesa al muro (effetti/lanterne.gd)
const TINTE := [Color("ffd27a"), Color("ffbf6a"), Color("fff0c0")]

@onready var _lanterna: OmniLight3D = %Lanterna
var _filo: Node3D
var _vetro: StandardMaterial3D
var _calmo := false  ## in cache: sul web `calmo()` chiede al browser, non ogni fotogramma


func _ready() -> void:
	_lanterna.position = LANTERNA
	_filo = Node3D.new()
	add_child(_filo)
	_fai_filo()
	Eventi.ambiente_cambiato.connect(_festa)
	Preferenze.cambiate.connect(func() -> void: _calmo = Preferenze.calmo())
	_calmo = Preferenze.calmo()
	_festa()


func _process(_delta: float) -> void:
	var k := Ambiente.lampade_k
	# fiammella: un tremolio piccolo, fermo se chi gioca vuole calma
	var f := 1.0 if _calmo else 0.95 + 0.05 * sin(Ambiente.secondi * 11.0) * sin(Ambiente.secondi * 4.3)
	_lanterna.light_energy = 2.4 * k * f
	_lanterna.visible = k > 0.01
	if _filo.visible:
		# spente di giorno sembrano vetro chiaro; accese superano il bianco e il bagliore le allarga
		_vetro.albedo_color = Color(0.45, 0.42, 0.36).lerp(Color(1.9, 1.35, 0.7), k)


func _festa() -> void:
	_filo.visible = Ambiente.festa == &"natale" or Ambiente.festa == &"immacolata"


func _fai_filo() -> void:
	_vetro = StandardMaterial3D.new()
	_vetro.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_vetro.vertex_color_use_as_albedo = true
	var palla := SphereMesh.new()
	palla.radius = 0.038
	palla.height = 0.09
	palla.radial_segments = 6
	palla.rings = 3
	palla.material = _vetro
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = palla
	mm.instance_count = LAMPADINE
	var punti := PackedVector3Array()
	for i in LAMPADINE:
		var t := float(i) / (LAMPADINE - 1)
		var p := FILO_DA.lerp(FILO_A, t) + Vector3.DOWN * sin(t * PI) * CALATA
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, p + Vector3.DOWN * 0.04))
		mm.set_instance_color(i, TINTE[i % TINTE.size()])
		punti.append(p)
	var lampadine := MultiMeshInstance3D.new()
	lampadine.multimesh = mm
	lampadine.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_filo.add_child(lampadine)
	var cavo := ArrayMesh.new()
	var dati := []
	dati.resize(Mesh.ARRAY_MAX)
	dati[Mesh.ARRAY_VERTEX] = punti
	cavo.add_surface_from_arrays(Mesh.PRIMITIVE_LINE_STRIP, dati)
	var nero := StandardMaterial3D.new()
	nero.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	nero.albedo_color = Color(0.08, 0.1, 0.07)
	cavo.surface_set_material(0, nero)
	var linea := MeshInstance3D.new()
	linea.mesh = cavo
	linea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_filo.add_child(linea)
