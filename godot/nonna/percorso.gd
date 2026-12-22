extends RefCounted
## Il piano di un cammino (mondo.js «la nonna sul percorso»): una fila di pezzi.
## «via»: un tratto liscio, campionato ogni 2 cm con direzione e velocità (arco di partenza, curve agli angoli,
## accelera, rallenta in curva e prima di fermarsi). «gira»: si volta sul posto a piccoli passi con le clip Gira*.
## «porta»: il passaggio di casa dietro il velo. Arriva alla postazione da dietro, con 70 cm diritti nella direzione
## del gesto: si ferma già girata giusta. Solo conti: si prova senza schermo.

const Luoghi := preload("res://nonna/luoghi.gd")

const PASSO := 0.02
const V_FUORI := 1.3
const V_DENTRO := 1.05
const ACC := 1.6
const DEC := 1.4
const SPINTA_LATERALE := 1.2
const V_CURVA_FUORI := 0.65
const V_CURVA_DENTRO := 0.5
const R_FUORI := 0.8
const R_DENTRO := 0.4
const V_MIN := 0.07
const AVVICINA := 0.7
const SOGLIA := PI / 6.0  ## oltre, da ferma si volta a passi
const SPIGOLO := 125.0 * PI / 180.0  ## oltre, niente curva: si ferma e si volta
const GIRI := [45, 90, 135, 180]
const LISCIA := 0.16  ## metri di media sulla direzione del corpo
## il profilo del giro nelle clip Gira* (scene_base.py: smootherstep fra 6% e 94%)
const PROFILO := Vector2(0.06, 0.94)

## durata (s) di ogni clip Gira*, per dare lo stesso tempo al corpo
var durate: Dictionary = {}


static func avvolgi(a: float) -> float:
	return atan2(sin(a), cos(a))


static func rotta(a: Vector2, b: Vector2) -> float:
	return atan2(b.x - a.x, b.y - a.y)


static func profilo_giro(u: float) -> float:
	var x := clampf((u - PROFILO.x) / (PROFILO.y - PROFILO.x), 0.0, 1.0)
	return x * x * x * (x * (x * 6.0 - 15.0) + 10.0)


## Un giro sul posto di «ang» radianti (+ a sinistra). Con esatto=false si gira dell'angolo della clip più vicina e il
## resto lo fa l'arco di partenza (i piedi della clip combaciano col corpo).
func gira(ang: float, esatto: bool) -> Dictionary:
	var g := absf(ang) * 180.0 / PI
	var a: int = GIRI[0]
	for x: int in GIRI:
		if absf(x - g) < absf(a - g):
			a = x
	var nome := StringName("Gira180" if a == 180 else ("GiraS%d" % a if ang >= 0.0 else "GiraD%d" % a))
	var fatto := ang if esatto else (1.0 if ang >= 0.0 else -1.0) * deg_to_rad(a)
	if a == 180 and fatto < 0.0:  # Gira180 si volta a sinistra: mezzo giro a destra lo fa dall'altra parte
		fatto += TAU
	var dur: float = durate.get(nome, 0.5 + absf(fatto) / PI * 0.8)
	return {"tipo": &"gira", "ang": fatto, "clip": nome if durate.has(nome) else &"", "dur": dur, "t": 0.0, "h0": 0.0}


## Aggiunge a P un tratto per i punti g ([x, z, nodo]); h0 = direzione di partenza (NAN: quella del primo tratto),
## v0 = velocità di partenza, continua = alla fine non si ferma. Rende la direzione d'arrivo.
func _via(P: Array, g: Array, h0: float, v0: float, dentro: bool, continua: bool) -> float:
	var pt: Array = [g[0].duplicate()]
	for i in range(1, g.size()):
		var q: Array = pt[-1]
		if Vector2(g[i][0] - q[0], g[i][1] - q[1]).length() > 0.01:
			pt.append(g[i].duplicate())
		elif g[i][2] != &"":
			q[2] = g[i][2]
	if pt.size() < 2:
		return h0
	var R := R_DENTRO if dentro else R_FUORI
	var ds := PASSO
	var X := PackedFloat32Array()
	var Z := PackedFloat32Array()
	var H := PackedFloat32Array()
	var K := PackedFloat32Array()
	var marchi: Array = []
	var p0 := Vector2(pt[0][0], pt[0][1])
	var p1 := Vector2(pt[1][0], pt[1][1])
	var h := rotta(p0, p1) if is_nan(h0) else h0
	var r0 := avvolgi(rotta(p0, p1) - h)
	if v0 < 0.2 and absf(r0) > SOGLIA:  # ferma e girata lontano dal primo tratto: si volta prima
		var gp := gira(r0, false)
		P.append(gp)
		h = avvolgi(h + gp.ang)
	var x := p0.x
	var z := p0.y
	X.append(x)
	Z.append(z)
	H.append(h)
	K.append(0.0)
	var metti := func(nx: float, nz: float, nh: float, k: float) -> void:
		X.append(nx)
		Z.append(nz)
		H.append(nh)
		K.append(k)
	# arco di partenza verso il primo punto, con curvatura al più 1/R (più stretta se il punto è vicino)
	var d := p0.distance_to(p1)
	var e0 := avvolgi(rotta(p0, p1) - h)
	if absf(e0) > 0.004:
		var rr := maxf(0.15, minf(R, d / (2.0 * sin(minf(absf(e0), PI / 2.0))) * 0.6))
		var dmax := ds / rr
		for i in int(ceil((d + 2.0) / ds)):
			var e := avvolgi(atan2(p1.x - x, p1.y - z) - h)
			if absf(e) < 0.003:
				break
			var dh := signf(e) * minf(absf(e), dmax)
			var hm := h + dh / 2.0
			x += sin(hm) * ds
			z += cos(hm) * ds
			h += dh
			metti.call(x, z, h, absf(dh) / ds)
	var i := 1
	var spezza := false
	while i < pt.size() - 1:
		var A := Vector2(pt[i][0], pt[i][1])
		var B := Vector2(pt[i + 1][0], pt[i + 1][1])
		var nodo_a: StringName = pt[i][2]
		var ha := atan2(A.x - x, A.y - z)
		var hb := rotta(A, B)
		var dd := avvolgi(hb - ha)
		var lin := Vector2(A.x - x, A.y - z).length()
		var lout := A.distance_to(B)
		if absf(dd) > SPIGOLO or absf(dd) < 0.01:
			# diritto fino all'angolo; se è uno spigolo troppo stretto ci si ferma, si volta e si riparte
			var fine := _dritto(X, Z, H, K, x, z, h, A)
			x = fine.x
			z = fine.y
			h = fine.z
			if nodo_a != &"":
				marchi.append([X.size() - 1, nodo_a])
			if absf(dd) > SPIGOLO:
				spezza = true
				break
			i += 1
			continue
		var tg := tan(absf(dd) / 2.0)
		var t := minf(minf(R * tg, 0.9 * lin), 0.5 * lout)
		var raggio := t / tg
		var prima := _dritto(X, Z, H, K, x, z, h, Vector2(A.x - sin(ha) * t, A.y - cos(ha) * t))
		x = prima.x
		z = prima.y
		h = prima.z
		var n := maxi(2, int(ceil(raggio * absf(dd) / ds)))
		var passo_h := dd / n
		var passo_s := raggio * absf(dd) / n
		var fine_arco := Vector2(A.x + sin(hb) * t, A.y + cos(hb) * t)
		for j in range(1, n + 1):
			var hm := h + passo_h / 2.0
			if j == n:
				x = fine_arco.x
				z = fine_arco.y
				h = hb
			else:
				x += sin(hm) * passo_s
				z += cos(hm) * passo_s
				h += passo_h
			metti.call(x, z, h, 1.0 / raggio)
			if nodo_a != &"" and j == int(ceil(n / 2.0)):
				marchi.append([X.size() - 1, nodo_a])
		i += 1
	if not spezza:
		var U: Array = pt[-1]
		var fine := _dritto(X, Z, H, K, x, z, h, Vector2(U[0], U[1]))
		h = fine.z
		if U[2] != &"":
			marchi.append([X.size() - 1, U[2]])
	_liscia(H)
	var n := X.size()
	var S := PackedFloat32Array()
	var V := PackedFloat32Array()
	S.resize(n)
	V.resize(n)
	var vm := V_DENTRO if dentro else V_FUORI
	var vc := V_CURVA_DENTRO if dentro else V_CURVA_FUORI
	for j in range(1, n):
		S[j] = S[j - 1] + Vector2(X[j] - X[j - 1], Z[j] - Z[j - 1]).length()
	V[0] = minf(v0, vm)
	for j in range(1, n):
		var lim := minf(vm, maxf(vc, sqrt(SPINTA_LATERALE / K[j]))) if K[j] > 1e-3 else vm
		V[j] = minf(lim, sqrt(V[j - 1] * V[j - 1] + 2.0 * ACC * (S[j] - S[j - 1])))
	V[n - 1] = minf(V[n - 1], vm) if continua and not spezza else 0.0
	for j in range(n - 2, -1, -1):
		V[j] = minf(V[j], sqrt(V[j + 1] * V[j + 1] + 2.0 * DEC * (S[j + 1] - S[j])))
	P.append({"tipo": &"via", "X": X, "Z": Z, "H": H, "S": S, "V": V, "L": S[n - 1], "marchi": marchi, "j": 0, "s": 0.0, "continua": continua and not spezza})
	if spezza:
		var resto: Array = pt.slice(i)
		var hb := rotta(Vector2(resto[0][0], resto[0][1]), Vector2(resto[1][0], resto[1][1]))
		P.append(gira(avvolgi(hb - h), true))
		return _via(P, resto, hb, 0.0, dentro, continua)
	return H[n - 1]


## tratto diritto fino a «t»; rende (x, z, h) d'arrivo
func _dritto(X: PackedFloat32Array, Z: PackedFloat32Array, H: PackedFloat32Array, K: PackedFloat32Array, x: float, z: float, h: float, t: Vector2) -> Vector3:
	var d := Vector2(t.x - x, t.y - z)
	var L := d.length()
	if L < 1e-4:
		return Vector3(x, z, h)
	var n := maxi(1, int(ceil(L / PASSO)))
	var hh := atan2(d.x, d.y)
	for j in range(1, n + 1):
		X.append(x + d.x * j / n)
		Z.append(z + d.y * j / n)
		H.append(hh)
		K.append(0.0)
	return Vector3(t.x, t.y, hh)


## la direzione del corpo entra ed esce dalle curve a poco a poco (inizio e fine restano quelli giusti)
func _liscia(H: PackedFloat32Array) -> void:
	var m := roundi(LISCIA / PASSO)
	var n := H.size()
	for j in range(1, n):
		H[j] = H[j - 1] + avvolgi(H[j] - H[j - 1])
	var c := H.duplicate()
	for j in range(1, n - 1):
		var w := mini(m, mini(j, n - 1 - j))
		var a := 0.0
		for q in range(j - w, j + w + 1):
			a += c[q]
		H[j] = a / (2 * w + 1)


## Il piano intero da s0 {x, z, h, v, dentro, da} lungo «strada» fino a «meta»
func pianifica(s0: Dictionary, strada: Array, meta: StringName) -> Array:
	var P: Array = []
	var nodi := Luoghi.nodi()
	var stazioni := Luoghi.stazioni()
	var st: Dictionary = stazioni.get(meta, {})
	var g: Array = [[s0.x, s0.z, &""]]
	var h: float = s0.h
	var v: float = s0.v
	var dentro: bool = s0.dentro
	var prec: StringName = s0.da
	for n: StringName in strada:
		var q: Vector3 = nodi[n].p
		if prec != &"" and Luoghi.passa_porta(prec, n):
			_via(P, g, h, v, dentro, true)
			P.append({"tipo": &"porta", "verso": n})
			g = [[q.x, q.z, n]]
			dentro = nodi[n].dentro
			h = NAN
			v = V_DENTRO if dentro else V_FUORI
		else:
			g.append([q.x, q.z, n])
		prec = n
	# l'avvicinamento: un punto 70 cm dietro la postazione, se ci si arriva senza spigoli
	if not st.is_empty() and g.size() >= 2:
		var S: Array = g[-1]
		var f: float = st.faccia
		var A := Vector2(S[0] - sin(f) * AVVICINA, S[1] - cos(f) * AVVICINA)
		var Q := Vector2(g[-2][0], g[-2][1])
		if A.distance_to(Q) > 0.35 and absf(avvolgi(f - rotta(Q, A))) <= SPIGOLO and Q.distance_to(Vector2(S[0], S[1])) > AVVICINA:
			g.insert(g.size() - 1, [A.x, A.y, &""])
	var hf := h
	if g.size() >= 2:
		hf = _via(P, g, h, v, dentro, false)
	if not st.is_empty():  # se arriva storta (o non si è mossa), l'ultimo giro a passi
		var r := avvolgi(float(st.faccia) - (float(s0.h) if is_nan(hf) else hf))
		if absf(r) > SOGLIA:
			P.append(gira(r, true))
	return P
