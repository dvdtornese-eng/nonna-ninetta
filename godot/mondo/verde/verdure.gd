extends RefCounted
## Le singole piante dell'orto (orto.gd le mette in fila). `foglie` prende le carte di orto.webp, `solidi` frutti e
## ortaggi col colore nel vertice (l'alfa è la ruvidezza: 0,35 lucido come un peperone, 0,8 opaco).

const C := preload("res://mondo/verde/costruttore.gd")

const CAVOLO := Vector2i(0, 0)
const CARCIOFO := Vector2i(1, 0)
const FINOCCHIO := Vector2i(2, 0)
const RAPA := Vector2i(3, 0)
const LATTUGA := Vector2i(0, 1)
const OVALE := Vector2i(1, 1)
const ANGURIA := Vector2i(2, 1)
const FAVA := Vector2i(3, 1)
const POMODORO := Vector2i(0, 2)
const ZUCCHINA := Vector2i(1, 2)
const FIORE := Vector2i(2, 2)
const CICORIA := Vector2i(3, 2)
const BIANCO_FOGLIE := Vector2i(3, 3)

const LEGNO := Color(0.58, 0.44, 0.24, 0.85)
const GAMBO := Color(0.34, 0.46, 0.16, 0.7)


static func cella(c: Vector2i) -> Rect2:
	return Rect2(c.x * 0.25 + 0.004, c.y * 0.25 + 0.004, 0.242, 0.242)


static func _verso(a: float, alzata: float) -> Vector3:
	return Vector3(cos(a), alzata, sin(a)).normalized()


static func _tono(caso: RandomNumberGenerator, v := 0.14, base := Color.WHITE) -> Color:
	var k := 1.0 + caso.randf_range(-v, v)
	return Color(base.r * k, base.g * k, base.b * k, base.a)


## Una canna piantata accanto: due lamelle in croce
static func _canna(st: C, p: Vector3, alta: float, caso: RandomNumberGenerator) -> void:
	var cima := p + Vector3(caso.randf_range(-0.05, 0.05), alta, caso.randf_range(-0.05, 0.05))
	st.tubo(PackedVector3Array([p - Vector3(0, 0.08, 0), cima]), 0.014, 0.01, 3, LEGNO)


## Foglie a giro attorno al piede: `n` carte curve da `quota` m, lunghe `lungo`, alzate di `alzata`
static func _rosetta(f: C, caso: RandomNumberGenerator, p: Vector3, c: Vector2i, n: int, lungo: float, largo: float, alzata: float, curva: float, tinta := Color.WHITE, giro0 := 0.0) -> void:
	for i in n:
		var a := giro0 + i * 2.39996 + caso.randf() * 0.5
		var su := alzata * caso.randf_range(0.6, 1.4)
		f.foglia_curva(p + Vector3(cos(a), 0, sin(a)) * 0.02, _verso(a, su), lungo * caso.randf_range(0.82, 1.15), largo * caso.randf_range(0.85, 1.1), cella(c), _tono(caso, 0.14, tinta), curva)


## Foglie a mazzo lungo il fusto, fra `da` e `a` m di altezza
static func _fronde(f: C, caso: RandomNumberGenerator, p: Vector3, c: Vector2i, n: int, da: float, a_: float, lato: float, sporge: float, tinta := Color.WHITE) -> void:
	for i in n:
		var a := i * 2.39996 + caso.randf()
		var h := lerpf(da, a_, (i + caso.randf()) / n)
		var verso := _verso(a, caso.randf_range(-0.15, 0.55))
		f.foglia_curva(p + Vector3(0, h, 0) + verso * sporge * caso.randf_range(0.2, 0.7), verso, lato * caso.randf_range(0.8, 1.2), lato * 0.72, cella(c), _tono(caso, 0.16, tinta), 0.28, 0.14, 2)


static func pianta(cosa: String, p: Vector3, caso: RandomNumberGenerator, f: C, s: C, povera: bool) -> void:
	match cosa:
		"pomodoro": _pomodoro(p, caso, f, s, povera)
		"melanzana": _melanzana(p, caso, f, s, povera)
		"peperone": _peperone(p, caso, f, s, povera)
		"zucchina": _zucchina(p, caso, f, s)
		"anguria": _anguria(p, caso, f, s, povera)
		"melone": _melone(p, caso, f, s, povera)
		"zucca": _zucca(p, caso, f, s, povera)
		"basilico": _basilico(p, caso, f)
		"verza": _verza(p, caso, f, s)
		"cavolfiore": _cavolfiore(p, caso, f, s)
		"cima": _cima(p, caso, f, s, povera)
		"finocchio": _finocchio(p, caso, f, s)
		"cicoria":
			for i in 3:
				var a := i * TAU / 3.0 + caso.randf()
				f.foglia_curva(p - Vector3(0, 0.03, 0), _verso(a, 1.2), 0.32 * caso.randf_range(0.85, 1.15), 0.3, cella(CICORIA), _tono(caso, 0.14), 0.3)
		"lattuga": _rosetta(f, caso, p - Vector3(0, 0.02, 0), LATTUGA, 9, 0.22, 0.2, 0.75, 0.25, Color(1.05, 1.08, 0.9))
		"fava": _fava(p, caso, f, s, true)
		"fava_giovane": _fava(p, caso, f, s, false)
		"pisello": _pisello(p, caso, f, s, povera)
		"carciofo": _carciofo(p, caso, f, s, true)
		"carciofo_giovane": _carciofo(p, caso, f, s, false)
		"cipolla": _cipolla(p, caso, s)


static func _pomodoro(p: Vector3, caso: RandomNumberGenerator, f: C, s: C, povera: bool) -> void:
	_canna(s, p + Vector3(0.05, 0, 0.02), 1.05, caso)
	_fronde(f, caso, p, POMODORO, 12 if povera else 18, 0.04, 0.82, 0.27, 0.12)
	for g in (2 if povera else 4): # i grappoli
		var a := g * 2.1 + caso.randf()
		var h := caso.randf_range(0.14, 0.62)
		var c := p + _verso(a, 0.0) * caso.randf_range(0.14, 0.24) + Vector3(0, h, 0)
		for k in 3:
			var q := c + Vector3(caso.randf_range(-0.05, 0.05), -k * 0.035, caso.randf_range(-0.05, 0.05))
			var r := caso.randf_range(0.032, 0.046)
			var colore := Color(0.82, 0.1, 0.05, 0.35) if caso.randf() < 0.78 else Color(0.9, 0.45, 0.08, 0.4)
			s.palla(q, Vector3(r, r * 0.9, r), 3, 5, colore.darkened(0.08), colore.lightened(0.05))


static func _melanzana(p: Vector3, caso: RandomNumberGenerator, f: C, s: C, povera: bool) -> void:
	_fronde(f, caso, p, OVALE, 9 if povera else 15, 0.12, 0.6, 0.25, 0.14, Color(0.86, 0.9, 0.9))
	for i in (2 if povera else 4):
		var a := i * TAU / 4.0 + caso.randf()
		var c := p + _verso(a, 0.0) * caso.randf_range(0.2, 0.3) + Vector3(0, caso.randf_range(0.14, 0.36), 0)
		var viola := Color(0.34, 0.09, 0.4, 0.28)
		s.palla(c, Vector3(0.05, 0.095, 0.05), 4, 6, viola.lightened(0.06), viola.darkened(0.25))
		s.palla(c + Vector3(0, 0.092, 0), Vector3(0.034, 0.022, 0.034), 2, 5, GAMBO)
		s.tubo(PackedVector3Array([c + Vector3(0, 0.1, 0), c + Vector3(0, 0.15, 0) - _verso(a, 0.0) * 0.04]), 0.007, 0.006, 3, GAMBO)


static func _peperone(p: Vector3, caso: RandomNumberGenerator, f: C, s: C, povera: bool) -> void:
	_fronde(f, caso, p, OVALE, 9 if povera else 14, 0.1, 0.52, 0.2, 0.1, Color(0.9, 1.05, 0.8))
	var colore: Color = [Color(0.82, 0.08, 0.04, 0.3), Color(0.93, 0.66, 0.04, 0.3), Color(0.28, 0.5, 0.08, 0.3)][caso.randi() % 3]
	for i in (2 if povera else 4):
		var a := i * TAU / 4.0 + caso.randf()
		var c := p + _verso(a, 0.0) * caso.randf_range(0.14, 0.24) + Vector3(0, caso.randf_range(0.14, 0.4), 0)
		s.palla(c, Vector3(0.052, 0.07, 0.052), 4, 8, colore.darkened(0.15), colore, 4, 0.22)
		s.tubo(PackedVector3Array([c + Vector3(0, 0.06, 0), c + Vector3(0.012, 0.105, 0)]), 0.008, 0.006, 3, GAMBO)


static func _zucchina(p: Vector3, caso: RandomNumberGenerator, f: C, s: C) -> void:
	for i in 10: # gambi cavi dal ceppo, ognuno con la sua foglia grande
		var a := i * 2.39996 + caso.randf()
		var alta := i < 4
		var verso := _verso(a, 1.6 if alta else caso.randf_range(0.5, 0.9))
		var cima := p + verso * (0.34 if alta else 0.24) * caso.randf_range(0.8, 1.2)
		s.tubo(PackedVector3Array([p - Vector3(0, 0.03, 0), cima]), 0.012, 0.008, 3, GAMBO)
		f.foglia_curva(cima - _verso(a, 0.1) * 0.05, _verso(a, 0.15), 0.36 * caso.randf_range(0.85, 1.15), 0.36, cella(ZUCCHINA), _tono(caso), 0.22, 0.18)
	for i in 3:
		var a := i * 2.3 + caso.randf()
		var v := _verso(a, 0.0)
		var c := p + v * 0.26 + Vector3(0, 0.035, 0)
		var assi := Basis(v.cross(Vector3.UP).normalized(), -PI / 2.0)
		s.palla(c, Vector3(0.042, 0.16, 0.042), 4, 6, Color(0.13, 0.27, 0.05, 0.4), Color(0.3, 0.46, 0.1, 0.4), 0, 0.0, assi)
		var punta := c + v * 0.18 + Vector3(0, 0.02, 0)
		f.carta(punta + Vector3(0, 0.035, 0), Vector3(0.07, 0, 0), Vector3(0, 0.012, 0.07), Vector3.UP, cella(FIORE))
		f.carta(punta + Vector3(0, 0.035, 0), Vector3(0.05, 0.035, 0.0), Vector3(0, 0.01, 0.05), Vector3.UP, cella(FIORE))


## Angurie: foglie basse e frastagliate a terra, frutto grosso a spicchi chiari e scuri
static func _anguria(p: Vector3, caso: RandomNumberGenerator, f: C, s: C, povera: bool) -> void:
	_tralci(f, s, caso, p, ANGURIA, 9 if povera else 15, 0.6, 0.19)
	var r := caso.randf_range(0.15, 0.19)
	var c := p + Vector3(caso.randf_range(-0.2, 0.2), r * 0.82 - 0.04, caso.randf_range(-0.22, 0.22))
	_rigato(s, c, Vector3(r * 1.22, r, r), Color(0.1, 0.26, 0.07, 0.35), Color(0.42, 0.58, 0.22, 0.35), 9, caso.randf() * TAU)


static func _melone(p: Vector3, caso: RandomNumberGenerator, f: C, s: C, povera: bool) -> void:
	_tralci(f, s, caso, p, ANGURIA, 8 if povera else 12, 0.5, 0.17)
	for i in 2:
		var r := caso.randf_range(0.085, 0.11)
		var c := p + Vector3((i - 0.5) * 0.34, r * 0.8 - 0.04, caso.randf_range(-0.2, 0.2))
		_rigato(s, c, Vector3(r * 1.12, r, r), Color(0.9, 0.7, 0.18, 0.6), Color(0.82, 0.74, 0.34, 0.7), 10, caso.randf() * TAU)


static func _zucca(p: Vector3, caso: RandomNumberGenerator, f: C, s: C, povera: bool) -> void:
	_tralci(f, s, caso, p, ZUCCHINA, 7 if povera else 11, 0.55, 0.27)
	var r := caso.randf_range(0.17, 0.24)
	var c := p + Vector3(caso.randf_range(-0.15, 0.15), r * 0.56 - 0.03, caso.randf_range(-0.2, 0.2))
	var arancio := Color(0.82, 0.6, 0.24, 0.72) if caso.randf() < 0.75 else Color(0.62, 0.66, 0.42, 0.72)
	s.palla(c, Vector3(r, r * 0.62, r), 5, 16, arancio.darkened(0.32), arancio.lightened(0.04), 8, 0.22)
	s.tubo(PackedVector3Array([c + Vector3(0, r * 0.55, 0), c + Vector3(0.02, r * 0.62 + 0.05, 0.01), c + Vector3(0.07, r * 0.62 + 0.085, 0.02)]), 0.022, 0.012, 5, Color(0.5, 0.44, 0.2, 0.8))


## Foglie striscianti intorno al piede, con qualche tralcio
static func _tralci(f: C, s: C, caso: RandomNumberGenerator, p: Vector3, c: Vector2i, n: int, raggio: float, lato: float) -> void:
	for i in n:
		var a := i * 2.39996 + caso.randf()
		var d := raggio * sqrt((i + 0.5) / n)
		var q := p + _verso(a, 0.0) * d + Vector3(0, caso.randf_range(0.02, 0.12), 0)
		f.foglia_curva(q, _verso(a + caso.randf_range(-0.8, 0.8), caso.randf_range(0.05, 0.6)), lato * caso.randf_range(0.8, 1.2), lato, cella(c), _tono(caso), 0.25, 0.2, 2)
	for i in 3:
		var a := i * TAU / 3.0 + caso.randf()
		s.tubo(PackedVector3Array([p, p + _verso(a, 0.1) * raggio * 0.6, p + _verso(a + 0.5, 0.0) * raggio]), 0.01, 0.005, 3, GAMBO)


## Un frutto a spicchi di due colori (angurie, meloni), con l'asse lungo sdraiato
static func _rigato(s: C, c: Vector3, r: Vector3, scuro: Color, chiaro: Color, spicchi: int, giro: float) -> void:
	var assi := Basis(Vector3.UP, giro)
	var lati := spicchi * 2
	var anelli := 5
	var primo := s.v.size()
	for k in anelli + 1:
		var lat := PI * (float(k) / anelli - 0.5)
		for i in lati + 1:
			var lon := TAU * i / lati
			# l'asse lungo è x: gli spicchi vanno da un capo all'altro
			var d := Vector3(sin(lat), cos(lat) * cos(lon), cos(lat) * sin(lon))
			s.vertice(c + assi * (d * r), assi * (d / r), C.BIANCO, scuro if i % 2 == 0 else chiaro)
	for k in anelli:
		for i in lati:
			var q := primo + k * (lati + 1) + i
			var t := q + lati + 1
			if k > 0:  # ai capi niente triangoli senza area
				s.idx.append_array(PackedInt32Array([q, t + 1, q + 1]))
			if k < anelli - 1:
				s.idx.append_array(PackedInt32Array([q, t, t + 1]))


## Il cespo di basilico: foglie larghe a cucchiaio, una per una, verde vivo e più chiaro in cima
static func _basilico(p: Vector3, caso: RandomNumberGenerator, f: C) -> void:
	for i in 36:
		var t := (i + 0.5) / 36.0 # dal basso, largo, alla cima
		var a := i * 2.39996 + caso.randf_range(-0.3, 0.3)
		var fuori := _verso(a, 0.0)
		var da := p + fuori * 0.09 * (1.0 - t * 0.85) + Vector3(0, 0.02 + t * 0.2 + caso.randf_range(-0.015, 0.015), 0)
		var lungo := lerpf(0.145, 0.08, t) * caso.randf_range(0.85, 1.15)
		var luce := lerpf(0.66, 1.0, t) * caso.randf_range(0.85, 1.0)
		f.foglia_curva(da, fuori + Vector3.UP * lerpf(0.1, 1.1, t), lungo, lungo * 1.05, cella(OVALE), Color(0.58 * luce, luce, 0.24 * luce), 0.18, 0.3, 2)


static func _verza(p: Vector3, caso: RandomNumberGenerator, f: C, s: C) -> void:
	_rosetta(f, caso, p + Vector3(0, 0.02, 0), CAVOLO, 9, 0.28, 0.26, 0.45, 0.2)
	_rosetta(f, caso, p + Vector3(0, 0.05, 0), CAVOLO, 4, 0.17, 0.17, 1.8, 0.35, Color(1.1, 1.14, 1.0), 1.3)
	s.palla(p + Vector3(0, 0.095, 0), Vector3(0.085, 0.075, 0.085), 4, 10, Color(0.34, 0.48, 0.28, 0.75), Color(0.68, 0.76, 0.48, 0.75), 5, 0.16)
	# le foglie che fasciano la testa: senza, da vicino era una palla liscia
	for i in 5:
		var a := i * TAU / 5.0 + caso.randf() * 0.5
		var fuori := Vector3(cos(a), 0, sin(a))
		f.foglia_curva(p + fuori * 0.11 + Vector3(0, 0.04, 0), Vector3.UP - fuori * caso.randf_range(0.1, 0.3), 0.17, 0.17,
			cella(CAVOLO), _tono(caso, 0.14, Color(1.08, 1.12, 0.95)), 0.04, -0.32)


static func _cavolfiore(p: Vector3, caso: RandomNumberGenerator, f: C, s: C) -> void:
	_rosetta(f, caso, p + Vector3(0, 0.02, 0), CAVOLO, 10, 0.3, 0.2, 0.9, 0.22, Color(0.95, 1.05, 0.92))
	# le foglie di dentro, ritte attorno alla testa
	_rosetta(f, caso, p + Vector3(0, 0.05, 0), CAVOLO, 5, 0.19, 0.13, 2.6, 0.3, Color(1.02, 1.1, 0.9), 0.6)
	# la testa: una cupola larga coperta di cimette fitte e piccole (poche e grosse parevano uova)
	var c := p + Vector3(0, 0.125, 0)
	s.palla(c, Vector3(0.082, 0.05, 0.082), 4, 8, Color(0.62, 0.62, 0.42, 0.8), Color(0.86, 0.83, 0.62, 0.8))
	for i in 16:
		var a := i * 2.39996
		var d := 0.072 * sqrt((i + 0.5) / 16.0)
		var alta := 0.048 * sqrt(maxf(0.0, 1.0 - pow(d / 0.084, 2.0)))
		var chiaro := caso.randf_range(0.9, 1.0)
		s.palla(c + Vector3(cos(a) * d, alta, sin(a) * d), Vector3(1.0, 0.75, 1.0) * caso.randf_range(0.019, 0.025), 2, 5,
			Color(0.74, 0.71, 0.5, 0.8), Color(0.98, 0.94, 0.76, 0.8) * Color(chiaro, chiaro, chiaro, 1.0))


static func _cima(p: Vector3, caso: RandomNumberGenerator, f: C, s: C, povera: bool) -> void:
	_rosetta(f, caso, p, RAPA, 6 if povera else 8, 0.3, 0.17, 1.4, 0.32)
	for i in (2 if povera else 4):
		var a := i * TAU / 4.0 + caso.randf()
		var cima := p + _verso(a, 0.0) * caso.randf_range(0.02, 0.09) + Vector3(0, caso.randf_range(0.2, 0.3), 0)
		s.tubo(PackedVector3Array([p, cima]), 0.008, 0.005, 3, GAMBO)
		s.palla(cima, Vector3(0.028, 0.022, 0.028), 3, 6, Color(0.3, 0.48, 0.12, 0.7), Color(0.56, 0.68, 0.18, 0.7))
		for k in 3: # i primi fiorellini gialli
			s.palla(cima + Vector3(caso.randf_range(-0.025, 0.025), 0.022, caso.randf_range(-0.025, 0.025)), Vector3.ONE * 0.009, 2, 4, Color(0.96, 0.8, 0.08, 0.7))


static func _finocchio(p: Vector3, caso: RandomNumberGenerator, f: C, s: C) -> void:
	s.palla(p + Vector3(0, 0.035, 0), Vector3(0.068, 0.062, 0.045), 4, 8, Color(0.78, 0.82, 0.64, 0.55), Color(0.96, 0.97, 0.88, 0.55), 5, 0.12)
	for i in 4:
		var a := i * PI + caso.randf_range(-0.5, 0.5)
		var cima := p + _verso(a, 0.0) * caso.randf_range(0.04, 0.09) + Vector3(0, caso.randf_range(0.18, 0.28), 0)
		s.tubo(PackedVector3Array([p + Vector3(0, 0.07, 0), cima]), 0.011, 0.006, 3, Color(0.55, 0.68, 0.36, 0.6))
		f.foglia_curva(cima - Vector3(0, 0.05, 0), _verso(a, 1.8), 0.24, 0.2, cella(FINOCCHIO), _tono(caso, 0.1), 0.12, 0.2, 2)


static func _fava(p: Vector3, caso: RandomNumberGenerator, f: C, s: C, fiorita: bool) -> void:
	var alta := caso.randf_range(0.55, 0.72) if fiorita else caso.randf_range(0.2, 0.3)
	var cima := p + Vector3(caso.randf_range(-0.04, 0.04), alta, caso.randf_range(-0.04, 0.04))
	s.tubo(PackedVector3Array([p - Vector3(0, 0.03, 0), cima]), 0.012, 0.007, 3, GAMBO)
	for i in (7 if fiorita else 4):
		var a := i * 2.39996 + caso.randf()
		var h := lerpf(0.06, alta, (i + 0.5) / (7.0 if fiorita else 4.0))
		f.foglia_curva(p + Vector3(0, h, 0), _verso(a, 0.7), 0.22 * caso.randf_range(0.85, 1.15), 0.15, cella(FAVA), _tono(caso, 0.1), 0.2, 0.1, 2)
	if not fiorita:
		return
	for i in 4: # fiori bianchi con la macchia nera
		var a := i * 1.9 + caso.randf()
		var c := p + _verso(a, 0.0) * 0.04 + Vector3(0, alta * caso.randf_range(0.55, 0.92), 0)
		s.palla(c, Vector3(0.018, 0.028, 0.018), 2, 4, Color(0.93, 0.92, 0.9, 0.7))
		s.palla(c + _verso(a, 0.0) * 0.016, Vector3.ONE * 0.008, 2, 4, Color(0.1, 0.04, 0.1, 0.7))
	for i in 3: # baccelli
		var a := i * TAU / 3.0 + caso.randf()
		var c := p + _verso(a, 0.0) * 0.045 + Vector3(0, alta * caso.randf_range(0.2, 0.5), 0)
		s.palla(c, Vector3(0.016, 0.085, 0.014), 3, 4, Color(0.28, 0.46, 0.1, 0.5), Color(0.46, 0.62, 0.2, 0.5), 0, 0.0, Basis(_verso(a + PI / 2.0, 0.0), 0.5))


static func _pisello(p: Vector3, caso: RandomNumberGenerator, f: C, s: C, povera: bool) -> void:
	_canna(s, p, 0.85, caso)
	_fronde(f, caso, p, FAVA, 8 if povera else 12, 0.04, 0.68, 0.16, 0.08, Color(1.0, 1.14, 0.9))
	for i in (3 if povera else 5):
		var a := i * 2.2 + caso.randf()
		var c := p + _verso(a, 0.0) * 0.1 + Vector3(0, caso.randf_range(0.2, 0.62), 0)
		s.palla(c, Vector3(0.012, 0.05, 0.018), 3, 4, Color(0.36, 0.58, 0.14, 0.45), Color(0.52, 0.72, 0.26, 0.45))
		s.palla(c + Vector3(0.02, 0.09, 0), Vector3.ONE * 0.016, 2, 4, Color(0.97, 0.96, 0.92, 0.7))


static func _carciofo(p: Vector3, caso: RandomNumberGenerator, f: C, s: C, con_capolini: bool) -> void:
	var k := 1.0 if con_capolini else 0.75
	for i in 11: # le grandi foglie argentate che si inarcano
		var a := i * 2.39996 + caso.randf() * 0.4
		var alzata := caso.randf_range(0.8, 1.9)
		f.foglia_curva(p, _verso(a, alzata), caso.randf_range(0.46, 0.66) * k, 0.26 * k, cella(CARCIOFO), _tono(caso, 0.12), 0.45)
	if not con_capolini:
		return
	for i in 3:
		var a := i * TAU / 3.0 + caso.randf()
		var c := p + _verso(a, 0.0) * (0.04 if i == 0 else 0.16) + Vector3(0, 0.52 if i == 0 else caso.randf_range(0.3, 0.4), 0)
		s.tubo(PackedVector3Array([p, c]), 0.018, 0.013, 4, Color(0.46, 0.55, 0.36, 0.8))
		var r := 0.062 if i == 0 else 0.046
		s.palla(c + Vector3(0, r * 0.9, 0), Vector3(r, r * 1.25, r), 4, 10, Color(0.52, 0.62, 0.4, 0.7), Color(0.56, 0.4, 0.5, 0.7), 6, 0.2)
		for j in 6: # le punte delle brattee
			var g := j * TAU / 6.0
			var q := c + Vector3(cos(g) * r * 0.8, r * 0.7, sin(g) * r * 0.8)
			s.nastro(PackedVector3Array([q, q + Vector3(cos(g) * r * 0.55, r * 0.9, sin(g) * r * 0.55)]), r * 0.8, Color(0.52, 0.58, 0.38, 0.7), Color(0.58, 0.38, 0.5, 0.7))


static func _cipolla(p: Vector3, caso: RandomNumberGenerator, s: C) -> void:
	s.palla(p + Vector3(0, 0.012, 0), Vector3(0.036, 0.034, 0.036), 4, 8, Color(0.74, 0.46, 0.2, 0.45), Color(0.9, 0.72, 0.5, 0.45))
	for i in 4:
		var a := i * TAU / 4.0 + caso.randf()
		var mezzo := p + _verso(a, 0.0) * 0.03 + Vector3(0, caso.randf_range(0.16, 0.24), 0)
		var punta := p + _verso(a, 0.0) * caso.randf_range(0.08, 0.14) + Vector3(0, caso.randf_range(0.24, 0.36), 0)
		s.nastro(PackedVector3Array([p + Vector3(0, 0.03, 0), mezzo, punta]), 0.022, Color(0.34, 0.52, 0.36, 0.55), Color(0.5, 0.66, 0.4, 0.55))
