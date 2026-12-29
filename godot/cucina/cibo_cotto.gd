extends RefCounted
## La carne (cruda e rosolata), le patate e le cipolle cotte e i carciofi: i pezzi grandi, che si guardano da vicino.
## Le usa `cibo.gd` (`maglia`); stanno qui perché quel file è già lungo. La carne cotta è bruna, con la crosticina e
## l'osso che sporge: quella cruda, liscia e rossa, servita in tavola pareva prosciutto.

const Cibo := preload("res://cucina/cibo.gd")


## Un pezzo di agnello o di coniglio con l'osso: cruda è rosa scuro col grasso, `cotta` è rosolata e laccata.
## Il pezzo è tagliato a tocchi, e l'osso segato spunta appena: lungo e col nodo in punta pareva una coscia di pollo.
static func carne(cotta: bool) -> ArrayMesh:
	var forma := Cibo._rumore(11, 36.0)
	var chiazze := Cibo._rumore(12, 48.0)
	var punto := func(i: int, a: float) -> Vector3:
		# i poli del pezzo stanno ai capi (lungo x), sennò in cima si vedeva la stella delle facce
		var t := -PI / 2.0 + PI * i / 14.0
		var q := Vector3(sin(t), cos(t) * sin(a), cos(t) * cos(a))
		q = Vector3(signf(q.x) * pow(absf(q.x), 0.62), signf(q.y) * pow(absf(q.y), 0.7), signf(q.z) * pow(absf(q.z), 0.66))
		var p := q * Vector3(0.027, 0.018, 0.023)
		return p * (1.0 + forma.get_noise_3dv(p) * 0.22 + chiazze.get_noise_3dv(p * 1.6) * 0.05)
	var tinta := func(p: Vector3) -> Color:
		var k := clampf(0.5 + forma.get_noise_3dv(p * 1.5) * 1.4, 0.0, 1.0)
		var grasso := clampf((p.z - 0.0165 + forma.get_noise_3dv(p * 3.0) * 0.008) * 260.0, 0.0, 1.0)  # la falda su un fianco
		if cotta:
			# rosolata: bruno caldo, più dorata sopra, con le macchie scure dove ha toccato il fondo
			var c := Color("4f1d0c").lerp(Color("86391a"), k)
			c = c.lerp(Color("b06a30"), clampf(p.y * 30.0 + chiazze.get_noise_3dv(p) * 1.8 - 0.45, 0.0, 0.8))
			c = c.lerp(Color("d3a467"), grasso * 0.8)
			return c.lerp(Color("3a1606"), clampf(-chiazze.get_noise_3dv(p * 1.4) * 4.0 - 0.7, 0.0, 0.75))
		var cruda := Color("8a3a34").lerp(Color("bd6a60"), k)
		cruda = cruda.lerp(Color("efdcc8"), grasso)
		return cruda.lerp(Color("e6cfc0"), clampf(absf(chiazze.get_noise_3dv(p)) * -8.0 + 0.9, 0.0, 0.7))
	var st := SurfaceTool.new()
	st.append_from(Cibo._solido(15, 20, punto, tinta), 0, Transform3D.IDENTITY)
	# l'osso: una sezione corta, schiacciata, col taglio piatto e il midollo scuro
	var osso := Color("d9bd8c") if cotta else Color("efe4d2")
	var midollo := Color("6b351c") if cotta else Color("8e463c")
	var profilo := [Vector2(0.012, 0.0072), Vector2(0.035, 0.0074), Vector2(0.0385, 0.007), Vector2(0.0388, 0.004),
		Vector2(0.039, 0.0038), Vector2(0.0391, 0.0002)]
	var fusto := func(i: int, a: float) -> Vector3:
		var v: Vector2 = profilo[i]
		return Vector3(v.x, sin(a) * v.y * 0.66 + 0.001, cos(a) * v.y * 1.34 - 0.004)
	var avorio := func(p: Vector3) -> Color:
		if p.x > 0.0387:  # la faccia segata
			return midollo if Vector2((p.y - 0.001) / 0.66, (p.z + 0.004) / 1.34).length() < 0.0041 else osso
		return Color("8a5a2a" if cotta else "c9a796").lerp(osso, clampf((p.x - 0.02) * 110.0, 0.0, 1.0))
	st.append_from(Cibo._solido(profilo.size(), 12, fusto, avorio), 0, Transform3D.IDENTITY)
	return st.commit()


## La cozza sul mezzo guscio: scura fuori, col bordo di madreperla e il frutto arancio
static func cozza() -> ArrayMesh:
	var mezza := func(t: float) -> float:  # a punta dalla cerniera, larga e tonda in fondo
		return 0.0125 * pow(maxf(0.0, sin(PI * pow(clampf(t * 0.98 + 0.01, 0.0, 1.0), 1.35))), 0.7) + 0.0004
	var punto := func(i: int, a: float) -> Vector3:
		var t := i / 16.0
		var r: float = mezza.call(t)
		var su := sin(a) * r * 0.62
		if su > 0.0:  # la faccia aperta: il guscio è un piatto, il frutto si gonfia in mezzo
			var dentro := 1.0 - Vector2(((t - 0.5) * 0.058 - 0.007) / 0.016, (cos(a) * r - 0.001) / 0.0068).length_squared()
			su = 0.0004 + 0.0048 * sqrt(maxf(0.0, dentro))
		return Vector3((t - 0.5) * 0.058, su, cos(a) * r)
	var tinta := func(p: Vector3) -> Color:
		if p.y < 0.0:
			return Color("10131f").lerp(Color("333c5c"), clampf(absf(p.z) * 70.0 - 0.3, 0.0, 0.5))
		var d := Vector2((p.x - 0.007) / 0.016, (p.z - 0.001) / 0.0068).length()
		if d > 1.0:  # l'interno del guscio, blu madreperla scuro
			return Color("1a1f33").lerp(Color("4d567a"), clampf(1.5 - d, 0.0, 1.0))
		var frutto := Color("f0a040").lerp(Color("c9701e"), clampf(d * 1.6 - 0.6, 0.0, 1.0))
		# la piega scura in mezzo: senza, il frutto tondo nel guscio pareva un'iride
		return frutto.lerp(Color("6e3410"), clampf(1.0 - absf(p.z - 0.001 - sin(p.x * 260.0) * 0.0012) / 0.0016, 0.0, 0.8))
	return Cibo._solido(17, 20, punto, tinta)


## La fetta di patata sottile, cruda: chiara in mezzo, con l'orlo più giallo
static func fetta_patata() -> ArrayMesh:
	var punto := func(i: int, a: float) -> Vector3:
		var v: Vector2 = [Vector2(0.0004, -0.0011), Vector2(0.0232, -0.0011), Vector2(0.0245, 0.0), Vector2(0.0232, 0.0011),
			Vector2(0.012, 0.0012), Vector2(0.0004, 0.0012)][i]
		return Vector3(cos(a) * v.x * (1.0 + 0.07 * sin(a * 3.0)), v.y, sin(a) * v.x * 0.82)
	var tinta := func(p: Vector3) -> Color:
		var k := Vector2(p.x, p.z).length() / 0.022
		if k > 1.02:
			return Color("9a6f33")  # il filo di buccia: senza, parevano mezze uova
		return Color("f0dc96").lerp(Color("d3a23c"), clampf(k * 1.6 - 0.7, 0.0, 1.0))
	return Cibo._solido(6, 18, punto, tinta)


## La fetta di zucchina: tonda, con la buccia scura, la polpa chiara e i semi in mezzo
static func fetta_zucchina() -> ArrayMesh:
	var punto := func(i: int, a: float) -> Vector3:
		var v: Vector2 = [Vector2(0.0004, -0.0012), Vector2(0.0185, -0.0012), Vector2(0.0198, 0.0), Vector2(0.0185, 0.0012),
			Vector2(0.0115, 0.0013), Vector2(0.006, 0.0013), Vector2(0.0004, 0.0013)][i]
		return Vector3(cos(a) * v.x, v.y, sin(a) * v.x)
	var tinta := func(p: Vector3) -> Color:
		var r := Vector2(p.x, p.z).length()
		if r > 0.0182:
			return Color("2f5a1e")
		if r < 0.012 and absf(sin(atan2(p.z, p.x) * 4.0)) > 0.7:
			return Color("cdbd72")  # i semi
		return Color("e6edb8").lerp(Color("b4cf7c"), clampf(r * 140.0 - 1.6, 0.0, 1.0))
	return Cibo._solido(7, 24, punto, tinta)


## La patata fritta o arrosto: spicchio dorato con le punte e le facce più brune
static func patata_rosolata() -> ArrayMesh:
	var bozzi := Cibo._rumore(13, 34.0)
	var crosta := Cibo._rumore(14, 75.0)
	var punto := func(i: int, a: float) -> Vector3:
		var t := -PI / 2.0 + PI * i / 8.0
		var q := Vector3(cos(t) * cos(a), sin(t), cos(t) * sin(a))
		q = Vector3(signf(q.x) * pow(absf(q.x), 0.7), signf(q.y) * pow(absf(q.y), 0.7), signf(q.z) * pow(absf(q.z), 0.7))
		var p := q * Vector3(0.021, 0.0135, 0.016)
		return p * (1.0 + bozzi.get_noise_3dv(p) * 0.3)
	var tinta := func(p: Vector3) -> Color:
		var c := Color("c98f34").lerp(Color("e8bd5e"), clampf(0.5 + bozzi.get_noise_3dv(p * 2.0) * 1.3, 0.0, 1.0))
		return c.lerp(Color("8c4a12"), clampf(crosta.get_noise_3dv(p) * 3.2 - 0.25, 0.0, 0.85))
	return Cibo._solido(9, 14, punto, tinta)


## La cipolla stufata a lungo: l'arco si ammoscia e prende il color ambra
static func cipolla_cotta() -> ArrayMesh:
	var asse := func(t: float) -> Vector3:
		return Vector3((cos(t * 2.6 - 1.3) - 0.7) * 0.02, sin(t * 9.0) * 0.0006, sin(t * 2.6 - 1.3) * 0.02 + sin(t * 7.0) * 0.002)
	var traverso := func(t: float) -> Vector3: return Vector3(0.0027, 0.0004, 0) * (sin(PI * t) + 0.2)
	return Cibo.nastro(12, asse, traverso, Color("b9743a"), Color("8a4a1e"))


## Una brattea del carciofo: larga e tonda in basso, a punta in cima, a cucchiaio; verde alla base, viola in punta.
## Lunga lungo y, la faccia di fuori verso +z
static func _brattea(lungo: float, largo: float, seme: int) -> ArrayMesh:
	var grana := Cibo._rumore(17 + seme, 110.0)
	var passi := 8
	var lati := [-1.0, -0.66, -0.33, 0.0, 0.33, 0.66, 1.0]
	var n := lati.size()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in passi + 1:
		var t := float(i) / passi
		var mezzo := largo / 2.0 * sin(PI * (0.3 + 0.7 * pow(t, 1.25))) + 0.0004 * (1.0 - t)
		for k: float in lati:
			# il dorso gonfio, l'orlo che rientra, la punta che si piega in dentro
			var z := (1.0 - k * k) * largo * 0.2 - t * t * t * lungo * 0.12
			var p := Vector3(k * mezzo, t * lungo, z)
			var c := Color("8c9c4c").lerp(Color("4f6a2e"), clampf(t * 1.5 - 0.1, 0.0, 1.0))
			c = c.lerp(Color("5a2e52"), clampf((t - 0.62) * 3.0, 0.0, 0.9))
			c = c.lightened(0.22 if k == 0.0 and t < 0.7 else 0.0)  # la costa chiara
			c = c.lightened(0.18 if absf(k) > 0.9 and t < 0.62 else 0.0)  # l'orlo che stacca una foglia dall'altra
			st.set_color(c.darkened(clampf(grana.get_noise_3dv(p) * 0.35, -0.1, 0.18)))
			st.add_vertex(p)
	for i in passi:
		for j in n - 1:
			var a := i * n + j
			for v: int in [a, a + n, a + 1, a + 1, a + n, a + n + 1]:
				st.add_index(v)
	st.generate_normals()
	return st.commit()


## Il carciofo intero: quattro giri di brattee che si coprono, chiusi in cima, e il gambo
static func carciofo_intero() -> ArrayMesh:
	var st := SurfaceTool.new()
	var cuore := Cibo._palla(Vector3(0.017, 0.022, 0.017), Color("5c6e30"), Color("7f9046"), 0.08, 43, 12)
	st.append_from(cuore, 0, Transform3D(Basis.IDENTITY, Vector3(0, 0.0, 0)))
	# [quante, raggio della base, quota della base, lunghezza, larghezza, apertura in gradi (positiva = in fuori)]
	var giri := [[8, 0.015, -0.022, 0.034, 0.024, 24.0], [8, 0.015, -0.012, 0.035, 0.022, 10.0],
		[7, 0.012, -0.001, 0.033, 0.019, -5.0], [5, 0.007, 0.01, 0.027, 0.015, -12.0]]
	for g in giri.size():
		var d: Array = giri[g]
		var foglia := _brattea(d[3], d[4], g)
		for i in int(d[0]):
			var a := TAU * (i + 0.5 * (g % 2)) / int(d[0]) + 0.12 * Cibo.caso(i + g * 9, 5)
			var su := Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, deg_to_rad(float(d[5]) + 5.0 * Cibo.caso(i + g * 9, 6)))
			st.append_from(foglia, 0, Transform3D(su, Vector3(sin(a), 0, cos(a)) * float(d[1]) + Vector3(0, d[2], 0)))
	var gambo := func(i: int, a: float) -> Vector3:
		var r: float = [0.0006, 0.0056, 0.005, 0.006, 0.009][i]
		return Vector3(cos(a) * r + [0.004, 0.004, 0.002, 0.0, 0.0][i], [-0.046, -0.046, -0.036, -0.027, -0.02][i], sin(a) * r)
	var verde := func(p: Vector3) -> Color: return Color("6e8238") if p.y > -0.044 else Color("cfd59a")
	st.append_from(Cibo._solido(5, 10, gambo, verde), 0, Transform3D.IDENTITY)
	return st.commit()


## Lo spicchio di carciofo cotto: il cuore tondo col pezzo di gambo, le punte delle foglie in fondo. Da una parte
## il taglio (le foglie una dentro l'altra), dall'altra il dorso a squame
static func spicchio_cotto() -> ArrayMesh:
	var chiazze := Cibo._rumore(18, 90.0)
	var punto := func(i: int, a: float) -> Vector3:
		var t := i / 14.0
		var squama := 1.0 + 0.09 * fposmod(t * 3.4 + 0.45 * absf(sin(a * 2.0)), 1.0)
		var r := (0.016 * pow(maxf(0.0, sin(PI * pow(t, 0.66))), 0.75) + 0.0008) * squama
		return Vector3(cos(a) * r, minf(0.0025, -sin(a) * r * 0.75), (0.5 - t) * 0.048)
	var tinta := func(p: Vector3) -> Color:
		var t := 0.5 - p.z / 0.048
		var bruciato := chiazze.get_noise_3dv(p)
		if p.y >= 0.0024:  # la faccia tagliata
			# le foglie una dentro l'altra fanno delle V verso il gambo, il cuore è chiaro e pieno
			var v := p.z + absf(p.x) * 1.7
			var c := Color("b3a24a").lerp(Color("7d7422"), smoothstep(0.6, 0.95, fposmod(v * 92.0, 1.0)))
			c = c.lerp(Color("d9c675"), clampf((0.46 - t) * 4.0 - absf(p.x) * 90.0 + 0.4, 0.0, 1.0))
			return c.lerp(Color("8a5418"), clampf(bruciato * 3.2 - 0.35 + absf(p.x) * 60.0 - 0.45, 0.0, 0.85))
		var squama := fposmod(t * 3.4 + 0.45 * absf(sin(atan2(-p.y, p.x) * 2.0)), 1.0)
		var fuori := Color("9a9a44").lerp(Color("55581f"), smoothstep(0.3, 1.0, squama))
		return fuori.lerp(Color("6a3a22"), clampf((t - 0.72) * 3.4 + bruciato * 1.5, 0.0, 0.8))
	var st := SurfaceTool.new()
	st.append_from(Cibo._solido(15, 16, punto, tinta), 0, Transform3D.IDENTITY)
	var gambo := func(i: int, a: float) -> Vector3:
		var r: float = [0.0062, 0.005, 0.0044, 0.0003][i]
		return Vector3(cos(a) * r, -sin(a) * r * 0.75, [0.02, 0.029, 0.036, 0.0368][i])
	var chiaro := func(p: Vector3) -> Color: return Color("cfc06e") if p.z > 0.035 else Color("8f9240")
	st.append_from(Cibo._solido(4, 10, gambo, chiaro), 0, Transform3D.IDENTITY)
	return st.commit()


## La fiorentina: una fetta alta col suo filo di grasso, i segni della brace e l'osso a T appoggiato sopra
static func bistecca() -> ArrayMesh:
	var orlo := func(a: float) -> float: return 1.0 + 0.12 * sin(a * 2.0 + 0.7) + 0.06 * sin(a * 3.0)
	var punto := func(i: int, a: float) -> Vector3:
		# giri fitti fino in mezzo alla faccia di sopra: con un giro solo i colori si spalmavano a spicchi (pareva una crostata)
		var q := i / 3.0 * 0.95 if i < 4 else (1.0 if i < 6 else 0.96 * (1.0 - (i - 6) / 19.0))
		var y := -0.009 if i < 4 else (-0.004 if i == 4 else (0.005 if i == 5 else 0.009))
		var k: float = q * orlo.call(a)
		return Vector3(cos(a) * k * 0.06, y, sin(a) * k * 0.045)
	var tinta := func(p: Vector3) -> Color:
		var piatto := Vector2(p.x / 0.06, p.z / 0.045)
		if piatto.length() / float(orlo.call(piatto.angle())) > 0.88:
			return Color("e2c394")
		var riga := fposmod(p.x + p.z * 0.7, 0.022)
		return Color("3a190b") if riga < 0.006 else Color("8a4020").lerp(Color("6c2c14"), clampf(sin(p.x * 300.0) * sin(p.z * 380.0), 0.0, 1.0))
	var st := SurfaceTool.new()
	st.append_from(Cibo._solido(26, 60, punto, tinta), 0, Transform3D.IDENTITY)
	# l'osso: il gambo lungo e la testa di traverso, pezzi a parte coi bordi netti
	var osso := Color("efe5cd")
	var gambo := func(t: float) -> Vector3: return Vector3(-0.008, 0.0099, lerpf(-0.027, 0.026, t))
	var largo_gambo := func(t: float) -> Vector3: return Vector3(0.0036 - 0.0018 * t, 0, 0)
	st.append_from(Cibo.nastro(8, gambo, largo_gambo, osso, osso.darkened(0.16)), 0, Transform3D.IDENTITY)
	var testa := func(t: float) -> Vector3: return Vector3(lerpf(-0.03, 0.016, t), 0.01, -0.027)
	var largo_testa := func(t: float) -> Vector3: return Vector3(0, 0, 0.0044 - 0.0014 * sin(PI * t))
	st.append_from(Cibo.nastro(8, testa, largo_testa, osso, osso.darkened(0.16)), 0, Transform3D.IDENTITY)
	return st.commit()


# ---------------------------------------------------------------- il mare


## Un pesciolino intero coricato sul fianco: dorso scuro, ventre chiaro, occhio e coda (testa verso +x)
static func _intero(dorso: Color, ventre: Color, riga: Color) -> ArrayMesh:
	var punto := func(i: int, a: float) -> Vector3:
		var t := i / 21.0
		var r := pow(sin(PI * clampf(t * 0.9 + 0.07, 0.0, 1.0)), 0.8)
		return Vector3(lerpf(-0.03, 0.034, t), sin(a) * 0.0062 * r, cos(a) * 0.012 * r)
	var tinta := func(p: Vector3) -> Color:
		if Vector2(p.x - 0.022, p.z + 0.002).length() < 0.0031:
			return Color("15110e")
		var c := dorso.lerp(ventre, clampf(0.5 + p.z * 85.0, 0.0, 1.0))
		return c.lerp(riga, clampf(1.0 - absf(p.z - 0.001) / 0.0022, 0.0, 0.8))
	var st := SurfaceTool.new()
	st.append_from(Cibo._solido(22, 18, punto, tinta), 0, Transform3D.IDENTITY)
	var asse := func(t: float) -> Vector3: return Vector3(-0.027 - t * 0.018, 0.001, 0)
	var traverso := func(t: float) -> Vector3: return Vector3(0, 0, 0.0025 + t * 0.0105)
	st.append_from(Cibo.nastro(4, asse, traverso, dorso, dorso.darkened(0.2)), 0, Transform3D.IDENTITY)
	return st.commit()


static func pesce() -> ArrayMesh:
	return _intero(Color("56707e"), Color("e9e4da"), Color("98a9b0"))


static func triglia() -> ArrayMesh:
	return _intero(Color("b5432f"), Color("f0a98c"), Color("e3a33a"))


## Il pezzo di baccalà: polpa bianca a lamelle, la pelle grigia su un fianco
static func baccala() -> ArrayMesh:
	var punto := func(i: int, a: float) -> Vector3:
		var t := -PI / 2.0 + PI * i / 14.0
		var q := Vector3(cos(t) * cos(a), sin(t), cos(t) * sin(a))
		q = Vector3(signf(q.x) * pow(absf(q.x), 0.6), signf(q.y) * pow(absf(q.y), 0.6), signf(q.z) * pow(absf(q.z), 0.6))
		return q * Vector3(0.022, 0.01, 0.015)
	var tinta := func(p: Vector3) -> Color:
		if p.z < -0.012:
			return Color("7d8580")
		return Color("f7f0e2").lerp(Color("d8c6a4"), clampf(sin(p.x * 620.0 + p.z * 160.0) * 2.0 - 1.0, 0.0, 1.0))
	return Cibo._solido(15, 24, punto, tinta)


## Un tubo che si assottiglia lungo un arco: braccio di polpo arricciato, gambero
static func _curvo(da: float, a_: float, giro: Callable, grosso: Callable, tinta: Callable) -> ArrayMesh:
	var centro := func(t: float) -> Vector3:
		var g := lerpf(da, a_, t)
		var r: float = giro.call(t)
		return Vector3(cos(g) * r, grosso.call(t), sin(g) * r)
	var punto := func(i: int, a: float) -> Vector3:
		var t := i / 20.0
		var c: Vector3 = centro.call(t)
		var avanti: Vector3 = (centro.call(minf(t + 0.02, 1.0)) as Vector3) - (centro.call(maxf(t - 0.02, 0.0)) as Vector3)
		var lato := avanti.cross(Vector3.UP).normalized()
		var raggio: float = grosso.call(t) if i > 0 and i < 20 else 0.0003
		return c + (lato * cos(a) + Vector3.UP * sin(a)) * raggio
	var colore := func(p: Vector3) -> Color: return tinta.call(p)
	return Cibo._solido(21, 12, punto, colore)


static func polpo() -> ArrayMesh:
	var giro := func(t: float) -> float: return lerpf(0.02, 0.006, t)
	var grosso := func(t: float) -> float: return lerpf(0.0062, 0.0018, t)
	var tinta := func(p: Vector3) -> Color:
		if p.y < 0.0035:
			return Color("e8d5d0")  # sotto, le ventose chiare
		return Color("8c3c50").lerp(Color("b8657a"), clampf(sin(p.x * 700.0) * sin(p.z * 700.0), 0.0, 1.0))
	return _curvo(0.0, 4.6, giro, grosso, tinta)


static func gambero() -> ArrayMesh:
	var giro := func(_t: float) -> float: return 0.017
	var grosso := func(t: float) -> float: return lerpf(0.0078, 0.0022, t * t)
	var tinta := func(p: Vector3) -> Color:
		var a := atan2(p.z, p.x)
		return Color("e4662a").lerp(Color("f8bd86"), clampf(sin(a * 14.0) * 1.6 - 0.4, 0.0, 1.0))
	return _curvo(0.0, 4.1, giro, grosso, tinta)


## La seppia a listarelle: un nastro bianco un poco arcuato
static func seppia() -> ArrayMesh:
	var asse := func(t: float) -> Vector3: return Vector3((t - 0.5) * 0.046, 0.003 + sin(PI * t) * 0.006, sin(t * 4.0) * 0.004)
	var traverso := func(_t: float) -> Vector3: return Vector3(0, 0, 0.0062)
	return Cibo.nastro(10, asse, traverso, Color("f8f3ea"), Color("ddcdb6"), 0.3)
