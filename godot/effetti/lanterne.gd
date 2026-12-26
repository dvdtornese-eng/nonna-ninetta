extends Node3D
## Le lanterne a olio: una appesa al ferro del pozzo, una sul muro accanto alla porta di casa. Due disegni in tutto:
## il ferro, e vetro con fiammella e alone insieme. Si accendono con `Ambiente.lampade_k`, come le finestre.
## La luce vera è una sola, al pozzo: alla porta c'è già quella del cielo (`mondo/cielo/luci_festa.gd`), così
## oltre al sole restano due luci anche in qualità leggera.

## dove sta il centro del vetro (m): al pozzo fuori dal montante ovest (la camera guarda da est, così non copre),
## alla porta sul muro a destra dell'arco
const POZZO := Vector3(-0.76, 1.86, 0.0)
const PORTA := Vector3(14.95, 2.45, -7.08)
## la luce del pozzo non sta dentro il vetro: sta un passo da dove lavora la nonna, verso chi guarda, e gira con
## la camera (all'apertura da ponente, poi da levante), sennò di sera il fianco che si vede resta al freddo del
## cielo e pare un fantasma
const AL_POZZO := Vector3(0.0, 0.0, 0.7)  ## dove sta lei (nonna/luoghi.gd)
const PASSO_M := 0.9
const ALTA_M := 2.0
## da dove parte il braccetto di ferro, rispetto al vetro (m): verso il montante e verso il muro
const BRACCI := [Vector3(0.2, 0.2, 0.0), Vector3(0.0, 0.2, -0.22)]
const COLORE := Color(1.0, 0.52, 0.18)
const RAGGIO := 6.0  ## m
const ENERGIA := 2.2
## caduta morbida: da vicino non brucia (la nonna sta a un passo dal pozzo), il chiarore per terra resta
const CADUTA := 0.6

var luce := OmniLight3D.new()
var _mat := ShaderMaterial.new()  ## vetro e fiamma


func _ready() -> void:
	var posti := [POZZO, PORTA]
	var ferro := StandardMaterial3D.new()
	ferro.albedo_color = Color(0.09, 0.07, 0.055)
	ferro.metallic = 0.6
	ferro.roughness = 0.55
	# il ferro delle due in una maglia sola: un disegno
	var st := SurfaceTool.new()
	for i in posti.size():
		_ferro(st, posti[i], BRACCI[i])
	var tutto := MeshInstance3D.new()
	tutto.mesh = st.commit()
	tutto.material_override = ferro
	tutto.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(tutto)
	_mat.shader = preload("res://effetti/lanterna_luce.gdshader")
	add_child(_gruppo(_vetro_e_fiamma(), _mat, posti))
	luce.light_color = COLORE
	luce.omni_range = RAGGIO
	luce.omni_attenuation = CADUTA
	luce.shadow_enabled = false
	add_child(luce)
	aggiorna(0.0)


## Il tremolio: poco, e fermo con il movimento ridotto
func aggiorna(secondi: float) -> void:
	var k := Ambiente.lampade_k
	var calmo := Preferenze.calmo()
	var occhio := get_viewport().get_camera_3d() if is_inside_tree() else null
	luce.position = posto(occhio.global_position if occhio else AL_POZZO + Vector3.RIGHT)
	var f := 1.0 if calmo else 1.0 + 0.06 * sin(secondi * 9.3) * sin(secondi * 3.7) + 0.03 * sin(secondi * 23.0)
	luce.light_energy = ENERGIA * k * f
	luce.visible = k > 0.01
	_mat.set_shader_parameter(&"accesa", k * f)
	_mat.set_shader_parameter(&"moto", 0.0 if calmo else 1.0)


## Dove sta la luce per chi guarda da «occhio»: con la camera quasi a piombo resta sopra di lei, senza salti
static func posto(occhio: Vector3) -> Vector3:
	var verso := (occhio - AL_POZZO) * Vector3(1, 0, 1)
	if verso.length() > 1.0:
		verso = verso.normalized()
	return AL_POZZO + verso * PASSO_M + Vector3(0.0, ALTA_M, 0.0)


## Il vetro (un tubo a otto facce) e il quadro della fiamma in una maglia sola: UV2.x = 1 segna la fiamma.
## Il vetro viene prima, così la fiamma gli si disegna davanti.
func _vetro_e_fiamma() -> ArrayMesh:
	var vetro := CylinderMesh.new()
	vetro.top_radius = 0.052
	vetro.bottom_radius = 0.064
	vetro.height = 0.15
	vetro.radial_segments = 8
	vetro.rings = 1
	vetro.cap_top = false
	vetro.cap_bottom = false
	var quadro := QuadMesh.new()
	quadro.size = Vector2.ONE
	var punti := PackedVector3Array()
	var normali := PackedVector3Array()
	var uv := PackedVector2Array()
	var quale := PackedVector2Array()
	var indici := PackedInt32Array()
	var pezzi: Array[PrimitiveMesh] = [vetro, quadro]
	for n in pezzi.size():
		var d := pezzi[n].get_mesh_arrays()
		var base := punti.size()
		punti.append_array(d[Mesh.ARRAY_VERTEX])
		normali.append_array(d[Mesh.ARRAY_NORMAL])
		uv.append_array(d[Mesh.ARRAY_TEX_UV])
		for i in (d[Mesh.ARRAY_VERTEX] as PackedVector3Array).size():
			quale.append(Vector2(n, 0))
		for i: int in d[Mesh.ARRAY_INDEX]:
			indici.append(base + i)
	var dati := []
	dati.resize(Mesh.ARRAY_MAX)
	dati[Mesh.ARRAY_VERTEX] = punti
	dati[Mesh.ARRAY_NORMAL] = normali
	dati[Mesh.ARRAY_TEX_UV] = uv
	dati[Mesh.ARRAY_TEX_UV2] = quale
	dati[Mesh.ARRAY_INDEX] = indici
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dati)
	return m


func _gruppo(maglia: Mesh, mat: Material, posti: Array) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = maglia
	mm.instance_count = posti.size()
	for i in posti.size():
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, posti[i]))
	var m := MultiMeshInstance3D.new()
	m.multimesh = mm
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


## Base, quattro montanti, cappello, anello e braccetto, aggiunti attorno al punto «dove»
func _ferro(st: SurfaceTool, dove: Vector3, braccio: Vector3) -> void:
	_tondo(st, 0.072, 0.082, 0.035, dove + Vector3(0, -0.092, 0))
	_tondo(st, 0.03, 0.095, 0.05, dove + Vector3(0, 0.1, 0))
	_tondo(st, 0.018, 0.028, 0.035, dove + Vector3(0, 0.142, 0))
	var asta := BoxMesh.new()
	asta.size = Vector3(0.009, 0.165, 0.009)
	for i in 4:
		var a := PI * 0.25 + i * PI * 0.5
		st.append_from(asta, 0, Transform3D(Basis.IDENTITY, dove + Vector3(cos(a) * 0.066, 0.0, sin(a) * 0.066)))
	# il gancio: dalla cima al punto d'appoggio, prima in su e poi di lato
	var gomito := Vector3(0.0, braccio.y + 0.02, 0.0)
	_sbarra(st, dove + Vector3(0.0, 0.16, 0.0), dove + gomito)
	_sbarra(st, dove + gomito, dove + braccio + Vector3(0.0, 0.02, 0.0))
	_sbarra(st, dove + braccio + Vector3(0.0, 0.07, 0.0), dove + braccio + Vector3(0.0, -0.08, 0.0))


func _tondo(st: SurfaceTool, sopra: float, sotto: float, alto: float, dove: Vector3) -> void:
	var c := CylinderMesh.new()
	c.top_radius = sopra
	c.bottom_radius = sotto
	c.height = alto
	c.radial_segments = 8
	c.rings = 1
	st.append_from(c, 0, Transform3D(Basis.IDENTITY, dove))


func _sbarra(st: SurfaceTool, a: Vector3, b: Vector3) -> void:
	var d := b - a
	var box := BoxMesh.new()
	box.size = Vector3(0.016, d.length(), 0.016)
	var giro := Basis(Quaternion(Vector3.UP, d.normalized())) if absf(d.normalized().y) < 0.999 else Basis.IDENTITY
	st.append_from(box, 0, Transform3D(giro, (a + b) * 0.5))
