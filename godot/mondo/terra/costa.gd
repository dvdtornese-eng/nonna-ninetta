extends RefCounted
## La scogliera di calcare: la parete del plastico spezzata a strati (senza muovere il ciglio, che combacia col
## terreno), la sua continuazione ai due lati fino all'orizzonte e i massi franati al piede.

const ORIZZONTE := 900.0
const SOTTO := -1.15  ## sopra questa quota non si sposta niente: è il ciglio, cucito al terreno

static var _rumore: FastNoiseLite


static func _noise() -> FastNoiseLite:
	if _rumore == null:
		_rumore = FastNoiseLite.new()
		_rumore.seed = 35
		_rumore.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		_rumore.frequency = 0.42
		_rumore.fractal_octaves = 3
	return _rumore


## Di quanto si sposta un punto della parete: gradoni fra uno strato e l'altro, sporgenze e anfratti
static func spezza_punto(p: Vector3) -> Vector3:
	var k := clampf((SOTTO - p.y) / 0.5, 0.0, 1.0)
	if k <= 0.0:
		return p
	var n := _noise()
	var strato := fposmod(p.y * 1.25 + n.get_noise_2d(p.x * 0.35, p.z * 0.35) * 0.9, 1.0)
	var gradone := (smoothstep(0.0, 0.18, strato) - smoothstep(0.55, 1.0, strato)) * 0.34 - 0.12
	var grosso := n.get_noise_3d(p.x * 0.8, p.y * 0.5, p.z * 0.8)
	var fino := n.get_noise_3d(p.x * 2.6 + 40.0, p.y * 2.6, p.z * 2.6)
	var fuori := (gradone + grosso * 0.95 + fino * 0.3) * k
	return p + Vector3(n.get_noise_3d(p.y * 3.0, p.z, p.x * 1.7) * 0.3 * k, fino * 0.12 * k, fuori)


## La parete del modello, spezzata e a spigoli vivi; con «fitta» anche suddivisa (in leggera no: un quarto dei triangoli)
static func parete(intera: Mesh, fitta := true) -> ArrayMesh:
	var dati := intera.surface_get_arrays(0)
	var punti: PackedVector3Array = dati[Mesh.ARRAY_VERTEX]
	var indici: PackedInt32Array = dati[Mesh.ARRAY_INDEX]
	var spigoli := PackedVector3Array()  ## tre punti a triangolo, a spigoli vivi: niente indici da cercare
	var normali := PackedVector3Array()
	var gia: Dictionary[Vector3, Vector3] = {}  ## punto → spezzato: i vicini lo ripetono, il rumore si chiede una volta
	for i in range(0, indici.size(), 3):
		var a := punti[indici[i]]
		var b := punti[indici[i + 1]]
		var c := punti[indici[i + 2]]
		var tre := PackedVector3Array([a, b, c])
		# il ciglio resta intero: spezzarlo aprirebbe fessure col terreno
		if minf(a.y, minf(b.y, c.y)) <= SOTTO:
			if fitta:
				var ab := (a + b) * 0.5
				var bc := (b + c) * 0.5
				var ca := (c + a) * 0.5
				tre = PackedVector3Array([a, ab, ca, ab, b, bc, ca, bc, c, ab, bc, ca])
			for k in tre.size():
				var p := tre[k]
				if not gia.has(p):
					gia[p] = spezza_punto(p)
				tre[k] = gia[p]
		for k in range(0, tre.size(), 3):
			var n := (tre[k + 2] - tre[k]).cross(tre[k + 1] - tre[k]).normalized()
			for e in 3:
				spigoli.append(tre[k + e])
				normali.append(n)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = spigoli
	arrays[Mesh.ARRAY_NORMAL] = normali
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## La costa ai due lati del plastico, dalla campagna fin sotto il mare
static func lontana() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for colonne: Array[PackedVector3Array] in _colonne():
		for c in colonne.size() - 1:
			var a := colonne[c]
			var b := colonne[c + 1]
			for i in a.size() - 1:
				_faccia(st, a[i], b[i], b[i + 1])
				_faccia(st, a[i], b[i + 1], a[i + 1])
	return st.commit()


## La striscia in piano dove la costa sporge oltre il bordo della campagna (triangoli, stesso verso del suolo):
## si vede da terra, e si disegna insieme alla campagna
static func ciglio_lontano() -> PackedVector3Array:
	var v := PackedVector3Array()
	for colonne: Array[PackedVector3Array] in _colonne():
		for c in colonne.size() - 1:
			var a := colonne[c][0]
			var b := colonne[c + 1][0]
			if a.z > Quote.COSTA_Z or b.z > Quote.COSTA_Z:
				var ya := Vector3(a.x, a.y - 0.004, Quote.COSTA_Z - 0.2)
				var yb := Vector3(b.x, b.y - 0.004, Quote.COSTA_Z - 0.2)
				v.append_array([ya, yb, b, ya, b, a])
	return v


## Le colonne di punti della parete ai due lati, dal ciglio al fondo, sempre in ordine di x crescente
static func _colonne() -> Array:
	var caso := RandomNumberGenerator.new()
	caso.seed = 35
	var x0 := Quote.PLASTICO.position.x - 14.0 + 0.4
	var x1 := Quote.PLASTICO.end.x + 14.0 - 0.4
	var tratti: Array = []
	for tratto: Array in [[x0, -ORIZZONTE], [x1, ORIZZONTE]]:
		var colonne: Array[PackedVector3Array] = []
		var x: float = tratto[0]
		var verso := signf(tratto[1] - tratto[0])
		var passo := 1.3
		while x * verso < tratto[1] * verso:
			var cala := sin(x * 0.045) * 1.6 + sin(x * 0.013 + 1.0) * 2.4
			var k := clampf(absf(x - tratto[0]) / 18.0, 0.0, 1.0)  # parte a filo del plastico
			var colonna := PackedVector3Array()
			var alti := [Quote.TERRA_Y - 0.05, -0.5, -1.25, -1.75, -2.35, -2.95, Quote.MARE_Y - 0.8]
			var fuori := [0.0, 0.5, 0.75, 1.2, 1.55, 2.3, 2.8]
			for i in alti.size():
				var sporgi: float = fuori[i] + (caso.randf_range(-0.55, 0.55) if i > 0 else 0.0)
				var su: float = alti[i] + (caso.randf_range(-0.2, 0.2) if i > 0 and i < alti.size() - 1 else 0.0)
				colonna.append(Vector3(x + (caso.randf_range(-0.35, 0.35) if i > 1 else 0.0), su, Quote.COSTA_Z + cala * k + sporgi))
			colonne.append(colonna)
			x += passo * verso
			passo = minf(passo * 1.07, 14.0)  # lontano bastano pochi spigoli
		if verso < 0.0:
			colonne.reverse()
		tratti.append(colonne)
	return tratti


## Più maglie con lo stesso materiale in una sola (solo punti e normali), ognuna al suo posto: una chiamata
static func unite(pezzi: Array) -> ArrayMesh:
	var punti := PackedVector3Array()
	var normali := PackedVector3Array()
	var indici := PackedInt32Array()
	for pezzo: Array in pezzi:
		var dati := (pezzo[0] as Mesh).surface_get_arrays(0)
		var t: Transform3D = pezzo[1]
		var giro := t.basis.inverse().transposed()
		var base := punti.size()
		for p: Vector3 in dati[Mesh.ARRAY_VERTEX]:
			punti.append(t * p)
		for n: Vector3 in dati[Mesh.ARRAY_NORMAL]:
			normali.append((giro * n).normalized())
		var suoi: Variant = dati[Mesh.ARRAY_INDEX]
		if suoi == null or suoi.size() == 0:
			suoi = range(punti.size() - base)
		for j: int in suoi:
			indici.append(base + j)
	var a: Array = []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = punti
	a[Mesh.ARRAY_NORMAL] = normali
	a[Mesh.ARRAY_INDEX] = indici
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return mesh


## Un masso: un ottaedro suddiviso due volte, gonfiato a caso (128 facce a spigoli vivi), raggio circa 1
static func masso(seme: int) -> ArrayMesh:
	var facce: Array = []
	var v := [Vector3.UP, Vector3.DOWN, Vector3.RIGHT, Vector3.BACK, Vector3.LEFT, Vector3.FORWARD]
	for j in 4:
		var a: Vector3 = v[2 + j]
		var b: Vector3 = v[2 + (j + 1) % 4]
		facce.append([v[0], a, b])
		facce.append([v[1], b, a])
	for giro in 2:
		var nuove: Array = []
		for t: Array in facce:
			var ab: Vector3 = ((t[0] + t[1]) * 0.5).normalized()
			var bc: Vector3 = ((t[1] + t[2]) * 0.5).normalized()
			var ca: Vector3 = ((t[2] + t[0]) * 0.5).normalized()
			nuove.append_array([[t[0], ab, ca], [ab, t[1], bc], [ca, bc, t[2]], [ab, bc, ca]])
		facce = nuove
	var n := FastNoiseLite.new()
	n.seed = seme
	n.frequency = 0.9
	var gonfia := func(d: Vector3) -> Vector3:
		var r := 1.0 + n.get_noise_3dv(d) * 0.75 + n.get_noise_3dv(d * 2.7) * 0.25
		var p: Vector3 = d * r
		p.y = clampf(p.y, -0.5, 0.55) * 0.9  # schiacciati: sono lastre franate
		# sotto la metà i fianchi scendono a piombo e si allargano: un masso che si stringe in basso pare sospeso
		var largo := Vector2(d.x, d.z).length()
		if d.y < 0.0 and largo > 0.01:
			var k := lerpf(largo, 1.15, 0.85) / largo
			p.x *= k
			p.z *= k
		if p.y < -0.05:
			p.y -= 0.3  # la base scende: nell'acqua si vede la linea di galleggiamento, mai il sotto
		return p
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for t: Array in facce:
		_faccia(st, gonfia.call(t[0]), gonfia.call(t[1]), gonfia.call(t[2]))
	return st.commit()


## Dove stanno i massi: al piede della parete (nell'acqua bassa) e qualcuno sul ciglio, lontano dal belvedere.
## `bordo` dà la z del ciglio a una certa x. Torna tre liste di trasformazioni: il piede (due forme) e il ciglio.
static func posti_massi(bordo: Callable, quanti: int) -> Array:
	var caso := RandomNumberGenerator.new()
	caso.seed = 71
	var forme: Array = [[], [], []]
	var punti: Array[PackedVector3Array] = []
	for k in 2:
		punti.append(masso(11 + k * 6).surface_get_arrays(0)[Mesh.ARRAY_VERTEX])
	for i in quanti:
		var x := caso.randf_range(-44.0, 52.0)
		var grande := caso.randf()
		var s := lerpf(0.45, 1.4, grande * grande)
		var z: float = bordo.call(x) + caso.randf_range(1.3, 3.6)
		var base := Basis.from_euler(Vector3(caso.randf_range(-0.25, 0.25), caso.randf() * TAU, caso.randf_range(-0.25, 0.25))).scaled_local(Vector3.ONE * s)
		# piantati nell'acqua: la punta più bassa sta sotto il cavo dell'onda, così non se ne vede mai il sotto
		var fondo := INF
		for v: Vector3 in punti[i % 2]:
			fondo = minf(fondo, (base * v).y)
		var y := Quote.MARE_Y - fondo - (0.22 + 0.22 * s)
		forme[i % 2].append(Transform3D(base, Vector3(x, y, z)))
	# sul ciglio: blocchi affioranti, mai davanti al sedile del belvedere né sulle strade
	for p: Array in [[-24.0, 0.65], [-17.5, 0.5], [-9.0, 0.8], [11.0, 0.6], [24.5, 0.75], [34.0, 0.55], [-33.0, 0.6]]:
		var x: float = p[0]
		var z: float = bordo.call(x) - caso.randf_range(0.6, 1.5)
		var s: float = p[1]
		var base := Basis(Vector3.UP, caso.randf() * TAU)
		forme[2].append(Transform3D(base.scaled_local(Vector3(s, s * 0.7, s)), Vector3(x, Quote.altezza(x, z) - s * 0.12, z)))
	return forme


static func _faccia(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var n := (c - a).cross(b - a).normalized()
	for v: Vector3 in [a, b, c]:
		st.set_normal(n)
		st.add_vertex(v)
