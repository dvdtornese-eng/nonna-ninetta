extends RefCounted
## I vasi lungo il muro di casa: gerani pieni (rossi, rosa, bianchi, salmone) e qualche vaso di basilico. Le foglie e
## le ombrelle sono carte di orto.webp; i fiori bianchi della casella prendono il colore dal vertice.

const C := preload("res://mondo/verde/costruttore.gd")
const Verdure := preload("res://mondo/verde/verdure.gd")

const FIORE_BIANCO := Vector2i(0, 3)
const FOGLIA := Vector2i(1, 3)
## colori in lineare (moltiplicano la tessitura): rosso, rosso, rosa, bianco, salmone
const COLORI: Array[Color] = [Color(0.55, 0.012, 0.012), Color(0.62, 0.02, 0.01), Color(0.78, 0.16, 0.32), Color(0.9, 0.86, 0.8), Color(0.82, 0.22, 0.1)]
## dove stanno i vasi di basilico (accanto ai gerani), in x e z
const BASILICO: Array[Vector2] = [Vector2(-2.05, -3.15), Vector2(4.2, -3.1), Vector2(-8.55, -3.1)]


static func aggiungi(maglie: Dictionary) -> void:
	var caso := RandomNumberGenerator.new()
	caso.seed = 41
	var vasi: Array[Transform3D] = []
	vasi.assign(maglie["geranio_vaso"][1])
	# ogni pianta per conto suo, nel posto del suo vaso: cinque colori in giro
	var verde := C.new()
	for i in vasi.size():
		_geranio(verde, caso, vasi[i], COLORI[i % COLORI.size()])
	var basilico: Array[Transform3D] = []
	for q in BASILICO:
		var y: float = vasi[0].origin.y
		var vicino := 1e9
		for x in vasi: # la quota è quella del vaso più vicino: il lastricato non è piano
			var d := Vector2(x.origin.x, x.origin.z).distance_to(q)
			if d < vicino:
				vicino = d
				y = x.origin.y
		var posto := Transform3D(Basis(Vector3.UP, caso.randf() * TAU), Vector3(q.x, y, q.y))
		basilico.append(posto)
		Verdure.pianta("basilico", posto.origin + Vector3(0, 0.19, 0), caso, verde, C.new(), false)
	var uno: Array[Transform3D] = [Transform3D.IDENTITY]
	maglie["geranio_pianta"] = [verde.maglia(), uno]
	maglie["geranio_vaso"] = [maglie["geranio_vaso"][0], vasi + basilico]


static func _geranio(st: C, caso: RandomNumberGenerator, vaso: Transform3D, colore: Color) -> void:
	var p := vaso.origin + Vector3(0, 0.2, 0)
	var scala := vaso.basis.get_scale().x
	var foglia := Verdure.cella(FOGLIA)
	for i in 22: # la cupola di foglie tonde, che trabocca dal vaso
		var a := i * 2.39996 + caso.randf()
		var d := 0.19 * sqrt((i + 0.5) / 22.0)
		var c := p + Vector3(cos(a) * d, 0.14 - d * 0.55 + caso.randf_range(-0.03, 0.04), sin(a) * d) * scala
		var fuori := Vector3(cos(a), 0, sin(a))
		var n := (fuori * d * 5.0 + Vector3.UP).normalized()
		var dx := n.cross(fuori).normalized()
		var r := caso.randf_range(0.048, 0.07) * scala
		var luce := caso.randf_range(0.72, 1.12)
		st.carta(c, dx * r, n.cross(dx) * r, n, foglia, Color(luce * 0.66, luce * 0.74, luce * 0.56))
	var fiore := Verdure.cella(FIORE_BIANCO)
	var quanti := caso.randi_range(5, 7)
	for i in quanti:
		var a := i * TAU / quanti + caso.randf()
		var d := 0.0 if i == 0 else caso.randf_range(0.09, 0.19)
		var cima := p + Vector3(cos(a) * d, caso.randf_range(0.24, 0.36) - d * 0.3, sin(a) * d) * scala
		var base := p + Vector3(cos(a) * d * 0.4, 0.08, sin(a) * d * 0.4) * scala
		var bianco := Rect2(Vector2(Verdure.BIANCO_FOGLIE) * 0.25 + Vector2(0.12, 0.12), Vector2(0.004, 0.004))
		st.carta((base + cima) * 0.5, Vector3(0.006, 0, 0), (cima - base) * 0.5, Vector3.BACK, bianco, Color(0.09, 0.17, 0.03))
		var r := caso.randf_range(0.066, 0.086) * scala
		var n := Vector3(cos(a) * 0.45, 1, sin(a) * 0.45).normalized()
		var dx := n.cross(Vector3.BACK).normalized()
		st.carta(cima, dx * r, n.cross(dx) * r, n, fiore, colore)
		# una seconda corolla di traverso: l'ombrella ha spessore anche vista di fianco
		var lato := Vector3(cos(a + 1.3), 0, sin(a + 1.3))
		st.carta(cima - Vector3(0, 0.012, 0), lato * r * 0.85, Vector3(0, r * 0.6, 0), lato.cross(Vector3.UP) + Vector3.UP, fiore, colore * 0.85)
