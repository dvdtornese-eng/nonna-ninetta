extends SceneTree
## Rifà animali/griglia.gd: dove un animale non può mettere le zampe (muri, case, pozzo, Ape e bici, mare),
## una casella ogni 25 cm, dai modelli della masseria e dalle misure del gioco di prima.
## Uso (da godot/): godot --headless --path . -s res://animali/strumenti/ostacoli.gd

const PASSO := 0.25
const X0 := -31.0
const Z0 := -50.0
const NX := 280
const NZ := 332
const Geometrie := preload("res://mondo/verde/geometrie.gd")
## le piante con un corpo (le foglie alte non contano: il taglio d'altezza tiene solo ciò che sta all'altezza degli animali)
const PIANTE := ["ulivo0_tronco", "ulivo1_tronco", "ulivo2_tronco", "fico_tronco", "mandorlo_tronco", "melograno_tronco_0",
	"ficoindia0_pale", "ficoindia1_pale", "agave", "geranio_vaso", "vite0_tronco", "vite1_tronco", "vite2_tronco"]


## la terra e la campagna usano gli autoload: si caricano dopo il primo fotogramma, quando ci sono
var _terra: Dictionary
var _campagna: GDScript


func _initialize() -> void:
	await process_frame
	_terra = (load("res://mondo/terra/terra.gd") as GDScript).get_script_constant_map()
	_campagna = load("res://mondo/verde/campagna.gd")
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
	_piante(g)
	# l'Ape e la bici dove le mette la terra (le stesse costanti: se si spostano, basta rifare la griglia)
	_appoggiato(g, "ape-camper-arancione", _terra.APE)
	_appoggiato(g, "bici-vintage", _terra.BICI)
	# i sedili, le giare, le cassette…: le impronte delle cose della masseria
	for r: Rect2 in (load("res://mondo/terra/arredi.gd") as GDScript).call(&"impronte"):
		_rettangolo(g, r)
	# il gradino del pozzo, il mare: sotto il ciglio della scogliera (la conca del belvedere, a -0,9, è prato)
	_cerchio(g, Vector2.ZERO, 1.4)
	var ciglio: float = (load("res://mondo/terra/costa.gd") as GDScript).get_script_constant_map().SOTTO
	for k in NZ:
		for i in NX:
			if Quote.altezza(X0 + (i + 0.5) * PASSO, Z0 + (k + 0.5) * PASSO) < ciglio:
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


func _piante(g: PackedByteArray) -> void:
	var scena: Node3D = (load("res://modelli/vegetazione.glb") as PackedScene).instantiate()
	for n: Node in scena.find_children("*", "GeometryInstance3D", true, false):
		if not PIANTE.has(str(n.name)):
			continue
		var posti: Array[Transform3D] = []
		var mesh: Mesh
		if n is MultiMeshInstance3D:
			mesh = (n as MultiMeshInstance3D).multimesh.mesh
			for x in Geometrie.trasformazioni((n as MultiMeshInstance3D).multimesh):
				posti.append((n as Node3D).transform * x)
		else:
			mesh = (n as MeshInstance3D).mesh
			posti.append((n as Node3D).transform)
		var f := mesh.get_faces()
		for t in posti:
			for i in range(0, f.size(), 3):
				_triangolo(g, t * f[i], t * f[i + 1], t * f[i + 2])
	scena.free()
	for t in _campagna.ulivi(false):
		_cerchio(g, Vector2(t.origin.x, t.origin.z), 0.45)


## Come terra.gd posa i modelli: lato lungo dato, poggiato a terra e centrato nel punto
func _appoggiato(g: PackedByteArray, nome: String, dove: Array) -> void:
	var s: Node3D = (load("res://modelli/%s.glb" % nome) as PackedScene).instantiate()
	var facce := PackedVector3Array()
	for m: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
		var t := Transform3D.IDENTITY
		var n: Node = m
		while n != s:
			t = (n as Node3D).transform * t
			n = n.get_parent()
		for v in m.mesh.get_faces():
			facce.append(t * v)
	s.free()
	var scatola := AABB(facce[0], Vector3.ZERO)
	for v in facce:
		scatola = scatola.expand(v)
	var k: float = dove[3] / maxf(scatola.size.x, scatola.size.z)
	var centro := scatola.get_center()
	var perno := Transform3D(Basis(Vector3.UP, dove[2]), Vector3(dove[0], Quote.altezza(dove[0], dove[1]), dove[1]))
	var posa := perno * Transform3D(Basis.from_scale(Vector3.ONE * k), -Vector3(centro.x, scatola.position.y, centro.z) * k)
	for i in range(0, facce.size(), 3):
		_triangolo(g, posa * facce[i], posa * facce[i + 1], posa * facce[i + 2])


func _triangolo(g: PackedByteArray, a: Vector3, b: Vector3, c: Vector3) -> void:
	var n := int(maxf(a.distance_to(b), maxf(a.distance_to(c), b.distance_to(c))) / (PASSO * 0.5)) + 1
	for u in n + 1:
		for v in n + 1 - u:
			var q := a + (b - a) * (float(u) / n) + (c - a) * (float(v) / n)
			# conta solo ciò che sta fra le ginocchia e la schiena, rispetto al terreno di lì
			var h := q.y - Quote.altezza(q.x, q.z)
			if h > 0.22 and h < 1.3:
				_segna(g, floori((q.x - X0) / PASSO), floori((q.z - Z0) / PASSO))


## Le caselle col centro dentro il rettangolo
func _rettangolo(g: PackedByteArray, r: Rect2) -> void:
	for k in range(floori((r.position.y - Z0) / PASSO), floori((r.end.y - Z0) / PASSO) + 1):
		for i in range(floori((r.position.x - X0) / PASSO), floori((r.end.x - X0) / PASSO) + 1):
			if r.has_point(Vector2(X0 + (i + 0.5) * PASSO, Z0 + (k + 0.5) * PASSO)):
				_segna(g, i, k)


func _cerchio(g: PackedByteArray, centro: Vector2, raggio: float) -> void:
	for k in range(maxi(0, floori((centro.y - raggio - Z0) / PASSO)), mini(NZ, ceili((centro.y + raggio - Z0) / PASSO) + 1)):
		for i in range(maxi(0, floori((centro.x - raggio - X0) / PASSO)), mini(NX, ceili((centro.x + raggio - X0) / PASSO) + 1)):
			if Vector2(X0 + (i + 0.5) * PASSO, Z0 + (k + 0.5) * PASSO).distance_to(centro) < raggio:
				g[k * NX + i] = 1


func _segna(g: PackedByteArray, i: int, k: int) -> void:
	if i >= 0 and k >= 0 and i < NX and k < NZ:
		g[k * NX + i] = 1
