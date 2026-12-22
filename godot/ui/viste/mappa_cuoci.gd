extends SceneTree
## Ricava dai modelli veri la pianta della masseria vista dall'alto e la scrive in mappa_dati.gd: nessun punto è
## disegnato a mano. Si rilancia se cambiano edifici, muretti, scogliera o i posti delle piante:
##   xvfb-run -a godot --path . --rendering-driver opengl3 -s res://ui/viste/mappa_cuoci.gd
## (con --headless i posti delle piante, che stanno nei MultiMesh, tornano tutti a zero)

const X0 := -34.0  ## metri: la finestra cotta, più larga di quella che si disegna (su un pannello largo si vede di più)
const X1 := 42.0
const Z0 := -24.0
const Z1 := 40.0
const CELLA := 0.25  ## metri per punto della griglia
const USCITA := "res://ui/viste/mappa_dati.gd"


func _init() -> void:
	var testo := "extends RefCounted\n## Scritto da mappa_cuoci.gd: non si tocca a mano. Coppie (x, z) in metri, come nel mondo.\n\n"
	testo += _forme("EDIFICI", "masseria-edifici", "", 1.2, 1.5)
	# i muretti chiudono i campi e il contorno di un anello riempirebbe il campo: si contornano a riquadri
	testo += _forme("MURI", "muri", "muri", 0.25, 1.0, 24)
	testo += _forme("SCOGLI", "muri", "scogliera", -1.2, 2.0)
	testo += _piante("ULIVI", ["ulivo0_tronco", "ulivo1_tronco", "ulivo2_tronco"])
	testo += _piante("VITI", ["vite0_tronco", "vite1_tronco", "vite2_tronco"])
	testo += _piante("ORTO", ["orto_cicoria", "orto_fave", "orto_pomodori", "orto_verdure"])
	testo += _piante("ALBERI", ["fico_tronco", "mandorlo_tronco", "melograno_tronco_0"])
	testo += _arredi("ARREDI", ["tavolo_lavoro", "tavola_sala", "credenza", "cassettone", "botte_1", "botte_2", "botte_agrumi", "scaffale_cantina", "mensole", "mensola_ricordi", "panca", "sedia_0", "sedia_1", "sedia_2", "sedia_3"])
	var f := FileAccess.open(USCITA, FileAccess.WRITE)
	f.store_string(testo.strip_edges() + "\n")
	f.close()
	print("scritto ", USCITA, " ", testo.length(), " caratteri")
	quit()


## Le sagome di un modello: i triangoli sopra `alto` metri, stesi su una griglia e contornati
func _forme(nome: String, modello: String, nodo: String, alto: float, epsilon: float, riquadro: int = 0) -> String:
	var scena: Node = (load("res://modelli/%s.glb" % modello) as PackedScene).instantiate()
	var larga := int((X1 - X0) / CELLA)
	var alta := int((Z1 - Z0) / CELLA)
	var griglia := BitMap.new()
	griglia.create(Vector2i(larga, alta))
	for m: MeshInstance3D in scena.find_children("*", "MeshInstance3D", true, false):
		if nodo != "" and str(m.name) != nodo:
			continue
		var t := m.transform
		var su := m.get_parent()
		while su != scena and su is Node3D:
			t = (su as Node3D).transform * t
			su = su.get_parent()
		for s in m.mesh.get_surface_count():
			var a := m.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var indici: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
			for i in range(0, indici.size(), 3):
				var p := [t * v[indici[i]], t * v[indici[i + 1]], t * v[indici[i + 2]]]
				if maxf(p[0].y, maxf(p[1].y, p[2].y)) < alto:
					continue
				_stendi(griglia, Vector2(p[0].x, p[0].z), Vector2(p[1].x, p[1].z), Vector2(p[2].x, p[2].z))
	scena.free()
	var righe: Array[String] = []
	var lato := Vector2i(larga, alta) if riquadro == 0 else Vector2i(riquadro, riquadro)
	for gy in range(0, alta, lato.y):
		for gx in range(0, larga, lato.x):
			var pezzo := Rect2i(gx, gy, mini(lato.x, larga - gx), mini(lato.y, alta - gy))
			for poligono: PackedVector2Array in griglia.opaque_to_polygons(pezzo, epsilon):
				# punti della griglia: sotto è un sassolino
				if poligono.size() < 3 or _area(poligono) < (2.0 if riquadro > 0 else 6.0):
					continue
				var punti: Array[String] = []
				for q in poligono:
					var in_griglia := q + Vector2(pezzo.position)  # i punti sono relativi al riquadro chiesto
					punti.append("%.2f,%.2f" % [X0 + in_griglia.x * CELLA, Z0 + in_griglia.y * CELLA])
				righe.append("\t[%s]," % ",".join(punti))
	print(nome, ": ", righe.size(), " sagome")
	return "const %s := [\n%s\n]\n\n" % [nome, "\n".join(righe)]


## Un triangolo sulla griglia, lati compresi (i muri sono più stretti di una cella)
func _stendi(griglia: BitMap, a: Vector2, b: Vector2, c: Vector2) -> void:
	for lato: Array in [[a, b], [b, c], [c, a]]:
		var passi := maxi(1, int(ceil((lato[0] as Vector2).distance_to(lato[1]) / (CELLA * 0.5))))
		for i in passi + 1:
			_punto(griglia, (lato[0] as Vector2).lerp(lato[1], float(i) / passi))
	var basso := a.min(b).min(c)
	var cima := a.max(b).max(c)
	var z := maxf(basso.y, Z0)
	while z <= minf(cima.y, Z1):
		var x := maxf(basso.x, X0)
		while x <= minf(cima.x, X1):
			if Geometry2D.point_is_inside_triangle(Vector2(x, z), a, b, c):
				_punto(griglia, Vector2(x, z))
			x += CELLA
		z += CELLA


func _punto(griglia: BitMap, p: Vector2) -> void:
	var q := Vector2i(floori((p.x - X0) / CELLA), floori((p.y - Z0) / CELLA))
	if q.x >= 0 and q.y >= 0 and q.x < griglia.get_size().x and q.y < griglia.get_size().y:
		griglia.set_bitv(q, true)


func _area(p: PackedVector2Array) -> float:
	var s := 0.0
	for i in p.size():
		s += p[i].cross(p[(i + 1) % p.size()])
	return absf(s) / 2.0


## I posti delle piante dentro la finestra
func _piante(nome: String, nodi: Array) -> String:
	var scena: Node = (load("res://modelli/vegetazione.glb") as PackedScene).instantiate()
	var punti: Array[String] = []
	for n: Node in scena.find_children("*", "Node3D", true, false):
		if not str(n.name) in nodi:
			continue
		var dove: Array[Vector3] = []
		if n is MultiMeshInstance3D:
			for i in (n as MultiMeshInstance3D).multimesh.instance_count:
				dove.append((n as Node3D).transform * (n as MultiMeshInstance3D).multimesh.get_instance_transform(i).origin)
		elif n.get_child_count() > 0:
			for f: Node in n.get_children():
				dove.append((n as Node3D).transform * (f as Node3D).position)
		else:
			dove.append((n as Node3D).position)
		for p in dove:
			if p.x > X0 and p.x < X1 and p.z > Z0 and p.z < Z1:
				punti.append("%.1f,%.1f" % [p.x, p.z])
	scena.free()
	print(nome, ": ", punti.size(), " piante")
	return "const %s := [%s]\n" % [nome, ",".join(punti)]


## Dentro: l'ingombro a terra dei mobili grandi, [x0, z0, x1, z1] in metri nelle coordinate degli interni
func _arredi(nome: String, nodi: Array) -> String:
	var scena: Node = (load("res://modelli/interni.glb") as PackedScene).instantiate()
	var righe: Array[String] = []
	for n: String in nodi:
		var mobile := scena.get_node_or_null(NodePath(n)) as Node3D
		if mobile == null:
			push_warning("manca il mobile " + n)
			continue
		var scatola := AABB()
		var primo := true
		var maglie: Array = mobile.find_children("*", "MeshInstance3D", true, false)
		if mobile is MeshInstance3D:
			maglie.append(mobile)
		for m: MeshInstance3D in maglie:
			var t := m.transform
			var su: Node = m.get_parent()
			while m != mobile and su != scena:
				t = (su as Node3D).transform * t
				su = su.get_parent()
			var b := t * m.mesh.get_aabb()
			scatola = b if primo else scatola.merge(b)
			primo = false
		righe.append("\t[%.2f,%.2f,%.2f,%.2f]," % [scatola.position.x, scatola.position.z, scatola.end.x, scatola.end.z])
	scena.free()
	print(nome, ": ", righe.size(), " mobili")
	return "const %s := [\n%s\n]\n" % [nome, "\n".join(righe)]
