extends RefCounted
## La riva del belvedere e dell'uliveto (qualche ulivo, un fico d'India, agavi, cespugli di macchia mediterranea) e le
## foglie secche sotto gli ulivi. Tutto finisce nelle maglie che ci sono già: nessuna chiamata di disegno in più.

const C := preload("res://mondo/verde/costruttore.gd")

## [x, z, giro, grandezza]: nel campo delle due viste, fuori dalle strade della nonna
const ULIVI := [[-7.2, 33.0, 1.1, 0.7], [6.3, 34.0, 4.0, 0.55]]
const FICHI := [[-3.8, 31.2, 0.7, 0.8]]
const AGAVI := [[-0.9, 33.3, 0.4, 0.8], [-6.0, 31.0, 2.0, 0.65]]
## [x, z, giro, raggio, specie]: 0 lentisco e mirto (verde fitto), 1 rosmarino (grigio)
const CESPUGLI := [
	[-1.8, 32.7, 0.3, 0.5, 0], [-2.5, 33.3, 2.1, 0.7, 0], [1.45, 33.75, 4.2, 0.38, 1], [0.3, 33.8, 1.4, 0.45, 0],
	[-5.0, 32.8, 5.0, 0.75, 0], [-5.9, 32.0, 0.9, 0.45, 1], [-8.8, 31.6, 3.3, 0.65, 0], [4.5, 34.5, 2.7, 0.55, 1],
	[7.6, 33.6, 1.9, 0.65, 0], [9.6, 32.4, 0.2, 0.45, 1], [-11.0, 33.0, 4.6, 0.7, 0],
]
## [x, z, alto]: ciuffi d'erba al piede del sedile, fra i sassi e sul ciglio, anche dove il suolo è sterrato
const CIUFFI := [
	[1.85, 33.15, 0.3], [2.4, 33.45, 0.22], [4.2, 33.1, 0.34], [4.35, 32.8, 0.2], [1.82, 32.55, 0.18],
	[1.5, 32.1, 0.27], [1.25, 32.3, 0.19], [4.9, 33.6, 0.3], [5.2, 33.45, 0.22], [6.2, 33.2, 0.26],
	[0.7, 31.5, 0.24], [2.4, 30.5, 0.2], [2.6, 30.35, 0.28], [7.1, 30.1, 0.25], [6.85, 30.35, 0.17],
	[3.5, 29.6, 0.22], [8.2, 31.9, 0.3], [8.45, 31.7, 0.2],
]
const SECCHE := [Color(0.56, 0.42, 0.2), Color(0.66, 0.55, 0.26), Color(0.42, 0.29, 0.15), Color(0.5, 0.47, 0.28)]


static func _posto(x: float, z: float, giro: float, grandezza: float, affonda := 0.05) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, giro).scaled(Vector3.ONE * grandezza), Vector3(x, Quote.altezza(x, z) - affonda, z))


static func posti(lista: Array) -> Array[Transform3D]:
	var fuori: Array[Transform3D] = []
	for e: Array in lista:
		fuori.append(_posto(e[0], e[1], e[2], e[3]))
	return fuori


static func cespugli(specie: int) -> Array[Transform3D]:
	var fuori: Array[Transform3D] = []
	for e: Array in CESPUGLI:
		if e[4] == specie:
			fuori.append(_posto(e[0], e[1], e[2], e[3]))
	return fuori


## Un cespuglio di raggio 1: un cuore fitto e scuro, poi i rametti a cupola fino a terra, chiari in cima
static func cespuglio(specie: int, leggera: bool) -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = 17 + specie
	var st := C.new()
	var tinta := Color(0.86, 0.92, 0.70) if specie == 0 else Color(0.80, 0.86, 0.80)
	var quante := 68 if leggera else 110
	var cuore := 12 if leggera else 22
	var grande := 0.40 if leggera else 0.33
	for i in quante:
		var dentro := i < cuore
		# dalla base alla cima, girando a spirale
		var su := (i + 0.5) / cuore * 0.8 if dentro else (i - cuore + 0.5) / (quante - cuore)
		var a := i * 2.39996 + r.randf_range(-0.3, 0.3)
		var fuori := Vector3(cos(a) * sqrt(1.0 - su * su * 0.85), su, sin(a) * sqrt(1.0 - su * su * 0.85)).normalized()
		var p := fuori * Vector3(0.82, 0.72, 0.82) * (r.randf_range(0.2, 0.45) if dentro else r.randf_range(0.7, 1.02))
		var lato := fuori.cross(Vector3.UP).normalized().rotated(fuori, r.randf_range(-1.2, 1.2))
		var punta := (fuori + Vector3.UP * 0.5).normalized()
		var luce := 0.52 if dentro else 0.68 + 0.36 * su + r.randf_range(-0.12, 0.12)
		var mezzo := grande * (0.8 if dentro else 0.5)
		# il lentisco ha la sua casella in foglie.webp; il rosmarino usa le foglie strette dell'olivo
		var casella := Rect2(0.75, 0.75, 0.25, 0.25) if specie == 0 else Rect2(0.25 * (i % 3), 0.0, 0.25, 0.25)
		st.carta(p, lato * mezzo, punta * mezzo, fuori, casella, Color(tinta.r * luce, tinta.g * luce, tinta.b * luce))
	return st.maglia()


## Foglie d'ulivo secche sparse sotto ogni chioma di `ulivi` (`quante` per un albero grande 1), appoggiate al suolo
static func secche(ulivi: Array, quante: int) -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = 29
	var st := C.new()
	for x: Transform3D in ulivi:
		var raggio := 2.8 * x.basis.get_scale().x
		for k in quante:
			var a := r.randf() * TAU
			var d := sqrt(r.randf()) * raggio
			var p := x.origin + Vector3(cos(a) * d, 0, sin(a) * d)
			p.y = Quote.altezza(p.x, p.z) + r.randf_range(0.012, 0.03)
			if p.y < Quote.MARE_Y + 1.2:
				continue
			var g := r.randf() * TAU
			var lungo := Vector3(cos(g), r.randf_range(-0.08, 0.22), sin(g)) * r.randf_range(0.04, 0.07)
			var largo := Vector3(-sin(g), r.randf_range(-0.12, 0.12), cos(g)) * r.randf_range(0.015, 0.026)
			var c: Color = SECCHE[r.randi_range(0, SECCHE.size() - 1)]
			c.a = 0.9 # opache: sopra 0,97 lo shader le prenderebbe per zolle
			var primo := st.v.size()
			for punta: Vector3 in [p - lungo, p + largo, p + lungo, p - largo]:
				# ogni punta segue il suolo sotto di sé, sennò sul ciglio le foglie restano per aria
				var sopra := punta.y - p.y
				punta.y = Quote.altezza(punta.x, punta.z) + p.y - Quote.altezza(p.x, p.z) + sopra
				st.vertice(punta, Vector3.UP, C.BIANCO, c)
			# in senso orario visti da sopra, sennò lo shader gira la normale e vengono nere
			st.triangolo(primo, primo + 2, primo + 1)
			st.triangolo(primo, primo + 3, primo + 2)
	return st.maglia()
