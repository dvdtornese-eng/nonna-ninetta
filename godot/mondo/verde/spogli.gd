extends RefCounted
## Il verde d'inverno, senza immagini in più: le viti ad alberello pugliese (ceppo corto, tre braccia potate)
## e la chioma nuda di fico, mandorlo e melograno: branche di legno che partono dal tronco, da ogni branca i rami, da
## ogni ramo i rametti e i getti corti. Tutto legno vero, attaccato: le carte con i rametti disegnati, da lontano,
## si sbriciolavano in puntini staccati.

const G := preload("res://mondo/verde/geometrie.gd")
const C := preload("res://mondo/verde/costruttore.gd")
## La casella di foglie.webp che dice a foglie.gdshader «questo è un rametto»: nelle UV dei nastri ci sta il mezzo
## spessore (x) e il lato (y: -1, 0 sulla punta, +1); il disegno non si legge più
const RAMETTI := Vector2(0.25, 0.875)


## I rametti come nastri: due vertici per punto dell'asse, che foglie.gdshader allarga di fronte a chi guarda, mai più
## stretti di un pixel (così restano interi anche da lontano). TANGENT è l'asse del rametto
class Fili:
	var v := PackedVector3Array()
	var t := PackedFloat32Array()
	var uv := PackedVector2Array()
	var col := PackedColorArray()
	var idx := PackedInt32Array()

	func _vertice(p: Vector3, asse: Vector3, mezzo: float, lato: int, tinta: Color) -> void:
		v.append(p)
		t.append_array(PackedFloat32Array([asse.x, asse.y, asse.z, 1.0]))
		uv.append(RAMETTI + Vector2(mezzo, lato * 0.0625))
		col.append(tinta)

	## Un filo lungo `punti`, mezzo spessore da r0 a r1. L'ultimo punto è la punta (un vertice solo); `continua`
	## la lascia larga r1, per ciò che da lì prosegue (a punta, il rametto in cima restava staccato)
	func filo(punti: PackedVector3Array, r0: float, r1: float, tinta: Color, continua := false) -> void:
		var ultimo := punti.size() - 1
		var primo := v.size()
		for k in punti.size():
			var asse := (punti[mini(k + 1, ultimo)] - punti[maxi(k - 1, 0)]).normalized()
			var mezzo := lerpf(r0, r1, float(k) / ultimo)
			if k == ultimo and not continua:
				_vertice(punti[k], asse, mezzo, 0, tinta)
			else:
				_vertice(punti[k], asse, mezzo, -1, tinta)
				_vertice(punti[k], asse, mezzo, 1, tinta)
		for k in ultimo:
			var q := primo + k * 2
			if k < ultimo - 1 or continua:
				idx.append_array(PackedInt32Array([q, q + 1, q + 3, q, q + 3, q + 2]))
			else:
				idx.append_array(PackedInt32Array([q, q + 1, q + 2]))

	func maglia() -> ArrayMesh:
		var su := PackedVector3Array()
		su.resize(v.size())
		su.fill(Vector3.UP) # la normale vera la fa lo shader
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = su
		arr[Mesh.ARRAY_TANGENT] = t
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_COLOR] = col
		arr[Mesh.ARRAY_INDEX] = idx
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		return m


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
	_tratto(st, Vector3(0, -0.06, 0), collo, 0.065, 0.048, 3)
	for k in 3:
		var a := k * TAU / 3.0 + r.randf_range(-0.4, 0.4)
		var fuori := Vector3(cos(a), 0, sin(a))
		# un tratto per braccio: i ceppi sono centinaia e si vedono da qualche metro in su
		var testa := collo + fuori * r.randf_range(0.11, 0.2) + Vector3(0, r.randf_range(0.17, 0.28), 0)
		_tratto(st, collo, testa, 0.036, 0.014, 3)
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
		for k: int in [0, 2, 1, 0, 3, 2]:  # in senso orario da fuori: a rovescio erano illuminati da dentro
			st.set_normal(q[k][1])
			st.set_uv(Vector2(float(q[k][2]) / lati, q[k][3] * da.distance_to(a) * 2.0))
			st.add_vertex(q[k][0])


## La chioma nuda di un albero da frutto: [legno (branche), nastri (rami, rametti e getti)]. `foglie` dice dove
## stava la chioma: i suoi mazzi di carte diventano altrettante branche, una carta ogni `passo` un ramo
static func nuda(tronco: Mesh, foglie: Mesh, seme: int, passo: int) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = seme
	var legno_tronco: PackedVector3Array = tronco.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var pv: PackedVector3Array = foglie.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var centri := PackedVector3Array()
	@warning_ignore("integer_division")
	for k in pv.size() / 4:
		centri.append((pv[k * 4] + pv[k * 4 + 1] + pv[k * 4 + 2] + pv[k * 4 + 3]) * 0.25)
	var legno := C.new()
	var fili := Fili.new()
	var mazzi := _mazzi(centri, clampi(int(centri.size() / 16.0), 6, 9))
	for mazzo: PackedVector3Array in mazzi:
		if mazzo.is_empty():
			continue
		var mezzo := Vector3.ZERO
		for p in mazzo:
			mezzo += p / mazzo.size()
		# la branca parte dal punto del legno più vicino che sta più in basso del mazzo
		var piede := Vector3.ZERO
		var meglio := 1e9
		for p in legno_tronco:
			var d := p.distance_squared_to(mezzo) + (0.0 if p.y < mezzo.y - 0.15 and p.y > 0.5 else 100.0)
			if d < meglio:
				meglio = d
				piede = p
		# due gomiti, uno di qua e uno di là: con uno solo le branche lunghe restavano travi dritte
		var fine_branca := piede.lerp(mezzo, 0.92)
		var lungo := piede.distance_to(fine_branca)
		var traverso := (fine_branca - piede).cross(Vector3.UP).normalized() * lungo * r.randf_range(0.1, 0.17) * (1.0 if r.randf() < 0.5 else -1.0)
		var gomito := piede.lerp(fine_branca, 0.3) + traverso + Vector3.UP * lungo * r.randf_range(0.14, 0.22)
		var altro := piede.lerp(fine_branca, 0.68) - traverso + Vector3.UP * lungo * r.randf_range(0.0, 0.1)
		var branca := C.curva(PackedVector3Array([piede, gomito, altro, fine_branca]), 8)
		legno.tubo(branca, 0.065, 0.01, 5, Color.WHITE)  # in punta sottile: mozza pareva un palo
		for k in range(0, mazzo.size(), passo):
			var fine := mazzo[k]
			var vicino := 2
			for i in range(3, branca.size()):
				if branca[i].distance_squared_to(fine) < branca[vicino].distance_squared_to(fine):
					vicino = i
			# non tutti dallo stesso nodo e non dritti: partivano a raggiera, come spuntoni. Il primo continua la punta
			var da := branca[maxi(1, vicino - r.randi_range(0, 3))] if k > 0 else branca[branca.size() - 1]
			var punta := da.lerp(fine, 0.8)
			var storta := Vector3(r.randf_range(-0.1, 0.1), r.randf_range(0.05, 0.14), r.randf_range(-0.1, 0.1))
			var nodo := da.lerp(punta, 0.35) + storta
			var secondo := da.lerp(punta, 0.7) + Vector3(-storta.x * 0.6, storta.y * 0.7, -storta.z * 0.6)
			_ramo(fili, r, PackedVector3Array([da, nodo, secondo, punta]))
	# lo shader della corteccia vuole il fronte fuori, come nei tronchi del modello: i tubi di `costruttore` l'hanno dentro
	for i in range(0, legno.idx.size(), 3):
		var b := legno.idx[i + 1]
		legno.idx[i + 1] = legno.idx[i + 2]
		legno.idx[i + 2] = b
	return [legno.maglia(), fili.maglia()]


## Un ramo (4 punti) con i suoi quattro rametti a gomito, ognuno col suo getto, e due getti corti: 24 triangoli.
## Si aprono poco dal ramo e poi salgono: ad angolo retto parevano spine
static func _ramo(fili: Fili, r: RandomNumberGenerator, asse: PackedVector3Array) -> void:
	var tono := r.randf_range(0.82, 1.0)
	fili.filo(asse, 0.017, 0.008, Color(tono, tono, tono), true)
	var fianco := 1.0 if r.randf() < 0.5 else -1.0
	# dove nasce ognuno (tratto, quanto): tre lungo il ramo, alternati, e uno che lo continua in cima
	for dove: Vector2 in [Vector2(0, 0.7), Vector2(1, 0.55), Vector2(2, 0.3), Vector2(2, 1.0)]:
		var i := int(dove.x)
		var da := asse[i].lerp(asse[i + 1], dove.y)
		var avanti := (asse[i + 1] - asse[i]).normalized()
		var di_lato := avanti.cross(Vector3(r.randf_range(-0.6, 0.6), 1.0, r.randf_range(-0.6, 0.6))).normalized() * fianco
		fianco = -fianco
		var verso := (avanti * 0.8 + di_lato * r.randf_range(0.3, 0.7) + Vector3.UP * r.randf_range(0.1, 0.45)).normalized()
		var quanto := r.randf_range(0.28, 0.44)
		var gomito := da + verso * quanto * 0.55
		var cima := gomito + (verso * 0.5 + Vector3.UP * 0.6 - di_lato * r.randf_range(0.0, 0.5)).normalized() * quanto * 0.55
		var t := tono * r.randf_range(0.92, 1.08)
		fili.filo(PackedVector3Array([da, gomito, cima]), 0.008, 0.005, Color(t, t, t))
		var getto := (verso * 0.6 + di_lato * 0.45 + Vector3.UP * r.randf_range(0.1, 0.6)).normalized()
		fili.filo(PackedVector3Array([da.lerp(gomito, r.randf_range(0.7, 1.0)), gomito + getto * r.randf_range(0.14, 0.24)]), 0.005, 0.003, Color(t, t, t))
	for i in 2:
		var da := asse[i].lerp(asse[i + 1], r.randf_range(0.3, 0.9))
		var avanti := (asse[i + 1] - asse[i]).normalized()
		var verso := (avanti * 0.7 + Vector3(r.randf_range(-0.7, 0.7), r.randf_range(0.3, 0.9), r.randf_range(-0.7, 0.7))).normalized()
		fili.filo(PackedVector3Array([da, da + verso * r.randf_range(0.14, 0.24)]), 0.005, 0.003, Color(tono, tono, tono))


## I centri delle carte divisi in `quanti` mazzi vicini (k-medie, partendo dai più lontani fra loro)
static func _mazzi(centri: PackedVector3Array, quanti: int) -> Array:
	var cuori := PackedVector3Array([centri[0]])
	while cuori.size() < quanti:
		var scelto := centri[0]
		var lontano := -1.0
		for p in centri:
			var d := 1e9
			for c in cuori:
				d = minf(d, p.distance_squared_to(c))
			if d > lontano:
				lontano = d
				scelto = p
		cuori.append(scelto)
	var mazzi: Array = []
	for giro in 5:
		mazzi = []
		for k in quanti:
			mazzi.append(PackedVector3Array())
		for p in centri:
			var suo := 0
			for k in range(1, quanti):
				if p.distance_squared_to(cuori[k]) < p.distance_squared_to(cuori[suo]):
					suo = k
			var m: PackedVector3Array = mazzi[suo]
			m.append(p)
			mazzi[suo] = m
		for k in quanti:
			var m: PackedVector3Array = mazzi[k]
			if m.is_empty():
				continue
			var somma := Vector3.ZERO
			for p in m:
				somma += p
			cuori[k] = somma / m.size()
	return mazzi
