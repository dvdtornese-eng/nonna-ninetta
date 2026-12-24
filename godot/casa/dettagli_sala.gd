class_name DettagliSala
extends RefCounted
## La sala (interni.py, D-98): tappeto di stracci, crocifisso, cassa dell'orologio, lampada a petrolio sulla panca,
## cesto di pomodori, i quadri ai lati dell'arco e la pianta nel vaso. Lancette, pendolo, vetro e fiamma: dettagli.gd.

const F := preload("res://casa/forme.gd")
const C := preload("res://casa/cose.gd")
const Pareti := preload("res://casa/dettagli_pareti.gd")
const Brocca := preload("res://casa/dettagli_brocca.gd")

const OROLOGIO := Vector3(8.2, 1.75, 2.8)  ## sul muro sud, a est della finestra
const LAMPADA := Vector3(9.2, 0.481, -1.5)  ## sul sedile della panca
const OTTONE := Color(0.78, 0.58, 0.22)


static func costruisci(o: F, l: F) -> void:
	for passo in passi(o, l):
		passo.call()


## La stessa cosa a gruppi, uno per fotogramma: ciascuno sta sotto i 15 ms e l'ordine non cambia
static func passi(o: F, l: F) -> Array[Callable]:
	return [
		func() -> void:
			_tappeto(o)
			_crocifisso(o, Vector3(4.9, 1.65, 2.8))
			_orologio(o, l)
			_lampada(o, l, LAMPADA)
			_cesto_pomodori(o, l, Vector3(8.0, 0.0, 1.9)),
		func() -> void:
			_friselle(o, l, Vector3(7.19, 0.768, -0.1))
			_tegame(o, l, Vector3(6.199, 0.766, -0.117))
			_cornice_mappa(o, Vector3(9.121, 0.849, 0.888))
			# due quadri sul muro dell'arco: la masseria a sud, la natura morta a nord (la faccia guarda +x)
			C.quadretto(o, Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(3.958, 1.66, 1.65)), 0.66, 0.48, F.PAESAGGIO)
			C.quadretto(o, Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(3.958, 1.62, -1.65)), 0.4, 0.46, F.NATURA)
			_pianta(o, Vector3(9.0, 0.2, 2.3)),
		func() -> void: Brocca.costruisci(l),
		func() -> void: Pareti.costruisci(o, l),
	]


## Il tappeto di pezzuole sotto il tavolo, con le frange ai capi
static func _tappeto(o: F) -> void:
	var y := 0.013
	for k in 3:
		# tre teli cuciti: le righe non sono tutte uguali
		var x0 := 5.2 + k * 1.0
		o.quadro(Vector3(x0, y, 1.2), Vector3(x0 + 1.0, y, 1.2), Vector3(x0 + 1.0, y, -1.2), Vector3(x0, y, -1.2), F.TAPPETO,
			Color(0.95, 0.9, 0.84) if k != 1 else Color(0.9, 0.86, 0.82), Rect2(0.0, 0.0, 1.0, 1.0))
	for s: Array in [[Vector3(6.7, 0.0065, 1.2), Vector3(3.0, 0.013, 0.008)], [Vector3(6.7, 0.0065, -1.2), Vector3(3.0, 0.013, 0.008)]]:
		o.scatola(s[0], s[1], F.JUTA, Color(0.45, 0.25, 0.17))
	for k in 60:
		var z := -1.18 + 0.04 * k
		for capo: Array in [[5.2, -1.0], [8.2, 1.0]]:
			var x: float = capo[0]
			var sg: float = capo[1]
			var storto := 0.008 * sin(k * 7.3 + x)
			o.quadro(Vector3(x, 0.008, z - 0.007), Vector3(x, 0.008, z + 0.007), Vector3(x + sg * 0.085, 0.003, z + storto + 0.003),
				Vector3(x + sg * 0.085, 0.003, z + storto - 0.003), F.PAGLIA, Color(0.82, 0.74, 0.55))


## Sulla tavola, dove il modello aveva una pizza senza piatto: un piatto di ceramica con tre friselle al pomodoro
static func _friselle(o: F, l: F, dove: Vector3) -> void:
	l.tornio(C.profilo([[0.0, 0.0], [0.11, 0.0], [0.172, 0.022], [0.163, 0.028], [0.108, 0.01], [0.0, 0.01]]),
		C.a(dove.x, dove.y, dove.z), F.LISCIO, Color(0.9, 0.85, 0.74), 20)
	var filo := PackedVector3Array()
	for k in 21:
		filo.append(dove + Vector3(cos(TAU * k / 20.0) * 0.167, 0.027, sin(TAU * k / 20.0) * 0.167))
	l.tubo(filo, PackedFloat32Array([0.0045]), F.LISCIO, Color(0.16, 0.3, 0.55), 4)
	# la frisella è una ciambella bassa e ruvida: tostata fuori, chiara dove è tagliata, col buco in mezzo
	var caso := RandomNumberGenerator.new()
	caso.seed = 7
	var giri := PackedFloat32Array([0.0, 1.0, 2.0, 3.0, 4.0, 5.0, 6.0])
	var sezione := PackedVector2Array([Vector2(0.018, 0.004), Vector2(0.03, 0.0), Vector2(0.06, 0.002), Vector2(0.068, 0.012),
		Vector2(0.06, 0.022), Vector2(0.032, 0.024), Vector2(0.018, 0.014)])
	for k in 3:
		var an := TAU * k / 3.0 + 0.5
		var p := dove + Vector3(cos(an) * 0.07, 0.011 + 0.004 * k, sin(an) * 0.07)
		o.rivoluzione(C.a(p.x, p.y, p.z), giri, F.angoli(17),
			func(q: float, a: float) -> Vector2:
				var v := sezione[int(q)]
				var storto := 1.0 + 0.07 * sin(a * 3.0 + k * 2.0) + 0.04 * sin(a * 8.0 + q)
				return Vector2(v.x * storto, v.y + 0.0022 * sin(a * 6.0 + q * 2.0 + k)),
			func(q: float, a: float) -> Color:
				var crosta := Color(0.7, 0.53, 0.3)  # sotto e fuori
				if int(q) == 3:
					crosta = Color(0.8, 0.64, 0.38)
				elif int(q) >= 4:  # il taglio: mollica secca, chiara
					crosta = Color(0.96, 0.87, 0.65) if int(q) < 6 else Color(0.84, 0.69, 0.45)
				return crosta.darkened(0.17 * RifattiCasa.caso(q * 3.0, a * 7.0, k)),
			F.LISCIO)
		for m in 4:  # mezzi pomodorini schiacciati, sparsi sull'anello
			var b := an + TAU * m / 4.0 + caso.randf_range(-0.4, 0.4)
			var q := p + Vector3(cos(b) * 0.04, 0.026, sin(b) * 0.04)
			l.palla(q, Vector3(0.013, 0.006, 0.011) * caso.randf_range(0.85, 1.15), F.LISCIO,
				Color(0.72, 0.13, 0.04).lightened(caso.randf() * 0.16), 7, 3, Basis(Vector3.UP, caso.randf() * TAU))
		for m in 6:  # origano
			var b := caso.randf() * TAU
			l.scatola(p + Vector3(cos(b) * 0.04, 0.027 + 0.004 * caso.randf(), sin(b) * 0.04), Vector3(0.005, 0.0015, 0.003), F.LISCIO,
				Color(0.2, 0.32, 0.1), Basis(Vector3.UP, caso.randf() * TAU))
		var verso := Vector3(cos(an + 2.0), 0.15, sin(an + 2.0)).normalized()
		o.foglia(p + Vector3(0, 0.038, 0), verso, verso.cross(Vector3.UP), 0.04, 0.013, Color(0.34, 0.6, 0.2))


static func _crocifisso(o: F, dove: Vector3) -> void:
	var legno := Color(0.3, 0.17, 0.09)
	var avorio := Color(0.88, 0.82, 0.68)
	var z := dove.z - 0.018
	o.scatola(Vector3(dove.x, dove.y - 0.03, z), Vector3(0.028, 0.42, 0.02), F.LEGNO, legno)
	o.scatola(Vector3(dove.x, dove.y + 0.07, z), Vector3(0.23, 0.028, 0.02), F.LEGNO, legno)
	for p: Vector3 in [Vector3(0, 0.188, 0), Vector3(-0.122, 0.07, 0), Vector3(0.122, 0.07, 0)]:
		o.palla(Vector3(dove.x, dove.y, z) + p, Vector3(0.021, 0.021, 0.012), F.LEGNO, legno, 8, 4)
	# la figura, d'avorio
	var f := z - 0.014
	o.palla(Vector3(dove.x + 0.006, dove.y + 0.092, f), Vector3(0.014, 0.017, 0.012), F.LISCIO, avorio, 8, 5)
	o.tubo(PackedVector3Array([Vector3(dove.x, dove.y + 0.076, f), Vector3(dove.x, dove.y - 0.005, f), Vector3(dove.x + 0.008, dove.y - 0.07, f - 0.004),
		Vector3(dove.x, dove.y - 0.135, f)]), PackedFloat32Array([0.016, 0.012, 0.009, 0.006]), F.LISCIO, avorio, 7)
	for sg: float in [-1.0, 1.0]:
		o.tubo(PackedVector3Array([Vector3(dove.x + sg * 0.012, dove.y + 0.058, f), Vector3(dove.x + sg * 0.095, dove.y + 0.075, f + 0.004)]),
			PackedFloat32Array([0.006, 0.004]), F.LISCIO, avorio, 5)
	o.palla(Vector3(dove.x, dove.y + 0.005, f - 0.002), Vector3(0.019, 0.015, 0.012), F.LISCIO, Color(0.95, 0.93, 0.86), 8, 4)
	o.scatola(Vector3(dove.x, dove.y + 0.138, z - 0.013), Vector3(0.042, 0.022, 0.004), F.LISCIO, Color(0.9, 0.85, 0.7))


## L'orologio a pendolo da muro: la mostra smaltata in una cassa tonda, sotto la cassettina aperta per il pendolo
static func _orologio(o: F, l: F) -> void:
	var c := OROLOGIO
	var verso := Basis(Vector3.RIGHT, -PI / 2.0)  # il tornio guarda la stanza (-z)
	o.tornio(C.profilo([[0, 0], [0.165, 0], [0.17, 0.04], [0.155, 0.062], [0.138, 0.056], [0.132, 0.04], [0, 0.04]]), Transform3D(verso, c), F.LEGNO, C.LEGNO_SCURO, 26, 4.0)
	l.tornio(C.profilo([[0.13, 0.04], [0.136, 0.05], [0.126, 0.055], [0.122, 0.046]]), Transform3D(verso, c), F.LISCIO, OTTONE, 26)
	var z := c.z - 0.047
	o.quadro(Vector3(c.x + 0.127, c.y - 0.127, z), Vector3(c.x - 0.127, c.y - 0.127, z), Vector3(c.x - 0.127, c.y + 0.127, z),
		Vector3(c.x + 0.127, c.y + 0.127, z), F.QUADRANTE, Color(0.97, 0.95, 0.9))
	# la cassettina del pendolo: fianchi, fondo e schienale
	for sg: float in [-1.0, 1.0]:
		o.scatola(Vector3(c.x + sg * 0.082, c.y - 0.31, c.z - 0.032), Vector3(0.018, 0.34, 0.062), F.LEGNO, C.LEGNO_SCURO)
	o.scatola(Vector3(c.x, c.y - 0.485, c.z - 0.033), Vector3(0.2, 0.025, 0.066), F.LEGNO, C.LEGNO_SCURO)
	o.scatola(Vector3(c.x, c.y - 0.31, c.z - 0.006), Vector3(0.15, 0.34, 0.01), F.LEGNO, C.LEGNO_CHIARO.darkened(0.25))
	o.tornio(C.profilo([[0, -0.03], [0.045, -0.005], [0.02, 0.0], [0, 0.0]]), Transform3D(Basis.from_scale(Vector3(1, 1, 0.7)), Vector3(c.x, c.y - 0.5, c.z - 0.033)), F.LEGNO, C.LEGNO_SCURO, 10)
	o.palla(Vector3(c.x, c.y + 0.19, c.z - 0.03), Vector3(0.022, 0.028, 0.022), F.LEGNO, C.LEGNO_SCURO, 8, 5)


## La lampada a petrolio: piede e collare d'ottone, serbatoio di maiolica (il vetro lo mette dettagli.gd)
static func _lampada(o: F, l: F, dove: Vector3) -> void:
	var t := Transform3D(Basis.IDENTITY, dove)
	l.tornio(C.profilo([[0, 0], [0.062, 0], [0.065, 0.008], [0.028, 0.02], [0.018, 0.045]]), t, F.LISCIO, OTTONE, 16)
	l.tornio(C.profilo([[0.018, 0.045], [0.052, 0.062], [0.058, 0.09], [0.046, 0.115], [0.022, 0.126]]), t, F.MAIOLICA, Color(0.96, 0.94, 0.88), 18, 2.0)
	l.tornio(C.profilo([[0.022, 0.126], [0.034, 0.136], [0.032, 0.15], [0.024, 0.156], [0, 0.156]]), t, F.LISCIO, OTTONE, 16)
	o.tubo(PackedVector3Array([dove + Vector3(0.03, 0.143, 0), dove + Vector3(0.055, 0.143, 0)]), PackedFloat32Array([0.003, 0.008]), F.LISCIO, OTTONE, 6)


static func _cesto_pomodori(o: F, l: F, dove: Vector3) -> void:
	o.appoggia(0.0, 0.1)
	C.cesto(o, dove, 0.16, 0.21, 0.07)
	o.appoggia(-1000.0)
	var posti: Array[Vector3] = [Vector3(0, 0.107, 0)]
	for k in 6:
		posti.append(Vector3(cos(TAU * k / 6.0 + 0.2) * 0.08, 0.108 + 0.006 * (k % 2), sin(TAU * k / 6.0 + 0.2) * 0.08))
	for k in 4:
		posti.append(Vector3(cos(TAU * k / 4.0) * 0.042, 0.17, sin(TAU * k / 4.0) * 0.042))
	posti.append(Vector3(0.006, 0.222, -0.004))
	var k := 0
	for p in posti:
		C.pomodoro(o, l, dove + p, 0.04 - 0.002 * (k % 3), Color(0.77, 0.1, 0.04).lerp(Color(0.88, 0.3, 0.06), 0.14 * (k % 4)), 9, 5)
		k += 1


## Il basilico nel vaso di coccio dell'angolo (il vaso del modello era vuoto)
static func _pianta(o: F, terra: Vector3) -> void:
	o.disco(Transform3D(Basis.IDENTITY, terra), 0.11, F.CORTECCIA, Color(0.28, 0.19, 0.12), 14)
	var caso := RandomNumberGenerator.new()
	caso.seed = 9
	for k in 11:
		var an := k * 2.4
		var r := 0.012 + 0.008 * (k % 5)
		var piede := terra + Vector3(cos(an) * r, 0.0, sin(an) * r)
		var cima := piede + Vector3(cos(an) * caso.randf_range(0.01, 0.07), caso.randf_range(0.13, 0.27), sin(an) * caso.randf_range(0.01, 0.07))
		o.tubo(PackedVector3Array([piede, piede.lerp(cima, 0.5), cima]), PackedFloat32Array([0.004, 0.003, 0.002]), F.PAGLIA, Color(0.34, 0.45, 0.18), 4)
		for m in 9:
			var p := piede.lerp(cima, 0.3 + 0.7 * m / 8.0)
			var g := m * 2.1 + k
			var d := Vector3(cos(g), 0.25 + 0.3 * caso.randf(), sin(g)).normalized()
			var lf := 0.04 + caso.randf() * 0.022
			o.foglia(p, d, d.cross(Vector3.UP), lf, lf * 0.34, Color(0.27, 0.5, 0.17).lerp(Color(0.5, 0.68, 0.24), caso.randf()))


## Il tegame di coccio della zuppa di pesce (il ripieno è quello del modello): invetriato dentro, due orecchie
static func _tegame(o: F, l: F, dove: Vector3) -> void:
	var t := Transform3D(Basis.IDENTITY, dove)
	var coccio := Color(0.56, 0.27, 0.13)
	var smalto := Color(0.6, 0.3, 0.11)
	o.tornio(C.profilo([[0, 0], [0.098, 0], [0.126, 0.012], [0.138, 0.036]]), t, F.COTTO, coccio, 24)
	l.tornio(C.profilo([[0.138, 0.036], [0.143, 0.047], [0.134, 0.053], [0.122, 0.048]]), t, F.LISCIO, smalto.lightened(0.16), 24)
	l.tornio(C.profilo([[0.122, 0.048], [0.112, 0.02], [0.094, 0.004], [0, 0.003]]), t, F.LISCIO, smalto, 24)
	l.disco(C.a(dove.x, dove.y + 0.0045, dove.z), 0.095, F.LISCIO, Color(0.9, 0.55, 0.14), 24)
	for sg: float in [-1.0, 1.0]:
		var p := PackedVector3Array()
		for k in 7:
			var a := -PI / 2.0 + PI * k / 6.0
			p.append(dove + Vector3(sg * (0.133 + 0.034 * cos(a)), 0.04, sin(a) * 0.045))
		l.tubo(p, PackedFloat32Array([0.0095]), F.LISCIO, smalto.lightened(0.1), 8)
	# due fette di pane abbrustolito sull'orlo
	for an: float in [2.3, 2.9]:
		var giro := Basis(Vector3.UP, -an) * Basis(Vector3.FORWARD, 0.28)
		var posto := dove + Vector3(cos(an) * 0.116, 0.056, sin(an) * 0.116)
		o.scatola(posto, Vector3(0.05, 0.011, 0.07), F.COTTO, Color(0.66, 0.4, 0.16), giro)
		o.scatola(posto + giro.y * 0.0065, Vector3(0.038, 0.004, 0.058), F.JUTA, Color(0.98, 0.84, 0.54), giro)


## La cartina appesa stava come un cartoncino per aria: ora ha la sua cornice e posa sul ripiano
static func _cornice_mappa(o: F, dove: Vector3) -> void:
	var mezzo_z := 0.082
	var mezzo_y := 0.111
	for listello: Array in [[Vector3(0, mezzo_y, 0), Vector3(0.022, 0.014, 2.0 * mezzo_z + 0.014)], [Vector3(0, -mezzo_y, 0), Vector3(0.022, 0.014, 2.0 * mezzo_z + 0.014)],
			[Vector3(0, 0, mezzo_z), Vector3(0.022, 2.0 * mezzo_y, 0.014)], [Vector3(0, 0, -mezzo_z), Vector3(0.022, 2.0 * mezzo_y, 0.014)]]:
		o.scatola(dove + (listello[0] as Vector3), listello[1], F.LEGNO, C.LEGNO_CHIARO.darkened(0.2))
	o.scatola(dove + Vector3(0.009, 0, 0), Vector3(0.006, 2.0 * mezzo_y, 2.0 * mezzo_z), F.JUTA, Color(0.62, 0.52, 0.36))
