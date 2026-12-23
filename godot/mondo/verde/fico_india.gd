extends RefCounted
## Il fico d'India fatto in codice: pale carnose e spesse che nascono l'una dall'orlo dell'altra, le vecchie al piede
## legnose e giallastre, le nuove verde tenero; frutti gialli, arancio e rossi d'estate e d'autunno, fiori gialli in
## primavera. Due forme: intera (72 triangoli a pala) e lontana (16). I posti restano quelli di vegetazione.glb.

const C := preload("res://mondo/verde/costruttore.gd")

const VECCHIA := Color(0.56, 0.53, 0.39)
const ADULTA := Color(0.47, 0.6, 0.47)
const NUOVA := Color(0.58, 0.7, 0.42)
# i colori veri dei fichi d'India maturi: arancio spento, porpora, giallo paglia e qualcuno ancora verde
const FRUTTI: Array[Color] = [Color(0.76, 0.62, 0.36), Color(0.58, 0.32, 0.40), Color(0.74, 0.70, 0.40), Color(0.56, 0.64, 0.36)]


## → {"pale", "lontane", "frutti", "fiori"}
static func pianta(seme: int) -> Dictionary:
	var caso := RandomNumberGenerator.new()
	caso.seed = seme
	var pale: Array[Dictionary] = []
	var giro := caso.randf() * TAU
	for i in 3: # il piede: tre pale piantate, aperte a ventaglio
		var a := giro + i * TAU / 3.0 + caso.randf_range(-0.4, 0.4)
		var fuori := Vector3(cos(a), 0, sin(a))
		var su := (Vector3.UP + fuori * caso.randf_range(0.2, 0.55)).normalized()
		var normale := fuori.rotated(Vector3.UP, caso.randf_range(-1.2, 1.2))
		_cresci(pale, caso, fuori * 0.17 - Vector3(0, 0.08, 0), su, normale, 0.56, 0)
	# una pala caduta a terra accanto al piede
	var lato := Vector3(cos(giro + 1.0), 0, sin(giro + 1.0))
	pale.append(_pala(lato * 0.62 + Vector3(0, 0.02, 0), (lato + Vector3(0, 0.06, 0)).normalized(), Vector3(0.1, 1, 0.05), 0.36, VECCHIA.darkened(0.12), 0, caso))

	var intera := C.new()
	var lontana := C.new()
	var frutti := C.new()
	var fiori := C.new()
	for p in pale:
		_maglia_pala(intera, p, 12, true)
		_maglia_pala(lontana, p, 8, false)
	var cime := pale.filter(func(p: Dictionary) -> bool: return p.livello >= 2 and (p.su as Vector3).y > 0.4)
	for i in cime.size():
		var p: Dictionary = cime[i]
		if i % 2 == 0 and i < 12: # sei pale cariche per pianta: bastano a dare il colore
			_frutti(frutti, p, caso)
		if i % 3 != 2 and i < 9:
			_fiori(fiori, p, caso)
	return {"pale": intera.maglia(), "lontane": lontana.maglia(), "frutti": frutti.maglia(), "fiori": fiori.maglia()}


static func _pala(base: Vector3, su: Vector3, normale: Vector3, lungo: float, colore: Color, livello: int, caso: RandomNumberGenerator) -> Dictionary:
	var z := (normale - su * su.dot(normale)).normalized()
	var x := su.cross(z).normalized()
	return {"base": base, "x": x, "su": su, "z": z, "l": lungo, "w": lungo * caso.randf_range(0.66, 0.78),
		"t": lungo * 0.085, "colore": colore, "livello": livello, "uv": Vector2(caso.randf(), caso.randf())}


static func _cresci(pale: Array[Dictionary], caso: RandomNumberGenerator, base: Vector3, su: Vector3, normale: Vector3, lungo: float, livello: int) -> void:
	var colore := VECCHIA if livello == 0 else (NUOVA if livello >= 3 else ADULTA)
	colore = colore.lerp(NUOVA, caso.randf() * 0.25 * livello)
	var p := _pala(base, su, normale, lungo * caso.randf_range(0.88, 1.12), colore, livello, caso)
	pale.append(p)
	if livello >= 3:
		return
	var figli: int = [2, 2, 1][livello] + (1 if caso.randf() < 0.3 else 0)
	for i in figli:
		var t := PI * (1.0 + (i - (figli - 1) * 0.5) * 0.46 + caso.randf_range(-0.1, 0.1))
		var punto := _orlo(p, t)
		var dentro: Vector3 = p.base + p.su * p.l * 0.55
		var fuori := (punto - dentro).normalized()
		var nuovo := (fuori + Vector3.UP * 0.75 + Vector3(caso.randfn(), 0, caso.randfn()) * 0.18).normalized()
		nuovo.y = maxf(nuovo.y, 0.3)
		var girata: Vector3 = (p.z as Vector3).rotated(nuovo.normalized(), caso.randf_range(-1.25, 1.25))
		_cresci(pale, caso, punto - fuori * 0.035, nuovo.normalized(), girata, lungo * 0.86, livello + 1)


## Il punto dell'orlo all'angolo t (0 = il piede, PI = la cima): ovale rovesciato, più largo in alto
static func _orlo(p: Dictionary, t: float) -> Vector3:
	var y: float = p.l * 0.5 * (1.0 - cos(t))
	var stretto := 0.42 + 0.58 * smoothstep(0.0, 0.42, y / p.l)
	var x: float = p.w * 0.5 * sin(t) * (1.0 - 0.16 * cos(t)) * stretto
	return p.base + p.x * x + p.su * y


static func _maglia_pala(st: C, p: Dictionary, lati: int, gonfia: bool) -> void:
	var centro: Vector3 = p.base + p.su * p.l * 0.55
	var c: Color = p.colore
	var u0: Vector2 = p.uv
	var orlo := st.v.size()
	for i in lati:
		var q := _orlo(p, TAU * i / lati)
		var d := q - centro
		st.vertice(q, d, u0 + Vector2(d.dot(p.x), d.dot(p.su)), c.lightened(0.06))
	for faccia: float in [1.0, -1.0]:
		var anello := st.v.size()
		if gonfia:
			for i in lati:
				var q := centro.lerp(_orlo(p, TAU * i / lati), 0.66)
				var d := q - centro
				var nn: Vector3 = p.z * faccia + d.normalized() * 0.55
				st.vertice(q + p.z * p.t * 0.86 * faccia, nn, u0 + Vector2(d.dot(p.x) * faccia, d.dot(p.su)), c)
		var cima := st.vertice(centro + p.z * p.t * faccia, p.z * faccia, u0, c.darkened(0.05))
		for i in lati:
			var j := (i + 1) % lati
			if gonfia:
				st.idx.append_array(PackedInt32Array([orlo + i, anello + i, anello + j, orlo + i, anello + j, orlo + j]))
				st.triangolo(anello + i, cima, anello + j)
			else:
				st.triangolo(orlo + i, cima, orlo + j)


static func _frutti(st: C, p: Dictionary, caso: RandomNumberGenerator) -> void:
	var quanti := caso.randi_range(3, 4)
	var colore: Color = FRUTTI[caso.randi() % FRUTTI.size()]
	for i in quanti:
		var t := PI * (0.72 + 0.56 * (i + caso.randf_range(0.1, 0.9)) / quanti)
		var q := _orlo(p, t)
		var fuori := (q - (p.base + p.su * p.l * 0.55) as Vector3).normalized()
		var assi := Basis(Vector3.UP.cross(fuori).normalized() if absf(fuori.y) < 0.98 else Vector3.RIGHT, acos(clampf(fuori.y, -1.0, 1.0)))
		var c := colore.lerp(FRUTTI[caso.randi() % FRUTTI.size()], caso.randf() * 0.5)
		c.a = 0.66
		st.palla(q + fuori * 0.04, Vector3(0.029, 0.047, 0.029), 3, 5, c.darkened(0.06), c.lerp(Color(0.74, 0.66, 0.36), 0.3), 0, 0.0, assi)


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
