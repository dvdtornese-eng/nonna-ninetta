class_name PuliziaCasa
extends RefCounted
## Gli oggetti minuti del guscio che la semplificazione ha rovinato (erbe senza foglie, agli a cubetti, scopa
## senza saggina…): si tolgono i pezzi staccati che stanno tutti dentro una di queste scatole, e dettagli_*.gd
## li rifà. Muri, travi e mobili non stanno per intero in nessuna scatola e restano.
## Scatole locali della casa: [x0, y0, z0, x1, y1, z1].

const SCATOLE := {
	"erbe": [-1.35, 1.9, -0.2, -0.45, 4.2, 0.7],
	"mensola": [2.45, 1.45, 2.45, 3.45, 1.8, 2.8],
	"zerbino": [-0.65, -0.01, 2.25, 0.65, 0.05, 2.65],
	"scopa": [-1.45, -0.01, 2.3, -1.15, 1.42, 2.82],
	"legna": [2.0, -0.01, -2.75, 3.3, 0.2, -2.1],
	"secchio": [1.25, -0.01, -2.62, 1.65, 0.3, -2.22],
	"soffietto": [1.15, 1.0, -2.82, 1.45, 1.6, -2.68],
	"mestoli": [-1.85, 1.2, -2.82, -1.4, 1.7, -2.65],
	"sacco": [-3.55, -0.01, 2.3, -3.1, 0.45, 2.8],
	"orcio": [-3.56, -0.01, 1.9, -3.2, 0.45, 2.3],
	"quadro": [3.52, 1.15, 2.25, 3.62, 1.55, 2.75],
	"collane": [3.4, 1.6, 1.0, 3.62, 2.4, 2.2],
	"fiaschi": [-6.95, 1.95, -2.82, -5.05, 2.4, -2.4],
	"cassette": [-4.95, -0.01, -1.95, -4.15, 0.35, -0.4],
	"tappeto": [5.15, -0.01, -1.25, 8.25, 0.03, 1.25],
	"croce": [4.8, 1.4, 2.7, 5.0, 1.9, 2.82],
	"orologio": [8.0, 1.55, 2.7, 8.4, 1.95, 2.82],
	"lampada": [8.7, 0.45, -1.75, 9.35, 0.75, -1.25],
	"cesto": [7.75, -0.01, 1.65, 8.25, 0.35, 2.15],
	"tino": [-8.25, -0.01, -1.2, -7.55, 0.55, -0.5],
	"aglio": [-4.6, -0.01, 0.95, -4.2, 0.35, 1.35],
	"capase": [-1.75, -0.01, -2.75, -1.15, 0.6, -2.1],
	"orcio2": [2.85, -0.01, 2.1, 3.55, 0.8, 2.75],
	"capasone": [-6.5, -0.01, -2.75, -5.6, 1.0, -1.85],
	"capasa_cantina": [-4.85, -0.01, 2.0, -4.25, 0.5, 2.65],
	"damigiana": [-4.6, -0.01, -2.65, -4.05, 0.6, -2.1],
	# il fondo scuro sotto il vecchio cesto accanto alla legna, e i ciocchi piatti a stella nel focolare
	"fondo_cesta": [2.34, -0.02, -2.18, 2.86, 0.03, -1.65],
	"ceppi_fuoco": [-0.45, 0.44, -2.75, 0.7, 0.59, -1.84],
	# i due battenti della porta: due lastre turchesi lisce, di taglio verso la tavola
	"anta_ovest": [-0.88, -0.01, 2.22, -0.63, 2.2, 2.88],
	"anta_est": [0.63, -0.01, 2.22, 0.88, 2.2, 2.88],
	# il piede del lavello: una scatola bianca liscia; dettagli_ponente.gd la rifà di conci di pietra leccese
	"pila": [-2.72, -0.01, 2.26, -1.68, 0.86, 2.82],
}


## I triangoli da togliere: indice del triangolo -> nome della scatola (`scatole`: di norma quelle del guscio)
static func da_togliere(v: PackedVector3Array, ind: PackedInt32Array, t: Transform3D, scatole: Dictionary = SCATOLE) -> Dictionary:
	# si uniscono i vertici che stanno nello stesso punto (al millimetro): un oggetto è un pezzo staccato
	var posti := {}
	var di := PackedInt32Array()
	di.resize(v.size())
	var punti := PackedVector3Array()
	for i in v.size():
		var p := t * v[i]
		var chiave := Vector3i((p * 1000.0).round())
		var n: int = posti.get(chiave, -1)
		if n < 0:
			n = punti.size()
			posti[chiave] = n
			punti.append(p)
		di[i] = n
	# Array e non PackedInt32Array: passa per riferimento, e _radice accorcia il cammino senza copiarlo
	var padre: Array = range(punti.size())
	for i in range(0, ind.size(), 3):
		var a := _radice(padre, di[ind[i]])
		for k in [1, 2]:
			var b := _radice(padre, di[ind[i + k]])
			if a != b:
				padre[b] = a
	var casse := {}  ## radice -> AABB del pezzo
	for i in punti.size():
		var r := _radice(padre, i)
		casse[r] = (casse[r] as AABB).expand(punti[i]) if casse.has(r) else AABB(punti[i], Vector3.ZERO)
	var scelti := {}  ## radice -> nome della scatola
	for r: int in casse:
		var cassa: AABB = casse[r]
		for nome: String in scatole:
			if scatola(nome, scatole).encloses(cassa):
				scelti[r] = nome
				break
	var via := {}
	for i in range(0, ind.size(), 3):
		var r := _radice(padre, di[ind[i]])
		if scelti.has(r):
			@warning_ignore("integer_division")
			via[i / 3] = scelti[r]
	return via


## Per ogni vertice del guscio: 1 pavimento, 2 muri, volte e cappa, 3 pietra del camino, 0 altro.
## Si riconoscono dalla grandezza dei pezzi staccati: il resto (mensole, travi, cornici) tiene la sua immagine.
static func tipi_muro(v: PackedVector3Array, ind: PackedInt32Array, t: Transform3D) -> PackedVector2Array:
	var posti := {}
	var di := PackedInt32Array()
	di.resize(v.size())
	for i in v.size():
		var chiave := Vector3i((t * v[i] * 500.0).round())
		var n: int = posti.get(chiave, -1)
		if n < 0:
			n = posti.size()
			posti[chiave] = n
		di[i] = n
	var padre: Array = range(posti.size())
	for i in range(0, ind.size(), 3):
		var a := _radice(padre, di[ind[i]])
		for k in [1, 2]:
			var b := _radice(padre, di[ind[i + k]])
			if a != b:
				padre[b] = a
	var area := {}
	var casse := {}
	for i in range(0, ind.size(), 3):
		var r := _radice(padre, di[ind[i]])
		var p0 := t * v[ind[i]]
		var p1 := t * v[ind[i + 1]]
		var p2 := t * v[ind[i + 2]]
		area[r] = area.get(r, 0.0) + (p1 - p0).cross(p2 - p0).length() * 0.5
		var c: AABB = casse.get(r, AABB(p0, Vector3.ZERO))
		casse[r] = c.expand(p0).expand(p1).expand(p2)
	var tipi := PackedVector2Array()
	tipi.resize(v.size())
	for i in v.size():
		var r := _radice(padre, di[i])
		var c: AABB = casse.get(r, AABB())
		var a: float = area.get(r, 0.0)
		var m := c.get_center()
		if a > 10.0:
			tipi[i] = Vector2(1.0 if c.size.y < 0.01 and c.position.y < 0.01 else 2.0, 0.0)
		elif absf(m.x) < 1.35 and m.z < -1.8 and a > 0.3 and (c.size.z > 0.06 or c.size.y < 0.1):
			# il camino: stipiti, architrave, piano e base di pietra leccese; la cappa è di calce
			tipi[i] = Vector2(3.0 if c.end.y < 2.05 else 2.0, 0.0)
	return tipi


static func scatola(nome: String, scatole: Dictionary = SCATOLE) -> AABB:
	var s: Array = scatole[nome]
	var a := Vector3(s[0], s[1], s[2])
	return AABB(a, Vector3(s[3], s[4], s[5]) - a)


static func _radice(padre: Array, i: int) -> int:
	while padre[i] != i:
		padre[i] = padre[padre[i]]  # il cammino si accorcia da sé
		i = padre[i]
	return i
