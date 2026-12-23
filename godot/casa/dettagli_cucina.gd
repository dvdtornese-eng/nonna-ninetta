class_name DettagliCucina
extends RefCounted
## Gli oggetti minuti della cucina, alle misure del gioco di prima (interni.py, B9 e D-97): erbe e collane appese,
## mensola delle conserve, zerbino, scopa, catasta, secchio, soffietto, mestoli, sacco di farina, orci e quadretto.

const F := preload("res://casa/forme.gd")
const C := preload("res://casa/cose.gd")
const Legna := preload("res://casa/dettagli_legna.gd")
const Ponente := preload("res://casa/dettagli_ponente.gd")


static func costruisci(o: F, l: F) -> void:
	_erbe(o, Vector3(-0.9, 2.62, 0.25))
	_mensola(o, l)
	_porta(o)
	_soglia(o)
	_scopa(o, Vector3(-1.3, 0.012, 2.5))
	_catasta(o)
	Legna.cesta(o, Vector3(2.6, 0.0, -1.9))
	Legna.ceppi_fuoco(o)
	Legna.legnaia(o)
	Ponente.formaggio(o, Vector3(-3.19, 1.182, 0.94))
	Ponente.lavello(o, l)
	_secchio(o, l, Vector3(1.45, 0.0, 2.42 * -1.0))
	_soffietto(o)
	_mestoli(o)
	_sacco(o, Vector3(-3.33, 0.0, 2.55))
	o.appoggia(0.0, 0.2)
	C.orcio(o, l, Vector3(-3.38, 0.0, 2.1), 0.17, 0.42, C.SMALTO)
	C.orcio(o, l, Vector3(3.18, 0.0, 2.42), 0.27, 0.74, C.SMALTO)
	C.capasa(o, l, Vector3(-1.45, 0.0, -2.42), 0.95, C.SMALTO)
	_ripiani(o, l)
	o.appoggia(-1000.0)
	C.quadretto(o, Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(3.592, 1.36, 2.5)), 0.36, 0.3, F.PAESAGGIO)
	_collane(o, l)


## I battenti della porta di casa, aperti verso il muro: tavole verniciate e consumate, traverse, bandelle di ferro e
## il pomello. Quelli del modello erano due lastre lisce che da vicino alla tavola parevano vetro turchese.
static func _porta(o: F) -> void:
	var verde := Color(0.52, 0.7, 0.66)  # chiaro: in casa la luce è poca e i colori pieni diventano neri
	var ferro := Color(0.27, 0.23, 0.2)
	for lato: float in [-1.0, 1.0]:
		var cardine := Vector3(0.8 * lato, 0.0, 2.8)
		var lungo := Vector3(0.5 * lato, 0.0, -0.866)  # dal cardine al bordo libero: 30° oltre la squadra
		var giro := Basis(Vector3.UP, atan2(-lungo.z, lungo.x))
		var dorso := giro.z
		for k in 5:
			var tono := verde.darkened(0.1 * float((k * 3) % 4) / 3.0).lightened(0.05 * float(k % 2))
			o.scatola(cardine + lungo * (0.07 + 0.14 * k) + Vector3(0, 1.085, 0), Vector3(0.134, 2.13, 0.04), F.LISCIO, tono, giro)
		for s: float in [-1.0, 1.0]:
			var faccia := dorso * (0.028 * s)
			for y: float in [0.24, 1.08, 1.93]:
				o.scatola(cardine + lungo * 0.35 + faccia + Vector3(0, y, 0), Vector3(0.66, 0.1, 0.022), F.LISCIO, verde.darkened(0.16), giro)
			for y: float in [0.33, 1.84]:
				o.scatola(cardine + lungo * 0.19 + faccia * 1.2 + Vector3(0, y, 0), Vector3(0.38, 0.032, 0.012), F.LISCIO, ferro, giro)
			o.palla(cardine + lungo * 0.61 + faccia * 1.9 + Vector3(0, 1.2, 0), Vector3.ONE * 0.028, F.LISCIO, ferro, 8, 5)


## Il mazzo di origano, alloro e lavanda appeso alla volta: gambi legati in cima, foglioline e spighe
static func _erbe(o: F, nodo: Vector3) -> void:
	o.tubo(PackedVector3Array([Vector3(nodo.x, 4.13, nodo.z), nodo]), PackedFloat32Array([0.004]), F.PAGLIA, C.SPAGO, 4)
	var caso := RandomNumberGenerator.new()
	caso.seed = 41
	var testa := nodo + Vector3(0, -0.06, 0)
	var verdi: Array[Color] = [Color(0.47, 0.53, 0.33), Color(0.56, 0.6, 0.44), Color(0.36, 0.43, 0.25), Color(0.62, 0.55, 0.33)]
	for k in 19:
		var an := TAU * k / 19.0 * 2.0 + 0.4
		var apre := 0.07 + 0.11 * float(k % 4) / 3.0 + caso.randf() * 0.04
		var dir := Vector3(cos(an) * sin(apre), -cos(apre), sin(an) * sin(apre))
		var lungo := 0.34 + caso.randf() * 0.18
		var mezzo := testa + dir * lungo * 0.5
		var fine := testa + dir * lungo + Vector3(dir.x, 0.0, dir.z) * 0.06
		o.tubo(PackedVector3Array([nodo, testa, mezzo, fine]), PackedFloat32Array([0.0035, 0.0035, 0.0028, 0.0015]), F.PAGLIA, Color(0.55, 0.45, 0.28), 4)
		var verde := verdi[k % 4]
		var lavanda := k % 5 == 3
		for m in 13:
			var t := 0.2 + 0.8 * float(m) / 13.0
			var p := testa.lerp(fine, t)
			var g := caso.randf() * TAU
			var fuori := Vector3(cos(g), -0.5 - caso.randf() * 0.8, sin(g)).normalized()
			var lf := 0.035 + caso.randf() * 0.028
			o.foglia(p, fuori, fuori.cross(Vector3.UP), lf, lf * 0.27, verde.lightened(caso.randf() * 0.16))
		if lavanda or k % 6 == 0:
			var fiore := Color(0.5, 0.38, 0.62) if lavanda else Color(0.82, 0.76, 0.55)
			for m in 6:
				o.palla(fine + Vector3(caso.randf_range(-0.012, 0.012), -0.008 * m, caso.randf_range(-0.012, 0.012)),
					Vector3(0.008, 0.012, 0.008), F.LISCIO, fiore, 5, 3)
	# la legatura di spago, a due giri, e il chiodo
	for y: float in [-0.055, -0.085]:
		o.tornio(C.profilo([[0.012, 0], [0.024, 0.008], [0.012, 0.018]]), C.a(nodo.x, nodo.y + y, nodo.z), F.PAGLIA, C.SPAGO, 10)
	o.palla(nodo, Vector3.ONE * 0.012, F.LISCIO, C.FERRO, 6, 4)


## La mensola a est della porta: barattoli di salsa e di sott'olio col cappuccio di stoffa, un orcetto
static func _mensola(o: F, l: F) -> void:
	o.scatola(Vector3(2.95, 1.515, 2.675), Vector3(0.94, 0.03, 0.25), F.LEGNO, C.LEGNO_CHIARO)
	for x: float in [2.62, 3.28]:
		# le due staffe
		o.tubo(PackedVector3Array([Vector3(x, 1.5, 2.6), Vector3(x, 1.38, 2.77)]), PackedFloat32Array([0.011]), F.LEGNO, C.LEGNO_SCURO, 5)
		o.scatola(Vector3(x, 1.43, 2.785), Vector3(0.025, 0.14, 0.02), F.LEGNO, C.LEGNO_SCURO)
	o.appoggia(1.53, 0.06)
	C.barattolo(o, l, Vector3(2.6, 1.53, 2.68), 0.065, 0.2, Color(0.66, 0.14, 0.08), Color(0.84, 0.77, 0.62))
	C.barattolo(o, l, Vector3(2.77, 1.53, 2.66), 0.072, 0.23, Color(0.68, 0.16, 0.08), Color(0.72, 0.2, 0.16))
	C.barattolo(o, l, Vector3(2.94, 1.53, 2.69), 0.058, 0.17, Color(0.42, 0.44, 0.14), Color(0.84, 0.77, 0.62))
	C.orcio(o, l, Vector3(3.13, 1.53, 2.67), 0.085, 0.21, C.SMALTO)
	C.barattolo(o, l, Vector3(3.31, 1.53, 2.66), 0.055, 0.15, Color(0.32, 0.12, 0.2), Color(0.55, 0.62, 0.72))
	o.appoggia(-1000.0)


## Lo zerbino di cocco davanti alla porta, con le frange ai due capi
static func _soglia(o: F) -> void:
	o.quadro(Vector3(-0.6, 0.026, 2.62), Vector3(0.6, 0.026, 2.62), Vector3(0.6, 0.026, 2.28), Vector3(-0.6, 0.026, 2.28), F.ZERBINO, Color(0.95, 0.92, 0.86))
	for s: Array in [[Vector3(0, 0.013, 2.62), Vector3(1.2, 0.026, 0.004)], [Vector3(0, 0.013, 2.28), Vector3(1.2, 0.026, 0.004)],
			[Vector3(-0.6, 0.013, 2.45), Vector3(0.004, 0.026, 0.34)], [Vector3(0.6, 0.013, 2.45), Vector3(0.004, 0.026, 0.34)]]:
		o.scatola(s[0], s[1], F.PAGLIA, Color(0.42, 0.3, 0.18))
	for k in 17:
		var z := 2.29 + 0.02 * k
		for sg: float in [-1.0, 1.0]:
			o.quadro(Vector3(sg * 0.6, 0.006, z - 0.006), Vector3(sg * 0.6, 0.006, z + 0.006), Vector3(sg * 0.645, 0.003, z + 0.002),
				Vector3(sg * 0.645, 0.003, z - 0.002), F.PAGLIA, Color(0.7, 0.55, 0.32))


## La scopa di saggina appoggiata al muro (inclinata di 12°, la cima tocca la parete)
static func _scopa(o: F, piede: Vector3) -> void:
	var giro := Basis(Vector3.RIGHT, deg_to_rad(12.0))
	var p := func(x: float, y: float, z: float) -> Vector3: return piede + giro * Vector3(x, y, z)
	o.tubo(PackedVector3Array([p.call(0.0, 0.27, 0.0), p.call(0.0, 1.38, 0.0)]), PackedFloat32Array([0.014, 0.012]), F.LEGNO, C.LEGNO_CHIARO, 7)
	o.appoggia(0.0, 0.15)
	var caso := RandomNumberGenerator.new()
	caso.seed = 5
	var paglia := Color(0.84, 0.68, 0.34)
	for k in 56:
		var q := (k % 14) / 13.0 - 0.5  # da un lato all'altro: la scopa è piatta
		@warning_ignore("integer_division")
		var fila := k / 14
		var su: Vector3 = p.call(q * 0.04, 0.29 + caso.randf() * 0.03, (fila - 1.5) * 0.008)
		var giu: Vector3 = p.call(q * 0.27 + caso.randf_range(-0.012, 0.012), 0.0, (fila - 1.5) * 0.022 + caso.randf_range(-0.008, 0.008))
		giu.y = 0.004 + caso.randf() * 0.012
		var mezzo := su.lerp(giu, 0.45) + giro.x * q * 0.015
		o.tubo(PackedVector3Array([su, mezzo, giu]), PackedFloat32Array([0.0055, 0.0052, 0.002]), F.PAGLIA, paglia.darkened(caso.randf() * 0.25), 3)
	# il nodo in cima alla saggina e le legature rosse
	o.tornio(C.profilo([[0.024, 0], [0.034, 0.03], [0.022, 0.085], [0.014, 0.1]]), Transform3D(giro * Basis.from_scale(Vector3(1.25, 1, 0.75)), p.call(0.0, 0.25, 0.0)), F.PAGLIA, paglia.darkened(0.15), 12)
	for y: float in [0.215, 0.255, 0.31]:
		var largo := 2.2 if y < 0.26 else 1.25
		o.tornio(C.profilo([[0.024, 0], [0.029, 0.007], [0.024, 0.014]]), Transform3D(giro * Basis.from_scale(Vector3(largo, 1, 0.9)), p.call(0.0, y, 0.0)), F.PAGLIA, Color(0.62, 0.15, 0.1), 14)
	o.appoggia(-1000.0)


## La catasta di ciocchi a est del camino, con due spaccati in cima
static func _catasta(o: F) -> void:
	o.appoggia(0.0, 0.09)
	var i := 0
	for x: float in [2.35, 2.55, 2.75, 2.95]:
		C.ciocco(o, Vector3(x + 0.008 * (i % 2), 0.066, -2.43), Vector3(0.04 * (i % 3 - 1), 0, 1), 0.5 - 0.03 * (i % 3), 0.066, 0.9 + 0.08 * (i % 3))
		i += 1
	for x: float in [2.45, 2.65, 2.85]:
		C.ciocco(o, Vector3(x, 0.176, -2.45 + 0.02 * (i % 2)), Vector3(0.06 * (i % 3 - 1), 0, 1), 0.46, 0.056, 0.85 + 0.1 * (i % 3))
		i += 1
	C.ciocco(o, Vector3(2.55, 0.268, -2.44), Vector3(0.1, 0, 1), 0.42, 0.045, 1.1)
	o.appoggia(-1000.0)


## Il secchio di doghe con due cerchi, l'acqua dentro e il manico di ferro
static func _secchio(o: F, l: F, dove: Vector3) -> void:
	o.appoggia(0.0, 0.1)
	var t := Transform3D(Basis.IDENTITY, dove)
	o.tornio(C.profilo([[0, 0], [0.12, 0], [0.152, 0.25], [0.138, 0.252], [0.112, 0.025], [0, 0.025]]), t, F.LEGNO, C.LEGNO_CHIARO, 18, 6.0)
	for y: float in [0.04, 0.205]:
		var r := 0.12 + 0.032 * y / 0.25
		o.tornio(C.profilo([[r, y], [r + 0.006, y + 0.004], [r + 0.006, y + 0.018], [r + 0.001, y + 0.022]]), t, F.LISCIO, C.FERRO, 18)
	o.appoggia(-1000.0)
	l.disco(C.a(dove.x, 0.19, dove.z), 0.133, F.LISCIO, Color(0.17, 0.23, 0.24), 18)
	var arco := PackedVector3Array()
	for k in 11:
		var an := PI * k / 10.0
		arco.append(dove + Vector3(cos(an) * 0.155, 0.235 + sin(an) * 0.035, sin(an) * 0.11))
	o.tubo(arco, PackedFloat32Array([0.006]), F.LISCIO, C.FERRO, 5)


## Il soffietto appeso al muro nord: due assi a goccia, il cuoio a pieghe, il becco di ferro in giù
static func _soffietto(o: F) -> void:
	var x := 1.3
	var goccia := func(k: float, z: float) -> PackedVector3Array:
		var p := PackedVector3Array()
		for i in 20:
			var an := TAU * i / 20.0
			var su := sin(an)
			var largo := 0.098 * (1.0 if su > 0.0 else 1.0 - 0.62 * su * su)
			p.append(Vector3(x + cos(an) * largo * k, 1.33 + su * (0.11 if su > 0.0 else 0.19) * k, z))
		return p
	var cuoio := Color(0.32, 0.16, 0.08)
	var fette: Array = [[1.0, -2.8, C.LEGNO_CHIARO], [1.0, -2.782, C.LEGNO_CHIARO], [0.9, -2.772, cuoio], [0.98, -2.762, cuoio], [0.9, -2.752, cuoio],
		[1.0, -2.742, C.LEGNO_CHIARO], [1.0, -2.722, C.LEGNO_CHIARO]]
	for f in fette.size() - 1:
		var a: PackedVector3Array = goccia.call(fette[f][0], fette[f][1])
		var b: PackedVector3Array = goccia.call(fette[f + 1][0], fette[f + 1][1])
		var colore: Color = fette[f + 1][2] if f == 0 or f >= 5 else cuoio
		for i in a.size():
			var j := (i + 1) % a.size()
			o.quadro(a[i], a[j], b[j], b[i], F.LEGNO if colore == C.LEGNO_CHIARO else F.JUTA, colore)
	var faccia: PackedVector3Array = goccia.call(1.0, -2.722)
	for i in faccia.size():
		var j := (i + 1) % faccia.size()
		o.quadro(Vector3(x, 1.33, -2.722), faccia[i], faccia[j], Vector3(x, 1.33, -2.722), F.LEGNO, C.LEGNO_CHIARO.lightened(0.08))
	o.tubo(PackedVector3Array([Vector3(x, 1.16, -2.762), Vector3(x, 1.05, -2.762)]), PackedFloat32Array([0.017, 0.006]), F.LISCIO, Color(0.45, 0.33, 0.16), 8)
	o.tubo(PackedVector3Array([Vector3(x, 1.42, -2.73), Vector3(x, 1.53, -2.73)]), PackedFloat32Array([0.017, 0.022]), F.LEGNO, C.LEGNO_CHIARO, 8)
	o.tubo(PackedVector3Array([Vector3(x, 1.525, -2.8), Vector3(x, 1.525, -2.72)]), PackedFloat32Array([0.007]), F.LISCIO, C.FERRO, 5)
	for k in 6:
		var an := TAU * k / 6.0
		o.palla(Vector3(x + cos(an) * 0.062, 1.33 + sin(an) * 0.075, -2.72), Vector3.ONE * 0.008, F.LISCIO, Color(0.55, 0.4, 0.18), 5, 3)


## Mestolo, cucchiaio e forchettone di legno appesi ai chiodi
static func _mestoli(o: F) -> void:
	var legno := Color(0.62, 0.42, 0.23)
	for m: Array in [[-1.5, 1.62, 0.3, 0.05], [-1.72, 1.6, 0.24, 0.037], [-1.61, 1.61, 0.27, 0.0]]:
		var x: float = m[0]
		var y: float = m[1]
		var lungo: float = m[2]
		var r: float = m[3]
		o.tubo(PackedVector3Array([Vector3(x, y, -2.8), Vector3(x, y, -2.73)]), PackedFloat32Array([0.006]), F.LISCIO, C.FERRO, 5)
		o.tubo(PackedVector3Array([Vector3(x, y + 0.015, -2.745), Vector3(x, y - lungo, -2.745)]), PackedFloat32Array([0.008, 0.011]), F.LEGNO, legno, 6)
		if r > 0.0:
			# la coppa: mezza palla aperta verso la stanza
			var coppa := C.profilo([[0, 0], [0.55, 0.06], [0.9, 0.3], [1.0, 0.55], [0.86, 0.55], [0.72, 0.3], [0, 0.18]], r)
			o.tornio(coppa, Transform3D(Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3(1.0, 1.0, 1.25)), Vector3(x, y - lungo - r * 0.9, -2.765)), F.LEGNO, legno, 14)
		else:
			for d: float in [-0.018, 0.0, 0.018]:
				o.tubo(PackedVector3Array([Vector3(x, y - lungo, -2.745), Vector3(x + d, y - lungo - 0.035, -2.745), Vector3(x + d, y - lungo - 0.1, -2.745)]),
					PackedFloat32Array([0.008, 0.006, 0.003]), F.LEGNO, legno, 5)


## Il sacco di farina di tela, legato al collo, con un po' di farina caduta
static func _sacco(o: F, dove: Vector3) -> void:
	o.appoggia(0.0, 0.14)
	var tela := Color(0.8, 0.69, 0.48)
	var t := Transform3D(Basis(Vector3.UP, 0.5) * Basis.from_scale(Vector3(1.08, 1.0, 0.92)), dove)
	o.tornio(C.profilo([[0, 0], [0.165, 0], [0.205, 0.07], [0.2, 0.15], [0.175, 0.26], [0.115, 0.33], [0.062, 0.37]]), t, F.JUTA, tela, 18, 3.0)
	o.tornio(C.profilo([[0.062, 0.37], [0.08, 0.41], [0.105, 0.445], [0.085, 0.452], [0.05, 0.42], [0, 0.415]]), t, F.JUTA, tela.lightened(0.06), 9, 2.0)
	o.tornio(C.profilo([[0.062, 0.362], [0.072, 0.372], [0.066, 0.384]]), t, F.PAGLIA, Color(0.55, 0.4, 0.2), 16)
	o.appoggia(-1000.0)
	o.disco(C.a(dove.x + 0.19, 0.004, dove.z - 0.14), 0.07, F.LISCIO, Color(0.9, 0.87, 0.78), 11)
	o.disco(C.a(dove.x + 0.25, 0.0042, dove.z - 0.19), 0.03, F.LISCIO, Color(0.9, 0.87, 0.78), 9)
	o.tornio(C.profilo([[0.036, 0.004], [0.022, 0.018], [0, 0.026]]), C.a(dove.x + 0.18, 0.0, dove.z - 0.135), F.LISCIO, Color(0.95, 0.92, 0.84), 9)


## Sui due ripiani del mobiletto a est: barattoli e una pignatta (il mobile del modello era vuoto)
static func _ripiani(o: F, l: F) -> void:
	C.barattolo(o, l, Vector3(3.2, 0.46, 1.48), 0.068, 0.2, Color(0.5, 0.45, 0.16), Color(0.55, 0.62, 0.72))
	C.orcio(o, l, Vector3(3.2, 0.46, 1.7), 0.09, 0.2, Color(0.62, 0.33, 0.14))
	C.barattolo(o, l, Vector3(3.21, 0.74, 1.52), 0.055, 0.17, Color(0.7, 0.3, 0.06), Color(0.84, 0.77, 0.62))
	C.barattolo(o, l, Vector3(3.19, 0.74, 1.67), 0.05, 0.14, Color(0.62, 0.1, 0.12), Color(0.72, 0.2, 0.16))


## Le collane del muro est: peperoncini, aglio intrecciato e pomodorini d'inverno
static func _collane(o: F, l: F) -> void:
	var caso := RandomNumberGenerator.new()
	caso.seed = 23
	for filo: Array in [[1.78, 2.36, 0.68], [1.45, 2.36, 0.6]]:
		var z: float = filo[0]
		var cima: float = filo[1]
		var lungo: float = filo[2]
		o.tubo(PackedVector3Array([Vector3(3.53, cima, z), Vector3(3.53, cima - lungo, z)]), PackedFloat32Array([0.004]), F.PAGLIA, C.SPAGO, 4)
		var n := int(lungo * 44.0)
		for k in n:
			var y := cima - 0.06 - (lungo - 0.08) * k / float(n - 1)
			var an := k * 2.4 + z * 9.0
			var d := Vector3(-absf(cos(an)) * 0.9 - 0.1, -0.85, sin(an)).normalized()
			var p0 := Vector3(3.525, y, z)
			var p1 := p0 + d * 0.04
			var p2 := p1 + (d + Vector3(0, -0.8, 0)).normalized() * (0.04 + caso.randf() * 0.015)
			var rosso := Color(0.66, 0.07, 0.04).lerp(Color(0.85, 0.22, 0.05), caso.randf() * 0.55)
			l.tubo(PackedVector3Array([p0 + d * 0.008, p1, p2]), PackedFloat32Array([0.013, 0.016, 0.0022]), F.LISCIO, rosso, 5)
			o.tubo(PackedVector3Array([p0, p0 + d * 0.012]), PackedFloat32Array([0.005, 0.01]), F.LISCIO, Color(0.35, 0.42, 0.16), 4)
	# aglio: le teste infilate nella treccia delle foglie secche
	var za := 2.12
	var treccia := PackedVector3Array()
	for k in 17:
		var t := k / 16.0
		treccia.append(Vector3(3.55 - 0.004 * sin(k * PI), 2.36 - 0.5 * t, za + 0.012 * sin(k * PI / 2.0)))
	o.tubo(treccia, PackedFloat32Array([0.017]), F.PAGLIA, Color(0.82, 0.72, 0.46), 6)
	for k in 10:
		var sg := 1.0 if k % 2 == 0 else -1.0
		var y := 2.27 - 0.043 * k
		var giro := Basis(Vector3.RIGHT, -sg * 0.65)
		C.aglio(o, Vector3(3.515, y, za + sg * 0.035), 0.033, giro)
	# pomodorini appesi a grappolo
	var zp := 1.12
	o.tubo(PackedVector3Array([Vector3(3.55, 2.36, zp), Vector3(3.54, 1.94, zp)]), PackedFloat32Array([0.006]), F.PAGLIA, Color(0.45, 0.38, 0.2), 4)
	for k in 30:
		var y := 2.24 - 0.3 * k / 29.0
		var an := k * 2.4
		var fuori := 0.018 + 0.028 * sin(PI * (k + 2.0) / 33.0)
		var p := Vector3(3.52 - absf(cos(an)) * fuori, y, zp + sin(an) * fuori * 1.3)
		C.pomodoro(o, l, p, 0.02 + caso.randf() * 0.004, Color(0.75, 0.13, 0.05).lerp(Color(0.9, 0.4, 0.06), caso.randf() * 0.5), 7, 4)
	for k: Array in [[1.78, 2.36], [1.45, 2.36], [2.12, 2.36], [1.12, 2.36]]:
		o.scatola(Vector3(3.57, k[1] + 0.005, k[0]), Vector3(0.06, 0.016, 0.014), F.LISCIO, C.FERRO)
