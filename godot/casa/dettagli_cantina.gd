class_name DettagliCantina
extends RefCounted
## La cantina (interni.py, B9 e D-99): fiaschi sulla mensola, cassette di bottiglie, tino, aglio nel cesto, capasone
## e damigiana. In più, sul muro di ponente (quello dietro la nonna), le tavole delle conserve e la pertica di
## salsicce e caciocavalli: senza, dal telefono si vedeva un muro nudo.

const F := preload("res://casa/forme.gd")
const C := preload("res://casa/cose.gd")


static func costruisci(o: F, l: F) -> void:
	for passo in passi(o, l):
		passo.call()


## La stessa cosa a gruppi, uno per fotogramma: ciascuno sta sotto i 15 ms e l'ordine non cambia
static func passi(o: F, l: F) -> Array[Callable]:
	return [
		func() -> void:
			_fiaschi(o, l)
			_cassetta(o, l, Vector3(-4.55, 0.0, -0.8), 0)
			_cassetta(o, l, Vector3(-4.55, 0.0, -1.55), 1)
			_tino(o, l, Vector3(-7.9, 0.0, -0.85))
			_aglio(o, Vector3(-4.4, 0.0, 1.15))
			o.appoggia(0.0, 0.2)
			C.capasa(o, l, Vector3(-6.05, 0.0, -2.3), 1.65, C.RAMINA)
			C.capasa(o, l, Vector3(-4.55, 0.0, 2.33), 0.8, C.SMALTO)
			C.damigiana(o, l, Vector3(-4.32, 0.0, -2.38))
			o.appoggia(-1000.0),
		func() -> void:
			_conserve(o, l)
			_pertica(o, l)
			_scaffale(o, l),
	]


static func _fiaschi(o: F, l: F) -> void:
	o.scatola(Vector3(-6.0, 2.02, -2.61), Vector3(1.8, 0.04, 0.38), F.LEGNO, C.LEGNO_CHIARO.darkened(0.15))
	for x: float in [-6.7, -5.3]:
		o.tubo(PackedVector3Array([Vector3(x, 2.0, -2.5), Vector3(x, 1.82, -2.78)]), PackedFloat32Array([0.015]), F.LEGNO, C.LEGNO_SCURO, 5)
	o.appoggia(2.04, 0.07)
	for x: float in [-6.6, -6.25, -5.9, -5.55]:
		C.fiasco(o, l, Vector3(x, 2.04, -2.6 + 0.03 * sin(x * 9.0)))
	C.bottiglia(o, l, Vector3(-5.3, 2.04, -2.62), 0.3, Color(0.2, 0.1, 0.06))
	o.appoggia(-1000.0)


## La cassetta a doghe con nove bottiglie
static func _cassetta(o: F, l: F, dove: Vector3, seme: int) -> void:
	o.appoggia(0.0, 0.12)
	var legno := C.LEGNO_CHIARO.darkened(0.1 * seme)
	for y: float in [0.05, 0.16]:
		for sg: float in [-1.0, 1.0]:
			o.scatola(dove + Vector3(sg * 0.34, y, 0.0), Vector3(0.02, 0.08, 0.7), F.LEGNO, legno)
			o.scatola(dove + Vector3(0.0, y, sg * 0.34), Vector3(0.66, 0.08, 0.02), F.LEGNO, legno.darkened(0.08))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			o.scatola(dove + Vector3(sx * 0.335, 0.11, sz * 0.335), Vector3(0.04, 0.22, 0.04), F.LEGNO, legno.darkened(0.25))
	o.scatola(dove + Vector3(0, 0.012, 0), Vector3(0.7, 0.024, 0.7), F.LEGNO, legno.darkened(0.2))
	var k := seme
	for x: float in [-0.2, 0.0, 0.2]:
		for z: float in [-0.2, 0.0, 0.2]:
			k += 1
			if k % 7 == 3:
				continue  # una bottiglia l'hanno già presa
			C.bottiglia(o, l, dove + Vector3(x, 0.024, z), 0.31, C.VETRO_VERDE if k % 3 else Color(0.24, 0.12, 0.07), k % 2 == 0)
	o.appoggia(-1000.0)


## Il tino di doghe coi cerchi di ferro, aperto, col mosto scuro
static func _tino(o: F, l: F, dove: Vector3) -> void:
	o.appoggia(0.0, 0.16)
	var t := Transform3D(Basis.IDENTITY, dove)
	o.tornio(C.profilo([[0, 0], [0.258, 0], [0.295, 0.5], [0.292, 0.52], [0.262, 0.52], [0.232, 0.06], [0, 0.06]]), t, F.LEGNO, C.LEGNO_CHIARO.darkened(0.08), 22, 10.0)
	for y: float in [0.07, 0.25, 0.42]:
		var r := 0.258 + 0.037 * y / 0.5
		o.tornio(C.profilo([[r, y], [r + 0.008, y + 0.005], [r + 0.008, y + 0.03], [r + 0.002, y + 0.035]]), t, F.LISCIO, C.FERRO, 22)
	o.appoggia(-1000.0)
	l.disco(C.a(dove.x, 0.38, dove.z), 0.26, F.LISCIO, Color(0.23, 0.03, 0.07), 20)


static func _aglio(o: F, dove: Vector3) -> void:
	o.appoggia(0.0, 0.1)
	C.cesto(o, dove, 0.16, 0.2, 0.1)
	o.appoggia(-1000.0)
	for k in 14:
		var r := 0.085 if k < 8 else 0.042
		var y := 0.14 if k < 8 else (0.19 if k < 13 else 0.235)
		var an := TAU * k / (8.0 if k < 8 else 5.0) + 0.3
		var p := Vector3(cos(an) * r, y, sin(an) * r) if k < 13 else Vector3(0, y, 0)
		C.aglio(o, dove + p, 0.036, Basis(Vector3(cos(an + 1.6), 0, sin(an + 1.6)), 0.35 * sin(k * 3.7)))


## Due tavole sul muro di ponente, con orci, barattoli e bottiglie
static func _conserve(o: F, l: F) -> void:
	for tavola: Array in [[1.42, -0.35, 1.9], [1.88, 0.0, 1.55]]:
		var y: float = tavola[0]
		var z0: float = tavola[1]
		var z1: float = tavola[2]
		o.scatola(Vector3(-8.47, y, (z0 + z1) / 2.0), Vector3(0.26, 0.035, z1 - z0), F.LEGNO, C.LEGNO_CHIARO.darkened(0.2))
		for z: float in [z0 + 0.12, z1 - 0.12]:
			o.tubo(PackedVector3Array([Vector3(-8.38, y - 0.01, z), Vector3(-8.59, y - 0.2, z)]), PackedFloat32Array([0.014]), F.LEGNO, C.LEGNO_SCURO, 5)
	o.appoggia(1.438, 0.07)
	C.orcio(o, l, Vector3(-8.46, 1.438, -0.17), 0.13, 0.3, C.SMALTO)
	var z := 0.08
	for k in 5:
		var dentro: Color = [Color(0.66, 0.14, 0.08), Color(0.5, 0.45, 0.16), Color(0.66, 0.14, 0.08), Color(0.72, 0.42, 0.08), Color(0.3, 0.1, 0.18)][k]
		C.barattolo(o, l, Vector3(-8.45, 1.438, z), 0.064 + 0.006 * (k % 2), 0.19 + 0.03 * (k % 3), dentro, Color(0.84, 0.77, 0.62) if k % 2 else Color(0.72, 0.2, 0.16))
		z += 0.165
	C.orcio(o, l, Vector3(-8.46, 1.438, 1.05), 0.11, 0.25, C.RAMINA)
	C.orcio(o, l, Vector3(-8.46, 1.438, 1.37), 0.14, 0.33, Color(0.62, 0.33, 0.14))
	C.orcio(o, l, Vector3(-8.46, 1.438, 1.7), 0.09, 0.2, C.SMALTO)
	o.appoggia(1.898, 0.07)
	for k in 9:
		C.bottiglia(o, l, Vector3(-8.46 + 0.02 * sin(k * 2.0), 1.898, 0.12 + 0.165 * k), 0.29 + 0.025 * (k % 3), C.VETRO_VERDE if k % 4 else Color(0.24, 0.12, 0.07), k % 3 != 1)
	o.appoggia(-1000.0)


## La pertica appesa alla volta: tre filze di salsicce a rocchi e due coppie di caciocavalli legati per il collo
static func _pertica(o: F, _l: F) -> void:
	var x := -7.85
	var y := 2.42
	o.tubo(PackedVector3Array([Vector3(x, y, 0.05), Vector3(x, y, 1.65)]), PackedFloat32Array([0.022]), F.CORTECCIA, C.LEGNO_CHIARO.darkened(0.2), 8)
	for z: float in [0.12, 1.58]:
		o.tubo(PackedVector3Array([Vector3(x, y, z), Vector3(x, 3.45, z)]), PackedFloat32Array([0.005]), F.PAGLIA, C.SPAGO, 4)
	var seme := 0
	for z: float in [0.27, 0.47, 0.67]:
		_salsiccia(o, Vector3(x, y, z), 7 - seme % 2, seme)
		seme += 1
	for z: float in [0.98, 1.36]:
		for sg: float in [-1.0, 1.0]:
			var giu := 0.27 + 0.045 * sg * (1.0 if z < 1.2 else -1.0)
			var c := Vector3(x + sg * 0.092, y - giu, z + 0.015 * sg)
			o.tubo(PackedVector3Array([Vector3(x, y + 0.025, z), Vector3(x + sg * 0.038, y + 0.008, z), c + Vector3(-sg * 0.012, 0.09, 0)]),
				PackedFloat32Array([0.0045]), F.PAGLIA, C.SPAGO, 5)
			_caciocavallo(o, c, seme)
			seme += 1


## La pera di pasta filata: la pancia, il collo strozzato dallo spago e la testina
static func _caciocavallo(o: F, dove: Vector3, seme: int) -> void:
	var profilo := PackedVector2Array([Vector2(-0.125, 0.0), Vector2(-0.118, 0.042), Vector2(-0.095, 0.072), Vector2(-0.058, 0.088), Vector2(-0.02, 0.084),
		Vector2(0.018, 0.064), Vector2(0.05, 0.04), Vector2(0.072, 0.02), Vector2(0.082, 0.017), Vector2(0.092, 0.026), Vector2(0.108, 0.033),
		Vector2(0.123, 0.024), Vector2(0.132, 0.0)])
	var quote := PackedFloat32Array()
	for p in profilo:
		quote.append(p.x)
	var fase := seme * 1.7
	var paglia := Color(0.95, 0.79, 0.45).darkened(0.05 * (seme % 3))
	o.rivoluzione(Transform3D(Basis(Vector3.UP, fase), dove), quote, F.angoli(12),
		func(q: float, a: float) -> float: return F.curva(q, profilo) * (1.0 + 0.06 * sin(a * 2.0 + fase) * float(q < 0.02) + 0.05 * sin(a * 9.0) * float(q > 0.04 and q < 0.1)),
		func(q: float, a: float) -> Color:
			# crosta stagionata a chiazze, più scura in cima e dove ha toccato la stuoia
			var c := paglia.lerp(Color(0.56, 0.33, 0.11), smoothstep(-0.04, 0.09, q) * 0.85)
			c = c.lerp(Color(0.66, 0.44, 0.18), 0.7 * smoothstep(0.55, 0.9, RifattiCasa.caso(a * 1.7, q * 22.0, fase)))
			return c.darkened(0.14 * RifattiCasa.caso(a * 3.0, q * 45.0, fase) + (0.18 if q < -0.1 else 0.0)),
		F.COTTO)
	var nodo := PackedVector3Array()
	for k in 9:
		nodo.append(dove + Vector3(cos(TAU * k / 8.0) * 0.022, 0.08, sin(TAU * k / 8.0) * 0.022))
	o.tubo(nodo, PackedFloat32Array([0.0055]), F.PAGLIA, C.SPAGO, 4)


## Una filza a ferro di cavallo sulla pertica: rocchi opachi, grana di grasso, legati uno all'altro con lo spago
static func _salsiccia(o: F, sopra: Vector3, rocchi: int, seme: int) -> void:
	var passo := 0.098
	var lungo := passo * rocchi
	# il cammino: su da un lato, sopra la pertica, giù dall'altro
	var in_punto := func(s: float) -> Vector3:
		var mezzo := s - lungo * 0.5
		var colmo := 0.052
		var arco := PI * colmo * 0.5
		var lato := signf(mezzo)
		if absf(mezzo) < arco:
			var a := mezzo / colmo
			return sopra + Vector3(sin(a) * colmo, cos(a) * 0.048, 0.0)
		var giu := absf(mezzo) - arco
		return sopra + Vector3(lato * (colmo + 0.012 * sin(giu * 9.0 + seme)), -giu, 0.012 * sin(giu * 13.0 + lato + seme))
	for k in rocchi:
		var a: Vector3 = in_punto.call(passo * k + 0.006)
		var b: Vector3 = in_punto.call(passo * (k + 1) - 0.006)
		var y := (b - a).normalized()
		var x := y.cross(Vector3.BACK).normalized()
		var l := a.distance_to(b)
		var r := 0.024 - 0.002 * RifattiCasa.caso(k, seme)
		var pancia: Vector3 = (in_punto.call(passo * (k + 0.5)) as Vector3) - (a + b) * 0.5
		var t := Transform3D(Basis(x, y, x.cross(y)), a)
		var profilo := PackedVector2Array([Vector2(0.0, 0.004), Vector2(l * 0.06, r * 0.72), Vector2(l * 0.18, r), Vector2(l * 0.82, r), Vector2(l * 0.94, r * 0.72), Vector2(l, 0.004)])
		var quote := PackedFloat32Array([0.0, l * 0.08, l * 0.25, l * 0.75, l * 0.92, l])
		var prima := o.vertici.size()
		o.rivoluzione(t, quote, F.angoli(7),
			func(q: float, g: float) -> float: return F.curva(q, profilo) * (1.0 + 0.07 * sin(g * 3.0 + q * 130.0 + k)),
			func(q: float, g: float) -> Color:
				var carne := Color(0.72, 0.26, 0.15).lerp(Color(0.5, 0.15, 0.1), RifattiCasa.caso(k, seme, 3.0))
				var h := RifattiCasa.caso(g * 7.0, q * 300.0, k + seme * 9.0)
				return Color(0.84, 0.66, 0.54) if h > 0.86 else carne.darkened(0.25 * RifattiCasa.caso(q * 80.0, g * 2.0)),
			F.JUTA)
		# il rocchio segue la curva
		for i in range(prima, o.vertici.size()):
			var s := clampf((o.vertici[i] - a).dot(y) / l, 0.0, 1.0)
			o.vertici[i] += pancia * sin(PI * s)
		var legatura: Vector3 = in_punto.call(passo * k)
		o.palla(legatura, Vector3(0.011, 0.006, 0.011), F.PAGLIA, C.SPAGO, 5, 2)
	o.palla(in_punto.call(lungo), Vector3(0.01, 0.012, 0.01), F.PAGLIA, C.SPAGO, 6, 3)


## Lo scaffale del modello, che era vuoto
static func _scaffale(o: F, l: F) -> void:
	C.barattolo(o, l, Vector3(-8.24, 0.46, -0.32), 0.065, 0.2, Color(0.66, 0.14, 0.08), Color(0.84, 0.77, 0.62))
	C.barattolo(o, l, Vector3(-8.25, 0.46, -0.15), 0.065, 0.2, Color(0.66, 0.14, 0.08), Color(0.84, 0.77, 0.62))
	C.orcio(o, l, Vector3(-8.24, 0.74, -0.24), 0.11, 0.24, C.SMALTO)
	C.bottiglia(o, l, Vector3(-8.24, 0.46, 0.0), 0.24, Color(0.3, 0.36, 0.12))
