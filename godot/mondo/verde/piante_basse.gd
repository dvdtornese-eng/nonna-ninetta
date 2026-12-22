extends RefCounted
## Le piante piccole che si guardano da vicino, costruite qui: gerani nei vasi (al pozzo si vedono sempre), pomodori
## coi pali e zucchine col fiore nell'orto, dove la nonna raccoglie. Entrano in `maglie` come quelle del modello.

const BIANCO := Vector2(0.875, 0.75) ## un punto bianco di basse.webp: lì conta solo il colore del vertice
const ORTO_X := Vector2(-19.0, -13.4) ## m: il tratto di orto accanto alla nonna
const FILE_POMODORI: Array[float] = [-0.6, 1.5] ## z delle file (erano di fave)
const FILA_ZUCCHINE := 2.7


static func aggiungi(maglie: Dictionary, atlante: Texture2D, leggera: bool) -> void:
	var caso := RandomNumberGenerator.new()
	caso.seed = 41
	var mat := StandardMaterial3D.new() # solo per non avere materiali vuoti: verde.gd mette il suo
	mat.albedo_texture = atlante
	# gerani: la maglia del modello (tre cartelli) cede il posto a foglie tonde e ombrelle di fiori
	maglie["geranio_pianta"] = [_geranio(caso, mat), maglie["geranio_pianta"][1]]
	var y := 0.0
	# via cicorie e fave dove ora stanno pomodori e zucchine
	for nome: String in ["orto_cicoria", "orto_fave"]:
		var restano: Array[Transform3D] = []
		for x: Transform3D in maglie[nome][1]:
			var p := x.origin
			var occupato := p.x > ORTO_X.x and p.x < ORTO_X.y + 0.5 and (p.z > 2.1 or FILE_POMODORI.any(func(z: float) -> bool: return absf(p.z - z) < 0.45))
			if occupato:
				y = p.y
			else:
				restano.append(x)
		maglie[nome] = [maglie[nome][0], restano]
	var pomodori: Array[Transform3D] = []
	for z in FILE_POMODORI:
		var px := ORTO_X.y
		while px > ORTO_X.x:
			pomodori.append(Transform3D(Basis(Vector3.UP, caso.randf() * TAU).scaled(Vector3.ONE * caso.randf_range(0.85, 1.12)), Vector3(px, y - 0.03, z + caso.randf_range(-0.08, 0.08))))
			px -= 0.85 if leggera else 0.62
	var zucchine: Array[Transform3D] = []
	var zx := ORTO_X.y - 0.2
	while zx > ORTO_X.x:
		zucchine.append(Transform3D(Basis(Vector3.UP, caso.randf() * TAU).scaled(Vector3.ONE * caso.randf_range(0.85, 1.1)), Vector3(zx, y - 0.02, FILA_ZUCCHINE + caso.randf_range(-0.15, 0.15))))
		zx -= 1.05
	var verdure := SurfaceTool.new()
	verdure.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rossi := SurfaceTool.new()
	rossi.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x in pomodori:
		_pomodoro(verdure, rossi, x, caso)
	for x in zucchine:
		_zucchina(verdure, x, caso)
	for coppia: Array in [["orto_verdure", verdure], ["orto_pomodori", rossi]]:
		(coppia[1] as SurfaceTool).index()
		var m: ArrayMesh = (coppia[1] as SurfaceTool).commit()
		m.surface_set_material(0, mat)
		var uno: Array[Transform3D] = [Transform3D.IDENTITY]
		maglie[coppia[0]] = [m, uno]


## Un quadrilatero: centro, mezzo lato destro, mezzo lato in su, normale, rettangolo nell'atlante, colore
static func _quad(st: SurfaceTool, c: Vector3, dx: Vector3, su: Vector3, n: Vector3, uv: Rect2, col := Color.WHITE) -> void:
	var q := [c - dx - su, c + dx - su, c + dx + su, c - dx + su]
	var t := [Vector2(uv.position.x, uv.end.y), uv.end, Vector2(uv.end.x, uv.position.y), uv.position]
	for k: int in [0, 2, 1, 0, 3, 2]:
		st.set_normal(n.normalized())
		st.set_color(col)
		st.set_uv(t[k])
		st.add_vertex(q[k])


## Una foglia piatta che sporge dal centro verso fuori, un poco inclinata: `punta` è dove va il lato in alto dell'immagine
static func _lama(st: SurfaceTool, da: Vector3, verso: Vector3, lungo: float, largo: float, uv: Rect2, col := Color.WHITE) -> void:
	var su := verso.normalized() * lungo * 0.5
	var dx := verso.cross(Vector3.UP).normalized() * largo * 0.5
	var n := dx.cross(su)
	if n.y < 0.0:
		n = -n
	_quad(st, da + su, dx, su, n, uv, col)


static func _geranio(caso: RandomNumberGenerator, mat: Material) -> ArrayMesh:
	# casella (3, 2) di foglie.webp: fiore nella metà alta, foglia in quella bassa
	var fiore := Rect2(0.754, 0.502, 0.242, 0.121)
	var foglia := Rect2(0.754, 0.627, 0.242, 0.121)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 24:
		var a := i * 2.39996 + caso.randf()
		var d := 0.17 * sqrt((i + 0.5) / 24.0)
		var c := Vector3(cos(a) * d, 0.37 - d * 0.5 + caso.randf_range(-0.035, 0.035), sin(a) * d)
		var fuori := Vector3(cos(a), 0, sin(a))
		var n := (fuori * (d * 4.0) + Vector3.UP).normalized()
		var dx := n.cross(fuori).normalized()
		var r := caso.randf_range(0.05, 0.072)
		var luce := caso.randf_range(0.72, 1.08)
		_quad(st, c, dx * r, n.cross(dx) * r, n, foglia, Color(luce, luce, luce * 0.95))
	for i in 5:
		var a := i * TAU / 5.0 + caso.randf()
		var d := 0.0 if i == 0 else 0.11
		var cima := Vector3(cos(a) * d, caso.randf_range(0.46, 0.55), sin(a) * d)
		_quad(st, Vector3(cima.x * 0.5, (0.3 + cima.y) * 0.5, cima.z * 0.5), Vector3(0.006, 0, 0), Vector3(cima.x * 0.5, (cima.y - 0.3) * 0.5, cima.z * 0.5), Vector3.BACK, Rect2(foglia.get_center(), Vector2(0.004, 0.004)))
		var n := Vector3(cos(a) * 0.5, 1, sin(a) * 0.5).normalized()
		var dx := n.cross(Vector3.BACK).normalized()
		var r := caso.randf_range(0.052, 0.068)
		_quad(st, cima, dx * r, n.cross(dx) * r * 0.9, n, fiore)
		# una seconda corolla di traverso: l'ombrella ha spessore anche vista di fianco
		var lato := Vector3(cos(a + 1.3), 0, sin(a + 1.3))
		_quad(st, cima - Vector3(0, 0.008, 0), lato * r * 0.9, Vector3(0, r * 0.55, 0), lato.cross(Vector3.UP) + Vector3.UP, fiore, Color(0.82, 0.82, 0.82))
	st.index()
	var m := st.commit()
	m.surface_set_material(0, mat)
	return m


static func _pomodoro(verde: SurfaceTool, rossi: SurfaceTool, x: Transform3D, caso: RandomNumberGenerator) -> void:
	var foglia := Rect2(0.004, 0.502, 0.242, 0.496)
	var bianco := Rect2(BIANCO, Vector2(0.01, 0.01))
	var p := x.origin
	var s := x.basis.get_scale().x
	for lato: Vector3 in [Vector3.RIGHT, Vector3.BACK]: # il palo di canna
		_quad(verde, p + Vector3(0.05, 0.5 * s, 0), lato * 0.012, Vector3(0.015, 0.52 * s, 0), Vector3(1, 0.3, 1), bianco, Color(0.42, 0.3, 0.16))
	for i in 24:
		var a := i * 2.39996 + caso.randf()
		var h := 0.08 + 0.74 * i / 24.0
		var da := p + Vector3(0, h * s, 0)
		var verso := Vector3(cos(a), caso.randf_range(-0.15, 0.6), sin(a))
		var luce := caso.randf_range(0.75, 1.1)
		_lama(verde, da, verso, (0.36 - 0.13 * h) * s, 0.25 * s, foglia, Color(luce, luce, luce))
	for i in 7:
		var a := i * 2.1 + caso.randf()
		var c := p + Vector3(cos(a) * 0.2, caso.randf_range(0.18, 0.62), sin(a) * 0.17) * s
		_palla(rossi, c, caso.randf_range(0.038, 0.052) * s, 0.9, Color.WHITE, Vector3.UP)


static func _zucchina(st: SurfaceTool, x: Transform3D, caso: RandomNumberGenerator) -> void:
	var foglia := Rect2(0.254, 0.502, 0.242, 0.496)
	var fiore := Rect2(0.504, 0.502, 0.242, 0.496)
	var bianco := Rect2(BIANCO, Vector2(0.01, 0.01))
	var p := x.origin
	var s := x.basis.get_scale().x
	for i in 11:
		var a := i * 2.39996 + caso.randf()
		var alta := i < 4
		var verso := Vector3(cos(a), 0.9 if alta else caso.randf_range(0.15, 0.45), sin(a))
		var luce := caso.randf_range(0.8, 1.12)
		_lama(st, p + Vector3(cos(a) * 0.08, 0.05 if alta else 0.02, sin(a) * 0.08) * s, verso, (0.4 if alta else 0.52) * s, 0.42 * s, foglia, Color(luce, luce, luce))
	for i in 3:
		var a := i * 2.3 + caso.randf()
		var verso := Vector3(cos(a), 0, sin(a))
		var c := p + verso * 0.34 * s + Vector3(0, 0.07, 0)
		_palla(st, c, 0.045 * s, 3.4, Color(0.17, 0.26, 0.07), verso, bianco.position)
		var f := c + verso * 0.17 * s + Vector3(0, 0.1, 0) # alto quanto basta a spuntare fra le foglie
		_quad(st, f, Vector3(0.095 * s, 0, 0), Vector3(0, 0.035, 0.09 * s), Vector3.UP, fiore)


## Una palla povera (due anelli di sei punti e due poli), allungata `lunga` volte verso `asse`
static func _palla(st: SurfaceTool, c: Vector3, r: float, lunga: float, col: Color, asse := Vector3.RIGHT, uv := BIANCO) -> void:
	var a := asse.normalized()
	var b := a.cross(Vector3.BACK if absf(a.y) > 0.9 else Vector3.UP).normalized()
	var u := b.cross(a)
	var anelli: Array[Array] = []
	for quota: float in [1.0, 0.5, -0.5, -1.0]:
		var anello: Array[Vector3] = []
		for i in 6:
			var g := (u * cos(i * TAU / 6.0) + b * sin(i * TAU / 6.0)) * (0.866 if absf(quota) < 0.9 else 0.0)
			anello.append(a * quota + g)
		anelli.append(anello)
	for k in 3:
		for i in 6:
			var j := (i + 1) % 6
			for v: Vector3 in [anelli[k][i], anelli[k + 1][j], anelli[k + 1][i], anelli[k][i], anelli[k][j], anelli[k + 1][j]]:
				st.set_normal(v.normalized())
				st.set_color(col)
				st.set_uv(uv)
				st.add_vertex(c + (v + a * v.dot(a) * (lunga - 1.0)) * r)
