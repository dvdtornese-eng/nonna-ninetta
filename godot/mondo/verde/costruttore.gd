extends RefCounted
## Il banco da lavoro delle piante fatte in codice: si aggiungono tubi lungo una curva (tronchi e rami), carte di
## foglie, palle schiacciate (frutti e ortaggi), nastri (foglie lunghe) e alla fine esce una maglia sola.
## I colori dei vertici sono in sRGB (come si leggono nei selettori): lo shader `colore` li porta in lineare.
## Le carte hanno 4 vertici di seguito, con la diagonale fra il primo e il secondo (come il modello: geometrie.gd
## può sfoltirle).

const BIANCO := Vector2(0.875, 0.75) ## un punto bianco di basse.webp: lì conta solo il colore del vertice

var v := PackedVector3Array()
var n := PackedVector3Array()
var uv := PackedVector2Array()
var col := PackedColorArray()
var idx := PackedInt32Array()


func vertice(p: Vector3, normale: Vector3, u: Vector2, c: Color) -> int:
	v.append(p)
	n.append(normale.normalized())
	uv.append(u)
	col.append(c)
	return v.size() - 1


func triangolo(a: int, b: int, c: int) -> void:
	idx.append(a)
	idx.append(b)
	idx.append(c)


## Curva morbida (Catmull-Rom) per i punti dati, `quanti` campioni
static func curva(punti: PackedVector3Array, quanti: int) -> PackedVector3Array:
	var fuori := PackedVector3Array()
	var ultimo := punti.size() - 1
	for k in quanti:
		var t := float(k) / maxi(quanti - 1, 1) * ultimo
		var i := mini(int(t), ultimo - 1)
		var a := punti[maxi(i - 1, 0)]
		var b := punti[i]
		var c := punti[i + 1]
		var d := punti[mini(i + 2, ultimo)]
		fuori.append(b.cubic_interpolate(c, a, d, t - i))
	return fuori


## Un tubo lungo `asse` con raggio che va da r0 a r1, sezione irregolare (`solchi`) e nodi che girano a spirale
func tubo(asse: PackedVector3Array, r0: float, r1: float, lati: int, c: Color, solchi := 0.0, fase := 0.0) -> void:
	var base := v.size()
	var lungo := 0.0
	var su := Vector3.ZERO
	var giri := maxf(1.0, roundf(r0 * TAU / 0.6))
	for k in asse.size():
		if k > 0:
			lungo += asse[k].distance_to(asse[k - 1])
		var t := (asse[mini(k + 1, asse.size() - 1)] - asse[maxi(k - 1, 0)]).normalized()
		if su == Vector3.ZERO:
			su = t.cross(Vector3.RIGHT if absf(t.x) < 0.9 else Vector3.BACK)
		su = (su - t * t.dot(su)).normalized()
		var w := t.cross(su)
		var r := lerpf(r0, r1, float(k) / maxi(asse.size() - 1, 1))
		for i in lati + 1:
			var a := TAU * (i % lati) / lati
			var g := a + lungo * 1.7 + fase
			var kr := 1.0 + solchi * sin(3.0 * g) + solchi * 0.55 * sin(5.0 * g - lungo * 3.0 + fase)
			var fuori := su * cos(a) + w * sin(a)
			vertice(asse[k] + fuori * r * kr, fuori, Vector2(float(i) / lati * giri, lungo / 0.6), c)
	for k in asse.size() - 1:
		for i in lati:
			var q := base + k * (lati + 1) + i
			var s := q + lati + 1
			idx.append_array(PackedInt32Array([q, q + 1, s + 1, q, s + 1, s]))


## Una carta: centro, mezzo lato destro, mezzo lato in su, normale, rettangolo dell'atlante
func carta(c: Vector3, dx: Vector3, dy: Vector3, normale: Vector3, r: Rect2, tinta := Color.WHITE) -> void:
	var nn := normale.normalized()
	var a := vertice(c - dx - dy, nn, Vector2(r.position.x, r.end.y), tinta)
	vertice(c + dx + dy, nn, Vector2(r.end.x, r.position.y), tinta)
	vertice(c + dx - dy, nn, r.end, tinta)
	vertice(c - dx + dy, nn, r.position, tinta)
	idx.append_array(PackedInt32Array([a, a + 1, a + 2, a, a + 3, a + 1]))


## Una foglia-carta che parte dal picciolo in `da` e va verso `verso` (lunga e larga in metri), un poco a coppa
func foglia(da: Vector3, verso: Vector3, lungo: float, largo: float, r: Rect2, tinta := Color.WHITE, giro := 0.0) -> void:
	var asse := verso.normalized()
	var lato := asse.cross(Vector3.UP)
	if lato.length_squared() < 0.001:
		lato = Vector3.RIGHT
	lato = lato.normalized().rotated(asse, giro)
	var sopra := lato.cross(asse).normalized()
	if sopra.y < 0.0:
		sopra = -sopra
	carta(da + asse * lungo * 0.5, lato * largo * 0.5, asse * lungo * 0.5, sopra + Vector3.UP * 0.3, r, tinta)


## Una foglia grande e viva, non un cartoncino: a coppa di traverso e che ricade in punta (`curva` in frazioni della
## lunghezza). `da` il picciolo, `verso` dove parte; 3 tratti, 12 triangoli
func foglia_curva(da: Vector3, verso: Vector3, lungo: float, largo: float, r: Rect2, tinta := Color.WHITE, curva := 0.3, coppa := 0.14, tratti := 3) -> void:
	var asse := verso.normalized()
	var lato := asse.cross(Vector3.UP)
	lato = Vector3.RIGHT if lato.length_squared() < 0.001 else lato.normalized()
	var sopra := lato.cross(asse).normalized()
	if sopra.y < 0.0:
		sopra = -sopra
	var base := v.size()
	for k in tratti + 1:
		var f := float(k) / tratti
		var p := da + asse * lungo * f - Vector3.UP * lungo * curva * f * f
		var orlo := sopra * largo * coppa * sin(PI * clampf(f * 0.9 + 0.05, 0.0, 1.0))
		var vv := lerpf(r.end.y, r.position.y, f)
		for c in 3:
			var x := (c - 1) * 0.5
			var q := p + lato * largo * x + orlo * absf(x) * 2.0
			var nn := sopra - lato * x * coppa * 2.5 + asse * curva * f * 1.4 + Vector3.UP * 0.25
			vertice(q, nn, Vector2(lerpf(r.position.x, r.end.x, x + 0.5), vv), tinta)
	for k in tratti:
		for c in 2:
			var q := base + k * 3 + c
			idx.append_array(PackedInt32Array([q, q + 1, q + 4, q, q + 4, q + 3]))


## Un nastro piegato lungo `asse` (foglie di finocchio, cipolla, fave): largo al centro, a punta in cima
func nastro(asse: PackedVector3Array, largo: float, c: Color, punta := c) -> void:
	var base := v.size()
	for k in asse.size():
		var f := float(k) / maxi(asse.size() - 1, 1)
		var t := (asse[mini(k + 1, asse.size() - 1)] - asse[maxi(k - 1, 0)]).normalized()
		var lato := t.cross(Vector3.UP)
		if lato.length_squared() < 0.001:
			lato = t.cross(Vector3.RIGHT)
		lato = lato.normalized() * largo * 0.5 * (1.0 - f * f) * (0.55 + 0.45 * minf(f * 4.0, 1.0))
		var nn := lato.cross(t).normalized()
		if nn.y < 0.0:
			nn = -nn
		var tinta := c.lerp(punta, f)
		vertice(asse[k] - lato, nn, BIANCO, tinta)
		vertice(asse[k] + lato, nn, BIANCO, tinta)
	for k in asse.size() - 1:
		var q := base + k * 2
		idx.append_array(PackedInt32Array([q, q + 1, q + 3, q, q + 3, q + 2]))


## Un ellissoide di centro `c` e raggi `r` (lungo gli assi di `base_`), con costole (`costole` > 0, come la zucca).
## `colore` può cambiare con la latitudine: da `c0` in basso a `c1` in alto
func palla(c: Vector3, r: Vector3, anelli: int, lati: int, c0: Color, c1 := c0, costole := 0, quanto_costole := 0.0, base_ := Basis.IDENTITY) -> void:
	var primo := v.size()
	for k in anelli + 1:
		var lat := PI * (float(k) / anelli - 0.5)
		var tinta := c0.lerp(c1, float(k) / anelli)
		for i in lati + 1:
			var lon := TAU * i / lati
			var d := Vector3(cos(lat) * cos(lon), sin(lat), cos(lat) * sin(lon))
			var kr := 1.0
			if costole > 0:
				kr = 1.0 - quanto_costole * (1.0 - absf(sin(lon * costole * 0.5))) * cos(lat)
			var p := base_ * (d * r * kr)
			var nn := base_ * (d / r)
			vertice(c + p, nn, BIANCO, tinta)
	for k in anelli:
		for i in lati:
			var q := primo + k * (lati + 1) + i
			var s := q + lati + 1
			# ai poli un lato del quadrato è un punto: il triangolo senza area non si manda (un quarto in meno)
			if k > 0:
				idx.append_array(PackedInt32Array([q, s + 1, q + 1]))
			if k < anelli - 1:
				idx.append_array(PackedInt32Array([q, s, s + 1]))


func vuoto() -> bool:
	return v.is_empty()


func maglia(materiale: Material = null, tangenti := false) -> ArrayMesh:
	var m := ArrayMesh.new()
	if v.is_empty():
		return m
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_COLOR] = col
	arr[Mesh.ARRAY_INDEX] = idx
	if tangenti:
		var st := SurfaceTool.new()
		st.create_from_arrays(arr)
		st.generate_tangents()
		m = st.commit()
	else:
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	if materiale:
		m.surface_set_material(0, materiale)
	return m
