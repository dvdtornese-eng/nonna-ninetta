class_name DettagliCantina
extends RefCounted
## La cantina (interni.py, B9 e D-99): fiaschi sulla mensola, cassette di bottiglie, tino, aglio nel cesto, capasone
## e damigiana. In più, sul muro di ponente (quello dietro la nonna), le tavole delle conserve e la pertica di
## salsicce e caciocavalli: senza, dal telefono si vedeva un muro nudo.

const F := preload("res://casa/forme.gd")
const C := preload("res://casa/cose.gd")


static func costruisci(o: F, l: F) -> void:
	_fiaschi(o, l)
	_cassetta(o, l, Vector3(-4.55, 0.0, -0.8), 0)
	_cassetta(o, l, Vector3(-4.55, 0.0, -1.55), 1)
	_tino(o, l, Vector3(-7.9, 0.0, -0.85))
	_aglio(o, Vector3(-4.4, 0.0, 1.15))
	o.appoggia(0.0, 0.2)
	C.capasa(o, l, Vector3(-6.05, 0.0, -2.3), 1.65, C.RAMINA)
	C.capasa(o, l, Vector3(-4.55, 0.0, 2.33), 0.8, C.SMALTO)
	C.damigiana(o, l, Vector3(-4.32, 0.0, -2.38))
	o.appoggia(-1000.0)
	_conserve(o, l)
	_pertica(o, l)
	_scaffale(o, l)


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


## La pertica appesa alla volta: coppie di salsicce e di caciocavalli
static func _pertica(o: F, l: F) -> void:
	var x := -7.85
	var y := 2.42
	o.tubo(PackedVector3Array([Vector3(x, y, 0.05), Vector3(x, y, 1.65)]), PackedFloat32Array([0.022]), F.CORTECCIA, C.LEGNO_CHIARO.darkened(0.2), 8)
	for z: float in [0.12, 1.58]:
		o.tubo(PackedVector3Array([Vector3(x, y, z), Vector3(x, 3.45, z)]), PackedFloat32Array([0.005]), F.PAGLIA, C.SPAGO, 4)
	for z: float in [0.28, 0.46, 0.64]:
		for sg: float in [-1.0, 1.0]:
			var p := PackedVector3Array()
			for k in 9:
				var t := k / 8.0
				p.append(Vector3(x + sg * (0.025 + 0.05 * sin(PI * t)), y - 0.02 - 0.34 * t, z + sg * 0.012 * t))
			l.tubo(p, PackedFloat32Array([0.008, 0.019, 0.021, 0.022, 0.022, 0.022, 0.021, 0.019, 0.008]), F.LISCIO,
				Color(0.45, 0.12, 0.08).lerp(Color(0.6, 0.22, 0.12), absf(sin(z * 20.0 + sg))), 8)
	for z: float in [0.95, 1.33]:
		for sg: float in [-1.0, 1.0]:
			var giu := 0.24 + 0.05 * sg
			var c := Vector3(x + sg * 0.085, y - giu, z + 0.02 * sg)
			o.tubo(PackedVector3Array([Vector3(x, y + 0.022, z), Vector3(x + sg * 0.04, y, z), c + Vector3(0, 0.1, 0)]), PackedFloat32Array([0.004]), F.PAGLIA, C.SPAGO, 4)
			l.tornio(C.profilo([[0, -0.11], [0.05, -0.095], [0.082, -0.05], [0.082, 0.0], [0.05, 0.05], [0.022, 0.068], [0.03, 0.09], [0.024, 0.108], [0, 0.112]]),
				Transform3D(Basis.IDENTITY, c), F.LISCIO, Color(0.9, 0.68, 0.3), 14)


## Lo scaffale del modello, che era vuoto
static func _scaffale(o: F, l: F) -> void:
	C.barattolo(o, l, Vector3(-8.24, 0.46, -0.32), 0.065, 0.2, Color(0.66, 0.14, 0.08), Color(0.84, 0.77, 0.62))
	C.barattolo(o, l, Vector3(-8.25, 0.46, -0.15), 0.065, 0.2, Color(0.66, 0.14, 0.08), Color(0.84, 0.77, 0.62))
	C.orcio(o, l, Vector3(-8.24, 0.74, -0.24), 0.11, 0.24, C.SMALTO)
	C.bottiglia(o, l, Vector3(-8.24, 0.46, 0.0), 0.24, Color(0.3, 0.36, 0.12))
