extends RefCounted
## Gli effetti continui: ogni funzione monta un disegno solo (MultiMesh), il cui moto sta tutto nello shader.
## Chi si vede e quando lo decide `Effetti._aggiorna`.

## bocche dei comignoli (poco sopra la lastra) e quanto fumano
const COMIGNOLI := [[Vector3(9.2, 9.68, -35.2), 1.0], [Vector3(20.6, 9.38, -37.4), 0.65]]
## cornicioni e cime dei muri sul lato sud: x iniziale, x finale, quota, z
const CORNICI := [[-10.0, -5.6, 6.45, -9.98], [-5.4, -0.8, 6.45, -9.58], [3.0, 7.4, 3.05, -7.4], [9.2, 14.8, 5.95, -7.36], [17.8, 20.4, 3.05, -7.4], [22.0, 25.6, 7.05, -3.13]]
## chiome che perdono foglie d'autunno: x, z, quota della chioma, raggio
const CHIOME := [[3.6, 9.5, 2.3, 1.3], [3.9, 15.0, 2.4, 1.3], [3.5, 20.5, 2.2, 1.2], [12.6, 9.0, 2.4, 1.3], [12.8, 17.0, 2.0, 1.1], [-1.6, 29.1, 2.3, 1.3], [12.6, 28.5, 2.2, 1.3], [21.0, 29.0, 2.0, 1.1], [17.7, 6.0, 2.4, 1.4], [-14.0, 29.5, 2.2, 1.2], [-8.0, 6.5, 1.0, 1.6], [-16.0, 6.5, 1.0, 1.6]]
## i due mandorli in fiore di vegetazione.glb: x, z
const MANDORLI := [Vector2(3.9, 15.0), Vector2(12.6, 9.0)]
const AIA := AABB(Vector3(-4.0, 0.2, -8.0), Vector3(18.0, 2.8, 13.0))
## dove girano le lucciole di primavera: orto, ulivi, costa, frutteto e il fianco dell'aia (mai in mezzo all'aia)
const ZONE_LUCCIOLE := [Rect2(-24.0, -4.0, 14.0, 10.0), Rect2(-6.0, 12.0, 12.0, 12.0), Rect2(-2.0, 25.5, 20.0, 6.0), Rect2(15.0, 6.0, 10.0, 12.0), Rect2(-9.0, 3.0, 5.0, 7.0)]
## cosa è ogni istanza della pioggia (il rosso del suo colore, letto da pioggia.gdshader)
const A_TERRA := 0.0
const DAI_CORNICIONI := 0.5
const IN_ARIA := 1.0


## La base comune: n quadratini con posto, dati e colore presi da `posa.call(i)` → [Vector3, Color, Color]
static func nuvola(padre: Node3D, shader: String, n: int, parametri: Dictionary, posa: Callable, colori := false) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.use_colors = true  # senza, il renderer Compatibility passa COLOR nero
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	mm.mesh = q
	mm.instance_count = n
	var tutto := AABB()
	for i in n:
		var d: Array = posa.call(i)
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, d[0]))
		mm.set_instance_custom_data(i, d[1])
		mm.set_instance_color(i, d[2] if colori else Color.WHITE)
		var a := AABB(d[0], Vector3.ZERO)
		tutto = a if i == 0 else tutto.merge(a)
	var mat := ShaderMaterial.new()
	mat.shader = load(shader if shader.begins_with("res://") else "res://effetti/%s.gdshader" % shader)
	mat.set_shader_parameter(&"atlante", load(Particelle.ATLANTE))
	for k: String in parametri:
		mat.set_shader_parameter(k, parametri[k])
	var m := MultiMeshInstance3D.new()
	m.multimesh = mm
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.custom_aabb = tutto.grow(14.0)
	padre.add_child(m)
	return m


static func camini(padre: Node3D, q: float, r: RandomNumberGenerator) -> MultiMeshInstance3D:
	var bocche: Array = []
	for c: Array in COMIGNOLI:
		var n := int(26 * float(c[1]) * q)
		for i in n:
			bocche.append([c[0], Color((i + r.randf() * 0.5) / n, r.randf(), c[1])])
	var m := nuvola(padre, "fumo", bocche.size(), {"vita": 9.0, "salita": 4.2, "deriva": 5.5, "misura": Vector2(0.55, 3.1),
		"colore": Color(1.2, 1.18, 1.16), "colore_fine": Color(1.3, 1.3, 1.3), "alfa": 0.34, "agita": 0.75, "entra": 0.015, "slancio": 1.2},
		func(i: int) -> Array: return [bocche[i][0], bocche[i][1]])
	m.custom_aabb = AABB(Vector3(2, 8, -46), Vector3(28, 12, 18))
	return m


static func vapore(padre: Node3D, q: float, r: RandomNumberGenerator, pentola: Vector3) -> MultiMeshInstance3D:
	var n := int(56 * q)  # tanti veli tenui e larghi: pochi parevano ovali, stretti parevano fumo
	return nuvola(padre, "fumo", n, {"vita": 2.2, "salita": 0.52, "deriva": 0.05, "misura": Vector2(0.05, 0.32),
		"colore": Color(1.35, 1.36, 1.4), "colore_fine": Color(1.2, 1.22, 1.3), "alfa": 0.11, "agita": 0.13, "forma": Vector2(0.8, 1.3), "ondeggia": 0.09, "luce": Color(1.0, 0.97, 0.95)},
		func(i: int) -> Array: return [pentola + Vector3(r.randf_range(-0.09, 0.09), 0.0, r.randf_range(-0.07, 0.07)), Color(float(i) / n, r.randf(), 1.0)])


## Anelli a terra, gocce dai cornicioni e strisce in aria: un disegno solo
static func pioggia(padre: Node3D, q: float, r: RandomNumberGenerator) -> MultiMeshInstance3D:
	var a_caso := func() -> Color: return Color(r.randf(), r.randf(), r.randf(), r.randf())
	var pezzi: Array = []
	# prima ciò che sta a terra: le strisce, quasi sempre più vicine, si disegnano sopra
	for i in int(390 * q):
		pezzi.append([Vector3.ZERO, a_caso.call(), Color(A_TERRA, 0, 0)])
	var passo := 0.55 / q
	for c: Array in CORNICI:
		var x := float(c[0]) + r.randf() * passo
		while x < float(c[1]):
			var z := float(c[3]) + 0.04
			pezzi.append([Vector3(x, c[2], z), Color(r.randf(), r.randf(), Quote.altezza(x, z + 0.1)), Color(DAI_CORNICIONI, 0, 0)])
			x += passo * r.randf_range(0.6, 1.4)
	for i in int(6000 * q):  # tante gocce corte e tenui
		pezzi.append([Vector3.ZERO, a_caso.call(), Color(IN_ARIA, 0, 0)])
	var p := Quote.PLASTICO
	var m := nuvola(padre, "pioggia", pezzi.size(), {"quote": _tessitura_quote(), "plastico": Vector4(p.position.x, p.position.y, p.size.x, p.size.y)},
		func(i: int) -> Array: return pezzi[i], true)
	m.custom_aabb = AABB(Vector3(-200, -10, -200), Vector3(400, 60, 400))
	return m


static func polvere(padre: Node3D, q: float, r: RandomNumberGenerator) -> MultiMeshInstance3D:
	return nuvola(padre, "polvere", int(220 * q), {}, func(_i: int) -> Array:
		return [AIA.position + AIA.size * Vector3(r.randf(), r.randf() * r.randf(), r.randf()), Color(r.randf(), r.randf(), r.randf(), r.randf())])


static func foglie(padre: Node3D, q: float, r: RandomNumberGenerator) -> MultiMeshInstance3D:
	var gialle := [Color(0.72, 0.5, 0.1), Color(0.6, 0.28, 0.06), Color(0.45, 0.33, 0.08), Color(0.5, 0.16, 0.05)]
	var punti: Array = []
	for c: Array in CHIOME:
		for i in int(12 * q):
			punti.append(_dalla_chioma(r, Vector2(c[0], c[1]), float(c[2]), float(c[3]), gialle[r.randi() % 4]))
	return nuvola(padre, "foglie", punti.size(), {}, func(i: int) -> Array: return punti[i], true)


## I petali dei mandorli in fiore: la stessa caduta delle foglie, più piccoli, più lenti e più sbandati dal vento
static func petali(padre: Node3D, r: RandomNumberGenerator) -> MultiMeshInstance3D:
	var chiari := [Color(1.0, 0.95, 0.95), Color(1.0, 0.82, 0.86), Color(1.0, 0.9, 0.92)]
	var punti: Array = []
	for c: Vector2 in MANDORLI:
		for i in 130:
			punti.append(_dalla_chioma(r, c, 2.5, 2.0, chiari[r.randi() % 3]))
	var m := nuvola(padre, "foglie", punti.size(), {"cella": Vector2(1, 3), "misura": Vector2(0.065, 0.025),
		"forma": Vector2(1.0, 1.5), "caduta": 0.27, "trasporto": 1.5, "sbanda": 0.55, "trasparenza": 0.6}, func(i: int) -> Array: return punti[i], true)
	return m


static func lucciole(padre: Node3D, r: RandomNumberGenerator) -> MultiMeshInstance3D:
	# lo stesso shader di quelle d'estate (animali/volanti.gd): d'aspetto sono le stesse bestie
	return nuvola(padre, "res://animali/lucciole.gdshader", 220, {}, func(i: int) -> Array:
		var z: Rect2 = ZONE_LUCCIOLE[i % ZONE_LUCCIOLE.size()]
		var x := r.randf_range(z.position.x, z.end.x)
		var zz := r.randf_range(z.position.y, z.end.y)
		return [Vector3(x, Quote.altezza(x, zz) + r.randf_range(0.3, 1.9), zz), Color(r.randf(), r.randf(), r.randf(), r.randf())])


## Un posto nella chioma: [posizione, (fase, seme, quota del suolo), colore]
static func _dalla_chioma(r: RandomNumberGenerator, centro: Vector2, alta: float, raggio: float, colore: Color) -> Array:
	var a := r.randf() * TAU
	var d := sqrt(r.randf()) * raggio
	var x := centro.x + cos(a) * d
	var z := centro.y + sin(a) * d
	var y := Quote.altezza(x, z)
	return [Vector3(x, y + alta * r.randf_range(0.7, 1.1), z), Color(r.randf(), r.randf(), y + 0.008), colore]


## Le altezze del terreno come tessitura, per gli schizzi a terra
static func _tessitura_quote() -> ImageTexture:
	var img := Image.create(144, 193, false, Image.FORMAT_RF)
	var p := Quote.PLASTICO
	for k in 193:
		for i in 144:
			img.set_pixel(i, k, Color(Quote.altezza(p.position.x + (i + 0.5) * p.size.x / 144.0, p.position.y + (k + 0.5) * p.size.y / 193.0), 0, 0))
	return ImageTexture.create_from_image(img)
