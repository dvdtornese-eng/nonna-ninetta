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
		var m := MeshInstance3D.new()
		m.mesh = _lampada(cima - p.y)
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


## La lucerna di rame brunito: coppa con l'orlo, l'olio, il beccuccio con lo stoppino, tre catenelle e l'anello
static func _lampada(alto: float) -> ArrayMesh:
	var o := FormeCasa.new()
	var rame := Color(0.66, 0.5, 0.34)
	var scuro := Color(0.34, 0.23, 0.14)
	var t := Transform3D.IDENTITY
	o.tornio(PackedVector2Array([Vector2(0.0, -0.112), Vector2(0.018, -0.1), Vector2(0.01, -0.084), Vector2(0.036, -0.07), Vector2(0.082, -0.05),
		Vector2(0.116, -0.022), Vector2(0.128, 0.004)]), t, FormeCasa.LISCIO, rame, 22)
	o.tornio(PackedVector2Array([Vector2(0.128, 0.004), Vector2(0.142, 0.012), Vector2(0.14, 0.022), Vector2(0.122, 0.018)]), t, FormeCasa.LISCIO,
		rame.lightened(0.16), 22)
	o.tornio(PackedVector2Array([Vector2(0.122, 0.018), Vector2(0.104, -0.012), Vector2(0.0, -0.02)]), t, FormeCasa.LISCIO, scuro, 22)
	o.disco(Transform3D(Basis.IDENTITY, Vector3(0, -0.006, 0)), 0.109, FormeCasa.LISCIO, Color(0.28, 0.2, 0.05), 22)
	o.tubo(PackedVector3Array([Vector3(0, -0.02, 0), Vector3(0, -0.003, 0)]), PackedFloat32Array([0.008, 0.005]), FormeCasa.LISCIO, Color(0.12, 0.09, 0.07), 7)
	for k in 3:
		var a := TAU * k / 3.0 + 0.4
		var orlo := Vector3(cos(a) * 0.136, 0.02, sin(a) * 0.136)
		o.palla(orlo, Vector3(0.011, 0.011, 0.011), FormeCasa.LISCIO, scuro, 8, 4)
		_catena(o, orlo, Vector3(0, 0.34, 0), scuro)
	_maglia_tonda(o, Vector3(0, 0.352, 0), Basis(Vector3.RIGHT, PI / 2.0), 0.026, 0.0055, scuro, 12)
	_catena(o, Vector3(0, 0.375, 0), Vector3(0, alto, 0), scuro)
	o.tornio(PackedVector2Array([Vector2(0.0, -0.035), Vector2(0.022, -0.028), Vector2(0.06, -0.006), Vector2(0.062, 0.0)]),
		Transform3D(Basis.IDENTITY, Vector3(0, alto, 0)), FormeCasa.LISCIO, scuro, 14)
	return o.maglia()


## Anelli allungati, uno per dritto e uno per traverso
static func _catena(o: FormeCasa, da: Vector3, a: Vector3, colore: Color) -> void:
	var asse := (a - da).normalized()
	var u := asse.cross(Vector3.RIGHT if absf(asse.x) < 0.9 else Vector3.BACK).normalized()
	var v := asse.cross(u)
	var n := maxi(roundi(da.distance_to(a) / 0.033), 1)
	var passo := da.distance_to(a) / n
	for k in n:
		var lato := u if k % 2 == 0 else v
		var centro := da + asse * passo * (k + 0.5)
		var p := PackedVector3Array()
		for i in 7:
			var g := TAU * i / 6.0
			p.append(centro + asse * cos(g) * passo * 0.66 + lato * sin(g) * 0.0085)
		o.tubo(p, PackedFloat32Array([0.0028]), FormeCasa.LISCIO, colore, 3)


static func _maglia_tonda(o: FormeCasa, centro: Vector3, giro: Basis, r: float, spesso: float, colore: Color, lati: int) -> void:
	var p := PackedVector3Array()
	for i in lati + 1:
		var g := TAU * i / lati
		p.append(centro + giro * Vector3(cos(g) * r, 0.0, sin(g) * r))
	o.tubo(p, PackedFloat32Array([spesso]), FormeCasa.LISCIO, colore, 5)
