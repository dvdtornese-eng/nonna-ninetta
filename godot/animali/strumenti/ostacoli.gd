extends SceneTree
## Rifà animali/griglia.gd: dove un animale non può mettere le zampe (muri, case, pozzo, Ape e bici, mare),
## una casella ogni 25 cm, dai modelli della masseria e dalle misure del gioco di prima.
## Uso (da godot/): godot --headless --path . -s res://animali/strumenti/ostacoli.gd

const PASSO := 0.25
const X0 := -31.0
const Z0 := -50.0
const NX := 280
const NZ := 332


func _init() -> void:
	var g := PackedByteArray()
	g.resize(NX * NZ)
	for nome: String in ["masseria-edifici", "muri", "pozzo"]:
		var s: Node3D = (load("res://modelli/%s.glb" % nome) as PackedScene).instantiate()
		for m: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
			if m.name == "scogliera":
				continue
			var t := Transform3D.IDENTITY
			var p: Node = m
			while p != s:
				t = (p as Node3D).transform * t
				p = p.get_parent()
			var f := m.mesh.get_faces()
			for i in range(0, f.size(), 3):
				_triangolo(g, t * f[i], t * f[i + 1], t * f[i + 2])
		s.free()
	# il gradino del pozzo, l'Ape e la bici in piazza (mondo.js 1751), il mare
	_cerchio(g, Vector2.ZERO, 1.4)
	_cerchio(g, Vector2(-4.5, -6.6), 1.5)
	_cerchio(g, Vector2(-8.6, -9.35), 1.0)
	for k in NZ:
		for i in NX:
			if Quote.altezza(X0 + (i + 0.5) * PASSO, Z0 + (k + 0.5) * PASSO) < -0.6:
				g[k * NX + i] = 1
	var bit := PackedByteArray()
	bit.resize((NX * NZ + 7) / 8)
	for i in NX * NZ:
		if g[i]:
			bit[i >> 3] |= 1 << (i & 7)
	var compresso := bit.compress(FileAccess.COMPRESSION_DEFLATE)
	var f := FileAccess.open("res://animali/griglia.gd", FileAccess.WRITE)
	f.store_string("class_name GrigliaAnimali\nextends RefCounted\n## Scritta da animali/strumenti/ostacoli.gd: non si tocca a mano.\n\nconst PASSO := %s\nconst X0 := %s\nconst Z0 := %s\nconst NX := %d\nconst NZ := %d\nconst BYTE := %d\nconst DATI := \"%s\"\n" % [PASSO, X0, Z0, NX, NZ, bit.size(), Marshalls.raw_to_base64(compresso)])
	print("griglia: ", g.count(1), " caselle piene, ", compresso.size(), " byte")
	quit()


func _triangolo(g: PackedByteArray, a: Vector3, b: Vector3, c: Vector3) -> void:
	var n := int(maxf(a.distance_to(b), maxf(a.distance_to(c), b.distance_to(c))) / (PASSO * 0.5)) + 1
	for u in n + 1:
		for v in n + 1 - u:
			var q := a + (b - a) * (float(u) / n) + (c - a) * (float(v) / n)
			# conta solo ciò che sta fra le ginocchia e la schiena, rispetto al terreno di lì
			var h := q.y - Quote.altezza(q.x, q.z)
			if h > 0.22 and h < 1.3:
				_segna(g, floori((q.x - X0) / PASSO), floori((q.z - Z0) / PASSO))


func _cerchio(g: PackedByteArray, centro: Vector2, raggio: float) -> void:
	for k in NZ:
		for i in NX:
			if Vector2(X0 + (i + 0.5) * PASSO, Z0 + (k + 0.5) * PASSO).distance_to(centro) < raggio:
				g[k * NX + i] = 1


func _segna(g: PackedByteArray, i: int, k: int) -> void:
	if i >= 0 and k >= 0 and i < NX and k < NZ:
		g[k * NX + i] = 1
