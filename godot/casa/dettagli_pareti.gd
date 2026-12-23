extends RefCounted
## Le pareti della sala, che erano grandi e vuote: tendine ricamate alla finestra, la piattaia coi piatti, due
## mensole coi pumi e le ceramiche, il cesto dei limoni nell'angolo. Tutto nelle due maglie della sala: nessun
## disegno in più.

const F := preload("res://casa/forme.gd")
const C := preload("res://casa/cose.gd")
const BLU := Color(0.24, 0.42, 0.76)
const VERDE := Color(0.32, 0.68, 0.46)
const BIANCO := Color(0.97, 0.95, 0.88)
const GIALLO := Color(0.98, 0.76, 0.2)


static func costruisci(o: F, l: F) -> void:
	_tendine(o, l)
	_piattaia(o, l)
	# muro a nord: i pumi a levante del cassettone, le ceramiche a ponente
	_mensola(o, 8.45, 1.56, 0.92)
	_pumo(l, Vector3(8.14, 1.575, -2.66), 1.3, VERDE)
	_brocca(l, Vector3(8.45, 1.575, -2.67), BIANCO, BLU)
	_pumo(l, Vector3(8.76, 1.575, -2.66), 1.05, BIANCO)
	_mensola(o, 4.95, 1.62, 0.84)
	_brocca(l, Vector3(4.7, 1.635, -2.66), GIALLO, VERDE)
	C.fiasco(o, l, Vector3(5.0, 1.635, -2.66))
	_pumo(l, Vector3(5.26, 1.635, -2.66), 0.9, BIANCO)
	_limoni(o, l, Vector3(4.35, 0.0, -2.38))


static func _mensola(o: F, x: float, y: float, largo: float) -> void:
	o.scatola(Vector3(x, y, -2.66), Vector3(largo, 0.03, 0.24), F.LEGNO, C.LEGNO_CHIARO.darkened(0.12))
	o.scatola(Vector3(x, y - 0.03, -2.775), Vector3(largo - 0.06, 0.05, 0.02), F.LEGNO, C.LEGNO_SCURO)
	for s: float in [-1.0, 1.0]:
		var xs := x + s * (largo * 0.5 - 0.09)
		o.tubo(PackedVector3Array([Vector3(xs, y - 0.17, -2.78), Vector3(xs, y - 0.14, -2.72), Vector3(xs, y - 0.02, -2.58)]),
			PackedFloat32Array([0.012]), F.LEGNO, C.LEGNO_SCURO, 5)


## Il pumo salentino: il bocciolo di ceramica fra quattro foglie d'acanto, portafortuna di casa
static func _pumo(l: F, dove: Vector3, s: float, smalto: Color) -> void:
	var t := Transform3D(Basis.IDENTITY, dove)
	l.tornio(C.profilo([[0, 0], [0.062, 0], [0.065, 0.014], [0.03, 0.028], [0.024, 0.05], [0.04, 0.062]], s), t, F.LISCIO, smalto.darkened(0.1), 12)
	l.tornio(C.profilo([[0.04, 0.062], [0.072, 0.095], [0.078, 0.125], [0.066, 0.165], [0.036, 0.205], [0.012, 0.232], [0.014, 0.245], [0, 0.262]], s),
		t, F.LISCIO, smalto, 12)
	for k in 4:
		var an := TAU * k / 4.0 + 0.4
		var fuori := Vector3(cos(an), 0.0, sin(an))
		var su := (Vector3.UP * 0.92 + fuori * 0.36).normalized()
		l.foglia(dove + (fuori * 0.05 + Vector3(0, 0.065, 0)) * s, su, fuori.cross(Vector3.UP), 0.12 * s, 0.032 * s, smalto.lightened(0.16))


static func _brocca(l: F, dove: Vector3, fondo: Color, fascia: Color) -> void:
	var t := Transform3D(Basis.IDENTITY, dove)
	l.tornio(C.profilo([[0, 0], [0.052, 0], [0.078, 0.05], [0.08, 0.085]]), t, F.LISCIO, fondo, 12)
	l.tornio(C.profilo([[0.08, 0.085], [0.074, 0.115]]), t, F.LISCIO, fascia, 12)
	l.tornio(C.profilo([[0.074, 0.115], [0.038, 0.17], [0.034, 0.2], [0.048, 0.232], [0.04, 0.232], [0.028, 0.2]]), t, F.LISCIO, fondo, 12)
	var manico := PackedVector3Array()
	for k in 8:
		var an := -PI * 0.42 + PI * 0.95 * k / 7.0
		manico.append(dove + Vector3(0.05 + cos(an) * 0.055, 0.14 + sin(an) * 0.065, 0.0))
	l.tubo(manico, PackedFloat32Array([0.009]), F.LISCIO, fascia, 7)


## La piattaia sul muro di levante: due ripiani col listello davanti e i piatti in piedi, dipinti a fasce
static func _piattaia(o: F, l: F) -> void:
	var legno := C.LEGNO_CHIARO.darkened(0.18)
	var x := 9.37
	for z: float in [-1.02, 0.22]:
		o.scatola(Vector3(x, 1.86, z), Vector3(0.05, 0.72, 0.04), F.LEGNO, C.LEGNO_SCURO)
	var piano := 0
	for y: float in [1.55, 1.92]:
		o.scatola(Vector3(x - 0.035, y, -0.4), Vector3(0.11, 0.028, 1.3), F.LEGNO, legno)
		o.tubo(PackedVector3Array([Vector3(x - 0.085, y + 0.06, -1.03), Vector3(x - 0.085, y + 0.06, 0.23)]), PackedFloat32Array([0.008]),
			F.LEGNO, C.LEGNO_SCURO, 5)
		for k in 4:
			var tinta: Color = [BLU, VERDE, GIALLO, Color(0.66, 0.18, 0.12)][(k + piano * 2) % 4]
			var centro := Vector3(x - 0.022, y + 0.155, -0.87 + 0.313 * k)
			# il piatto sta in piedi, appena inclinato contro il muro: bordo dipinto, puntini e un fiore grande
			var t := Transform3D(Basis(Vector3(0, 0, 1), PI / 2.0 - 0.12), centro)
			l.tornio(C.profilo([[0.0, -0.004], [0.092, -0.002], [0.112, 0.006]]), t, F.LISCIO, BIANCO, 16)
			l.tornio(C.profilo([[0.112, 0.006], [0.135, 0.014]]), t, F.LISCIO, tinta, 16)
			for m in 9:
				var an := TAU * m / 9.0
				l.disco(Transform3D(t.basis, t * Vector3(cos(an) * 0.098, 0.0022, sin(an) * 0.098)), 0.0075, F.LISCIO, tinta, 5)
			var petali := 5 + (k + piano) % 3
			var colore: Color = [GIALLO, BLU, Color(0.66, 0.18, 0.12), VERDE][(k + piano * 2) % 4]
			for m in petali:
				var an := TAU * m / petali + k
				var p := t * Vector3(cos(an) * 0.036, 0.001 + 0.0002 * m, sin(an) * 0.036)
				l.disco(Transform3D(t.basis, p), 0.024, F.LISCIO, colore, 8)
				var q := t * Vector3(cos(an + PI / petali) * 0.069, -0.0005, sin(an + PI / petali) * 0.069)
				l.disco(Transform3D(t.basis, q), 0.0105, F.LISCIO, VERDE, 5)
			l.disco(Transform3D(t.basis, t * Vector3(0, 0.004, 0)), 0.017, F.LISCIO, GIALLO if colore != GIALLO else tinta, 9)
		piano += 1


## Le tendine di lino alla finestra, a pieghe, raccolte ai lati con la fettuccia; in basso il ricamo rosso
static func _tendine(o: F, l: F) -> void:
	var lino := Color(0.95, 0.92, 0.83)
	o.tubo(PackedVector3Array([Vector3(5.98, 2.14, 2.7), Vector3(7.42, 2.14, 2.7)]), PackedFloat32Array([0.012]), F.LEGNO, C.LEGNO_SCURO, 7)
	for x: float in [5.98, 7.42]:
		l.palla(Vector3(x, 2.14, 2.7), Vector3.ONE * 0.026, F.LISCIO, Color(0.78, 0.58, 0.22), 9, 5)
	# quote: cima, fettuccia, orlo; a ogni quota quanto è larga la tenda
	var quote := PackedFloat32Array([2.13, 1.85, 1.55, 1.27, 1.08, 0.9, 0.83])
	var larghe := PackedFloat32Array([0.4, 0.33, 0.23, 0.1, 0.17, 0.23, 0.245])
	for lato: float in [-1.0, 1.0]:
		var bordo := 6.02 if lato < 0.0 else 7.38
		var punto := func(k: int, j: int) -> Vector3:
			var q := j / 12.0
			var piega := 0.026 * sin(q * TAU * 3.5) * (0.45 + 0.55 * larghe[k] / 0.4)
			return Vector3(bordo - lato * larghe[k] * q, quote[k], 2.695 + piega)
		for k in quote.size() - 1:
			for j in 12:
				var a: Vector3 = punto.call(k + 1, j)
				var b: Vector3 = punto.call(k + 1, j + 1)
				var c: Vector3 = punto.call(k, j + 1)
				var d: Vector3 = punto.call(k, j)
				var tono := lino.darkened(0.13 * (0.5 + 0.5 * cos(j / 12.0 * TAU * 3.5)))
				if k == quote.size() - 2:
					tono = Color(0.66, 0.16, 0.12) if j % 2 == 0 else lino
				# la faccia che guarda la stanza (-z)
				if lato < 0.0:
					o.quadro(b, a, d, c, F.JUTA, tono)
				else:
					o.quadro(a, b, c, d, F.JUTA, tono)
		var lega: Vector3 = punto.call(3, 6)
		o.scatola(Vector3(lega.x, 1.27, 2.68), Vector3(0.125, 0.03, 0.07), F.JUTA, Color(0.66, 0.16, 0.12))


static func _limoni(o: F, l: F, dove: Vector3) -> void:
	o.appoggia(0.0, 0.14)
	C.cesto(o, dove, 0.22, 0.24, 0.12)
	o.appoggia(-1000.0)
	var caso := RandomNumberGenerator.new()
	caso.seed = 5
	for k in 14:
		var alto := 0 if k < 8 else (1 if k < 13 else 2)
		var an: float = TAU * k / [8.0, 5.0, 1.0][alto] + alto
		var r: float = [0.13, 0.07, 0.01][alto]
		var p := dove + Vector3(cos(an) * r, 0.19 + 0.052 * alto, sin(an) * r)
		var giro := Basis(Vector3.UP, caso.randf() * TAU) * Basis(Vector3.FORWARD, caso.randf_range(-0.5, 0.5))
		var giallo := Color(0.95, 0.76, 0.08).lerp(Color(0.72, 0.72, 0.1), caso.randf() * 0.4)
		l.palla(p, Vector3(0.056, 0.042, 0.042), F.LISCIO, giallo, 8, 4, giro)
		l.palla(p + giro.x * 0.054, Vector3(0.009, 0.008, 0.008), F.LISCIO, giallo.darkened(0.2), 4, 2)
	for k in 5:
		var an := k * 1.45
		var d := Vector3(cos(an), 0.35, sin(an)).normalized()
		o.foglia(dove + Vector3(cos(an) * 0.11, 0.255, sin(an) * 0.11), d, d.cross(Vector3.UP), 0.085, 0.026, Color(0.18, 0.36, 0.12))
