extends RefCounted
## Gli oggetti dell'aia, costruiti pezzo per pezzo col banco di `forme.gd`. Ogni funzione riceve dove metterli
## («t»: origine ai piedi dell'oggetto, -Z è il davanti) e li aggiunge alla maglia. Misure in metri (la nonna è 1,62).

const F := preload("res://mondo/terra/forme.gd")
const V := preload("res://mondo/terra/vasellame.gd")

const LEGNO := Color(0.60, 0.43, 0.27)
const LEGNO_VECCHIO := Color(0.68, 0.59, 0.46)
const TAGLIO := Color(0.88, 0.72, 0.48)  ## la testa del ceppo segato
const FERRO := Color(0.17, 0.16, 0.15)
const RUGGINE := Color(0.42, 0.24, 0.14)
const PAGLIA := Color(0.80, 0.66, 0.36)
const VIMINI := Color(0.66, 0.47, 0.24)
const PIETRA := Color(0.82, 0.76, 0.62)
const CORDA := Color(0.62, 0.54, 0.38)
const POMODORO := Color(0.76, 0.10, 0.04)
const PEPERONE := Color(0.66, 0.05, 0.02)
const AGLIO := Color(0.88, 0.84, 0.74)
const OLIVA := Color(0.36, 0.20, 0.28)  ## l'oliva matura, violacea
const OLIVA_VERDE := Color(0.54, 0.56, 0.20)
const ARANCIA := Color(0.92, 0.46, 0.04)
const PANE := Color(0.72, 0.57, 0.38)
## il raccolto nel cesto dell'orto: broccoletti, finocchi, foglie
const VERDURE: Array[Color] = [Color(0.30, 0.46, 0.14), Color(0.90, 0.92, 0.80), Color(0.46, 0.64, 0.22), Color(0.22, 0.38, 0.12)]
const FOGLIA := Color(0.20, 0.40, 0.14)


static func _t(t: Transform3D, p: Vector3, yaw := 0.0, x := 0.0, z := 0.0) -> Transform3D:
	return t * Transform3D(Basis.from_euler(Vector3(x, yaw, z)), p)


## Il vaso di coccio col bordo, vuoto o con un ciuffo di basilico o rosmarino
static func vaso(f: F, t: Transform3D, r := 0.19, pianta := true, lati := 9) -> void:
	f.nuovo()
	var p := PackedVector2Array([Vector2(0.0, 0.0), Vector2(r * 0.68, 0.0), Vector2(r, r * 1.5), Vector2(r * 1.14, r * 1.54),
		Vector2(r * 1.14, r * 1.82), Vector2(r * 0.9, r * 1.82), Vector2(r * 0.86, r * 1.55), Vector2(0.0, r * 1.55)])
	var tinte := PackedColorArray([V.COCCIO, V.COCCIO, V.COCCIO, V.COCCIO_CHIARO, V.COCCIO_CHIARO, V.COCCIO_CHIARO, Color(0.2, 0.13, 0.08), Color(0.2, 0.13, 0.08)])
	f.tornio(t, p, lati, V.COCCIO, F.COCCIO, tinte)
	if not pianta:
		return
	var caso := RandomNumberGenerator.new()
	caso.seed = int(t.origin.x * 100.0) * 31 + int(t.origin.z * 100.0)
	# un cespo a cupola di foglie tonde, piene: punte e schegge da vicino parevano cocci di vetro
	var cima := t.origin + Vector3(0, r * 1.62, 0)
	var quante := roundi(36 * f.grana)
	for i in quante:
		var giro := i * 2.39996 + caso.randf_range(-0.3, 0.3)
		var su := (i + 0.5) / quante  # 0 orlo del vaso … 1 cima
		var fuori := Vector3(cos(giro), 0.0, sin(giro))
		var largo := r * 0.95 * sqrt(1.0 - su * su * 0.8)
		var piede := cima + fuori * largo * caso.randf_range(0.45, 0.8) + Vector3(0, r * (su * 1.05 - 0.05), 0)
		var lungo := (fuori * (1.0 - su * 0.55) + Vector3(0, su * 0.7 - 0.12 + caso.randf_range(-0.15, 0.25), 0)).normalized()
		_foglia_tonda(f, piede, lungo, r * caso.randf_range(0.56, 0.74), FOGLIA.darkened(0.22 * (1.0 - su)).lightened(caso.randf_range(0.0, 0.2)))


## Una foglia larga e tonda, un poco a cucchiaio, visibile da sopra e da sotto
static func _foglia_tonda(f: F, piede: Vector3, lungo: Vector3, l: float, colore: Color) -> void:
	var lato := lungo.cross(Vector3.UP).normalized()
	if lato.length_squared() < 0.5:
		lato = Vector3.RIGHT
	var dorso := lato.cross(lungo).normalized() * l * 0.14
	var a := piede + lungo * l * 0.28 - lato * l * 0.36 + dorso * 0.6
	var b := piede + lungo * l * 0.28 + lato * l * 0.36 + dorso * 0.6
	var c := piede + lungo * l * 0.74 - lato * l * 0.34 + dorso
	var d := piede + lungo * l * 0.74 + lato * l * 0.34 + dorso
	var punta := piede + lungo * l
	for tri: Array in [[piede, a, b], [a, c, d], [a, d, b], [c, punta, d]]:
		f.triangolo(tri[0], tri[1], tri[2], colore, F.VERDURA)
		f.triangolo(tri[0], tri[2], tri[1], colore.darkened(0.12), F.VERDURA)


## Il sedile di pietra, lungo X: tre lastre di leccese accostate con l'orlo tondo, su due mensole sagomate (piede,
## collo e capitello). Con `spalliera` (verso +Z) due pilastrini col pomo e la lastra dello schienale a toro.
static func panca_pietra(f: F, t: Transform3D, lunga := 1.5, spalliera := false) -> void:
	var x := -lunga * 0.5
	var quote := [0.36, 0.29, 0.35]
	var storte := [0.0, 0.007, -0.004]
	for i in 3:
		var l: float = lunga * quote[i]
		var y: float = 0.428 + storte[i]
		var tinta := PIETRA.lightened(0.06) if i != 1 else PIETRA.darkened(0.05)
		f.nuovo()
		f.scatola(_t(t, Vector3(x + l * 0.5, y, 0)), Vector3(l - 0.014, 0.076, 0.4), tinta, F.PIETRA, 0.012, true)
		for z: float in [-0.195, 0.195]:
			f.bastone(t * Vector3(x + 0.007, y - 0.002, z), t * Vector3(x + l - 0.007, y - 0.002, z), 0.036, 0.036, 6, tinta, F.PIETRA, tinta)
		x += l
	for s: float in [-1.0, 1.0]:
		var px := s * (lunga * 0.5 - 0.23)
		f.nuovo()
		f.scatola(_t(t, Vector3(px, 0.04, 0)), Vector3(0.3, 0.09, 0.38), PIETRA.darkened(0.14), F.PIETRA, 0.03)
		f.scatola(_t(t, Vector3(px, 0.21, 0)), Vector3(0.16, 0.26, 0.26), PIETRA.darkened(0.06), F.PIETRA)
		f.scatola(_t(t, Vector3(px, 0.362, 0)), Vector3(0.22, 0.058, 0.3), PIETRA, F.PIETRA, -0.035, true)
	if not spalliera:
		return
	for s: float in [-1.0, 1.0]:
		var px := s * (lunga * 0.5 - 0.09)
		f.nuovo()
		f.scatola(_t(t, Vector3(px, 0.62, 0.19)), Vector3(0.13, 0.32, 0.1), PIETRA, F.PIETRA, 0.008)
		f.pallina(t * Vector3(px, 0.83, 0.19), 0.062, PIETRA.lightened(0.05), F.PIETRA)
	var larga := lunga - 0.31
	f.nuovo()
	f.scatola(_t(t, Vector3(0, 0.645, 0.2)), Vector3(larga, 0.19, 0.055), PIETRA.lightened(0.04), F.PIETRA, 0.0, true)
	f.bastone(t * Vector3(-larga * 0.5, 0.748, 0.2), t * Vector3(larga * 0.5, 0.748, 0.2), 0.04, 0.04, 7, PIETRA, F.PIETRA)


## Sassi sparsi a terra attorno a `c`: cupole storte di calcare, qualcuna bruna di terra; `quota` dice il suolo
static func sassi(f: F, c: Vector2, raggio: float, quanti: int, seme: int, quota: Callable) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seme
	for i in roundi(quanti * f.grana):
		var a := r.randf() * TAU
		var d := sqrt(r.randf()) * raggio
		var x := c.x + cos(a) * d
		var z := c.y + sin(a) * d * 0.6
		var p := Vector3(x, quota.call(x, z), z)
		var g := 0.022 + 0.068 * pow(r.randf(), 2.6)
		var colore := PIETRA.darkened(r.randf_range(0.0, 0.25)) if r.randf() < 0.75 else Color(0.6, 0.45, 0.31)
		f.nuovo()
		var giro := r.randf() * TAU
		var cima := p + Vector3(r.randf_range(-0.3, 0.3) * g, g * 0.5, r.randf_range(-0.3, 0.3) * g)
		var orlo: Array[Vector3] = []
		for k in 6:
			var v := giro + k * TAU / 6.0
			var largo := g * r.randf_range(0.75, 1.25)
			orlo.append(p + Vector3(cos(v) * largo, g * r.randf_range(0.12, 0.35), sin(v) * largo * 0.75))
		for k in 6:
			var u := orlo[k]
			var v := orlo[(k + 1) % 6]
			f.triangolo(cima, u, v, colore, F.PIETRA)
			var giu := Vector3(0, g * 0.5, 0)
			f.quadro(v - giu, v, u, u - giu, colore.darkened(0.15), F.PIETRA)  # in senso orario da fuori


## La panchina di legno con lo schienale (lo schienale a +Z)
static func panchina(f: F, t: Transform3D, lunga := 1.4) -> void:
	f.nuovo()
	for i in 3:
		f.scatola(_t(t, Vector3(0, 0.44, -0.13 + i * 0.13)), Vector3(lunga, 0.035, 0.11), LEGNO_VECCHIO, F.LEGNO, 0.0, true)
	for i in 2:
		f.scatola(_t(t, Vector3(0, 0.66 + i * 0.17, 0.2 + i * 0.03), 0.0, -0.18), Vector3(lunga, 0.11, 0.028), LEGNO_VECCHIO, F.LEGNO, 0.0, true)
	for s: float in [-1.0, 1.0]:
		var x := s * (lunga * 0.5 - 0.1)
		f.scatola(_t(t, Vector3(x, 0.22, -0.14)), Vector3(0.06, 0.44, 0.06), LEGNO, F.LEGNO)
		f.scatola(_t(t, Vector3(x, 0.45, 0.19), 0.0, -0.12), Vector3(0.06, 0.92, 0.06), LEGNO, F.LEGNO)
		f.scatola(_t(t, Vector3(x, 0.4, 0.02)), Vector3(0.05, 0.05, 0.34), LEGNO, F.LEGNO)


## La sedia impagliata (schienale a +Z)
static func sedia(f: F, t: Transform3D) -> void:
	f.nuovo()
	for x: float in [-0.19, 0.19]:
		f.bastone(t * Vector3(x, 0.0, -0.18), t * Vector3(x, 0.46, -0.18), 0.022, 0.022, 5, LEGNO, F.LEGNO)
		f.bastone(t * Vector3(x, 0.0, 0.18), t * Vector3(x * 0.95, 0.94, 0.23), 0.024, 0.02, 5, LEGNO, F.LEGNO)
		f.bastone(t * Vector3(x, 0.17, -0.18), t * Vector3(x, 0.17, 0.19), 0.012, 0.012, 4, LEGNO, F.LEGNO)
	for y: float in [0.66, 0.82]:
		f.scatola(_t(t, Vector3(0, y, 0.215)), Vector3(0.38, 0.07, 0.018), LEGNO, F.LEGNO, 0.0, true)
	f.bastone(t * Vector3(-0.19, 0.2, -0.18), t * Vector3(0.19, 0.2, -0.18), 0.012, 0.012, 4, LEGNO, F.LEGNO)
	f.nuovo()
	f.scatola(_t(t, Vector3(0, 0.45, 0)), Vector3(0.43, 0.05, 0.41), PAGLIA, F.PAGLIA, 0.03, true)


## Il tavolo da fuori con sopra il cesto del pane, il fiasco e due bicchieri
static func tavolo(f: F, t: Transform3D) -> void:
	f.nuovo()
	for i in 5:
		f.nuovo()
		f.scatola(_t(t, Vector3(0, 0.74, -0.3 + i * 0.15)), Vector3(1.4, 0.045, 0.145), LEGNO_VECCHIO, F.LEGNO, 0.0, true)
	for x: float in [-0.6, 0.6]:
		for z: float in [-0.28, 0.28]:
			f.scatola(_t(t, Vector3(x, 0.36, z)), Vector3(0.08, 0.72, 0.08), LEGNO, F.LEGNO)
	f.scatola(_t(t, Vector3(0, 0.66, 0)), Vector3(1.2, 0.09, 0.56), LEGNO, F.LEGNO)
	cesto(f, _t(t, Vector3(-0.28, 0.765, 0.02)), 0.17, &"pane")
	V.fiasco(f, _t(t, Vector3(0.3, 0.763, -0.05)))
	for p: Vector3 in [Vector3(0.45, 0.763, 0.14), Vector3(0.12, 0.763, 0.18)]:
		V.bicchiere(f, _t(t, p))


## Il cesto di vimini: «dentro» = pane, arance, olive, verdure o niente
static func cesto(f: F, t: Transform3D, r := 0.24, dentro := &"", lati := 12) -> void:
	f.nuovo()
	var h := r * 0.85
	var p := PackedVector2Array([Vector2(0, 0.0), Vector2(r * 0.72, 0.0), Vector2(r * 0.86, h * 0.33), Vector2(r * 0.95, h * 0.66),
		Vector2(r, h), Vector2(r * 1.07, h * 1.06), Vector2(r * 0.92, h * 1.05), Vector2(r * 0.85, h * 0.55), Vector2(0, h * 0.5)])
	var tinte := PackedColorArray([VIMINI, VIMINI.darkened(0.25), VIMINI, VIMINI.darkened(0.3), VIMINI.lightened(0.1), VIMINI.lightened(0.2),
		VIMINI.lightened(0.15), VIMINI.darkened(0.4), VIMINI.darkened(0.45)])
	f.tornio(t, p, lati, VIMINI, F.PAGLIA, tinte)
	if dentro == &"":
		return
	var caso := RandomNumberGenerator.new()
	caso.seed = int(t.origin.x * 57.0) + int(t.origin.z * 91.0)
	var quanti := 7 if dentro == &"pane" else (8 if dentro == &"verdure" else roundi(18 * f.grana))
	for i in quanti:
		var a := i * 2.39996
		var d := sqrt((i + 0.5) / quanti) * r * 0.72
		var c := t * Vector3(cos(a) * d, h * 0.72 + caso.randf_range(0.0, 0.05) + (r * 0.72 - d) * 0.3, sin(a) * d)
		f.nuovo()
		match dentro:
			&"pane": _pagnotta(f, c, r * 0.3, a)
			&"arance": f.pallina(c, r * 0.19, ARANCIA, F.VERDURA)
			&"verdure": _ortaggio(f, c, r * (0.27 if i % 2 == 0 else 0.21), VERDURE[i % VERDURE.size()])
			_: f.pallina(c, r * 0.11, OLIVA if i % 3 > 0 else OLIVA_VERDE, F.VERDURA, 1.25)


## Un cespo nel cesto: tondo, chiaro in cima
static func _ortaggio(f: F, dove: Vector3, r: float, colore: Color) -> void:
	var t := Transform3D(Basis.IDENTITY, dove - Vector3(0, r * 0.8, 0))
	f.tornio(t, PackedVector2Array([Vector2(0, 0), Vector2(r * 0.7, r * 0.2), Vector2(r, r * 0.9), Vector2(r * 0.75, r * 1.55), Vector2(0, r * 1.75)]),
		7, colore, F.VERDURA, PackedColorArray([colore.darkened(0.35), colore.darkened(0.2), colore, colore.lightened(0.12), colore.lightened(0.25)]))


## Una pagnottella: cupola bassa dalla crosta più scura in cima, un po' allungata
static func _pagnotta(f: F, dove: Vector3, r: float, giro: float) -> void:
	var t := Transform3D(Basis(Vector3.UP, giro).scaled_local(Vector3(1.25, 1.0, 0.95)), dove - Vector3(0, r * 0.45, 0))
	f.tornio(t, PackedVector2Array([Vector2(0, 0), Vector2(r * 0.75, 0.0), Vector2(r, r * 0.3), Vector2(r * 0.85, r * 0.7), Vector2(r * 0.45, r * 0.95),
		Vector2(0, r * 1.02)]), 10, PANE, F.COCCIO, PackedColorArray([PANE.lightened(0.2), PANE.lightened(0.2), PANE, PANE, PANE.darkened(0.22), PANE.darkened(0.3)]))


## La cassetta di legno a stecche, piena di olive (o vuota)
static func cassetta(f: F, t: Transform3D, olive := true) -> void:
	f.nuovo()
	var l := Vector3(0.56, 0.26, 0.38)
	for y: float in [0.05, 0.17]:
		for z: float in [-l.z * 0.5, l.z * 0.5]:
			f.scatola(_t(t, Vector3(0, y, z)), Vector3(l.x, 0.075, 0.016), LEGNO_VECCHIO, F.LEGNO, 0.0, true)
		for x: float in [-l.x * 0.5, l.x * 0.5]:
			f.scatola(_t(t, Vector3(x, y, 0)), Vector3(0.016, 0.075, l.z), LEGNO_VECCHIO, F.LEGNO, 0.0, true)
	for x: float in [-l.x * 0.5, l.x * 0.5]:
		for z: float in [-l.z * 0.5, l.z * 0.5]:
			f.scatola(_t(t, Vector3(x, 0.12, z)), Vector3(0.035, 0.25, 0.035), LEGNO, F.LEGNO)
	f.scatola(_t(t, Vector3(0, 0.015, 0)), Vector3(l.x, 0.02, l.z), LEGNO, F.LEGNO)
	if not olive:
		return
	var caso := RandomNumberGenerator.new()
	caso.seed = int(t.origin.x * 13.0) + int(t.origin.z * 29.0)
	f.scatola(_t(t, Vector3(0, 0.13, 0)), Vector3(l.x - 0.04, 0.03, l.z - 0.04), OLIVA, F.VERDURA)
	for i in roundi(24 * f.grana):
		f.nuovo()
		var p := Vector3(caso.randf_range(-0.24, 0.24), 0.165 + caso.randf() * 0.035, caso.randf_range(-0.15, 0.15))
		f.pallina(t * p, 0.022, OLIVA if i % 4 > 0 else OLIVA_VERDE, F.VERDURA, 1.2)


## La legnaia: ceppi e rami impilati, il fronte guarda -Z, lunga lungo X
static func legnaia(f: F, t: Transform3D, lunga := 1.8, file_alte := 4, profonda := 0.55) -> void:
	var caso := RandomNumberGenerator.new()
	caso.seed = int(t.origin.x * 7.0) + int(t.origin.z * 3.0) + 5
	var y := 0.0
	for riga in file_alte:
		var x := -lunga * 0.5 + caso.randf_range(0.0, 0.05) + riga * 0.05
		var alta := 0.0
		while x < lunga * 0.5 - riga * 0.05:
			var r := caso.randf_range(0.058, 0.095) / sqrt(f.grana)  # in leggera meno ceppi, più grossi
			f.nuovo()
			var z := caso.randf_range(-0.04, 0.04)
			var scorza := Color(0.52, 0.39, 0.26).lerp(Color(0.66, 0.58, 0.47), caso.randf())
			f.bastone(t * Vector3(x + r, y + r, -profonda * 0.5 + z), t * Vector3(x + r, y + r, profonda * 0.5 + z), r, r, 6, scorza, F.LEGNO,
				TAGLIO.darkened(caso.randf_range(0.0, 0.25)))
			x += r * 2.0 + 0.004
			alta = maxf(alta, r)
		y += alta * 1.72
	# i due paletti che la tengono
	for s: float in [-1.0, 1.0]:
		f.bastone(t * Vector3(s * (lunga * 0.5 + 0.04), 0.0, 0), t * Vector3(s * (lunga * 0.5 + 0.04), y + 0.12, 0), 0.03, 0.025, 6, LEGNO, F.LEGNO)


## La scala a pioli, appoggiata: i piedi nell'origine, la cima a «cima» (in coordinate di «t»)
static func scala(f: F, t: Transform3D, cima: Vector3, pioli := 9) -> void:
	f.nuovo()
	for x: float in [-0.21, 0.21]:
		f.bastone(t * Vector3(x, 0, 0), t * (cima + Vector3(x * 0.72, 0, 0)), 0.028, 0.022, 6, LEGNO_VECCHIO, F.LEGNO)
	for i in pioli:
		var k := (i + 0.7) / (pioli + 0.4)
		var largo := lerpf(0.21, 0.155, k)
		var p := cima * k
		f.bastone(t * (p + Vector3(-largo, 0, 0)), t * (p + Vector3(largo, 0, 0)), 0.016, 0.016, 5, LEGNO_VECCHIO, F.LEGNO)


## La zappa, il forcone e la scopa di saggina: in piedi, appoggiati a un muro che sta verso +Z di «t»
static func zappa(f: F, t: Transform3D) -> void:
	f.nuovo()
	var a := t * Vector3(0, 0.04, -0.28)
	var b := t * Vector3(0, 1.42, 0.02)
	f.bastone(a, b, 0.02, 0.018, 6, LEGNO_VECCHIO, F.LEGNO)
	f.scatola(_t(t, Vector3(0, 0.06, -0.34), 0.0, 0.35), Vector3(0.17, 0.02, 0.16), RUGGINE, F.FERRO, 0.0, true)
	f.scatola(_t(t, Vector3(0, 0.07, -0.27)), Vector3(0.05, 0.05, 0.05), FERRO, F.FERRO, 0.0, true)


static func forcone(f: F, t: Transform3D) -> void:
	f.nuovo()
	var piede := t * Vector3(0, 0.3, -0.24)
	var cima := t * Vector3(0, 1.55, 0.03)
	f.bastone(piede, cima, 0.019, 0.017, 6, LEGNO_VECCHIO, F.LEGNO)
	f.bastone(t * Vector3(-0.11, 0.3, -0.24), t * Vector3(0.11, 0.3, -0.24), 0.012, 0.012, 5, FERRO, F.FERRO)
	for x: float in [-0.11, 0.0, 0.11]:
		f.bastone(t * Vector3(x, 0.3, -0.24), t * Vector3(x * 0.92, 0.0, -0.3), 0.01, 0.004, 4, FERRO, F.FERRO)


static func scopa(f: F, t: Transform3D) -> void:
	f.nuovo()
	f.bastone(t * Vector3(0, 0.38, -0.2), t * Vector3(0, 1.5, 0.03), 0.017, 0.015, 6, LEGNO_VECCHIO, F.LEGNO)
	f.bastone(t * Vector3(0, 0.02, -0.27), t * Vector3(0, 0.42, -0.19), 0.13, 0.03, 9, PAGLIA.darkened(0.1), F.PAGLIA)
	f.bastone(t * Vector3(0, 0.3, -0.214), t * Vector3(0, 0.34, -0.206), 0.06, 0.055, 9, CORDA.darkened(0.3), F.CORDA)


## L'annaffiatoio di latta (il becco a -Z)
static func annaffiatoio(f: F, t: Transform3D) -> void:
	f.nuovo()
	var zinco := Color(0.48, 0.52, 0.52)
	f.tornio(t, PackedVector2Array([Vector2(0, 0), Vector2(0.14, 0), Vector2(0.15, 0.26), Vector2(0.16, 0.27), Vector2(0.13, 0.27), Vector2(0, 0.25)]), 10, zinco, F.FERRO)
	f.bastone(t * Vector3(0, 0.07, -0.13), t * Vector3(0, 0.3, -0.38), 0.028, 0.016, 6, zinco, F.FERRO)
	f.bastone(t * Vector3(0, 0.3, -0.38), t * Vector3(0, 0.325, -0.41), 0.045, 0.045, 8, zinco.darkened(0.2), F.FERRO)
	f.corda(PackedVector3Array([t * Vector3(0, 0.25, -0.08), t * Vector3(0, 0.4, -0.02), t * Vector3(0, 0.4, 0.08), t * Vector3(0, 0.22, 0.15)]), 0.012, zinco.darkened(0.25), F.FERRO)


## La botte coi cerchi di ferro
static func botte(f: F, t: Transform3D, alta := 0.95) -> void:
	f.nuovo()
	var k := alta / 0.95
	var p := PackedVector2Array()
	var tinte := PackedColorArray()
	for v: Array in [[0.0, 0.0, 0], [0.27, 0.0, 0], [0.29, 0.07, 1], [0.305, 0.13, 1], [0.33, 0.27, 0], [0.355, 0.475, 0], [0.33, 0.68, 0],
			[0.305, 0.82, 1], [0.29, 0.88, 1], [0.27, 0.95, 0], [0.25, 0.95, 0], [0.245, 0.91, 0], [0.0, 0.91, 0]]:
		p.append(Vector2(v[0], v[1]) * k)
		tinte.append(FERRO.lightened(0.12) if v[2] == 1 else LEGNO)
	f.tornio(t, p, 14, LEGNO, F.LEGNO, tinte)


## Il carretto a due ruote con le stanghe verso -Z
static func carretto(f: F, t: Transform3D) -> void:
	f.nuovo()
	var blu := Color(0.20, 0.33, 0.45)
	for s: float in [-1.0, 1.0]:
		var centro := Vector3(s * 0.74, 0.56, 0.1)
		var cerchio := PackedVector3Array()
		for i in 17:
			var a := TAU * i / 16.0
			cerchio.append(t * (centro + Vector3(0, sin(a), cos(a)) * 0.55))
		f.corda(cerchio, 0.032, LEGNO.darkened(0.2), F.LEGNO, 5)
		for i in 10:
			var a := TAU * i / 10.0
			f.bastone(t * centro, t * (centro + Vector3(0, sin(a), cos(a)) * 0.53), 0.018, 0.016, 4, PAGLIA.darkened(0.2), F.LEGNO)
		f.bastone(t * (centro + Vector3(-0.07, 0, 0)), t * (centro + Vector3(0.07, 0, 0)), 0.08, 0.08, 9, LEGNO, F.LEGNO)
		# la stanga
		f.bastone(t * Vector3(s * 0.5, 0.66, 0.75), t * Vector3(s * 0.34, 0.06, -1.75), 0.042, 0.032, 6, LEGNO, F.LEGNO)
	f.bastone(t * Vector3(-0.74, 0.56, 0.1), t * Vector3(0.74, 0.56, 0.1), 0.035, 0.035, 6, FERRO, F.FERRO)
	var piano := _t(t, Vector3(0, 0.69, 0.15), 0.0, -0.05)
	for i in 6:
		f.nuovo()
		f.scatola(_t(piano, Vector3(-0.46 + i * 0.184, 0, 0)), Vector3(0.175, 0.045, 1.55), LEGNO_VECCHIO, F.LEGNO, 0.0, true)
	for s: float in [-1.0, 1.0]:
		for y: float in [0.14, 0.3]:
			f.scatola(_t(piano, Vector3(s * 0.55, y, 0)), Vector3(0.035, 0.1, 1.55), blu, F.LEGNO, 0.0, true)
		for z: float in [-0.7, 0.0, 0.7]:
			f.scatola(_t(piano, Vector3(s * 0.55, 0.18, z)), Vector3(0.05, 0.36, 0.05), blu.darkened(0.25), F.LEGNO)
	f.scatola(_t(piano, Vector3(0, 0.22, 0.76)), Vector3(1.1, 0.24, 0.035), blu, F.LEGNO, 0.0, true)


## Le cose appese al muro: un chiodo nell'origine di «t», il muro dietro (+Z), il mazzo scende
static func pendola(f: F, t: Transform3D, che: StringName, lunga := 0.75) -> void:
	f.nuovo()
	f.bastone(t * Vector3(0, 0, 0.02), t * Vector3(0, 0.0, -0.07), 0.012, 0.012, 5, FERRO, F.FERRO)
	f.bastone(t * Vector3(0, 0.0, -0.05), t * Vector3(0, -lunga, -0.08), 0.008, 0.008, 4, CORDA, F.CORDA)
	var caso := RandomNumberGenerator.new()
	caso.seed = int(t.origin.x * 131.0) + int(t.origin.z * 17.0)
	match che:
		&"pomodori":
			for i in 70:
				var k := (i + 0.5) / 70.0
				var largo := 0.035 + 0.09 * sin(PI * clampf(k * 0.95 + 0.04, 0.0, 1.0))
				var a := i * 2.39996
				f.nuovo()
				f.pallina(t * Vector3(cos(a) * largo, -0.1 - k * (lunga - 0.1), -0.085 + sin(a) * largo * 0.55), caso.randf_range(0.028, 0.036),
					POMODORO.lerp(Color(0.9, 0.35, 0.03), caso.randf() * 0.45), F.VERDURA, 1.15)
		&"peperoni":
			for i in 44:
				var k := (i + 0.5) / 44.0
				var a := i * 2.39996
				var su := t * Vector3(cos(a) * 0.035, -0.08 - k * (lunga - 0.2), -0.085 + sin(a) * 0.03)
				var punta := su + Vector3(cos(a) * 0.05, -caso.randf_range(0.09, 0.14), sin(a) * 0.035)
				f.nuovo()
				f.bastone(punta, su, 0.004, 0.022, 4, PEPERONE.lightened(caso.randf() * 0.12), F.VERDURA)
		_:  # la treccia d'aglio
			for i in 18:
				var k := (i + 0.5) / 18.0
				var s := 1.0 if i % 2 == 0 else -1.0
				f.nuovo()
				f.pallina(t * Vector3(s * 0.042, -0.08 - k * (lunga - 0.12), -0.09), 0.048, AGLIO.darkened(caso.randf() * 0.12), F.VERDURA, 0.86)


## Le olive cadute sulla rete stesa sotto l'ulivo («quota» dà l'altezza del terreno)
static func olive_cadute(f: F, centro: Vector3, r: float, quota: Callable, quante := 110) -> void:
	var caso := RandomNumberGenerator.new()
	caso.seed = 91
	for i in roundi(quante * f.grana):
		var a := caso.randf() * TAU
		var d := sqrt(caso.randf()) * r * 0.9
		var x := centro.x + cos(a) * d
		var z := centro.z + sin(a) * d
		f.nuovo()
		f.pallina(Vector3(x, quota.call(x, z) + 0.05, z), 0.022, OLIVA if caso.randf() > 0.35 else OLIVA_VERDE, F.VERDURA, 0.85)


## La rete: un disco di tela che segue il terreno (il disegno delle maglie lo fa `rete.gdshader`: UV in metri)
static func rete(centro: Vector3, r: float, quota: Callable) -> ArrayMesh:
	const ANELLI := 5
	const SPICCHI := 24
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var punto := func(i: int, j: int) -> void:
		var a := TAU * j / SPICCHI
		var d := r * i / ANELLI * (1.0 + 0.09 * sin(a * 3.0 + 1.0) * i / ANELLI)
		var x: float = centro.x + cos(a) * d
		var z: float = centro.z + sin(a) * d
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(cos(a), sin(a)) * d)
		st.set_uv2(Vector2(float(i) / ANELLI, 0.0))
		st.add_vertex(Vector3(x, quota.call(x, z) + 0.035 + 0.02 * sin(a * 7.0 + i * 2.0) * i / ANELLI, z))
	for i in ANELLI:
		for j in SPICCHI:
			for q: Array in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j], [i + 1, j + 1], [i, j + 1]]:
				punto.call(q[0], q[1])
	return st.commit()


## Il graticcio al sole d'estate: fichi spaccati o pomodori a seccare (si mette sui terrazzi)
static func graticcio(f: F, t: Transform3D, che: StringName) -> void:
	f.nuovo()
	# la stuoia di canne sul telaio
	f.scatola(_t(t, Vector3(0, 0.34, 0)), Vector3(1.5, 0.04, 0.8), PAGLIA.darkened(0.3), F.PAGLIA, 0.0, true)
	for x: float in [-0.72, 0.72]:
		for z: float in [-0.37, 0.37]:
			f.scatola(_t(t, Vector3(x, 0.17, z)), Vector3(0.05, 0.34, 0.05), LEGNO, F.LEGNO)
	var caso := RandomNumberGenerator.new()
	caso.seed = int(t.origin.x * 43.0) + int(t.origin.z * 7.0)
	for i in 9:
		for k in 5:
			if caso.randf() < 0.1:
				continue  # qualche posto vuoto: li ha stesi una mano, non una macchina
			f.nuovo()
			var p := t * Vector3(-0.64 + i * 0.16 + caso.randf_range(-0.045, 0.045), 0.372, -0.29 + k * 0.145 + caso.randf_range(-0.04, 0.04))
			var r := caso.randf_range(0.038, 0.058)
			if che == &"fichi":
				f.pallina(p, r, Color(0.36, 0.2, 0.14).lerp(Color(0.62, 0.42, 0.22), caso.randf()), F.VERDURA, 0.34)
			else:
				f.pallina(p, r, POMODORO.darkened(caso.randf_range(0.1, 0.5)), F.VERDURA, 0.36)
