class_name RifattiCasa
extends RefCounted
## Gli oggetti rifatti al posto di quelli che la riduzione aveva rovinato, con un materiale loro (li monta modello.gd):
## la botte coricata della cantina con gli agrumi, il rame appeso in cucina, i pomodori della ciotola.

const F := preload("res://casa/forme.gd")
const C := preload("res://casa/cose.gd")

## la botte coricata: il punto a terra sotto il centro, verso dove guarda la testata, lunghezza e raggi
const BOTTE := Vector3(-7.6, 0.0, -1.9)
const BOTTE_VERSO := Vector3(0.62, 0.0, 0.785)
const BOTTE_LUNGA := 1.18
const BOTTE_PANCIA := 0.54
const BOTTE_TESTA := 0.44
const BOTTE_ASSE := 0.78  ## altezza dell'asse da terra
const ROVERE := Color(0.82, 0.6, 0.36)
const OTTONE := Color(0.8, 0.6, 0.24)
const RAME := Color(0.82, 0.6, 0.42)
const STAGNO := Color(0.72, 0.7, 0.64)
const FERRO := Color(0.16, 0.14, 0.13)


## un numero fra 0 e 1 sempre uguale per lo stesso punto
static func caso(x: float, y: float = 0.0, z: float = 0.0) -> float:
	return fposmod(sin(x * 127.1 + y * 311.7 + z * 74.7) * 43758.5453, 1.0)


static func _raggio_botte(y: float) -> float:
	var k := y / (BOTTE_LUNGA * 0.5)
	return BOTTE_PANCIA - (BOTTE_PANCIA - BOTTE_TESTA) * k * k


## La botte coricata sul cavalletto, con la spina, la tazza e il cesto di arance e limoni
static func botte(f: F) -> void:
	var ax := BOTTE_VERSO.normalized()
	var lato := ax.cross(Vector3.UP).normalized()
	var su := Vector3.UP
	var centro := BOTTE + Vector3(0, BOTTE_ASSE, 0)
	var asse := Transform3D(Basis(lato, ax, lato.cross(ax)), centro)  # y locale lungo la botte, z locale in su
	var h := BOTTE_LUNGA * 0.5
	_doghe(f, asse, h)
	for sg: float in [-1.0, 1.0]:
		_testata(f, centro, ax * sg, h)
	for y: float in [-0.545, -0.4, -0.17, 0.17, 0.4, 0.545]:
		var w := 0.024
		f.rivoluzione(asse, PackedFloat32Array([y - w, y - w + 0.004, y + w - 0.004, y + w]), F.angoli(29),
			func(q: float, _a: float) -> float: return _raggio_botte(q) + (0.002 if absf(q - y) > w - 0.001 else 0.012),
			func(q: float, a: float) -> Color: return FERRO.lerp(Color(0.34, 0.2, 0.12), 0.5 * caso(q * 40.0, a * 3.0)), F.LISCIO)
	# il cocchiume in cima
	f.tornio(C.profilo([[0.05, 0], [0.046, 0.022], [0.03, 0.03], [0, 0.032]]), Transform3D(Basis.IDENTITY, centro + su * (BOTTE_PANCIA - 0.008)),
		F.LEGNO, ROVERE.darkened(0.3), 10)
	# la spina d'ottone sulla testata davanti, col rubinetto di legno, e la tazza di coccio sotto
	var p0 := centro + ax * (h - 0.05) - su * 0.27
	f.tubo(PackedVector3Array([p0, p0 + ax * 0.1, p0 + ax * 0.125 - su * 0.015, p0 + ax * 0.13 - su * 0.06]),
		PackedFloat32Array([0.022, 0.018, 0.015, 0.011]), F.LISCIO, OTTONE, 8)
	f.tubo(PackedVector3Array([p0 + ax * 0.07, p0 + ax * 0.07 + su * 0.04]), PackedFloat32Array([0.008]), F.LISCIO, OTTONE, 6)
	f.tubo(PackedVector3Array([p0 + ax * 0.07 + su * 0.045 - lato * 0.04, p0 + ax * 0.07 + su * 0.045 + lato * 0.04]),
		PackedFloat32Array([0.012]), F.LEGNO, ROVERE.darkened(0.35), 7)
	f.tornio(C.profilo([[0, 0], [0.065, 0], [0.095, 0.055], [0.086, 0.062], [0.06, 0.014], [0, 0.014]]),
		Transform3D(Basis.IDENTITY, BOTTE + ax * (h + 0.09)), F.COTTO, C.COTTO_COL, 16)
	_cavalletto(f, centro, ax, lato)
	_agrumi(f, BOTTE + ax * 0.78 - lato * 0.43, ax, lato)


## Ventidue doghe, ognuna con la sua tinta e il solco fra una e l'altra
static func _doghe(f: F, asse: Transform3D, h: float) -> void:
	var quote := PackedFloat32Array()
	for k in 11:
		quote.append(lerpf(-h, h, k / 10.0))
	var n := 22
	var d := TAU / n
	for i in n:
		var a0 := d * i
		var tinta := ROVERE.darkened(0.22 * caso(i, 3.0)).lerp(Color(0.5, 0.3, 0.2), 0.35 * caso(i, 9.0))
		var ang := PackedFloat32Array([a0, a0 + d * 0.11, a0 + d * 0.5, a0 + d * 0.89, a0 + d])
		var bordo := func(a: float) -> bool: return absf(a - a0 - d * 0.5) > d * 0.45
		f.rivoluzione(asse, quote, ang,
			func(y: float, a: float) -> float: return _raggio_botte(y) - (0.011 if bordo.call(a) else 0.0),
			func(y: float, a: float) -> Color:
				var c := tinta.darkened(0.45) if bordo.call(a) else tinta.lightened(0.07 * caso(i, y * 7.0))
				return c.darkened(0.2 * smoothstep(0.35, 1.0, -sin(a))),
			F.LEGNO)
		# il bordo delle doghe che sporge oltre la testata (la capruggine), visto da dentro
		for sg: float in [-1.0, 1.0]:
			var y0 := h - 0.05 if sg > 0.0 else -h
			f.rivoluzione(asse, PackedFloat32Array([y0, y0 + 0.05]), PackedFloat32Array([a0, a0 + d * 0.5, a0 + d]),
				func(_y: float, _a: float) -> float: return BOTTE_TESTA - 0.04,
				func(_y: float, _a: float) -> Color: return tinta.darkened(0.3), F.LEGNO, true)


## La testata: cinque assi incassate, e lo spessore delle doghe tutt'attorno. `verso` esce dalla botte
static func _testata(f: F, centro: Vector3, verso: Vector3, h: float) -> void:
	var su := Vector3.UP
	var destra := su.cross(verso).normalized()
	var r := BOTTE_TESTA - 0.035
	var c := centro + verso * (h - 0.05)
	f.disco(Transform3D(Basis(destra, verso, destra.cross(verso)), c - verso * 0.005), r, F.LISCIO, ROVERE.darkened(0.6), 24)
	var assi := 5
	for k in assi:
		var u0 := lerpf(-r, r, float(k) / assi) + 0.003
		var u1 := lerpf(-r, r, float(k + 1) / assi) - 0.003
		var tinta := ROVERE.lightened(0.06).darkened(0.2 * caso(k, verso.x))
		for j in 5:
			var a := lerpf(u0, u1, j / 5.0)
			var b := lerpf(u0, u1, (j + 1) / 5.0)
			var ya := sqrt(maxf(r * r - a * a, 0.0))
			var yb := sqrt(maxf(r * r - b * b, 0.0))
			f.quadro(c + destra * a - su * ya, c + destra * b - su * yb, c + destra * b + su * yb, c + destra * a + su * ya,
				F.LEGNO, tinta, Rect2(0.1 * k + 0.08 * j, 0.0, 0.08, 1.0))
	# la corona delle doghe, di testa
	var fuori := centro + verso * h
	for k in 22:
		var a := TAU * k / 22.0
		var b := TAU * (k + 1) / 22.0
		var da := destra * cos(a) + su * sin(a)
		var db := destra * cos(b) + su * sin(b)
		f.quadro(fuori + da * (BOTTE_TESTA - 0.04), fuori + da * BOTTE_TESTA, fuori + db * BOTTE_TESTA, fuori + db * (BOTTE_TESTA - 0.04),
			F.LEGNO, ROVERE.lightened(0.18))


## Due selle di legno sotto la pancia, su due correnti
static func _cavalletto(f: F, centro: Vector3, ax: Vector3, lato: Vector3) -> void:
	var su := Vector3.UP
	var legno := Color(0.46, 0.3, 0.18)
	var base := Basis(lato, su, lato.cross(su))
	for sg: float in [-1.0, 1.0]:
		f.scatola(BOTTE + lato * (sg * 0.36) + su * 0.035, Vector3(0.1, 0.07, 1.06), F.LEGNO, legno.darkened(0.2), base)
	for y: float in [-0.33, 0.33]:
		var piede := BOTTE + ax * y
		f.scatola(piede + su * 0.12, Vector3(0.96, 0.11, 0.12), F.LEGNO, legno, base)
		var r := _raggio_botte(y)
		for sg: float in [-1.0, 1.0]:
			var a := -PI / 2.0 + sg * 0.66
			var radiale := lato * cos(a) + su * sin(a)
			var tocca := centro + ax * y + radiale * (r + 0.028)
			var tangente := lato * -sin(a) + su * cos(a)
			f.scatola(tocca, Vector3(0.26, 0.085, 0.11), F.LEGNO, legno.lightened(0.04), Basis(tangente, radiale, tangente.cross(radiale)))
			var alto := tocca.y - 0.16
			f.scatola(Vector3(tocca.x, 0.16 + alto * 0.5, tocca.z), Vector3(0.11, alto, 0.11), F.LEGNO, legno.darkened(0.08), base)


## Il cesto di arance e limoni col ramo di foglie, e due frutti rotolati per terra
static func _agrumi(f: F, dove: Vector3, ax: Vector3, lato: Vector3) -> void:
	f.appoggia(0.0, 0.1)
	C.cesto(f, dove, 0.22, 0.17, 0.07)
	f.appoggia(-1000.0)
	var posti: Array[Vector3] = [Vector3(0, 0.125, 0)]
	for k in 7:
		posti.append(Vector3(cos(TAU * k / 7.0) * 0.125, 0.13 + 0.008 * (k % 2), sin(TAU * k / 7.0) * 0.125))
	for k in 4:
		posti.append(Vector3(cos(TAU * k / 4.0 + 0.5) * 0.065, 0.2, sin(TAU * k / 4.0 + 0.5) * 0.065))
	posti.append(Vector3(0.004, 0.26, 0.0))
	for k in posti.size():
		_agrume(f, dove + posti[k], 0.055 - 0.004 * (k % 2), k % 5 == 2, k)
	_agrume(f, BOTTE + ax * 0.99 - lato * 0.22 + Vector3(0, 0.05, 0), 0.052, false, 20)
	_agrume(f, BOTTE + ax * 0.86 - lato * 0.74 + Vector3(0, 0.036, 0), 0.05, true, 21)
	# il rametto con le foglie lucide, posato sull'orlo
	var rami := PackedVector3Array([dove + Vector3(-0.2, 0.18, 0.08), dove + Vector3(-0.07, 0.27, 0.02), dove + Vector3(0.06, 0.29, -0.03),
		dove + Vector3(0.18, 0.25, -0.1)])
	f.tubo(rami, PackedFloat32Array([0.008, 0.006, 0.005, 0.003]), F.CORTECCIA, Color(0.35, 0.3, 0.16), 5)
	for k in 26:
		var t := k / 25.0 * 2.999
		var p := rami[int(t)].lerp(rami[int(t) + 1], fmod(t, 1.0))
		var an := k * 2.4
		var verso := Vector3(cos(an), 0.15 + 0.5 * caso(k), sin(an)).normalized()
		var lunga := 0.075 + 0.03 * caso(k, 2.0)
		f.foglia(p, verso, verso.cross(Vector3.UP), lunga, lunga * 0.3, Color(0.3, 0.55, 0.18).lerp(Color(0.55, 0.74, 0.26), caso(k, 5.0)))


static func _agrume(f: F, dove: Vector3, r: float, limone: bool, seme: int) -> void:
	if limone:
		var giro := Basis(Vector3.UP, seme * 1.7) * Basis(Vector3.RIGHT, 1.35)
		f.tornio(C.profilo([[0, -1.3], [0.2, -1.18], [0.66, -0.8], [0.86, 0.0], [0.68, 0.76], [0.24, 1.14], [0.14, 1.32], [0, 1.34]], r),
			Transform3D(giro, dove), F.LISCIO, Color(0.96, 0.8, 0.16), 12)
		return
	var arancio := Color(0.95, 0.5, 0.06).lerp(Color(0.9, 0.36, 0.03), caso(seme))
	f.palla(dove, Vector3.ONE * r, F.LISCIO, arancio, 12, 8)
	f.palla(dove + Vector3(0.0, r * 0.98, 0.0), Vector3(r * 0.13, r * 0.07, r * 0.13), F.LISCIO, Color(0.3, 0.36, 0.12), 6, 3)


# --- il rame -------------------------------------------------------------------------------------

## Le pentole di rame appese al bastone di ferro del muro nord, a est del camino
static func rame(f: F) -> void:
	var z := -2.6
	# la caldaia tonda, stagnata dentro, col manico a ponte
	var c := Vector3(1.75, 1.42, z)
	var t := Transform3D(Basis.IDENTITY, c)
	f.tornio(C.profilo([[0, 0], [0.085, 0.004], [0.135, 0.028], [0.16, 0.085], [0.158, 0.165], [0.16, 0.196], [0.178, 0.212], [0.176, 0.222], [0.162, 0.22]]),
		t, F.LISCIO, RAME, 24)
	f.tornio(C.profilo([[0.162, 0.22], [0.15, 0.2], [0.147, 0.09], [0.125, 0.042], [0, 0.028]]), t, F.LISCIO, STAGNO, 24)
	_anello(f, c + Vector3(0, 0.215, 0), Basis.IDENTITY, 0.171, 0.009, RAME.lightened(0.18))
	_anello(f, c + Vector3(0, 0.155, 0), Basis.IDENTITY, 0.162, 0.004, RAME.darkened(0.25))
	_ponte(f, c + Vector3(0, 0.18, 0), 0.172, 0.17)
	_gancio(f, Vector3(c.x, c.y + 0.35, z))
	# il tegame appeso di piatto: si vede il fondo battuto, coi giri del tornio
	var d := Vector3(2.3, 1.57, z - 0.012)
	var verso_muro := Basis(Vector3.RIGHT, -PI / 2.0)
	f.tornio(C.profilo([[0, -0.006], [0.05, -0.004], [0.105, 0.0], [0.128, 0.012], [0.134, 0.055], [0.142, 0.062], [0.13, 0.066], [0.12, 0.02], [0, 0.018]]),
		Transform3D(verso_muro, d), F.LISCIO, RAME, 26)
	for r: float in [0.045, 0.085]:
		_anello(f, d + Vector3(0, 0, 0.004), verso_muro, r, 0.003, RAME.darkened(0.22))
	_anello(f, d + Vector3(0, 0, -0.06), verso_muro, 0.138, 0.007, RAME.lightened(0.18))
	f.tubo(PackedVector3Array([d + Vector3(0, 0.125, -0.045), d + Vector3(0, 0.19, -0.03), d + Vector3(0, 0.3, -0.03)]),
		PackedFloat32Array([0.011, 0.009, 0.012]), F.LISCIO, FERRO, 6)
	_anello(f, d + Vector3(0, 0.32, -0.03), Basis(Vector3.RIGHT, PI / 2.0), 0.019, 0.005, FERRO)
	_gancio(f, Vector3(d.x, d.y + 0.335, z))
	# la pignatta col coperchio
	var e := Vector3(2.78, 1.52, z)
	t = Transform3D(Basis.IDENTITY, e)
	f.tornio(C.profilo([[0, 0], [0.066, 0], [0.092, 0.028], [0.1, 0.07], [0.09, 0.108], [0.072, 0.132], [0.074, 0.146], [0.084, 0.154]]), t, F.LISCIO, RAME, 22)
	f.tornio(C.profilo([[0.084, 0.154], [0.082, 0.162], [0.055, 0.176], [0.018, 0.184], [0.012, 0.194], [0.022, 0.205], [0, 0.212]]), t, F.LISCIO, RAME.lightened(0.1), 22)
	_anello(f, e + Vector3(0, 0.156, 0), Basis.IDENTITY, 0.082, 0.006, RAME.lightened(0.2))
	_ponte(f, e + Vector3(0, 0.13, 0), 0.084, 0.15)
	_gancio(f, Vector3(e.x, e.y + 0.28, z))
	# la padellina
	var p := Vector3(3.18, 1.62, z - 0.02)
	f.tornio(C.profilo([[0, -0.004], [0.066, 0.0], [0.084, 0.012], [0.09, 0.04], [0.096, 0.046], [0.085, 0.048], [0.076, 0.016], [0, 0.014]]),
		Transform3D(verso_muro, p), F.LISCIO, RAME, 20)
	_anello(f, p + Vector3(0, 0, 0.003), verso_muro, 0.04, 0.0028, RAME.darkened(0.22))
	_anello(f, p + Vector3(0, 0, -0.044), verso_muro, 0.093, 0.006, RAME.lightened(0.18))
	f.tubo(PackedVector3Array([p + Vector3(0, 0.084, -0.03), p + Vector3(0, 0.14, -0.02), p + Vector3(0, 0.25, -0.02)]),
		PackedFloat32Array([0.009, 0.007, 0.01]), F.LISCIO, FERRO, 6)
	_gancio(f, Vector3(p.x, p.y + 0.265, z))
	# la patina: macchie più scure e più chiare, come il rame battuto e usato
	for i in f.vertici.size():
		var v := f.vertici[i]
		var k := 0.9 + 0.1 * sin(v.x * 83.0 + v.y * 47.0) * sin(v.y * 97.0 - v.z * 61.0) + 0.14 * (caso(v.x * 31.0, v.y * 29.0, v.z * 37.0) - 0.5)
		var col := f.colori[i]
		f.colori[i] = Color(col.r * k, col.g * k, col.b * k, col.a)


## Un cerchio di tondino (orli, anelli): nel piano xz di `giro`
static func _anello(f: F, centro: Vector3, giro: Basis, r: float, spesso: float, colore: Color) -> void:
	var p := PackedVector3Array()
	for k in 25:
		var a := TAU * k / 24.0
		p.append(centro + giro * Vector3(cos(a) * r, 0, sin(a) * r))
	f.tubo(p, PackedFloat32Array([spesso]), F.LISCIO, colore, 6)


## Il manico a ponte, di ferro, con le due orecchie
static func _ponte(f: F, centro: Vector3, r: float, alto: float) -> void:
	var p := PackedVector3Array()
	for k in 13:
		var a := PI * k / 12.0
		p.append(centro + Vector3(-cos(a) * r, sin(a) * alto, 0))
	f.tubo(p, PackedFloat32Array([0.0065]), F.LISCIO, FERRO, 6)
	for sg: float in [-1.0, 1.0]:
		f.palla(centro + Vector3(sg * r, 0, 0), Vector3(0.014, 0.017, 0.012), F.LISCIO, RAME.darkened(0.2), 8, 4)


## Il gancio a esse dal bastone (che sta a y 1,9…1,93, z −2,66…−2,69) fino a `sotto`
static func _gancio(f: F, sotto: Vector3) -> void:
	var x := sotto.x
	f.tubo(PackedVector3Array([sotto + Vector3(0, -0.012, 0.012), sotto + Vector3(0, -0.018, -0.004), sotto, Vector3(x, 1.9, -2.625),
		Vector3(x, 1.945, -2.65), Vector3(x, 1.945, -2.695), Vector3(x, 1.91, -2.71)]), PackedFloat32Array([0.0055]), F.LISCIO, FERRO, 6)


# --- i cerchi delle botti ritte -----------------------------------------------------------------

## La maglia con i pezzi ad anello (bassi e larghi quanto la botte) allargati del 3,5% attorno all'asse verticale che
## passa per `asse`. `t` porta i vertici della maglia nelle stesse coordinate di `asse`.
static func cerchi(maglia: Mesh, t: Transform3D, asse: Vector3) -> ArrayMesh:
	var a := maglia.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ind: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var posti := {}
	var di := PackedInt32Array()
	for p in v:
		var chiave := Vector3i((t * p * 1000.0).round())
		if not posti.has(chiave):
			posti[chiave] = posti.size()
		di.append(posti[chiave])
	var padre: Array = range(posti.size())
	for i in range(0, ind.size(), 3):
		var r := PuliziaCasa._radice(padre, di[ind[i]])
		for k in [1, 2]:
			var s := PuliziaCasa._radice(padre, di[ind[i + k]])
			if s != r:
				padre[s] = r
	var bassi := {}  ## radice del pezzo → [quota minima, massima, raggio massimo]
	for i in v.size():
		var r := PuliziaCasa._radice(padre, di[i])
		var p := t * v[i] - asse
		var e: Array = bassi.get(r, [p.y, p.y, 0.0])
		bassi[r] = [minf(e[0], p.y), maxf(e[1], p.y), maxf(e[2], Vector2(p.x, p.z).length())]
	var indietro := t.affine_inverse()
	for i in v.size():
		var e: Array = bassi[PuliziaCasa._radice(padre, di[i])]
		if e[1] - e[0] < 0.08 and e[2] > 0.25:
			var p := t * v[i] - asse
			v[i] = indietro * (asse + Vector3(p.x * 1.035, p.y, p.z * 1.035))
	a[Mesh.ARRAY_VERTEX] = v
	var nuova := ArrayMesh.new()
	nuova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	nuova.surface_set_material(0, maglia.surface_get_material(0))
	return nuova


# --- la ciotola dei pomodori ----------------------------------------------------------------------

## Della ciotola del modello si tiene la terrina; dentro, pomodori a coste col picciolo, di due rossi
static func ciotola(maglia: Mesh) -> ArrayMesh:
	var a := maglia.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ind: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	# i pezzi staccati: il più largo è la terrina
	var posti := {}
	var di := PackedInt32Array()
	for p in v:
		var chiave := Vector3i((p * 1000.0).round())
		if not posti.has(chiave):
			posti[chiave] = posti.size()
		di.append(posti[chiave])
	var padre: Array = range(posti.size())
	for i in range(0, ind.size(), 3):
		var r := PuliziaCasa._radice(padre, di[ind[i]])
		for k in [1, 2]:
			var s := PuliziaCasa._radice(padre, di[ind[i + k]])
			if s != r:
				padre[s] = r
	var casse := {}
	for i in v.size():
		var r := PuliziaCasa._radice(padre, di[i])
		casse[r] = (casse[r] as AABB).expand(v[i]) if casse.has(r) else AABB(v[i], Vector3.ZERO)
	var terrina := -1
	for r: int in casse:
		if terrina < 0 or (casse[r] as AABB).size.x > (casse[terrina] as AABB).size.x:
			terrina = r
	var cassa: AABB = casse[terrina]
	var f: F = F.new()
	var centro := Vector3(cassa.get_center().x, cassa.position.y, cassa.get_center().z)
	for k in 6:
		var an := TAU * k / 6.0 + 0.3
		_pomodoro(f, centro + Vector3(cos(an) * 0.074, 0.062 + 0.007 * (k % 2), sin(an) * 0.074), 0.045 - 0.003 * (k % 3), k)
	_pomodoro(f, centro + Vector3(0.0, 0.066, 0.0), 0.046, 7)
	_pomodoro(f, centro + Vector3(0.024, 0.122, -0.012), 0.043, 8)
	_pomodoro(f, centro + Vector3(-0.04, 0.114, 0.022), 0.038, 11)
	var nv := PackedVector3Array()
	var nn := PackedVector3Array()
	var nc := PackedColorArray()
	var ni := PackedInt32Array()
	var mappa := {}
	for i in range(0, ind.size(), 3):
		if PuliziaCasa._radice(padre, di[ind[i]]) != terrina:
			continue
		for k in 3:
			var o := ind[i + k]
			if not mappa.has(o):
				mappa[o] = nv.size()
				nv.append(v[o])
				nn.append(a[Mesh.ARRAY_NORMAL][o])
				nc.append(a[Mesh.ARRAY_COLOR][o] if a[Mesh.ARRAY_COLOR] != null else Color.WHITE)
			ni.append(mappa[o])
	var base := nv.size()
	nv.append_array(f.vertici)
	nn.append_array(f.normali)
	nc.append_array(f.colori)
	for i in f.indici:
		ni.append(base + i)
	var b := []
	b.resize(Mesh.ARRAY_MAX)
	b[Mesh.ARRAY_VERTEX] = nv
	b[Mesh.ARRAY_NORMAL] = nn
	b[Mesh.ARRAY_COLOR] = nc
	b[Mesh.ARRAY_INDEX] = ni
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b)
	return mesh


static func _pomodoro(f: F, dove: Vector3, r: float, seme: int) -> void:
	var rosso: Color = [Color(0.72, 0.09, 0.04), Color(0.86, 0.22, 0.05), Color(0.78, 0.13, 0.04)][seme % 3]
	var giro := Basis(Vector3(cos(seme * 2.1), 0, sin(seme * 2.1)), 0.35 * caso(seme)) * Basis(Vector3.UP, seme * 1.3)
	# quota e raggio, in raggi del frutto
	var profilo := PackedVector2Array([Vector2(-0.82, 0.02), Vector2(-0.74, 0.45), Vector2(-0.52, 0.82), Vector2(-0.2, 1.0), Vector2(0.15, 1.0),
		Vector2(0.48, 0.84), Vector2(0.68, 0.56), Vector2(0.76, 0.3), Vector2(0.78, 0.0)])
	var quote := PackedFloat32Array()
	for p in profilo:
		quote.append(p.x * r)
	f.rivoluzione(Transform3D(giro, dove), quote, F.angoli(25),
		func(y: float, a: float) -> float: return F.curva(y / r, profilo) * r * (1.0 + 0.055 * cos(a * 6.0) * smoothstep(-0.6, 0.2, y / r)),
		func(y: float, a: float) -> Color: return rosso.lightened(0.07 * maxf(cos(a * 6.0), 0.0)).lerp(Color(0.9, 0.52, 0.08), 0.3 * smoothstep(0.45, 0.75, y / r) * caso(seme, 4.0)),
		F.LISCIO)
	for k in 5:
		var an := TAU * k / 5.0 + seme
		var d := giro * Vector3(cos(an), 0.3, sin(an))
		f.foglia(dove + giro * Vector3(0, r * 0.76, 0), d, d.cross(Vector3.UP), r * 0.75, r * 0.17, Color(0.42, 0.62, 0.2))
	f.tubo(PackedVector3Array([dove + giro * Vector3(0, r * 0.74, 0), dove + giro * Vector3(r * 0.08, r * 1.12, 0)]),
		PackedFloat32Array([r * 0.08, r * 0.05]), F.LISCIO, Color(0.45, 0.58, 0.22), 5)
