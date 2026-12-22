extends RefCounted
## Il verde d'inverno, senza immagini in più: le viti ad alberello pugliese (ceppo corto, quattro braccia potate)
## e la chioma di rametti nudi di fico, mandorlo e melograno (le stesse carte delle foglie, con un altro disegno).

const G := preload("res://mondo/verde/geometrie.gd")
const RAMETTI := Vector2(0.25, 0.75) ## angolo della casella dei rametti in foglie.webp (atlante.py)


## Al posto dei ceppi del modello, sottili e storti, tre forme di alberello (una per fila di posti del modello)
static func viti(maglie: Dictionary) -> void:
	for i in 3:
		var nome := "vite%d_tronco" % i
		var m := _alberello(61 + i)
		m.surface_set_material(0, (maglie[nome][0] as Mesh).surface_get_material(0))
		maglie[nome][0] = m


static func _alberello(seme: int) -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = seme
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var collo := Vector3(r.randf_range(-0.03, 0.03), 0.22, r.randf_range(-0.03, 0.03))
	_tratto(st, Vector3(0, -0.06, 0), collo, 0.065, 0.048, 5)
	for k in 4:
		var a := k * TAU / 4.0 + r.randf_range(-0.4, 0.4)
		var fuori := Vector3(cos(a), 0, sin(a))
		var gomito := collo + fuori * r.randf_range(0.09, 0.15) + Vector3(0, r.randf_range(0.06, 0.12), 0)
		var testa := gomito + fuori * r.randf_range(0.02, 0.07) + Vector3(0, r.randf_range(0.1, 0.17), 0)
		_tratto(st, collo, gomito, 0.036, 0.028, 3)
		_tratto(st, gomito, testa, 0.028, 0.022, 3)
		for j in 2: # gli speroni lasciati dalla potatura
			var verso := Vector3(r.randf_range(-0.07, 0.07), r.randf_range(0.07, 0.15), r.randf_range(-0.07, 0.07))
			_tratto(st, testa, testa + verso, 0.015, 0.006, 3)
	st.index()
	st.generate_tangents()
	return st.commit()


## Un tronco di cono aperto a `lati` facce
static func _tratto(st: SurfaceTool, da: Vector3, a: Vector3, r0: float, r1: float, lati: int) -> void:
	var asse := (a - da).normalized()
	var u := asse.cross(Vector3.RIGHT if absf(asse.x) < 0.9 else Vector3.BACK).normalized()
	var v := asse.cross(u)
	for i in lati:
		var n0 := u * cos(i * TAU / lati) + v * sin(i * TAU / lati)
		var n1 := u * cos((i + 1) * TAU / lati) + v * sin((i + 1) * TAU / lati)
		var q := [[da + n0 * r0, n0, i, 0.0], [da + n1 * r0, n1, i + 1, 0.0], [a + n1 * r1, n1, i + 1, 1.0], [a + n0 * r1, n0, i, 1.0]]
		for k: int in [0, 1, 2, 0, 2, 3]:
			st.set_normal(q[k][1])
			st.set_uv(Vector2(float(q[k][2]) / lati, q[k][3] * da.distance_to(a) * 2.0))
			st.add_vertex(q[k][0])


## La chioma di rametti: le carte di `foglie` (ingrandite, una ogni `passo`) con il disegno dei rami nudi
static func rametti(foglie: Mesh, passo: int, ingrandisci: float) -> ArrayMesh:
	var a: Array = G.sfoltisci(foglie, passo, ingrandisci).surface_get_arrays(0)
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var angolo := Vector2.ONE
	for p in uv:
		angolo = angolo.min(p)
	for i in uv.size():
		uv[i] += RAMETTI - angolo
	a[Mesh.ARRAY_TEX_UV] = uv
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m
