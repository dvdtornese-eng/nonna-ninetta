class_name FoglieSecche
extends MultiMeshInstance3D
## Le foglie secche distese sotto gli ulivi (dal gioco three.js, B10.1): poche, ferme, un disegno solo. Più in autunno,
## meno in primavera; con la pioggia sono scure perché bagnate. Ferme, quindi restano anche col movimento ridotto.

## ulivi vicino ai sentieri: x, z, raggio della chioma (gli stessi di `Effetti.CHIOME` e di vegetazione.glb)
const ULIVI := [[-1.6, 29.1, 1.3], [12.6, 28.5, 1.3], [21.0, 29.0, 1.1], [17.7, 6.0, 1.4], [-14.0, 29.5, 1.2]]
const PER_ULIVO := 34  ## in autunno (con la qualità leggera non si disegnano: un disegno in meno)
const STAGIONI := {&"autunno": 1.0, &"inverno": 0.8, &"estate": 0.6, &"primavera": 0.45}
const COLORI := [Color(0.66, 0.46, 0.21), Color(0.54, 0.33, 0.14), Color(0.6, 0.49, 0.24)]
const BAGNATE := Color(0.62, 0.6, 0.6)


func _ready() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _foglia()
	mm.instance_count = PER_ULIVO * ULIVI.size()
	var caso := RandomNumberGenerator.new()
	caso.seed = 12
	# a giro fra gli ulivi: togliendo le ultime (altre stagioni) si dirada dappertutto allo stesso modo
	for i in mm.instance_count:
		var u: Array = ULIVI[i % ULIVI.size()]
		var a := caso.randf() * TAU
		var d := 0.35 + pow(caso.randf(), 0.7) * (float(u[2]) + 0.6)
		var x := float(u[0]) + cos(a) * d
		var z := float(u[1]) + sin(a) * d
		var giro := Basis.from_euler(Vector3(caso.randf_range(-0.2, 0.2), caso.randf() * TAU, caso.randf_range(-0.2, 0.2)))
		mm.set_instance_transform(i, Transform3D(giro.scaled_local(Vector3.ONE * caso.randf_range(0.11, 0.17)),
			Vector3(x, Quote.altezza(x, z) + caso.randf_range(0.012, 0.024), z)))
		mm.set_instance_color(i, COLORI[caso.randi() % COLORI.size()])
	multimesh = mm
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.85
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Eventi.ambiente_cambiato.connect(aggiorna)
	Eventi.dentro_fuori.connect(_mostra)
	Preferenze.cambiate.connect(func() -> void: _mostra(Gioco.nonna != null and Gioco.nonna.dentro))
	_mostra(Gioco.nonna != null and Gioco.nonna.dentro)
	aggiorna()


func _mostra(dentro: bool) -> void:
	visible = not dentro and not Preferenze.leggera()


## Quante se ne vedono e quanto sono scure, secondo stagione e tempo
func aggiorna() -> void:
	multimesh.visible_instance_count = roundi(multimesh.instance_count * float(STAGIONI.get(Ambiente.stagione, 0.6)))
	(material_override as StandardMaterial3D).albedo_color = BAGNATE if Ambiente.tempo == &"pioggia" else Color.WHITE


## Una foglia d'ulivo lunga 1: sei spicchi attorno alla nervatura, coi bordi un po' rialzati perché prenda la luce
static func _foglia() -> ArrayMesh:
	var giro := [Vector3(-0.5, 0.02, 0.0), Vector3(-0.2, 0.07, -0.16), Vector3(0.17, 0.07, -0.15), Vector3(0.5, 0.06, 0.0),
		Vector3(0.17, 0.07, 0.15), Vector3(-0.2, 0.07, 0.16)]
	var punti := PackedVector3Array()
	var normali := PackedVector3Array()
	for i in giro.size():
		for p: Vector3 in [Vector3.ZERO, giro[i], giro[(i + 1) % giro.size()]]:
			punti.append(p)
			normali.append(Vector3(0.0, 1.0, -p.z * 2.0).normalized())
	var dati := []
	dati.resize(Mesh.ARRAY_MAX)
	dati[Mesh.ARRAY_VERTEX] = punti
	dati[Mesh.ARRAY_NORMAL] = normali
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dati)
	return m
