extends RefCounted
## Dove stanno le cose della campagna intorno alla masseria. I campi sono appezzamenti di 26 × 18 m, girati appena:
## la stessa formula del suolo del gioco di prima (mondo.js, `tipoCampo`): arato < 0,38 ≤ prato < 0,72 ≤ uliveto.
## I semi sono fissi: la campagna è la stessa a ogni visita.

const MASSERIA := Rect2(-31.75, -50.5, 71.5, 96.0)
const PASSO := Vector2(26.0, 18.0)


static func tipo(ci: int, ck: int) -> float:
	var f := fposmod(ci * 0.1234 + ck * 0.3871 + 0.17, 1.0)
	return fposmod(f * (37.7 + ci * 1.3 - ck * 0.7), 1.0)


## Da coordinate di appezzamento (q) al mondo
static func mondo(ck: int, qx: float, qy: float) -> Vector2:
	var a := qx - (posmod(ck, 2) * 11.0 + ck * 3.7)
	return Vector2(0.98 * a - 0.2 * qy, 0.2 * a + 0.98 * qy)


static func _caso(seme: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seme
	return r


## Gli ulivi degli uliveti, dal più vicino: in file regolari, fino all'orizzonte della nebbia
static func ulivi(leggera: bool) -> Array[Transform3D]:
	var r := _caso(7)
	var punti: Array[Vector3] = []
	var limite := 190.0 if leggera else 270.0
	for ci in range(-14, 15):
		for ck in range(-18, 11):
			if tipo(ci, ck) < 0.72:
				continue
			var qx := ci * PASSO.x + 4.5
			while qx <= (ci + 1) * PASSO.x - 4.5:
				var qy := ck * PASSO.y + 4.5
				while qy <= (ck + 1) * PASSO.y - 4.4:
					# file non perfette e qualche albero mancante: da lontano non pare un frutteto disegnato col righello
					var p := mondo(ck, qx + r.randf_range(-1.3, 1.3), qy + r.randf_range(-1.3, 1.3))
					var fuori := p.x < MASSERIA.position.x - 17.0 or p.x > MASSERIA.end.x + 17.0 or p.y < MASSERIA.position.y - 17.0
					if fuori and r.randf() > 0.14 and p.y < Quote.COSTA_Z - 6.0 and p.length() < limite:
						punti.append(Vector3(p.x, p.y, r.randf()))
					qy += 4.6
				qx += 5.6
	punti.sort_custom(func(a: Vector3, b: Vector3) -> bool: return Vector2(a.x, a.y).length_squared() < Vector2(b.x, b.y).length_squared())
	var fuori_lista: Array[Transform3D] = []
	for i in mini(punti.size(), 300 if leggera else 800):
		var p := punti[i]
		var base := Basis(Vector3.UP, p.z * TAU).scaled(Vector3.ONE * (0.85 + 0.3 * fposmod(p.z * 7.0, 1.0)))
		fuori_lista.append(Transform3D(base, Vector3(p.x, Quote.TERRA_Y - 0.05, p.y)))
	return fuori_lista


## La quota del suolo anche appena fuori dal plastico, dove il terreno scende piano alla quota della campagna in 10 m
static func quota(x: float, z: float) -> float:
	var cx := clampf(x, MASSERIA.position.x, MASSERIA.end.x - 0.01)
	var cz := clampf(z, MASSERIA.position.y, MASSERIA.end.y - 0.01)
	var k := clampf(maxf(maxf(MASSERIA.position.x - x, x - MASSERIA.end.x), MASSERIA.position.y - z) / 10.0, 0.0, 1.0)
	return lerpf(Quote.altezza(cx, cz), Quote.TERRA_Y, smoothstep(0.0, 1.0, k))


## Ciuffi d'erba sparsi nei prati (tanti) e negli uliveti (pochi), in ordine mescolato
static func erba(leggera: bool) -> Array[Transform3D]:
	var r := _caso(11)
	var punti: Array[Transform3D] = []
	var interno := MASSERIA.grow(1.2)
	for ci in range(-7, 8):
		for ck in range(-9, 7):
			var t := tipo(ci, ck)
			if t < 0.38:
				continue
			for j in (170 if t < 0.72 else 45):
				var p := mondo(ck, ci * PASSO.x + 2.8 + r.randf() * 20.4, ck * PASSO.y + 2.8 + r.randf() * 12.4)
				if interno.has_point(p) or p.y > Quote.COSTA_Z - 3.0 or p.distance_to(Vector2(4, -2)) > 120.0:
					continue
				var alto := 0.34 * (0.85 + 0.9 * r.randf())
				punti.append(Transform3D(Basis.from_scale(Vector3.ONE * alto), Vector3(p.x, quota(p.x, p.y) - 0.02, p.y)))
	for i in range(punti.size() - 1, 0, -1):
		var j := r.randi_range(0, i)
		var x := punti[i]
		punti[i] = punti[j]
		punti[j] = x
	punti.resize(mini(punti.size(), 1800 if leggera else 3800))
	return punti


## Segmenti di muretto a secco (3,2 m) lungo i confini degli appezzamenti, con qualche varco
static func muretti(leggera: bool) -> Array[Transform3D]:
	var r := _caso(23)
	var fuori: Array[Transform3D] = []
	var limite := 62.0 if leggera else 90.0
	var interno := MASSERIA.grow(3.0)
	for ci in range(-7, 8):
		for ck in range(-10, 6):
			# due lati per appezzamento: in basso (lungo x) e a sinistra (lungo z)
			for lato in 2:
				var lungo := PASSO.x if lato == 0 else PASSO.y
				var n := int(ceil(lungo / 3.2))
				# non ogni confine ha il suo muretto, sennò dall'alto la campagna è un quaderno a quadretti
				var senza := r.randf() < 0.45
				for i in n:
					var d := (i + 0.5) * lungo / n
					var qx := ci * PASSO.x + (d if lato == 0 else 0.0)
					var qy := ck * PASSO.y + (0.0 if lato == 0 else d)
					var p := mondo(ck, qx, qy)
					var salta := r.randf() < 0.1
					var alto := r.randf_range(0.85, 1.15)
					if senza or salta or interno.has_point(p) or p.y > Quote.COSTA_Z - 5.0 or p.length() > limite:
						continue
					var p2 := mondo(ck, qx + (1.0 if lato == 0 else 0.0), qy + (0.0 if lato == 0 else 1.0))
					var verso := p2 - p
					var base := Basis(Vector3.UP, atan2(-verso.y, verso.x)).scaled_local(Vector3(lungo / n / 3.2 * 1.03, alto, 1.0))
					fuori.append(Transform3D(base, Vector3(p.x, quota(p.x, p.y) - 0.04, p.y)))
	return fuori


## Segmenti (2,4 m) dei filari di vigna in metà degli appezzamenti arati
static func filari(leggera: bool) -> Array[Transform3D]:
	var r := _caso(31)
	var fuori: Array[Transform3D] = []
	var limite := 80.0 if leggera else 130.0
	var interno := MASSERIA.grow(4.0)
	for ci in range(-7, 8):
		for ck in range(-10, 6):
			var t := tipo(ci, ck)
			if t >= 0.21:
				continue
			for riga in 6:
				for i in 9:
					var qx := ci * PASSO.x + 2.6 + i * 2.4
					var qy := ck * PASSO.y + 2.4 + riga * 2.6
					var p := mondo(ck, qx, qy)
					var alto := r.randf_range(0.88, 1.12)
					if interno.has_point(p) or p.y > Quote.COSTA_Z - 6.0 or p.length() > limite:
						continue
					var verso := mondo(ck, qx + 1.0, qy) - p
					var base := Basis(Vector3.UP, atan2(-verso.y, verso.x) + (PI if r.randf() < 0.5 else 0.0)).scaled_local(Vector3(1, alto, 1))
					fuori.append(Transform3D(base, Vector3(p.x, quota(p.x, p.y) - 0.03, p.y)))
	return fuori
