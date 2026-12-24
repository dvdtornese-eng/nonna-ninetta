extends RefCounted
## La brocca salentina sulla tavola della sala: smalto bianco, piede di cotto, fasce di blu cobalto, il galletto
## dipinto sulla pancia, rametti e fiori sui fianchi, la ghirlanda di foglie sulla spalla e il manico.
## Il disegno è fatto di campiture stese sulla superficie (nessuna immagine in più).

const F := preload("res://casa/forme.gd")
const C := preload("res://casa/cose.gd")

## scostata verso il fondo della tavola e alta una trentina di centimetri: grande e in primo piano copriva la nonna
const DOVE := Vector3(6.55, 0.768, -0.56)
const SCALA := 0.7
const FRONTE := 0.15  ## l'angolo che guarda la camera della sala (x = cos, z = sin); a destra di chi guarda cala
const SMALTO := Color(0.96, 0.93, 0.84)
const BLU := Color(0.1, 0.22, 0.56)
const VERDE := Color(0.2, 0.46, 0.24)
const GIALLO := Color(0.95, 0.68, 0.12)
const RUGGINE := Color(0.76, 0.32, 0.07)
const ROSSO := Color(0.74, 0.1, 0.07)
const PROFILO: Array[Vector2] = [Vector2(0.004, 0.068), Vector2(0.018, 0.078), Vector2(0.034, 0.07), Vector2(0.07, 0.102),
	Vector2(0.11, 0.128), Vector2(0.155, 0.142), Vector2(0.19, 0.141), Vector2(0.235, 0.128), Vector2(0.275, 0.102),
	Vector2(0.31, 0.068), Vector2(0.34, 0.053), Vector2(0.375, 0.052), Vector2(0.41, 0.062), Vector2(0.444, 0.08)]


static func _r(y: float) -> float:
	return F.curva(y, PackedVector2Array(PROFILO))


static func _becco(y: float, a: float) -> float:
	return 1.0 + 0.3 * pow(maxf(0.0, cos(a - FRONTE - PI * 0.5)), 20.0) * smoothstep(0.37, 0.444, y)


static func _p(a: float, y: float, fuori: float) -> Vector3:
	var r := _r(y) * _becco(y, a) + fuori
	return DOVE + Vector3(cos(a) * r, y, sin(a) * r)


static func costruisci(l: F) -> void:
	var primo := l.vertici.size()
	l.appoggia(DOVE.y, 0.07)
	var t := Transform3D(Basis.IDENTITY, DOVE)
	var quote := PackedFloat32Array([0.004])
	for k in range(1, PROFILO.size()):
		quote.append(PROFILO[k].x)
	var angoli := F.angoli(21 if Preferenze.leggera() else 33, FRONTE, FRONTE + TAU)
	l.rivoluzione(t, quote, angoli,
		func(y: float, a: float) -> float: return _r(y) * _becco(y, a),
		func(y: float, a: float) -> Color:
			if y < 0.033:
				return C.COTTO_COL.darkened(0.12 + 0.12 * RifattiCasa.caso(a * 9.0, y * 300.0))
			return SMALTO.darkened(0.07 * RifattiCasa.caso(roundf(a * 5.0), roundf(y * 30.0))),
		F.LISCIO)
	# l'orlo e la gola scura
	l.rivoluzione(t, PackedFloat32Array([0.444, 0.452, 0.444, 0.4]), angoli,
		func(y: float, a: float) -> float: return (0.08 if y > 0.43 and y < 0.447 else (0.072 if y > 0.447 else 0.05)) * _becco(maxf(y, 0.444) if y > 0.42 else y, a),
		func(y: float, _a: float) -> Color: return BLU if y > 0.43 else Color(0.2, 0.14, 0.09),
		F.LISCIO)
	l.appoggia(-1000.0)
	for fascia: Array in [[0.047, 0.064, BLU], [0.071, 0.075, GIALLO], [0.254, 0.264, BLU], [0.318, 0.322, BLU], [0.362, 0.367, VERDE], [0.412, 0.428, BLU]]:
		var su: float = fascia[1]
		var tinta: Color = fascia[2]
		l.rivoluzione(t, PackedFloat32Array([fascia[0], su]), angoli,
			func(y: float, a: float) -> float: return _r(y) * _becco(y, a) + 0.0012,
			func(_y: float, _a: float) -> Color: return tinta, F.LISCIO)
	_galletto(l)
	for lato: float in [-1.0, 1.0]:
		_rametto(l, FRONTE + lato * 1.3, 0.165, lato)
	# la ghirlanda sulla spalla: foglie alternate e bacche
	for k in 26:
		var a := FRONTE + TAU * k / 26.0
		var su := 1.0 if k % 2 == 0 else -1.0
		_foglia(l, a, 0.29 + 0.005 * su, Vector2(0.0, 0.0), 0.62 * su, 0.03, 0.0085, VERDE if k % 4 < 2 else BLU)
		_disco(l, a - 0.12, 0.29 - 0.008 * su, Vector2.ZERO, Vector2(0.0045, 0.0045), GIALLO, 0.0022)
	# le gocce blu sul collo
	for k in 16:
		_foglia(l, FRONTE + TAU * k / 16.0, 0.34, Vector2.ZERO, PI * 0.5, 0.022, 0.0075, BLU)
	# il manico a destra, con la riga blu
	var am := FRONTE - 1.6
	var d := Vector3(cos(am), 0, sin(am))
	var via := PackedVector3Array()
	for q: Array in [[0.05, 0.39], [0.105, 0.405], [0.155, 0.375], [0.168, 0.31], [0.15, 0.25], [0.115, 0.22]]:
		via.append(DOVE + d * q[0] + Vector3(0, q[1], 0))
	l.tubo(via, PackedFloat32Array([0.016, 0.0145, 0.014, 0.0135, 0.0135, 0.017]), F.LISCIO, SMALTO, 8)
	var riga := PackedVector3Array()
	for k in via.size():
		var dentro := (DOVE + Vector3(0, 0.31, 0))
		riga.append(via[k] + (via[k] - dentro).normalized() * 0.0135)
	l.tubo(riga, PackedFloat32Array([0.0035]), F.LISCIO, BLU, 5)
	# disegnata a grandezza piena e poi ridotta attorno al piede
	for i in range(primo, l.vertici.size()):
		l.vertici[i] = DOVE + (l.vertici[i] - DOVE) * SCALA


## Una campitura: `contorno` in metri attorno al punto (`a`, `y`), x verso destra di chi guarda. Ogni spicchio si divide
## per seguire la pancia
static func _campitura(l: F, a: float, y: float, contorno: PackedVector2Array, colore: Color, fuori: float, passi := 2) -> void:
	var centro := Vector2.ZERO
	for p in contorno:
		centro += p / contorno.size()
	var r0 := _r(y)
	var su := func(q: Vector2) -> Vector3: return _p(a - q.x / r0, y + q.y, fuori)
	var nrm := func(q: Vector2) -> Vector3:
		var qa := a - q.x / r0
		var pendenza := (_r(y + q.y + 0.006) - _r(y + q.y - 0.006)) / 0.012
		return Vector3(cos(qa), -pendenza, sin(qa))
	var uno := Vector2(0.5, 0.5)
	for k in contorno.size():
		var b := contorno[k]
		var c := contorno[(k + 1) % contorno.size()]
		for i in passi:
			for j in passi - i:
				var g := func(u: int, v: int) -> Vector2: return centro + (b - centro) * (float(u) / passi) + (c - centro) * (float(v) / passi)
				var tre: Array = [g.call(i, j), g.call(i + 1, j), g.call(i, j + 1)]
				l.spicchio([su.call(tre[0]), su.call(tre[1]), su.call(tre[2])], [uno, uno, uno], nrm.call(tre[0]), F.LISCIO, [colore, colore, colore])
				if i + j < passi - 1:
					var due: Array = [g.call(i + 1, j), g.call(i + 1, j + 1), g.call(i, j + 1)]
					l.spicchio([su.call(due[0]), su.call(due[1]), su.call(due[2])], [uno, uno, uno], nrm.call(due[0]), F.LISCIO, [colore, colore, colore])


static func _disco(l: F, a: float, y: float, dove: Vector2, raggi: Vector2, colore: Color, fuori := 0.0014, giro := 0.0) -> void:
	var c := PackedVector2Array()
	for k in 10:
		var t := TAU * k / 10.0
		c.append(dove + Vector2(cos(t) * raggi.x, sin(t) * raggi.y).rotated(giro))
	_campitura(l, a, y, c, colore, fuori, 3 if maxf(raggi.x, raggi.y) > 0.025 else 1)


## Una foglia (o una pennellata a mandorla) che parte da `da`, inclinata di `giro`
static func _foglia(l: F, a: float, y: float, da: Vector2, giro: float, lunga: float, larga: float, colore: Color, fuori := 0.0015) -> void:
	var c := PackedVector2Array()
	for p: Vector2 in [Vector2(0, 0), Vector2(0.3, -0.8), Vector2(0.65, -0.9), Vector2(1.0, 0), Vector2(0.65, 0.9), Vector2(0.3, 0.8)]:
		c.append(da + Vector2(p.x * lunga, p.y * larga).rotated(giro))
	_campitura(l, a, y, c, colore, fuori, 1 if lunga < 0.035 else 2)


## Il galletto col becco verso sinistra: coda a pennacchio, ala, cresta, bargiglio, zampe e il ciuffo d'erba
static func _galletto(l: F) -> void:
	var a := FRONTE
	var y := 0.155
	# la coda: quattro penne arcuate
	for penna: Array in [[1.75, 0.075, BLU], [1.3, 0.092, VERDE], [0.85, 0.088, BLU], [0.4, 0.07, RUGGINE]]:
		var giro: float = penna[0]
		var lunga: float = penna[1]
		_foglia(l, a, y, Vector2(0.02, 0.006), giro, lunga * 0.62, 0.011, penna[2])
		_foglia(l, a, y, Vector2(0.02, 0.006) + Vector2(lunga * 0.56, 0).rotated(giro), giro - 0.75, lunga * 0.55, 0.009, penna[2], 0.0017)
	_disco(l, a, y, Vector2(0.0, 0.0), Vector2(0.046, 0.032), RUGGINE, 0.002, 0.28)
	_campitura(l, a, y, PackedVector2Array([Vector2(-0.042, 0.004), Vector2(-0.05, 0.05), Vector2(-0.036, 0.062), Vector2(-0.022, 0.05), Vector2(-0.002, 0.024)]),
		GIALLO, 0.0025)
	_disco(l, a, y, Vector2(-0.042, 0.058), Vector2(0.017, 0.016), RUGGINE, 0.003)
	for k in 3:
		_disco(l, a, y, Vector2(-0.052 + 0.012 * k, 0.075 + (0.004 if k == 1 else 0.0)), Vector2(0.0075, 0.009), ROSSO, 0.0028)
	_disco(l, a, y, Vector2(-0.052, 0.039), Vector2(0.0055, 0.011), ROSSO, 0.0033)
	_campitura(l, a, y, PackedVector2Array([Vector2(-0.056, 0.064), Vector2(-0.078, 0.054), Vector2(-0.055, 0.051)]), GIALLO, 0.0034, 1)
	_disco(l, a, y, Vector2(-0.046, 0.061), Vector2(0.0036, 0.0036), Color(0.08, 0.05, 0.03), 0.0038)
	_disco(l, a, y, Vector2(0.006, 0.002), Vector2(0.028, 0.017), VERDE, 0.0029, -0.2)
	for k in 3:
		_foglia(l, a, y, Vector2(0.004, 0.008 - 0.008 * k), -0.18 - 0.05 * k, 0.038, 0.0035, BLU, 0.0036)
	for x: float in [-0.008, 0.016]:
		_campitura(l, a, y, PackedVector2Array([Vector2(x, -0.028), Vector2(x + 0.006, -0.028), Vector2(x + 0.004, -0.062), Vector2(x - 0.002, -0.062)]),
			GIALLO, 0.0016)
		_foglia(l, a, y, Vector2(x + 0.001, -0.06), PI + 0.25, 0.018, 0.003, GIALLO)
	for k in 11:
		var x := -0.055 + 0.011 * k
		_foglia(l, a, y, Vector2(x, -0.072), PI * 0.5 + 0.5 * sin(k * 2.3), 0.016 + 0.008 * RifattiCasa.caso(k), 0.0035, VERDE, 0.0018)


## Il rametto coi fiori sul fianco
static func _rametto(l: F, a: float, y: float, lato: float) -> void:
	for k in 5:
		var q := Vector2(lato * 0.008 * sin(k * 1.4), -0.055 + 0.022 * k)
		_foglia(l, a, y, q, PI * 0.5, 0.026, 0.0028, VERDE)
		for sg: float in [-1.0, 1.0]:
			_foglia(l, a, y, q + Vector2(0, 0.012), PI * 0.5 - sg * 0.95, 0.034 - 0.002 * k, 0.0085, VERDE if k % 2 == 0 else BLU, 0.0017)
	var cima := Vector2(lato * 0.004, 0.066)
	for k in 6:
		var an := TAU * k / 6.0
		_foglia(l, a, y, cima, an, 0.028, 0.0105, GIALLO if k % 2 == 0 else RUGGINE, 0.0022)
	_disco(l, a, y, cima, Vector2(0.008, 0.008), BLU, 0.0028)
