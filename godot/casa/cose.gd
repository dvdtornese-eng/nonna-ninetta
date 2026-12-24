class_name CoseCasa
extends RefCounted
## Gli oggetti che tornano in più stanze (vasi, barattoli, orci, fiaschi, bottiglie, cesti, frutti, ceppi).
## `o` è la maglia opaca, `l` quella lucida (smalto, vetro, buccia): ogni funzione disegna nella sua.

const F := preload("res://casa/forme.gd")
const COTTO_COL := Color(0.83, 0.66, 0.51)  ## terracotta chiara: quella satura veniva rossa sotto la luce calda
const SMALTO := Color(0.92, 0.88, 0.76)
const RAMINA := Color(0.36, 0.6, 0.4)  ## lo smalto verde degli orci pugliesi
const VIMINE := Color(0.74, 0.55, 0.32)
const LEGNO_SCURO := Color(0.5, 0.38, 0.27)
const LEGNO_CHIARO := Color(0.76, 0.62, 0.45)
const FERRO := Color(0.2, 0.18, 0.17)
const SPAGO := Color(0.76, 0.66, 0.46)
const VETRO_VERDE := Color(0.24, 0.46, 0.22)


static func a(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(x, y, z))


static func profilo(punti: Array, s: float = 1.0) -> PackedVector2Array:
	var r := PackedVector2Array()
	for p: Array in punti:
		r.append(Vector2(p[0], p[1]) * s)
	return r


## Un vaso fatto al tornio: cotto in basso (coi giri delle dita e le macchie del forno) e sopra lo smalto, che cola
## con un orlo diverso da tutti i lati. `forma` sono i punti (raggio, quota), `orlo` la quota media dello smalto.
static func _smaltato(o: F, l: F, t: Transform3D, forma: PackedVector2Array, alto: float, orlo: float, smalto: Color, seme: float,
		lati: int) -> void:
	var raggio := func(y: float) -> float:
		for k in range(1, forma.size()):
			if y <= forma[k].y:
				var a := forma[k - 1]
				var b := forma[k]
				return lerpf(a.x, b.x, clampf((y - a.y) / maxf(b.y - a.y, 1e-6), 0.0, 1.0))
		return forma[forma.size() - 1].x
	var cola := func(a: float) -> float:
		var onda := 0.5 + 0.5 * sin(a * 3.0 + seme)
		var goccia := pow(maxf(0.0, sin(a * 5.0 + seme * 2.3)), 3.0) * (0.7 + 0.3 * sin(a * 2.0 + seme))
		return orlo - alto * (0.035 * onda + 0.085 * goccia)
	var angoli := F.angoli(lati + 1)
	var u := PackedFloat32Array()
	for k in 6:
		u.append(k / 5.0)
	o.rivoluzione(t, u, angoli,
		func(k: float, a: float) -> Vector2:
			var y: float = k * cola.call(a)
			return Vector2(raggio.call(y) * (1.0 + 0.008 * sin(y / alto * 90.0)), y),
		func(k: float, a: float) -> Color:
			var macchia := sin(a * 2.0 + k * 5.0 + seme) * sin(a * 5.0 - k * 9.0 + seme * 1.7)
			return COTTO_COL.darkened(clampf(0.3 * (1.0 - k * 4.0), 0.0, 0.3) + 0.09 * macchia + 0.05 * sin(k * 40.0)),
		F.COTTO)
	l.rivoluzione(t, u, angoli,
		func(k: float, a: float) -> Vector2:
			var basso: float = cola.call(a)
			var y := lerpf(basso, alto, k)
			return Vector2(raggio.call(y) + 0.0015 + 0.003 * (1.0 - smoothstep(0.0, 0.12, k)), y),
		func(k: float, a: float) -> Color:
			var chiazza := sin(a * 3.0 + k * 7.0 + seme) * sin(a * 4.0 - k * 11.0)
			var fitta := RifattiCasa.caso(a * 13.0, k * 17.0, seme)
			var c := smalto.darkened(0.16 * (1.0 - smoothstep(0.0, 0.18, k))).lightened(0.09 * maxf(chiazza, 0.0))
			return c.darkened(0.12 * maxf(-chiazza, 0.0) + (0.22 if fitta > 0.93 else 0.0)),
		F.LISCIO)


## La capasa salentina: pancia di cotto, spalla smaltata, coperchio di legno
static func capasa(o: F, l: F, dove: Vector3, s: float, smalto: Color) -> void:
	var t := Transform3D(Basis.IDENTITY, dove)
	var forma := profilo([[0.12, 0], [0.15, 0.03], [0.2, 0.15], [0.217, 0.24], [0.222, 0.29], [0.2, 0.4], [0.14, 0.49],
		[0.105, 0.53], [0.118, 0.56], [0.1, 0.578]], s)
	_smaltato(o, l, t, forma, 0.578 * s, 0.3 * s, smalto, dove.x * 7.0 + dove.z * 3.0, 22)
	o.disco(Transform3D(Basis(Vector3.RIGHT, PI), dove + Vector3(0, 0.002, 0)), 0.12 * s, F.COTTO, COTTO_COL.darkened(0.4), 14)
	o.tornio(profilo([[0.1, 0.578], [0.108, 0.578], [0.108, 0.6], [0.03, 0.605], [0.022, 0.64], [0, 0.645]], s), t, F.LEGNO, LEGNO_SCURO, 14)


## L'orcio panciuto a due manici, col bordo smaltato
static func orcio(o: F, l: F, dove: Vector3, r: float, h: float, smalto: Color) -> void:
	var t := Transform3D(Basis.IDENTITY, dove)
	var forma := profilo([[r * 0.56, 0], [r * 0.8, h * 0.1], [r, h * 0.4], [r * 0.96, h * 0.62], [r * 0.7, h * 0.82], [r * 0.5, h * 0.92],
		[r * 0.56, h * 0.97]])
	_smaltato(o, l, t, forma, h * 0.97, h * 0.7, smalto, dove.x * 7.0 + dove.z * 3.0, 18 if r > 0.15 else 14)
	l.tornio(profilo([[r * 0.56, h * 0.97], [r * 0.46, h], [r * 0.38, h * 0.97]]), t, F.LISCIO, smalto, 18)
	o.disco(Transform3D(Basis.IDENTITY, dove + Vector3(0, h * 0.97, 0)), r * 0.42, F.ANELLI, LEGNO_CHIARO, 14)
	for sg: float in [-1.0, 1.0]:
		var p := PackedVector3Array()
		for k in 7:
			var an := -PI / 2.0 + PI * k / 6.0
			p.append(dove + Vector3(0.0, h * 0.75 + sin(an) * h * 0.11, sg * (r * 0.78 + cos(an) * r * 0.32)))
		o.tubo(p, PackedFloat32Array([r * 0.085]), F.COTTO, COTTO_COL.darkened(0.08), 5)


## Il barattolo di vetro pieno di conserva, col cappuccio di stoffa legato con lo spago
static func barattolo(o: F, l: F, dove: Vector3, r: float, h: float, dentro: Color, stoffa: Color) -> void:
	var t := Transform3D(Basis.IDENTITY, dove)
	l.tornio(profilo([[r * 0.9, 0], [r, h * 0.06], [r, h * 0.66]]), t, F.VIMINI, dentro, 10)
	l.tornio(profilo([[r, h * 0.66], [r, h * 0.74], [r * 0.8, h * 0.84], [r * 0.8, h * 0.9]]), t, F.LISCIO, dentro.lerp(Color(0.82, 0.9, 0.86), 0.6), 10)
	o.tornio(profilo([[r * 0.97, h * 0.84], [r * 0.93, h * 0.93], [r * 0.6, h * 1.0], [0, h * 1.02]]), t, F.JUTA, stoffa, 10)
	o.tornio(profilo([[r * 0.93, h * 0.875], [r * 0.96, h * 0.885], [r * 0.93, h * 0.9]]), t, F.PAGLIA, SPAGO, 10)


static func bottiglia(o: F, l: F, dove: Vector3, h: float, vetro: Color, carta := true) -> void:
	var t := Transform3D(Basis.IDENTITY, dove)
	var r := h * 0.12
	l.tornio(profilo([[r * 0.95, 0], [r, h * 0.04], [r, h * 0.56], [r * 0.82, h * 0.66], [r * 0.34, h * 0.76], [r * 0.3, h * 0.97]]),
		t, F.LISCIO, vetro, 8)
	o.tornio(profilo([[r * 0.38, h * 0.97], [r * 0.34, h], [0, h]]), t, F.COTTO, Color(0.5, 0.12, 0.08), 7)
	if carta:
		o.tornio(profilo([[r * 1.03, h * 0.2], [r * 1.03, h * 0.44]]), t, F.MAIOLICA, Color(0.9, 0.84, 0.68), 8)


## Il fiasco impagliato: corpo di paglia, spalla e collo di vetro verde, turacciolo
static func fiasco(o: F, l: F, dove: Vector3) -> void:
	var t := Transform3D(Basis.IDENTITY, dove)
	o.tornio(profilo([[0, 0], [0.05, 0], [0.058, 0.012], [0.05, 0.02], [0.072, 0.07], [0.068, 0.115], [0.05, 0.16]]), t, F.PAGLIA, Color(0.86, 0.68, 0.36), 12, 3.0)
	l.tornio(profilo([[0.05, 0.16], [0.028, 0.195], [0.013, 0.22], [0.012, 0.285], [0.015, 0.292]]), t, F.LISCIO, VETRO_VERDE, 10)
	o.tornio(profilo([[0.013, 0.29], [0.012, 0.31], [0, 0.312]]), t, F.LEGNO, LEGNO_CHIARO, 8)
	for y: float in [0.025, 0.155]:
		o.tornio(profilo([[0.052, y], [0.058, y + 0.006], [0.05, y + 0.012]]), t, F.PAGLIA, Color(0.6, 0.16, 0.1), 10)


## La damigiana: vimini chiaro fin sopra la spalla, coi due manici, collo di vetro verde
static func damigiana(o: F, l: F, dove: Vector3) -> void:
	var t := Transform3D(Basis.IDENTITY, dove)
	var paglia := Color(0.9, 0.82, 0.56)
	o.tornio(profilo([[0, 0], [0.17, 0], [0.215, 0.07], [0.232, 0.2], [0.2, 0.33], [0.13, 0.39]]), t, F.VIMINI, paglia, 20, 3.0)
	for y: float in [0.035, 0.2, 0.385]:
		var r := 0.2 if y < 0.1 else (0.235 if y < 0.3 else 0.138)
		var fascia := PackedVector3Array()
		for k in 17:
			fascia.append(dove + Vector3(cos(TAU * k / 16.0) * r, y, sin(TAU * k / 16.0) * r))
		o.tubo(fascia, PackedFloat32Array([0.011]), F.PAGLIA, paglia.darkened(0.3), 4)
	for sg: float in [-1.0, 1.0]:
		var p := PackedVector3Array()
		for k in 7:
			var an := PI * k / 6.0
			p.append(dove + Vector3(sg * (0.19 + 0.06 * sin(an)), 0.29 + k * 0.016, cos(an) * 0.05))
		o.tubo(p, PackedFloat32Array([0.01]), F.PAGLIA, paglia.darkened(0.15), 6)
	l.tornio(profilo([[0.125, 0.395], [0.06, 0.43], [0.035, 0.45], [0.034, 0.53], [0.047, 0.545], [0.04, 0.555]]), t, F.LISCIO, VETRO_VERDE, 14)
	o.tornio(profilo([[0.037, 0.555], [0.035, 0.58], [0, 0.582]]), t, F.LEGNO, LEGNO_CHIARO, 10)


## Cesto di vimini intrecciato, con l'orlo a treccia; il fondo di dentro sta a `fondo`. L'intreccio è vero: i vimini
## passano sopra e sotto le stecche (il raggio va e viene) e le fessure restano in ombra
static func cesto(o: F, dove: Vector3, r: float, h: float, fondo: float, manici := true, tinta := VIMINE) -> void:
	var t := Transform3D(Basis.IDENTITY, dove)
	var stecche := 12 if Preferenze.leggera() else 16
	var corsi := 4 if Preferenze.leggera() else 5
	var alto := h * 0.95
	var quote := PackedFloat32Array()
	for k in corsi * 2 + 1:
		quote.append(alto * k / (corsi * 2.0))
	var pancia := func(y: float) -> float: return r * (0.74 + 0.26 * sqrt(y / alto))
	var trama := func(y: float, a: float) -> float: return sin(a * stecche * 0.5) * sin(y / alto * corsi * PI)
	o.rivoluzione(t, quote, F.angoli(stecche * 2 + 1),
		func(y: float, a: float) -> float: return pancia.call(y) + r * 0.045 * trama.call(y, a),
		func(y: float, a: float) -> Color:
			var s: float = trama.call(y, a)
			var corso := int(roundf(y / alto * corsi * 2.0))
			var c := tinta.darkened(0.1 * RifattiCasa.caso(corso, dove.x))
			if corso % 2 == 0:
				return c.darkened(0.45)  # la fessura fra un giro e l'altro
			return c.lightened(0.22 * maxf(s, 0.0)).darkened(0.3 * maxf(-s, 0.0)),
		F.PAGLIA)
	o.disco(Transform3D(Basis(Vector3.RIGHT, PI), dove + Vector3(0, 0.001, 0)), r * 0.74, F.VIMINI, tinta.darkened(0.3), 16)
	o.tornio(profilo([[r * 0.92, h * 0.96], [r * 0.82, fondo], [0, fondo]]), t, F.VIMINI, tinta.darkened(0.3), 16, 3.0)
	# l'orlo: due vimini attorcigliati
	for giro in 2:
		var orlo := PackedVector3Array()
		for k in 19:
			var an := TAU * k / 18.0
			var onda := an * 6.0 + PI * giro
			orlo.append(dove + Vector3(cos(an), 0, sin(an)) * (r * 0.97 + r * 0.04 * cos(onda)) + Vector3(0, h * 0.97 + r * 0.04 * sin(onda), 0))
		o.tubo(orlo, PackedFloat32Array([r * 0.06]), F.PAGLIA, tinta.lightened(0.14 - 0.2 * giro), 3)
	if manici:
		for sg: float in [-1.0, 1.0]:
			var p := PackedVector3Array()
			for k in 5:
				var an := PI * k / 4.0
				p.append(dove + Vector3(sg * (r * 0.98 + sin(an) * r * 0.16), h * 0.95 + sin(an) * h * 0.22, cos(an) * r * 0.34))
			o.tubo(p, PackedFloat32Array([r * 0.055]), F.PAGLIA, tinta, 5)


## La testa d'aglio, con le radichette e il collo secco
static func aglio(o: F, dove: Vector3, r: float, giro: Basis) -> void:
	var t := Transform3D(giro, dove)
	var carta := Color(0.93, 0.89, 0.82)
	o.tornio(profilo([[0, -0.78], [0.55, -0.72], [0.98, -0.3], [0.96, 0.12], [0.62, 0.55], [0.18, 0.95], [0, 1.28]], r), t, F.AGLIO, carta, 7, 2.0)
	o.tornio(profilo([[0, -0.9], [0.22, -0.82], [0.1, -0.74]], r), t, F.PAGLIA, Color(0.6, 0.48, 0.3), 5)


## Il pomodoro tondo col picciolo a stella
static func pomodoro(o: F, l: F, dove: Vector3, r: float, rosso: Color, lati := 10, fasce := 6) -> void:
	l.palla(dove, Vector3(r, r * 0.88, r), F.LISCIO, rosso, lati, fasce)
	for k in 5:
		var an := TAU * k / 5.0 + dove.x * 37.0
		var d := Vector3(cos(an), 0.15, sin(an))
		o.foglia(dove + Vector3(0, r * 0.86, 0), d, d.cross(Vector3.UP), r * 0.72, r * 0.16, Color(0.3, 0.45, 0.18))


## Un ciocco di legna coricato lungo `asse`: la corteccia storta e a chiazze, le teste segate coi bordi frastagliati,
## l'anello della scorza, il legno con gli anelli e le crepe che partono dal midollo. `dietro` falso: la testa contro il
## muro (quella verso -asse) non si vede e non si fa
static func ciocco(o: F, centro: Vector3, asse: Vector3, lungo: float, r: float, tinta: float, dietro := true) -> void:
	var y := asse.normalized()
	var x := y.cross(Vector3.UP if absf(y.y) < 0.9 else Vector3.RIGHT).normalized()
	var base := Basis(x, y, x.cross(y))
	var t := Transform3D(base, centro - y * lungo * 0.5)
	var seme := centro.x * 91.0 + centro.y * 53.0 + centro.z * 17.0
	var scorza := Color(0.5, 0.41, 0.32).lerp(Color(0.56, 0.52, 0.45), RifattiCasa.caso(seme)) * Color(tinta, tinta, tinta)
	var raggio := func(q: float, a: float) -> float:
		return r * (1.0 + 0.09 * sin(a * 3.0 + seme + q * 6.0) + 0.06 * sin(a * 5.0 - q * 17.0 + seme * 2.0))
	o.rivoluzione(t, PackedFloat32Array([0.0, lungo * 0.5, lungo]), F.angoli(10), raggio,
		func(q: float, a: float) -> Color: return scorza.darkened(0.35 * RifattiCasa.caso(a * 7.0, q * 31.0, seme)),
		F.CORTECCIA)
	var legno := Color(0.94, 0.78, 0.55).lerp(Color(0.74, 0.66, 0.53), RifattiCasa.caso(seme, 3.0)) * Color(tinta, tinta, tinta)
	for capo: float in ([0.0, 1.0] if dietro else [1.0]):
		var n := y * (capo * 2.0 - 1.0)
		var fuori := PackedVector3Array()
		var dentro := PackedVector3Array()
		for k in 10:
			var a := TAU * k / 9.0
			var rr: float = raggio.call(lungo * capo, a)
			var d := Vector3(cos(a) * rr, 0.0, sin(a) * rr)
			fuori.append(t * (d + Vector3(0, lungo * capo, 0)))
			dentro.append(t * (d * (0.78 + 0.07 * RifattiCasa.caso(k % 9, seme)) + Vector3(0, lungo * capo, 0)))
		var c := t * Vector3(0, lungo * capo, 0) + n * 0.001
		for k in 9:
			# la scorza vista di testa
			o.quadro(dentro[k] + n * 0.001, dentro[k + 1] + n * 0.001, fuori[k + 1], fuori[k], F.LISCIO, scorza.darkened(0.3))
			var uv0 := Vector2(0.5, 0.5) + Vector2.from_angle(TAU * k / 9.0) * 0.4
			var uv1 := Vector2(0.5, 0.5) + Vector2.from_angle(TAU * (k + 1) / 9.0) * 0.4
			o.spicchio([c, dentro[k] + n * 0.001, dentro[k + 1] + n * 0.001], [Vector2(0.5, 0.5), uv0, uv1], n, F.ANELLI,
				[legno.darkened(0.3), legno, legno])
		# due o tre crepe dal midollo
		for k in 2:
			var a := TAU * RifattiCasa.caso(seme, k, capo)
			var d := (x * cos(a) + base.z * sin(a))
			var l := d.cross(y).normalized()
			var p0 := c + n * 0.0012
			o.spicchio([p0 - l * r * 0.05, p0 + d * r * (0.6 + 0.2 * k), p0 + l * r * 0.05], [Vector2.ZERO, Vector2.ONE, Vector2.ZERO], n,
				F.LISCIO, [Color(0.14, 0.08, 0.04), Color(0.3, 0.2, 0.12), Color(0.14, 0.08, 0.04)])


## Un quadretto appeso: cornice di legno a quattro listelli e la tela. `t`: +z esce dal muro
static func quadretto(o: F, t: Transform3D, largo: float, alto: float, casella: int) -> void:
	var w := largo / 2.0
	var h := alto / 2.0
	var c := 0.032
	o.quadro(t * Vector3(-w, -h, 0.012), t * Vector3(w, -h, 0.012), t * Vector3(w, h, 0.012), t * Vector3(-w, h, 0.012), casella, Color(0.95, 0.93, 0.88))
	for s: Array in [[Vector3(0, h + c / 2.0, 0), Vector3(largo + c * 2.0, c, 0.034)], [Vector3(0, -h - c / 2.0, 0), Vector3(largo + c * 2.0, c, 0.034)],
			[Vector3(-w - c / 2.0, 0, 0), Vector3(c, alto, 0.034)], [Vector3(w + c / 2.0, 0, 0), Vector3(c, alto, 0.034)]]:
		var centro: Vector3 = s[0]
		o.scatola(t * (centro + Vector3(0, 0, 0.017)), s[1], F.LEGNO, LEGNO_SCURO, t.basis)
	# il chiodo e lo spago che lo regge
	o.tubo(PackedVector3Array([t * Vector3(-w * 0.6, h + c, 0.008), t * Vector3(0, h + c + 0.07, 0.008), t * Vector3(w * 0.6, h + c, 0.008)]),
		PackedFloat32Array([0.0025]), F.PAGLIA, SPAGO, 4)
	o.palla(t * Vector3(0, h + c + 0.075, 0.01), Vector3.ONE * 0.01, F.LISCIO, FERRO, 6, 4)
