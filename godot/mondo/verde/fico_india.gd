extends RefCounted
## Il fico d'India fatto in codice: pale lisce e spesse, col bordo tondo, che nascono l'una dall'orlo dell'altra in
## ventagli leggibili; al piede le vecchie, ingrossate e legnose, fanno da tronco; in cima le nuove, verde tenero.
## Spine sull'orlo, frutti a corona d'estate e d'autunno, fiori gialli in primavera. Due forme: intera (172 triangoli
## a pala, spine comprese) e lontana (20). I posti restano quelli di vegetazione.glb.

const C := preload("res://mondo/verde/costruttore.gd")

## verdi glauchi e cerosi (sRGB): il verde acceso, al sole, pareva plastica
const VECCHIA := Color(0.50, 0.54, 0.43)
const ADULTA := Color(0.46, 0.55, 0.46)
const NUOVA := Color(0.58, 0.66, 0.44)
const SPINA := Color(0.86, 0.79, 0.58)
# i colori veri dei fichi d'India maturi: arancio, porpora, giallo oro e rosso mattone
const FRUTTI: Array[Color] = [Color(0.91, 0.52, 0.13), Color(0.70, 0.20, 0.32), Color(0.93, 0.72, 0.20), Color(0.82, 0.33, 0.15)]
const QUANTE := 19 ## pale in piedi (più una caduta)
const LATI := 16
## anelli di ogni faccia, dall'orlo al centro: [quanto verso l'orlo, quanta parte dello spessore]
const ANELLI := [Vector2(0.91, 0.62), Vector2(0.60, 0.95)]


## → {"pale", "lontane", "frutti", "fiori"}
static func pianta(seme: int) -> Dictionary:
	var caso := RandomNumberGenerator.new()
	caso.seed = seme
	var pale: Array[Dictionary] = []
	var giro := caso.randf() * TAU
	for i in 3: # il piede: tre pale piantate, aperte a ventaglio, ognuna col suo verso
		var a := giro + i * TAU / 3.0 + caso.randf_range(-0.3, 0.3)
		var fuori := Vector3(cos(a), 0, sin(a))
		var su := (Vector3.UP + fuori * caso.randf_range(0.3, 0.6)).normalized()
		var normale := fuori.rotated(Vector3.UP, caso.randf_range(-0.6, 0.6))
		pale.append(_pala(fuori * 0.13 - Vector3(0, 0.08, 0), su, normale, caso.randf_range(0.54, 0.62), VECCHIA, 0, caso))
	_cresci(pale, caso)
	# una pala caduta a terra accanto al piede
	var lato := Vector3(cos(giro + 1.0), 0, sin(giro + 1.0))
	pale.append(_pala(lato * 0.62 + Vector3(0, 0.02, 0), (lato + Vector3(0, 0.06, 0)).normalized(), Vector3(0.1, 1, 0.05), 0.36, VECCHIA.darkened(0.12), 0, caso))

	var intera := C.new()
	var lontana := C.new()
	var frutti := C.new()
	var fiori := C.new()
	for p in pale:
		_maglia_pala(intera, p, LATI, true)
		_spine(intera, p, caso)
		_maglia_pala(lontana, p, 10, false)
	var cime := pale.filter(func(p: Dictionary) -> bool: return p.livello >= 1 and not p.figli and (p.su as Vector3).y > 0.3)
	for i in cime.size():
		var p: Dictionary = cime[i]
		if i < 7: # sette pale cariche per pianta: bastano a dare il colore
			_frutti(frutti, p, caso)
		if i % 3 != 2 and i < 9:
			_fiori(fiori, p, caso)
	return {"pale": intera.maglia(), "lontane": lontana.maglia(), "frutti": frutti.maglia(), "fiori": fiori.maglia()}


static func _pala(base: Vector3, su: Vector3, normale: Vector3, lungo: float, colore: Color, livello: int, caso: RandomNumberGenerator) -> Dictionary:
	var z := (normale - su * su.dot(normale)).normalized()
	var x := su.cross(z).normalized()
	return {"base": base, "x": x, "su": su, "z": z, "l": lungo, "w": lungo * caso.randf_range(0.68, 0.80),
		"t": lungo * (0.095 if livello == 0 else 0.072), "colore": colore, "livello": livello, "figli": false,
		"uv": Vector2(caso.randf(), caso.randf())}


## Le pale crescono a piani (prima tutte le figlie del piede, poi le nipoti…): così la pianta resta tonda e piena
static func _cresci(pale: Array[Dictionary], caso: RandomNumberGenerator) -> void:
	var i := 0
	while i < pale.size() and pale.size() < QUANTE:
		var p: Dictionary = pale[i]
		i += 1
		var livello: int = p.livello + 1
		var figli := 2 if livello == 1 or caso.randf() < 0.4 else 1
		for k in figli:
			if pale.size() >= QUANTE:
				break
			# dall'orlo alto della madre, una a destra e una a sinistra
			var t := PI * (1.0 + (k - (figli - 1) * 0.5) * 0.52 + caso.randf_range(-0.12, 0.12))
			var punto := _orlo(p, t)
			var dentro: Vector3 = p.base + p.su * p.l * 0.5
			var fuori := (punto - dentro).normalized()
			var su := (fuori + Vector3.UP * 0.85 + Vector3(caso.randfn(), 0, caso.randfn()) * 0.14).normalized()
			su.y = maxf(su.y, 0.4)
			su = su.normalized()
			# quasi sullo stesso piano della madre, girata di poco: è quello che fa «leggere» le pale
			var girata: Vector3 = (p.z as Vector3).rotated(su, caso.randf_range(-0.6, 0.6))
			var colore := ADULTA if livello < 3 else NUOVA
			colore = colore.lerp(NUOVA, caso.randf() * 0.22 * livello)
			var lungo: float = p.l * caso.randf_range(0.82, 0.94)
			pale.append(_pala(punto - fuori * 0.04, su, girata, lungo, colore, livello, caso))
			p.figli = true


## Il punto dell'orlo all'angolo t (0 = il piede, PI = la cima): ovale rovesciato, più largo in alto
static func _orlo(p: Dictionary, t: float) -> Vector3:
	var y: float = p.l * 0.5 * (1.0 - cos(t))
	var stretto := 0.42 + 0.58 * smoothstep(0.0, 0.42, y / p.l)
	var x: float = p.w * 0.5 * sin(t) * (1.0 - 0.16 * cos(t)) * stretto
	return p.base + p.x * x + p.su * y


## Il colore di un punto della pala; l'alfa dice quanto è ancora fresca: al piede e sulle giunture è legnosa
static func _tinta_pala(p: Dictionary, q: Vector3, c: Color) -> Color:
	var alto := clampf((q - (p.base as Vector3)).dot(p.su) / float(p.l), 0.0, 1.0)
	c.a = smoothstep(-0.05, 0.3, alto)
	if p.livello == 0:
		c.a *= 0.55
	return c


static func _maglia_pala(st: C, p: Dictionary, lati: int, gonfia: bool) -> void:
	var centro: Vector3 = p.base + p.su * p.l * 0.55
	var c: Color = p.colore
	var u0: Vector2 = p.uv
	var orlo := st.v.size()
	for i in lati:
		var q := _orlo(p, TAU * i / lati)
		var d := q - centro
		st.vertice(q, d, u0 + Vector2(d.dot(p.x), d.dot(p.su)), _tinta_pala(p, q, c.lightened(0.09)))
	for faccia: float in [1.0, -1.0]:
		var fuori := orlo # l'anello da cui si parte
		if gonfia:
			for anello: Vector2 in ANELLI:
				var primo := st.v.size()
				for i in lati:
					var q := centro.lerp(_orlo(p, TAU * i / lati), anello.x)
					var d := q - centro
					# la normale gira dal piatto della faccia verso l'orlo: il bordo viene tondo, non a spigoli
					var nn: Vector3 = p.z * faccia * (1.0 - anello.x * 0.55) + d.normalized() * anello.x * anello.x * 0.85
					st.vertice(q + p.z * p.t * anello.y * faccia, nn, u0 + Vector2(d.dot(p.x) * faccia, d.dot(p.su)), _tinta_pala(p, q, c))
				for i in lati:
					var j := (i + 1) % lati
					st.idx.append_array(PackedInt32Array([fuori + i, primo + i, primo + j, fuori + i, primo + j, fuori + j]))
				fuori = primo
		var cima := st.vertice(centro + p.z * p.t * faccia, p.z * faccia, u0, _tinta_pala(p, centro, c.darkened(0.05)))
		for i in lati:
			st.triangolo(fuori + i, cima, fuori + (i + 1) % lati)


## Sei spine chiare sull'orlo: non si contano, ma il profilo non è più quello di una paletta di gomma
static func _spine(st: C, p: Dictionary, caso: RandomNumberGenerator) -> void:
	var centro: Vector3 = p.base + p.su * p.l * 0.55
	for i in 6:
		var t := PI * (0.45 + 1.1 * (i + caso.randf_range(0.2, 0.8)) / 6.0)
		var q := _orlo(p, t)
		var fuori := (q - centro).normalized()
		var lato := fuori.cross(p.z).normalized() * 0.004
		var punta: Vector3 = q + fuori * 0.028 + (p.z as Vector3) * caso.randf_range(-0.016, 0.016)
		var a := st.vertice(q - lato, fuori, Vector2.ZERO, SPINA)
		st.vertice(q + lato, fuori, Vector2.ZERO, SPINA)
		st.vertice(punta, fuori, Vector2.ZERO, SPINA)
		st.triangolo(a, a + 1, a + 2)


## I frutti in corona sull'orlo alto della pala: verdastri all'attacco, maturi in punta
static func _frutti(st: C, p: Dictionary, caso: RandomNumberGenerator) -> void:
	var quanti := caso.randi_range(3, 4)
	var colore: Color = FRUTTI[caso.randi() % FRUTTI.size()]
	for i in quanti:
		var t := PI * (0.68 + 0.64 * (i + caso.randf_range(0.2, 0.8)) / quanti)
		var q := _orlo(p, t)
		var fuori := ((q - (p.base + p.su * p.l * 0.45) as Vector3).normalized() + Vector3.UP * 0.5).normalized()
		var assi := Basis(Vector3.UP.cross(fuori).normalized() if absf(fuori.y) < 0.98 else Vector3.RIGHT, acos(clampf(fuori.y, -1.0, 1.0)))
		var c := colore.lerp(FRUTTI[caso.randi() % FRUTTI.size()], caso.randf() * 0.35)
		c.a = 0.62
		var verde := c.lerp(Color(0.5, 0.56, 0.22), 0.6)
		verde.a = c.a
		st.palla(q + fuori * 0.045, Vector3(0.036, 0.058, 0.036), 4, 6, verde, c, 0, 0.0, assi)


static func _fiori(st: C, p: Dictionary, caso: RandomNumberGenerator) -> void:
	for i in caso.randi_range(2, 4):
		var t := PI * caso.randf_range(0.75, 1.25)
		var q := _orlo(p, t)
		var fuori := (q - (p.base + p.su * p.l * 0.55) as Vector3).normalized()
		var lato := fuori.cross(p.z).normalized()
		var centro := q + fuori * 0.035
		for k in 5: # cinque petali a coppa dal calice verde
			var a := k * TAU / 5.0 + caso.randf() * 0.3
			var raggio: Vector3 = lato * cos(a) + (p.z as Vector3) * sin(a)
			var punta := centro + raggio * 0.052 + fuori * 0.035
			st.nastro(PackedVector3Array([centro - fuori * 0.025, centro.lerp(punta, 0.6) + fuori * 0.012, punta]), 0.042, Color(0.5, 0.56, 0.14), Color(1.0, 0.84, 0.16))
