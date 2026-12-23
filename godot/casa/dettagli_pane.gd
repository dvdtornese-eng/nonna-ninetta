extends RefCounted
## Ciò che sta sul tavolo di cucina al posto dei due panini (parevano hamburger): la pagnotta incisa a croce con due
## fette sul canovaccio, e la ciotola delle olive. Restano il gruppo «panini», così si tolgono quando servono le mani.

const F := preload("res://casa/forme.gd")
const C := preload("res://casa/cose.gd")
const PIANO := 0.822  ## m, il piano del tavolo
## nodo del modello -> dove sta ciò che lo sostituisce
const POSTI := {&"panino_tonno": Vector3(-0.95, PIANO, 0.36), &"panino_pesto": Vector3(0.9, PIANO, 0.42)}


static func maglia(nome: StringName) -> ArrayMesh:
	var o := F.new()
	var dove: Vector3 = POSTI[nome]
	o.appoggia(PIANO, 0.035)
	if nome == &"panino_tonno":
		_canovaccio(o, dove + Vector3(0.02, 0.0, 0.0))
		_pagnotta(o, dove + Vector3(-0.045, 0.004, -0.015))
		_fetta(o, dove + Vector3(0.095, 0.006, 0.035), 0.35)
		_fetta(o, dove + Vector3(0.12, 0.016, 0.055), -0.25)
	else:
		_olive(o, dove)
	return o.maglia()


static func _canovaccio(o: F, c: Vector3) -> void:
	var tela := Color(0.9, 0.86, 0.75)
	var giro := Basis(Vector3.UP, 0.18)
	var strisce: Array = [[-0.17, -0.12, tela], [-0.12, -0.095, Color(0.66, 0.2, 0.14)], [-0.095, 0.1, tela],
		[0.1, 0.125, Color(0.66, 0.2, 0.14)], [0.125, 0.17, tela]]
	for s: Array in strisce:
		var x0: float = s[0]
		var x1: float = s[1]
		o.quadro(c + giro * Vector3(x0, 0.0035, 0.115), c + giro * Vector3(x1, 0.0035, 0.115), c + giro * Vector3(x1, 0.0035, -0.115),
			c + giro * Vector3(x0, 0.0035, -0.115), F.JUTA, s[2])


## La pagnotta di grano duro: crosta bruna, la croce che si apre chiara, un velo di farina
static func _pagnotta(o: F, c: Vector3) -> void:
	var profilo := PackedVector2Array([Vector2(0.03, 0.0), Vector2(0.092, 0.004), Vector2(0.108, 0.024), Vector2(0.101, 0.05),
		Vector2(0.078, 0.073), Vector2(0.045, 0.086), Vector2(0.016, 0.091), Vector2(0.0, 0.092)])
	var taglio := func(q: float, a: float) -> float:
		return (1.0 - smoothstep(0.15, 0.45, absf(sin(2.0 * a + 0.5)))) * smoothstep(3.0, 4.0, q)
	o.rivoluzione(C.a(c.x, c.y, c.z), PackedFloat32Array([0.0, 1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0]), F.angoli(41),
		func(q: float, a: float) -> Vector2:
			var v := profilo[int(q)]
			var gobba := 1.0 + 0.045 * sin(a * 3.0 + 1.0) + 0.02 * sin(a * 7.0 + q)
			return Vector2(v.x * gobba, v.y - 0.009 * float(taglio.call(q, a)) + 0.0025 * sin(a * 5.0 + q * 2.0) * minf(q, 1.0)),
		func(q: float, a: float) -> Color:
			var crosta := Color(0.95, 0.7, 0.36).lerp(Color(0.78, 0.49, 0.2), smoothstep(2.0, 5.0, q))
			crosta = crosta.lerp(Color(1.0, 0.93, 0.7), float(taglio.call(q, a)))
			var farina := RifattiCasa.caso(q * 5.0, a * 11.0, 3.0)
			return crosta.lerp(Color(0.93, 0.86, 0.7), 0.45 if farina > 0.82 and q > 2.0 else 0.0).darkened(0.12 * RifattiCasa.caso(q, a * 4.0)),
		F.LISCIO)


## Una fetta tagliata: la mollica paglierina coi buchi dentro l'orlo di crosta
static func _fetta(o: F, c: Vector3, gira: float) -> void:
	var giro := Basis(Vector3.UP, gira) * Basis.from_scale(Vector3(1.25, 1.0, 0.85))
	var t := Transform3D(giro, c)
	o.tornio(C.profilo([[0, 0], [0.052, 0], [0.056, 0.008], [0.052, 0.016]]), t, F.LISCIO, Color(0.56, 0.32, 0.12), 18)
	o.disco(Transform3D(giro, c + Vector3(0, 0.0162, 0)), 0.05, F.JUTA, Color(0.97, 0.88, 0.62), 18)
	for k in 9:
		var an := k * 2.4
		var r := 0.011 + 0.0042 * k
		o.disco(Transform3D(Basis.IDENTITY, c + giro * Vector3(cos(an) * r, 0.0168, sin(an) * r)), 0.0035 + 0.0012 * (k % 3), F.LISCIO,
			Color(0.8, 0.66, 0.4), 7)


## Le olive nella ciotola di coccio smaltata
static func _olive(o: F, c: Vector3) -> void:
	var t := Transform3D(Basis.IDENTITY, c)
	o.tornio(C.profilo([[0, 0], [0.052, 0], [0.078, 0.016], [0.092, 0.047], [0.098, 0.052]]), t, F.COTTO, Color(0.7, 0.34, 0.16), 24)
	o.tornio(C.profilo([[0.098, 0.052], [0.09, 0.055], [0.08, 0.042], [0.055, 0.02], [0, 0.018]]), t, F.LISCIO, Color(0.91, 0.84, 0.62), 24)
	var caso := RandomNumberGenerator.new()
	caso.seed = 17
	var tinte: Array[Color] = [Color(0.16, 0.08, 0.12), Color(0.24, 0.1, 0.14), Color(0.3, 0.36, 0.09), Color(0.45, 0.45, 0.13)]
	for k in 34:
		var alto := 0 if k < 20 else (1 if k < 30 else 2)
		var r: float = sqrt(caso.randf()) * [0.064, 0.047, 0.025][alto]
		var an := caso.randf() * TAU
		var p := c + Vector3(cos(an) * r, 0.033 + 0.012 * alto, sin(an) * r)
		var giro := Basis(Vector3.UP, caso.randf() * TAU) * Basis(Vector3.FORWARD, caso.randf_range(-0.4, 0.4))
		var tinta := tinte[caso.randi() % tinte.size()]
		o.palla(p, Vector3(0.0165, 0.0115, 0.0115), F.LISCIO, tinta, 7, 4, giro)
		o.disco(Transform3D(Basis.IDENTITY, p + Vector3(-0.003, 0.0118, 0.002)), 0.0022, F.LISCIO, tinta.lightened(0.6), 5)
	# due foglie d'ulivo sull'orlo
	for an: float in [2.2, 2.75]:
		var d := Vector3(cos(an + 1.7), 0.12, sin(an + 1.7)).normalized()
		o.foglia(c + Vector3(cos(an) * 0.085, 0.058, sin(an) * 0.085), d, d.cross(Vector3.UP), 0.055, 0.01, Color(0.36, 0.46, 0.24))
