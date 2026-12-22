extends RefCounted
## Il banco del falegname: raccoglie scatole, solidi di rotazione, tubi e sassolini in una sola maglia colorata nei
## vertici, così decine di oggetti dell'aia costano una chiamata di disegno. In UV2.x sta la materia (vedi arredo.gdshader).
## I colori si scrivono come si vedono (sRGB); le facce hanno il verso di Godot (orario viste da fuori).

## materie: ognuna ha la sua grana e la sua lucidità nello shader
enum { COCCIO, LEGNO, FERRO, PAGLIA, PIETRA, VERDURA, STOFFA, CORDA }

var punti := PackedVector3Array()
var normali := PackedVector3Array()
var colori := PackedColorArray()
var dati := PackedVector2Array()  ## x = materia, y = numero a caso del pezzo
var indici := PackedInt32Array()

var caso := 0.0  ## il numero del pezzo in corso: lo cambia `nuovo()`
var _n := 0


## Comincia un pezzo nuovo: i pezzi vicini della stessa materia non hanno tutti lo stesso tono
## Quanto sono fitte le forme: in qualità leggera meno spicchi e meno pezzetti (1 = tutto)
var grana := 1.0


func nuovo() -> void:
	_n += 1
	caso = fposmod(_n * 0.618034, 1.0)


func triangoli() -> int:
	return indici.size() / 3


func _v(p: Vector3, n: Vector3, c: Color, materia: int) -> int:
	punti.append(p)
	normali.append(n)
	colori.append(c)
	dati.append(Vector2(materia, caso))
	return punti.size() - 1


## Quattro angoli in senso orario visti da fuori: basso sinistra, alto sinistra, alto destra, basso destra
func quadro(a: Vector3, b: Vector3, c: Vector3, d: Vector3, colore: Color, materia: int) -> void:
	var n := (c - a).cross(b - a).normalized()
	var i := _v(a, n, colore, materia)
	_v(b, n, colore, materia)
	_v(c, n, colore, materia)
	_v(d, n, colore, materia)
	indici.append_array([i, i + 1, i + 2, i, i + 2, i + 3])


func triangolo(a: Vector3, b: Vector3, c: Vector3, colore: Color, materia: int) -> void:
	var n := (c - a).cross(b - a).normalized()
	var i := _v(a, n, colore, materia)
	_v(b, n, colore, materia)
	_v(c, n, colore, materia)
	indici.append_array([i, i + 1, i + 2])


## Una scatola di lati «lati» centrata in t.origin. «smusso» stringe un filo la faccia di sopra (legno e pietra non sono mai squadrati)
func scatola(t: Transform3D, lati: Vector3, colore: Color, materia: int, smusso := 0.0, sotto := false) -> void:
	var h := lati * 0.5
	var s := Vector3(h.x - smusso, h.y, h.z - smusso)
	var b0 := t * Vector3(-h.x, -h.y, -h.z)
	var b1 := t * Vector3(h.x, -h.y, -h.z)
	var b2 := t * Vector3(h.x, -h.y, h.z)
	var b3 := t * Vector3(-h.x, -h.y, h.z)
	var a0 := t * Vector3(-s.x, h.y, -s.z)
	var a1 := t * Vector3(s.x, h.y, -s.z)
	var a2 := t * Vector3(s.x, h.y, s.z)
	var a3 := t * Vector3(-s.x, h.y, s.z)
	quadro(b3, a3, a2, b2, colore, materia)  # +z
	quadro(b1, a1, a0, b0, colore, materia)  # -z
	quadro(b2, a2, a1, b1, colore, materia)  # +x
	quadro(b0, a0, a3, b3, colore, materia)  # -x
	quadro(a3, a0, a1, a2, colore, materia)  # sopra
	if sotto:
		quadro(b0, b3, b2, b1, colore.darkened(0.3), materia)


## Un solido di rotazione attorno all'asse y di «t»: profilo di punti (raggio, altezza) dal basso in alto.
## «tinte» vuoto = un colore solo; altrimenti un colore per punto del profilo (cerchi di ferro, smalto, intreccio).
func tornio(t: Transform3D, profilo: PackedVector2Array, lati: int, colore: Color, materia: int, tinte := PackedColorArray(), giro := 0.0) -> void:
	var quanti := profilo.size()
	if grana < 1.0:
		lati = maxi(6, roundi(lati * grana))
	var nn := PackedVector2Array()
	for i in quanti:
		var d := Vector2.ZERO
		if i > 0:
			d += (profilo[i] - profilo[i - 1]).normalized()
		if i < quanti - 1:
			d += (profilo[i + 1] - profilo[i]).normalized()
		d = d.normalized()
		nn.append(Vector2(d.y, -d.x))  # (fuori, su)
	for i in quanti - 1:
		var c0 := colore if tinte.is_empty() else tinte[i]
		var c1 := colore if tinte.is_empty() else tinte[i + 1]
		var spigolo := profilo[i].distance_to(profilo[i + 1])
		for j in lati:
			var a0 := TAU * j / lati + giro
			var a1 := TAU * (j + 1) / lati + giro
			var k := punti.size()
			for q: Array in [[i, a1, c0], [i + 1, a1, c1], [i + 1, a0, c1], [i, a0, c0]]:
				var p: Vector2 = profilo[q[0]]
				var n: Vector2 = nn[q[0]]
				var dir := Vector3(cos(q[1]), 0, sin(q[1]))
				# dove il profilo fa uno spigolo netto la normale media ingannerebbe: si usa quella del tratto
				var tratto := (profilo[i + 1] - profilo[i]).normalized()
				var nt := Vector2(tratto.y, -tratto.x)
				if n.dot(nt) < 0.7 and spigolo > 0.0:
					n = nt
				_v(t * (dir * p.x + Vector3(0, p.y, 0)), (t.basis * (dir * n.x + Vector3(0, n.y, 0))).normalized(), q[2], materia)
			if profilo[i].x > 0.0001:
				indici.append_array([k, k + 1, k + 2, k, k + 2, k + 3])
			else:
				indici.append_array([k, k + 1, k + 2])


## Un bastone o un tronco da «da» ad «a», con i tappi (quelli di un tronco sono più chiari: il taglio)
func bastone(da: Vector3, a: Vector3, r0: float, r1: float, lati: int, colore: Color, materia: int, tappo := Color(0, 0, 0, 0)) -> void:
	if grana < 1.0:
		lati = maxi(4, lati - 2)
	var asse := a - da
	var su := asse.normalized()
	var fianco := su.cross(Vector3.UP if absf(su.y) < 0.95 else Vector3.RIGHT).normalized()
	var davanti := fianco.cross(su)
	var giro := Basis(fianco, su, davanti)
	for j in lati:
		var a0 := TAU * j / lati
		var a1 := TAU * (j + 1) / lati
		var d0 := giro * Vector3(cos(a0), 0, sin(a0))
		var d1 := giro * Vector3(cos(a1), 0, sin(a1))
		var k := punti.size()
		_v(da + d1 * r0, d1, colore, materia)
		_v(a + d1 * r1, d1, colore, materia)
		_v(a + d0 * r1, d0, colore, materia)
		_v(da + d0 * r0, d0, colore, materia)
		indici.append_array([k, k + 1, k + 2, k, k + 2, k + 3])
	var fondo := colore.darkened(0.2) if tappo.a == 0.0 else tappo
	for j in range(1, lati - 1):
		var p0 := giro * Vector3(1, 0, 0)
		var p1 := giro * Vector3(cos(TAU * j / lati), 0, sin(TAU * j / lati))
		var p2 := giro * Vector3(cos(TAU * (j + 1) / lati), 0, sin(TAU * (j + 1) / lati))
		triangolo(a + p0 * r1, a + p1 * r1, a + p2 * r1, fondo, materia)
		triangolo(da + p0 * r0, da + p2 * r0, da + p1 * r0, fondo, materia)


## Una corda o un manico: bastoni uno dopo l'altro
func corda(via: PackedVector3Array, r: float, colore: Color, materia: int, lati := 4) -> void:
	for i in via.size() - 1:
		bastone(via[i], via[i + 1], r, r, lati, colore, materia)


## Un sassolino a otto facce: pomodorini, olive, arance, spicchi d'aglio (normali tonde, così non si vedono gli spigoli)
func pallina(centro: Vector3, r: float, colore: Color, materia: int, schiaccia := 1.0) -> void:
	var dirs := [Vector3.UP, Vector3.DOWN, Vector3.RIGHT, Vector3.BACK, Vector3.LEFT, Vector3.FORWARD]
	var k := punti.size()
	for d: Vector3 in dirs:
		_v(centro + d * r * Vector3(1, schiaccia, 1), d, colore, materia)
	for j in 4:
		var a := k + 2 + j
		var b := k + 2 + (j + 1) % 4
		indici.append_array([k, a, b, k + 1, b, a])


## La maglia finita, con le tangenti che non servono lasciate fuori
func mesh(materiale: Material) -> ArrayMesh:
	var a: Array = []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = punti
	a[Mesh.ARRAY_NORMAL] = normali
	a[Mesh.ARRAY_COLOR] = colori
	a[Mesh.ARRAY_TEX_UV2] = dati
	a[Mesh.ARRAY_INDEX] = indici
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	m.surface_set_material(0, materiale)
	return m
