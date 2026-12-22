extends Node3D
## Le lanterne a olio: una appesa al ferro del pozzo, una sul muro accanto alla porta di casa. Ferro, vetro e
## fiammella con alone: un disegno per pezzo, condiviso dalle due. Si accendono con `Ambiente.lampade_k`, come le finestre.
## La luce vera è una sola, al pozzo: alla porta c'è già quella del cielo (`mondo/cielo/luci_festa.gd`), così
## oltre al sole restano due luci anche in qualità leggera.

## dove sta il centro del vetro (m): al pozzo fuori dal montante ovest (la camera guarda da est, così non copre),
## alla porta sul muro a destra dell'arco
const POZZO := Vector3(-0.76, 1.86, 0.0)
const PORTA := Vector3(14.95, 2.45, -7.08)
## da dove parte il braccetto di ferro, rispetto al vetro (m): verso il montante e verso il muro
const BRACCI := [Vector3(0.2, 0.2, 0.0), Vector3(0.0, 0.2, -0.22)]
const COLORE := Color(1.0, 0.52, 0.18)
const RAGGIO := 6.0  ## m
const ENERGIA := 4.0

var luce := OmniLight3D.new()
var _vetro := ShaderMaterial.new()
var _fiamma := ShaderMaterial.new()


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
	_vetro.shader = preload("res://effetti/lanterna_vetro.gdshader")
	var vetro := CylinderMesh.new()
	vetro.top_radius = 0.052
	vetro.bottom_radius = 0.064
	vetro.height = 0.15
	vetro.radial_segments = 8
	vetro.rings = 1
	vetro.cap_top = false
	vetro.cap_bottom = false
	add_child(_gruppo(vetro, _vetro, posti))
	_fiamma.shader = preload("res://effetti/lanterna_fiamma.gdshader")
	var quadro := QuadMesh.new()
	quadro.size = Vector2.ONE
	add_child(_gruppo(quadro, _fiamma, posti))
	luce.light_color = COLORE
	luce.omni_range = RAGGIO
	luce.omni_attenuation = 1.3
	luce.shadow_enabled = false
	# un palmo davanti al vetro, verso chi guarda: dentro la lanterna il ferro non prenderebbe luce
	luce.position = POZZO + Vector3(0.0, 0.0, 0.16)
	add_child(luce)
	aggiorna(0.0)


## Il tremolio: poco, e fermo con il movimento ridotto
func aggiorna(secondi: float) -> void:
	var k := Ambiente.lampade_k
	var calmo := Preferenze.calmo()
	var f := 1.0 if calmo else 1.0 + 0.06 * sin(secondi * 9.3) * sin(secondi * 3.7) + 0.03 * sin(secondi * 23.0)
	luce.light_energy = ENERGIA * k * f
	luce.visible = k > 0.01
	_vetro.set_shader_parameter(&"accesa", k * f)
	_fiamma.set_shader_parameter(&"accesa", k * f)
	_fiamma.set_shader_parameter(&"moto", 0.0 if calmo else 1.0)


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
