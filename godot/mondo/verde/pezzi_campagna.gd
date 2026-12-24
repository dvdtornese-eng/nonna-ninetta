extends RefCounted
## Le maglie povere della campagna lontana: un tratto di muretto e un tratto di filare (carte di foglie e paletti).

const G := preload("res://mondo/verde/geometrie.gd")


## 3,2 m di muretto a secco, profilo a schiena d'asino, sassi irregolari
static func muretto(materiale: Material) -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var profilo := [Vector2(-0.3, 0.0), Vector2(-0.24, 0.5), Vector2(0.0, 0.66), Vector2(0.24, 0.52), Vector2(0.3, 0.0)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var sezioni: Array[PackedVector3Array] = []
	for i in 3:
		var x := -1.6 + i * 1.6
		var s := PackedVector3Array()
		for p: Vector2 in profilo:
			var g := Vector3(r.randf_range(-0.12, 0.12), r.randf_range(-0.09, 0.11), r.randf_range(-0.05, 0.05))
			s.append(Vector3(x, p.y, p.x) + (g if p.y > 0.0 else Vector3.ZERO))
		sezioni.append(s)
	for i in 2:
		for k in 4:
			for v: Vector3 in [sezioni[i][k], sezioni[i + 1][k], sezioni[i + 1][k + 1], sezioni[i][k], sezioni[i + 1][k + 1], sezioni[i][k + 1]]:
				st.add_vertex(v)
	for capo: int in [0, 2]:
		var s := sezioni[capo]
		for k in range(1, 4):
			var tri := [s[0], s[k + 1], s[k]] if capo == 2 else [s[0], s[k], s[k + 1]]  # in senso orario da fuori
			for v: Vector3 in tri:
				st.add_vertex(v)
	st.generate_normals()
	var m := st.commit()
	m.surface_set_material(0, materiale)
	return m


## 2,4 m di filare: carte di foglie di vite (celle 0-2 della seconda riga dell'atlante) lungo il filo e di traverso,
## così guardando in fondo al filare non diventano fili sottili
static func filare_foglie(materiale: Material) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := RandomNumberGenerator.new()
	r.seed = 9
	for i in 6:
		var traverso := i >= 4
		var x := -0.9 + i * 0.6 if not traverso else -0.55 + (i - 4) * 1.15
		var u := 0.25 * (i % 3)
		var mezzo := 0.52 if not traverso else 0.4
		var basso := r.randf_range(0.25, 0.4)
		var alto := basso + r.randf_range(0.75, 0.92)
		var storto := r.randf_range(-0.16, 0.16)
		var lato := Vector3(0, 0, mezzo) if traverso else Vector3(mezzo, 0, storto)
		var c := Vector3(x, 0, r.randf_range(-0.08, 0.08))
		var q := [c - lato + Vector3(0, basso, 0), c + lato + Vector3(0, basso, 0), c + lato + Vector3(0, alto, 0), c - lato + Vector3(0, alto, 0)]
		var uv := [Vector2(u, 0.5), Vector2(u + 0.25, 0.5), Vector2(u + 0.25, 0.25), Vector2(u, 0.25)]
		for k: int in [0, 2, 1, 0, 3, 2]:
			st.set_normal(Vector3(0, 0.6, 0.8 if i % 2 == 0 else -0.8).normalized())
			var luce := 0.55 if k < 2 else 0.95
			st.set_color(Color(luce, luce, luce))
			st.set_uv(uv[k])
			st.add_vertex(q[k])
	var m := st.commit()
	m.surface_set_material(0, materiale)
	return m


## Il paletto e il ceppo del tratto di filare
static func filare_legno(materiale: Material) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for pezzo: Array in [[Vector3(-1.2, 0, 0), 0.04, 1.15, Vector3.ZERO]]: # il paletto in testa; il resto è sotto le foglie
		var base: Vector3 = pezzo[0]
		var g: float = pezzo[1]
		var cima: Vector3 = base + Vector3(0, pezzo[2], 0) + pezzo[3]
		for k in 3:
			var a := Vector3(cos(k * TAU / 3.0), 0, sin(k * TAU / 3.0))
			var b := Vector3(cos((k + 1) * TAU / 3.0), 0, sin((k + 1) * TAU / 3.0))
			var q := [base + a * g, base + b * g, cima + b * g * 0.7, cima + a * g * 0.7]
			var n := (a + b).normalized()
			for i: int in [0, 2, 1, 0, 3, 2]:
				st.set_normal(n)
				st.set_uv(Vector2(float(i == 1 or i == 2) * 0.3, q[i].y))
				st.add_vertex(q[i])
	st.generate_tangents()
	var m := st.commit()
	m.surface_set_material(0, materiale)
	return m
