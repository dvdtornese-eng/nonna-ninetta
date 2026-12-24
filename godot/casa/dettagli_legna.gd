extends RefCounted
## La legna della cucina: la cesta delle fascine con le pigne, i ciocchi sotto la pentola e la legnaia sotto il forno.

const F := preload("res://casa/forme.gd")
const C := preload("res://casa/cose.gd")


## Il cesto tondo delle fascine accanto alla catasta: rametti di traverso e qualche pigna
static func cesta(o: F, dove: Vector3) -> void:
	o.appoggia(0.0, 0.12)
	C.cesto(o, dove, 0.235, 0.21, 0.05, true, Color(0.9, 0.72, 0.44))
	o.appoggia(-1000.0)
	var caso := RandomNumberGenerator.new()
	caso.seed = 12
	for k in 18:
		var an := caso.randf() * TAU
		var mezzo := dove + Vector3(caso.randf_range(-0.07, 0.07), 0.075 + 0.14 * k / 18.0, caso.randf_range(-0.07, 0.07))
		var verso := Vector3(cos(an), caso.randf_range(-0.12, 0.22), sin(an)).normalized() * caso.randf_range(0.1, 0.16)
		o.tubo(PackedVector3Array([mezzo - verso, mezzo + Vector3(0, caso.randf_range(-0.012, 0.012), 0), mezzo + verso]),
			PackedFloat32Array([0.011, 0.009, 0.006]), F.CORTECCIA, Color(0.86, 0.72, 0.5).darkened(caso.randf() * 0.3), 3)
	for k in 2:
		_pigna(o, dove + Vector3(cos(k * 2.6 + 0.4) * 0.09, 0.235 - 0.012 * k, sin(k * 2.6 + 0.4) * 0.09), Basis(Vector3(cos(k), 0, sin(k)), 0.7), k)


static func _pigna(o: F, dove: Vector3, giro: Basis, seme: int) -> void:
	var profilo := PackedVector2Array([Vector2(-0.05, 0.004), Vector2(-0.035, 0.032), Vector2(-0.01, 0.036), Vector2(0.015, 0.028),
		Vector2(0.038, 0.016), Vector2(0.055, 0.002)])
	var quote := PackedFloat32Array()
	for k in 10:
		quote.append(lerpf(-0.05, 0.055, k / 9.0))
	o.rivoluzione(Transform3D(giro, dove), quote, F.angoli(11),
		func(y: float, a: float) -> float: return F.curva(y, profilo) * (0.82 + 0.34 * fposmod(y * 90.0 + 0.5 * cos(a * 5.0 + seme), 1.0)),
		func(y: float, a: float) -> Color: return Color(0.66, 0.42, 0.2).lightened(0.35 * fposmod(y * 90.0 + 0.5 * cos(a * 5.0 + seme), 1.0)),
		F.CORTECCIA)


## I quattro ciocchi a raggiera sotto la pentola: corteccia fuori, la punta verso il fuoco carbonizzata
static func ceppi_fuoco(o: F) -> void:
	var sotto := Vector3(0.1, 0.45, -2.25)
	var k := 0
	for gradi: float in [160.0, 215.0, 95.0, 20.0]:
		var d := Vector3(cos(deg_to_rad(gradi)), 0.0, -sin(deg_to_rad(gradi)))
		var r := 0.047 + 0.01 * (k % 2)
		var lungo := 0.4 - 0.02 * k
		var x := d.cross(Vector3.UP).normalized()
		var t := Transform3D(Basis(x, d, x.cross(d)), sotto + d * 0.06 + Vector3(0, r + 0.004, 0))
		var quote := PackedFloat32Array([0.0, 0.015, 0.07, 0.13, 0.19, 0.27, lungo - 0.012, lungo])
		var storto := float(k) * 2.3
		var raggio := func(y: float, a: float) -> float:
			var base := r * (0.55 if y < 0.01 else (0.82 if y < 0.02 else 1.0))
			return base * (1.0 + 0.09 * sin(a * 3.0 + y * 21.0 + storto) + 0.05 * sin(a * 7.0 - y * 40.0))
		var tinta := func(y: float, a: float) -> Color:
			var scorza := Color(0.5, 0.36, 0.24).darkened(0.25 * RifattiCasa.caso(y * 9.0, a * 4.0, storto))
			var carbone := Color(0.09, 0.075, 0.07)
			if y < 0.075 and RifattiCasa.caso(a * 9.0, y * 70.0) > 0.72:
				carbone = Color(0.75, 0.22, 0.04)  # la brace fra le crepe
			return scorza.lerp(carbone, 1.0 - smoothstep(0.08, 0.2, y + 0.03 * sin(a * 4.0)))
		o.rivoluzione(t, quote, F.angoli(14), raggio, tinta, F.CORTECCIA)
		o.disco(Transform3D(t.basis, t * Vector3(0, lungo, 0)), r * 0.99, F.ANELLI, Color(0.85, 0.66, 0.42), 14)
		o.disco(Transform3D(Basis(x, -d, -x.cross(d)), t.origin), r * 0.55, F.LISCIO, Color(0.3, 0.09, 0.03), 10)
		k += 1


## La legna sotto il forno: ciocchi tondi e spaccati, di misure diverse, con le teste verso la stanza
static func legnaia(o: F) -> void:
	var caso := RandomNumberGenerator.new()
	caso.seed = 31
	o.appoggia(0.0, 0.1)
	var y := 0.0
	for fila in 4:
		var x := -3.08 + 0.03 * (fila % 2)
		var alta := 0.0
		while x < -2.34:
			var r := caso.randf_range(0.045, 0.064) * (0.9 if fila == 3 else 1.0)
			if x + 2.0 * r > -2.31:
				break
			var centro := Vector3(x + r, y + r, -1.35 + caso.randf_range(-0.025, 0.025))
			var asse := Vector3(caso.randf_range(-0.05, 0.05), 0.0, 1.0)
			if caso.randf() < 0.55:
				_spaccato(o, centro, asse, 0.43, r * 1.12, caso.randf() * TAU, caso.randf_range(0.85, 1.1))
			else:
				C.ciocco(o, centro, asse, 0.43, r, caso.randf_range(0.82, 1.08), false)
			x += 2.0 * r + 0.004
			alta = maxf(alta, r)
		y += alta * 1.72
	o.appoggia(-1000.0)


## Un quarto di ciocco: due facce spaccate di legno vivo, scheggiate, e la schiena di corteccia
static func _spaccato(o: F, centro: Vector3, asse: Vector3, lungo: float, r: float, giro: float, tinta: float) -> void:
	var z := asse.normalized()
	var x := Vector3.UP.cross(z).normalized()
	var u := x * cos(giro) + z.cross(x) * sin(giro)
	var v := z.cross(u)
	var seme := centro.x * 71.0 + centro.y * 37.0
	var legno := Color(0.82, 0.66, 0.44).lerp(Color(0.66, 0.56, 0.43), RifattiCasa.caso(seme)) * Color(tinta, tinta, tinta)
	var scorza := Color(0.44, 0.35, 0.27) * Color(tinta, tinta, tinta)
	var spigolo := -(u + v) * r * 0.42
	var sezione := PackedVector3Array([spigolo])
	for k in 5:
		var a := PI * 0.5 * k / 4.0
		sezione.append(spigolo + (u * cos(a) + v * sin(a)) * r * (1.24 + 0.18 * RifattiCasa.caso(k, seme)))
	var dietro := centro - z * lungo * 0.5
	var davanti := centro + z * lungo * 0.5
	for i in sezione.size():
		var a := sezione[i]
		var b := sezione[(i + 1) % sezione.size()]
		if i == 0 or i == sezione.size() - 1:
			# la faccia spaccata, a tre strisce: fibre chiare e scure
			for f in 3:
				var p0 := a.lerp(b, f / 3.0)
				var p1 := a.lerp(b, (f + 1) / 3.0)
				o.quadro(dietro + p0, dietro + p1, davanti + p1, davanti + p0, F.LEGNO, legno.darkened(0.2 * RifattiCasa.caso(f, seme, i)))
		else:
			o.quadro(dietro + a, dietro + b, davanti + b, davanti + a, F.CORTECCIA, scorza.darkened(0.25 * RifattiCasa.caso(i, seme)))
	for capo: Array in [[davanti, z]]:  # la testa di dietro sta nel buio del vano
		var n: Vector3 = capo[1]
		var c: Vector3 = capo[0] + sezione[0] + n * 0.001
		for i in range(1, sezione.size() - 1):
			var p: Vector3 = capo[0] + sezione[i]
			var q: Vector3 = capo[0] + sezione[i + 1]
			# il legno con gli anelli, e l'orlo di scorza
			var pd := c.lerp(p, 0.86) + n * 0.001
			var qd := c.lerp(q, 0.86) + n * 0.001
			o.spicchio([c, pd, qd], [Vector2(0.5, 0.5), Vector2(0.5, 0.5) + Vector2(0.4, 0).rotated(PI * 0.125 * (i - 1)),
				Vector2(0.5, 0.5) + Vector2(0.4, 0).rotated(PI * 0.125 * i)], n, F.ANELLI, [legno.darkened(0.25), legno, legno])
			o.quadro(pd, qd, q, p, F.LISCIO, scorza.darkened(0.2))
