class_name Ingombro
extends RefCounted
## Quanto è grande ogni bestia e come si fanno largo senza attraversarsi. Il corpo è una capsula dalla coda al muso
## (un cerchio al centro lasciava testa e coda dentro agli altri).

## coda (m dietro il centro), muso (m davanti), raggio, peso (chi pesa meno si sposta di più)
const CORPI := {&"asino": [-0.6, 0.85, 0.27, 120.0], &"cane": [-0.27, 0.4, 0.13, 20.0], &"gatto": [-0.2, 0.19, 0.09, 4.0],
	&"gallina": [-0.15, 0.15, 0.1, 2.5], &"gallo": [-0.26, 0.14, 0.12, 3.0], &"pulcino": [-0.04, 0.05, 0.045, 0.2]}


static func estremi(b: Bestia) -> PackedVector2Array:
	var c: Array = CORPI[b.specie]
	var avanti := Vector2(sin(b.rotation.y), cos(b.rotation.y))
	return PackedVector2Array([b.piano() + avanti * float(c[0]), b.piano() + avanti * float(c[1])])


static func raggio(b: Bestia) -> float:
	return CORPI[b.specie][2]


## Quanto «a» deve spostarsi per uscire da «b» (zero se non si toccano)
static func dentro(a: Bestia, b: Bestia) -> Vector2:
	var minimo := raggio(a) + raggio(b)
	if a.piano().distance_to(b.piano()) > 1.8:
		return Vector2.ZERO
	var ea := estremi(a)
	var eb := estremi(b)
	var vicini := Geometry2D.get_closest_points_between_segments(ea[0], ea[1], eb[0], eb[1])
	var v: Vector2 = vicini[0] - vicini[1]
	var d := v.length()
	if d >= minimo:
		return Vector2.ZERO
	if d < 0.01:
		v = a.piano() - b.piano()
		if v.length() < 0.001:
			v = Vector2.RIGHT
	return v.normalized() * (minimo - d)


## Un giro di spintarelle fra tutte le bestie per terra (il gatto sta per conto suo: muretto e casa)
static func separa(bestie: Array[Bestia], dt: float) -> void:
	for i in bestie.size():
		var a := bestie[i]
		if a.recinto == null or not a.is_visible_in_tree():
			continue
		for j in range(i + 1, bestie.size()):
			var b := bestie[j]
			if b.recinto == null or _covati(a, b) or _covati(b, a):
				continue
			var v := dentro(a, b)
			if v == Vector2.ZERO:
				continue
			v = v.limit_length(1.5 * dt)
			var wa: float = CORPI[b.specie][3]
			var wb: float = CORPI[a.specie][3]
			# chi è stato toccato resta dov'è: si spostano gli altri. Così chi sta seduto o sdraiato: una gallina che gli
			# camminava addosso lo portava a spasso per terra (26/12)
			if a.fermo_per > 0.0:
				wa = 0.0
			elif b.fermo_per > 0.0:
				wb = 0.0
			elif a.ritta() < 0.5 and b.ritta() >= 0.5:
				wa = 0.0
			elif b.ritta() < 0.5 and a.ritta() >= 0.5:
				wb = 0.0
			var tutto := maxf(wa + wb, 0.001)
			a.scosta(v * (wa / tutto))
			b.scosta(-v * (wb / tutto))


## I pulcini di notte stanno sotto la chioccia, ammucchiati: non si scansano né da lei né fra loro (i loro posti sono
## più vicini di quanto sono larghi, e spingendosi camminavano senza fine)
static func _covati(piccolo: Bestia, grande: Bestia) -> bool:
	if not (piccolo is Pennuto) or (piccolo as Pennuto).chioccia == null:
		return false
	var madre := (piccolo as Pennuto).chioccia
	if madre.stato != &"dorme":
		return false
	return madre == grande or (grande is Pennuto and (grande as Pennuto).chioccia == madre)
