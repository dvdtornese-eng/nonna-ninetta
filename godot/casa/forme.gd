class_name FormeCasa
extends RefCounted
## Costruisce a mano le maglie dei dettagli di casa (vasi, erbe, cesti, legna…): torni, scatole, tubi e foglie,
## con il colore nei vertici e la materia presa da una casella dell'atlante (materiali/interni/dettagli.webp).
## Tutto ciò che finisce qui dentro è un disegno solo. Misure in metri, coordinate locali della casa.

## le caselle dell'atlante (vedi casa/strumenti/dettagli_tex.py)
const LEGNO := 0
const PAGLIA := 1
const VIMINI := 2
const JUTA := 3
const COTTO := 4
const CORTECCIA := 5
const ANELLI := 6
const TAPPETO := 7
const ZERBINO := 8
const PAESAGGIO := 9
const QUADRANTE := 10
const NATURA := 11
const MAIOLICA := 12
const LISCIO := 13
const FOGLIA := 14
const AGLIO := 15
const LATO := 4  ## caselle per lato dell'atlante

var vertici := PackedVector3Array()
var normali := PackedVector3Array()
var uv := PackedVector2Array()
var colori := PackedColorArray()
var indici := PackedInt32Array()
## sotto `terra + alta` il colore scurisce fino al 72%: il contatto col pavimento o col ripiano
var terra := -1000.0
var alta := 0.12


static func in_casella(casella: int, p: Vector2) -> Vector2:
	@warning_ignore("integer_division")
	var riga := casella / LATO
	return (Vector2(casella % LATO, riga) + Vector2(0.015, 0.015) + p.clamp(Vector2.ZERO, Vector2.ONE) * 0.97) / float(LATO)


func triangoli() -> int:
	@warning_ignore("integer_division")
	return indici.size() / 3


## Da qui in poi gli oggetti poggiano a quota `y` (per l'ombra di contatto); -1000 la toglie
func appoggia(y: float, h: float = 0.12) -> void:
	terra = y
	alta = h


func _punto(p: Vector3, n: Vector3, q: Vector2, colore: Color) -> int:
	var k := 1.0 if terra < -999.0 else lerpf(0.72, 1.0, smoothstep(0.0, alta, p.y - terra))
	vertici.append(p)
	normali.append(n)
	uv.append(q)
	colori.append((colore * Color(k, k, k)).srgb_to_linear())
	return vertici.size() - 1


## Un triangolo visto in senso antiorario da fuori (in Godot la faccia davanti è quella oraria: si gira qui)
func _tri(a: int, b: int, c: int) -> void:
	indici.append(a)
	indici.append(c)
	indici.append(b)


## a, b, c, d in senso antiorario visti da davanti (basso-sinistra, basso-destra, alto-destra, alto-sinistra)
func quadro(a: Vector3, b: Vector3, c: Vector3, d: Vector3, casella: int, colore: Color, zona := Rect2(0, 0, 1, 1)) -> void:
	var n := (b - a).cross(d - a).normalized()
	var i := vertici.size()
	_punto(a, n, in_casella(casella, Vector2(zona.position.x, zona.end.y)), colore)
	_punto(b, n, in_casella(casella, zona.end), colore)
	_punto(c, n, in_casella(casella, Vector2(zona.end.x, zona.position.y)), colore)
	_punto(d, n, in_casella(casella, zona.position), colore)
	_tri(i, i + 1, i + 2)
	_tri(i, i + 2, i + 3)


## Solido di rotazione intorno a +y. `profilo`: punti (raggio, altezza) dal centro in basso al centro in alto.
## Gli spigoli oltre i 50° restano netti, il resto è liscio. `raggi` schiaccia (x, z) senza cambiare il profilo.
func tornio(profilo: PackedVector2Array, t: Transform3D, casella: int, colore: Color, lati := 16, giri := 1.0) -> void:
	var lunghezza := 0.0
	var segni: Array[Vector2] = []  # normali dei tratti nel piano (raggio, altezza)
	for k in profilo.size() - 1:
		var d := profilo[k + 1] - profilo[k]
		lunghezza += d.length()
		segni.append(Vector2(d.y, -d.x).normalized())
	var gira := t.basis.inverse().transposed()
	var fatta := 0.0
	for k in profilo.size() - 1:
		var p0 := profilo[k]
		var p1 := profilo[k + 1]
		var n0 := segni[k]
		var n1 := segni[k]
		if k > 0 and segni[k - 1].dot(segni[k]) > 0.64:
			n0 = (segni[k - 1] + segni[k]).normalized()
		if k < segni.size() - 1 and segni[k + 1].dot(segni[k]) > 0.64:
			n1 = (segni[k + 1] + segni[k]).normalized()
		var v0 := 1.0 - fatta / maxf(lunghezza, 0.001)
		fatta += (p1 - p0).length()
		var v1 := 1.0 - fatta / maxf(lunghezza, 0.001)
		var base := vertici.size()
		for j in lati + 1:
			var a := TAU * j / lati
			var dir := Vector3(cos(a), 0.0, sin(a))
			var q := giri * j / lati
			# più giri di tessitura: a specchio, così non c'è cucitura
			q = pingpong(q, 1.0)
			_punto(t * (dir * p0.x + Vector3(0, p0.y, 0)), (gira * (dir * n0.x + Vector3(0, n0.y, 0))).normalized(),
				in_casella(casella, Vector2(q, v0)), colore)
			_punto(t * (dir * p1.x + Vector3(0, p1.y, 0)), (gira * (dir * n1.x + Vector3(0, n1.y, 0))).normalized(),
				in_casella(casella, Vector2(q, v1)), colore)
		for j in lati:
			var b := base + j * 2
			if p0.x > 0.0001:
				_tri(b + 2, b, b + 3)
			if p1.x > 0.0001:
				_tri(b, b + 1, b + 3)


## Solido di rivoluzione libero intorno a +y: quote `ys`, angoli crescenti (radianti), raggio e colore dati da due
## funzioni (quota, angolo). Le normali si ricavano dalla griglia: serve per doghe, coste, croste e forme storte.
## `dentro`: la faccia guarda l'asse (l'interno di un bordo).
func rivoluzione(t: Transform3D, ys: PackedFloat32Array, angoli: PackedFloat32Array, raggio: Callable, colore: Callable, casella: int,
		dentro := false) -> void:
	var righe := ys.size()
	var col := angoli.size()
	var p := PackedVector3Array()
	for y in ys:
		for a in angoli:
			# il raggio, oppure (raggio, quota) quando l'orlo di una fascia non è in piano (lo smalto che cola)
			var q: Variant = raggio.call(y, a)
			var v: Vector2 = q if q is Vector2 else Vector2(q, y)
			p.append(Vector3(cos(a) * v.x, v.y, sin(a) * v.x))
	var gira := t.basis.inverse().transposed()
	var base := vertici.size()
	for j in righe:
		for k in col:
			var du := p[j * col + mini(k + 1, col - 1)] - p[j * col + maxi(k - 1, 0)]
			var dv := p[mini(j + 1, righe - 1) * col + k] - p[maxi(j - 1, 0) * col + k]
			var n := dv.cross(du)
			if n.length_squared() < 1e-12:  # al polo
				n = Vector3(0, -1 if j == 0 else 1, 0)
			if dentro:
				n = -n
			var q := Vector2(pingpong(2.0 * k / maxi(col - 1, 1), 1.0), 1.0 - float(j) / maxi(righe - 1, 1))
			_punto(t * p[j * col + k], (gira * n).normalized(), in_casella(casella, q), colore.call(ys[j], angoli[k]))
	for j in righe - 1:
		for k in col - 1:
			var a := base + j * col + k
			var b := a + col
			if dentro:
				_tri(a, a + 1, b + 1)
				_tri(a, b + 1, b)
			else:
				_tri(a + 1, a, b)
				_tri(a + 1, b, b + 1)


## Il valore in `x` della spezzata di `punti` (x crescenti): per dare a `rivoluzione` un profilo
static func curva(x: float, punti: PackedVector2Array) -> float:
	for k in range(1, punti.size()):
		if x <= punti[k].x:
			var a := punti[k - 1]
			var b := punti[k]
			return lerpf(a.y, b.y, clampf((x - a.x) / maxf(b.x - a.x, 1e-6), 0.0, 1.0))
	return punti[punti.size() - 1].y


## `n` angoli equidistanti da `da` ad `a` compresi
static func angoli(n: int, da := 0.0, a := TAU) -> PackedFloat32Array:
	var r := PackedFloat32Array()
	for k in n:
		r.append(lerpf(da, a, float(k) / (n - 1)))
	return r


## Una palla (o un ellissoide) di raggi dati
func palla(centro: Vector3, raggi: Vector3, casella: int, colore: Color, lati := 8, fasce := 5, giro := Basis.IDENTITY) -> void:
	var profilo := PackedVector2Array()
	for k in fasce + 1:
		var a := -PI / 2.0 + PI * k / fasce
		profilo.append(Vector2(maxf(0.0, cos(a)), sin(a)))
	tornio(profilo, Transform3D(giro * Basis.from_scale(raggi), centro), casella, colore, lati)


func scatola(centro: Vector3, misura: Vector3, casella: int, colore: Color, giro := Basis.IDENTITY) -> void:
	var h := misura / 2.0
	var p := func(x: float, y: float, z: float) -> Vector3: return centro + giro * (Vector3(x, y, z) * h)
	quadro(p.call(-1, -1, 1), p.call(1, -1, 1), p.call(1, 1, 1), p.call(-1, 1, 1), casella, colore)
	quadro(p.call(1, -1, -1), p.call(-1, -1, -1), p.call(-1, 1, -1), p.call(1, 1, -1), casella, colore)
	quadro(p.call(1, -1, 1), p.call(1, -1, -1), p.call(1, 1, -1), p.call(1, 1, 1), casella, colore)
	quadro(p.call(-1, -1, -1), p.call(-1, -1, 1), p.call(-1, 1, 1), p.call(-1, 1, -1), casella, colore)
	quadro(p.call(-1, 1, 1), p.call(1, 1, 1), p.call(1, 1, -1), p.call(-1, 1, -1), casella, colore)
	quadro(p.call(-1, -1, -1), p.call(1, -1, -1), p.call(1, -1, 1), p.call(-1, -1, 1), casella, colore)


## Un'asse o un concio con tutti gli spigoli smussati, lungo y di `giro`: `misura` = (larghezza, lunghezza, spessore).
## `tinta(q: Vector3, faccia: int) -> Color` riceve il punto in -1..1 (x, y, z) e la faccia dell'ottagono (0 = davanti +z,
## 1, 3, 5, 7 gli smussi). `tagli`: quanti tratti in lunghezza, per le sfumature dell'usura. `dietro` falso: senza la
## faccia di dietro e i suoi smussi, per i pezzi appoggiati a qualcosa.
func smussata(centro: Vector3, misura: Vector3, casella: int, tinta: Callable, giro := Basis.IDENTITY, smusso := 0.008, tagli := 1,
		dietro := true) -> void:
	var h := misura / 2.0
	var c := minf(smusso, minf(h.x, minf(h.y, h.z)) * 0.8)
	var specchio := giro.determinant() < 0.0  # terna rovesciata: si gira il verso dei triangoli
	var sez: Array[Vector2] = [Vector2(-h.x + c, h.z), Vector2(h.x - c, h.z), Vector2(h.x, h.z - c), Vector2(h.x, -h.z + c),
		Vector2(h.x - c, -h.z), Vector2(-h.x + c, -h.z), Vector2(-h.x, -h.z + c), Vector2(-h.x, h.z - c)]
	var righe: Array[Vector2] = [Vector2(-h.y, c)]  # quota e rientro
	for k in tagli + 1:
		righe.append(Vector2(lerpf(-h.y + c, h.y - c, float(k) / tagli), 0.0))
	righe.append(Vector2(h.y, c))
	var punto := func(k: int, riga: Vector2) -> Vector3:
		var p: Vector2 = sez[k]
		return Vector3(p.x - signf(p.x) * riga.y, riga.x, p.y - signf(p.y) * riga.y)
	for k in 8:
		if not dietro and k >= 3 and k <= 5:
			continue
		var k1 := (k + 1) % 8
		var lato: Vector2 = sez[k1] - sez[k]
		var fuori := Vector3(-lato.y, 0.0, lato.x).normalized()
		for j in righe.size() - 1:
			var v: Array[Vector3] = [punto.call(k, righe[j]), punto.call(k1, righe[j]), punto.call(k1, righe[j + 1]), punto.call(k, righe[j + 1])]
			var n := (v[2] - v[0]).cross(v[3] - v[1]).normalized()
			if n.dot(fuori) < 0.0:
				n = -n
			var i := vertici.size()
			for m in 4:
				var q: Vector3 = v[m] / h
				var uv_ := Vector2(1.0 if m == 1 or m == 2 else 0.0, 0.5 - q.y * 0.5)
				_punto(centro + giro * v[m], (giro * n).normalized(), in_casella(casella, uv_), tinta.call(q, k))
			_tri(i, i + 2 if specchio else i + 1, i + 1 if specchio else i + 2)
			_tri(i, i + 3 if specchio else i + 2, i + 2 if specchio else i + 3)
	for sg: float in [-1.0, 1.0]:
		var riga: Vector2 = righe[0] if sg < 0.0 else righe[righe.size() - 1]
		var n := (giro * Vector3(0, sg, 0)).normalized()
		var base := vertici.size()
		for k in 8:
			var v: Vector3 = punto.call(k, riga)
			_punto(centro + giro * v, n, in_casella(casella, Vector2(0.5 + v.x / h.x * 0.5, 0.5 + v.z / h.z * 0.5)), tinta.call(v / h, k))
		for k in range(1, 7):
			if (sg > 0.0) != specchio:
				_tri(base, base + k, base + k + 1)
			else:
				_tri(base, base + k + 1, base + k)


## Una lastrina convessa (ferro battuto, toppe di colore, disegni): contorno in (u, v) sul piano `t` (x, y del piano,
## z la normale), alta `spessa` sopra il piano
func lastra(t: Transform3D, contorno: PackedVector2Array, spessa: float, casella: int, colore: Color) -> void:
	var n := t.basis.z.normalized()
	var specchio := t.basis.determinant() < 0.0
	var centro := Vector2.ZERO
	for p in contorno:
		centro += p / contorno.size()
	var area := 0.0
	for k in contorno.size():
		area += contorno[k].cross(contorno[(k + 1) % contorno.size()])
	if area < 0.0:
		contorno = contorno.duplicate()
		contorno.reverse()
	var i := vertici.size()
	_punto(t * Vector3(centro.x, centro.y, spessa), n, in_casella(casella, Vector2(0.5, 0.5)), colore)
	for p in contorno:
		_punto(t * Vector3(p.x, p.y, spessa), n, in_casella(casella, Vector2(0.5, 0.5) + (p - centro) * 4.0), colore)
	for k in contorno.size():
		var a := i + 1 + k
		var b := i + 1 + (k + 1) % contorno.size()
		_tri(i, b if specchio else a, a if specchio else b)
	if spessa > 0.002:
		for k in contorno.size():
			var a := contorno[(k + 1) % contorno.size() if specchio else k]
			var b := contorno[k if specchio else (k + 1) % contorno.size()]
			quadro(t * Vector3(a.x, a.y, 0.0), t * Vector3(b.x, b.y, 0.0), t * Vector3(b.x, b.y, spessa), t * Vector3(a.x, a.y, spessa),
				casella, colore.darkened(0.25))


## Un telo (o una superficie libera) liscio: `punto(u, v)` e `colore(u, v)` con u, v in 0..1; la faccia guarda `fronte`
func telo(nu: int, nv: int, punto: Callable, colore: Callable, casella: int, fronte: Vector3) -> void:
	var base := vertici.size()
	var p := PackedVector3Array()
	for j in nv + 1:
		for i in nu + 1:
			p.append(punto.call(float(i) / nu, float(j) / nv))
	var col := nu + 1
	var diritto := true
	for j in nv + 1:
		for i in nu + 1:
			var du := p[j * col + mini(i + 1, nu)] - p[j * col + maxi(i - 1, 0)]
			var dv := p[mini(j + 1, nv) * col + i] - p[maxi(j - 1, 0) * col + i]
			var n := du.cross(dv).normalized()
			if i == 0 and j == 0:
				diritto = n.dot(fronte) >= 0.0
			if not diritto:
				n = -n
			_punto(p[j * col + i], n, in_casella(casella, Vector2(float(i) / nu, 1.0 - float(j) / nv)), colore.call(float(i) / nu, float(j) / nv))
	for j in nv:
		for i in nu:
			var a := base + j * col + i
			var b := a + col
			if diritto:
				_tri(a, a + 1, b + 1)
				_tri(a, b + 1, b)
			else:
				_tri(a, b + 1, a + 1)
				_tri(a, b, b + 1)


## Un triangolo libero (punti, uv nella casella e colori dati), che guarda `n`
func spicchio(p: Array, q: Array, n: Vector3, casella: int, c: Array) -> void:
	var i := vertici.size()
	for k in 3:
		_punto(p[k], n.normalized(), in_casella(casella, q[k]), c[k])
	if ((p[1] - p[0]) as Vector3).cross(p[2] - p[0]).dot(n) >= 0.0:
		_tri(i, i + 1, i + 2)
	else:
		_tri(i, i + 2, i + 1)


## Un tubo lungo i `punti` (manici, corde, gambi), con raggio per punto e le punte chiuse a cono piatto
func tubo(punti: PackedVector3Array, raggi: PackedFloat32Array, casella: int, colore: Color, lati := 6) -> void:
	var n := punti.size()
	var lungo := 0.0
	var passi := PackedFloat32Array([0.0])
	for k in range(1, n):
		lungo += punti[k].distance_to(punti[k - 1])
		passi.append(lungo)
	var su := Vector3.ZERO
	var base := vertici.size()
	for k in n:
		var avanti := (punti[mini(k + 1, n - 1)] - punti[maxi(k - 1, 0)]).normalized()
		if su == Vector3.ZERO:
			su = Vector3.RIGHT if absf(avanti.x) < 0.9 else Vector3.BACK
		su = (su - avanti * su.dot(avanti)).normalized()
		var lato := avanti.cross(su)
		var r := raggi[mini(k, raggi.size() - 1)]
		for j in lati + 1:
			var a := TAU * j / lati
			var d := su * cos(a) + lato * sin(a)
			_punto(punti[k] + d * r, d, in_casella(casella, Vector2(pingpong(2.0 * j / lati, 1.0), passi[k] / maxf(lungo, 0.001))), colore)
	for k in n - 1:
		for j in lati:
			var a := base + k * (lati + 1) + j
			var b := a + lati + 1
			_tri(a, a + 1, b + 1)
			_tri(a, b + 1, b)
	for capo: int in [0, n - 1]:
		var verso := (punti[0] - punti[1]).normalized() if capo == 0 else (punti[n - 1] - punti[n - 2]).normalized()
		var r := raggi[mini(capo, raggi.size() - 1)]
		if r < 0.002:
			continue
		var c := _punto(punti[capo], verso, in_casella(casella, Vector2(0.5, 0.5)), colore)
		for j in lati:
			var a := base + capo * (lati + 1) + j
			var i0 := _punto(vertici[a], verso, in_casella(casella, Vector2(0.2, 0.2)), colore)
			var i1 := _punto(vertici[a + 1], verso, in_casella(casella, Vector2(0.8, 0.8)), colore)
			if capo == 0:
				_tri(c, i1, i0)
			else:
				_tri(c, i0, i1)


## Un disco (cerchio pieno) piatto che guarda secondo `t.basis.y`, con la casella intera sopra
func disco(t: Transform3D, raggio: float, casella: int, colore: Color, lati := 16) -> void:
	var n := t.basis.y.normalized()
	var c := _punto(t.origin, n, in_casella(casella, Vector2(0.5, 0.5)), colore)
	var primo := vertici.size()
	for j in lati + 1:
		var a := TAU * j / lati
		_punto(t * Vector3(cos(a) * raggio, 0.0, sin(a) * raggio), n, in_casella(casella, Vector2(0.5 + cos(a) * 0.5, 0.5 + sin(a) * 0.5)), colore)
	for j in lati:
		_tri(c, primo + j + 1, primo + j)


## Una foglia: a mandorla, piegata lungo la nervatura (materiale a due facce)
func foglia(base: Vector3, asse: Vector3, lato: Vector3, lunga: float, larga: float, colore: Color) -> void:
	var a := asse.normalized()
	var l := (lato - a * lato.dot(a)).normalized()
	var su := l.cross(a)
	var punta := base + a * lunga
	var mezzo := base + a * lunga * 0.45
	var s := mezzo - l * larga + su * larga * 0.35
	var d := mezzo + l * larga + su * larga * 0.35
	var n := su.normalized()
	var i := vertici.size()
	_punto(base, n, in_casella(FOGLIA, Vector2(0.5, 1.0)), colore)
	_punto(d, (n - l * 0.4).normalized(), in_casella(FOGLIA, Vector2(1.0, 0.5)), colore)
	_punto(punta, n, in_casella(FOGLIA, Vector2(0.5, 0.0)), colore)
	_punto(s, (n + l * 0.4).normalized(), in_casella(FOGLIA, Vector2(0.0, 0.5)), colore)
	_punto(mezzo, n, in_casella(FOGLIA, Vector2(0.5, 0.5)), colore)
	_tri(i, i + 1, i + 4)
	_tri(i + 4, i + 1, i + 2)
	_tri(i + 4, i + 2, i + 3)
	_tri(i, i + 4, i + 3)


func maglia() -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = vertici
	a[Mesh.ARRAY_NORMAL] = normali
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_COLOR] = colori
	a[Mesh.ARRAY_INDEX] = indici
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m
