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
const PORTA_PIU_PIANO := 0.55  ## il fascio della porta, largo com'è, va più tenue

## tutte le aperture delle stanze in vista stanno in tre disegni soli (fasci, macchie, polvere), non tre per apertura
var _fasci: MeshInstance3D
var _chiazze: MeshInstance3D
var _polvere: MultiMeshInstance3D
var _semi: Array[Array] = []  ## per apertura, i semi della polvere
var _ultima := Vector2(-9, -9)
var _viste := -1  ## quali aperture stanno nelle maglie (un bit ciascuna)
var _leggera := false


func _init(leggera: bool) -> void:
	name = "Aria"
	_leggera = leggera
	var caso := RandomNumberGenerator.new()
	caso.seed = 7
	var quanti := 40 if leggera else 90
	for a: Array in APERTURE:
		var semi: Array[Vector3] = []
		for i in quanti:
			semi.append(Vector3(caso.randf(), caso.randf(), caso.randf()))
		_semi.append(semi)
	_fasci = _maglia(RAGGIO)
	_chiazze = _maglia(CHIAZZA)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 0.011
	mm.mesh = q
	mm.instance_count = quanti * APERTURE.size()
	_polvere = MultiMeshInstance3D.new()
	_polvere.multimesh = mm
	var m := ShaderMaterial.new()
	m.shader = POLVERE
	m.render_priority = 3
	_polvere.material_override = m
	_polvere.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_polvere)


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
	var viste := 0
	for i in APERTURE.size():
		if visibili.has(APERTURE[i][0]):
			viste |= 1 << i
	var d := _direzione()
	var chiave := Vector2(snappedf(d.x, 0.02), snappedf(d.y, 0.02))
	if chiave != _ultima or viste != _viste:
		_ultima = chiave
		_viste = viste
		_rifai(d)
	var sereno := 1.0 if Ambiente.tempo == &"sereno" else 0.25
	var sole := (Ambiente.giorno_k * 0.8 + Ambiente.crepuscolo_k * 0.7 + Ambiente.notte_k * 0.22) * sereno
	# senza sole pieno i fasci quasi non si vedono: in leggera non si disegnano, né la polvere che vi galleggia
	var spento := _leggera and Ambiente.tempo != &"sereno"
	_fasci.visible = viste != 0 and not spento
	_chiazze.visible = viste != 0
	_polvere.visible = viste != 0 and sole > 0.05 and not spento
	var valori := [[_fasci, 0.17 * sole], [_chiazze, 0.3 * sole * forza], [_polvere, 0.55 * sole]]
	for v: Array in valori:
		var m := (v[0] as GeometryInstance3D).material_override as ShaderMaterial
		m.set_shader_parameter("colore", colore)
		m.set_shader_parameter("forza", v[1])


## Rifà le tre maglie con le sole aperture in vista, lungo la direzione della luce `d`
func _rifai(d: Vector3) -> void:
	var fasci := [PackedVector3Array(), PackedVector2Array(), PackedColorArray()]
	var chiazze := [PackedVector3Array(), PackedVector2Array(), PackedColorArray()]
	var mm := _polvere.multimesh
	var granelli := 0
	for n in APERTURE.size():
		if not _viste & (1 << n):
			continue
		var a: Array = APERTURE[n]
		var bordo := [Vector3(a[1], a[3], Z), Vector3(a[2], a[3], Z), Vector3(a[2], a[4], Z), Vector3(a[1], a[4], Z)]
		var piedi: Array[Vector3] = []
		for p: Vector3 in bordo:
			var t := minf((p.y - 0.012) / -d.y, (p.z + 2.6) / -d.z)
			piedi.append(p + d * t)
		# nel colore dei vertici: R quanto è forte il fascio di questa apertura, G quanta crociera ha la sua macchia
		var segno := Color(PORTA_PIU_PIANO if a[5] == 0.0 else 1.0, a[5], 0.0)
		var u := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
		for i in 4:
			var j := (i + 1) % 4
			_quadro(fasci, [bordo[i], bordo[j], piedi[j], piedi[i]], u, segno)
		# la macchia: dove arrivano i quattro angoli (per la porta, i piedi stanno sulla soglia)
		var su := Vector3(0, 0.008, 0)
		var terra := [piedi[0] + su, piedi[1] + su, piedi[2] + su, piedi[3] + su]
		for k in 4:
			terra[k].y = maxf(terra[k].y, 0.012)
		_quadro(chiazze, terra, u, segno)
		for s: Vector3 in _semi[n]:
			var alto: Vector3 = bordo[0].lerp(bordo[1], s.x).lerp(bordo[3].lerp(bordo[2], s.x), s.y)
			var basso: Vector3 = piedi[0].lerp(piedi[1], s.x).lerp(piedi[3].lerp(piedi[2], s.x), s.y)
			mm.set_instance_transform(granelli, Transform3D(Basis.IDENTITY, alto.lerp(basso, s.z * 0.85 + 0.03)))
			granelli += 1
	mm.visible_instance_count = granelli
	_metti(_fasci, fasci)
	_metti(_chiazze, chiazze)


static func _quadro(dati: Array, q: Array, u: Array, colore: Color) -> void:
	for k: int in [0, 1, 2, 0, 2, 3]:
		dati[0].append(q[k])
		dati[1].append(u[k])
		dati[2].append(colore)


func _metti(n: MeshInstance3D, dati: Array) -> void:
	var mesh := n.mesh as ArrayMesh
	mesh.clear_surfaces()
	if (dati[0] as PackedVector3Array).is_empty():
		return
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = dati[0]
	a[Mesh.ARRAY_TEX_UV] = dati[1]
	a[Mesh.ARRAY_COLOR] = dati[2]
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
