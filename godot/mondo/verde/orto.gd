extends RefCounted
## L'orto della nonna, a porche di terra smossa, con le verdure di stagione che si riconoscono: d'estate pomodori,
## melanzane, peperoni, zucchine, angurie, meloni e basilico; d'autunno zucche, verze e finocchi; d'inverno cime di
## rapa, cavolfiori, cicorie e carciofi; in primavera fave in fiore, piselli, carciofi, lattughe e cipolle.

const Verdure := preload("res://mondo/verde/verdure.gd")
const C := preload("res://mondo/verde/costruttore.gd")

const RIGHE: Array[float] = [-1.55, -0.45, 0.65, 1.75, 2.85] ## m: le porche, in z
const TRATTI: Array[Vector2] = [Vector2(-19.2, -13.3), Vector2(-28.4, -19.9)] ## m in x: il tratto accanto alla nonna e quello in fondo

## per ogni stagione, per ogni riga: che cosa c'è vicino e che cosa in fondo
const PIANO := {
	"estate": [["peperone", "anguria"], ["pomodoro", "pomodoro"], ["melanzana", "peperone"], ["pomodoro", "basilico"], ["zucchina", "melone"]],
	"autunno": [["verza", "zucca"], ["peperone", "cima"], ["finocchio", "verza"], ["melanzana", "finocchio"], ["zucca", "cima"]],
	"inverno": [["finocchio", "carciofo_giovane"], ["cima", "cima"], ["cavolfiore", "verza"], ["cicoria", "fava_giovane"], ["verza", "cavolfiore"]],
	"primavera": [["lattuga", "carciofo"], ["fava", "fava"], ["carciofo", "pisello"], ["cipolla", "lattuga"], ["cicoria", "fava"]],
}

## m fra una pianta e l'altra lungo la riga
const PASSO := {"pomodoro": 0.62, "melanzana": 0.72, "peperone": 0.56, "zucchina": 1.0, "anguria": 1.25, "melone": 1.05,
	"basilico": 0.42, "zucca": 1.2, "cima": 0.42, "verza": 0.62, "cavolfiore": 0.64, "finocchio": 0.36, "cicoria": 0.36,
	"fava": 0.4, "fava_giovane": 0.34, "pisello": 0.4, "carciofo": 0.95, "carciofo_giovane": 0.8, "lattuga": 0.36, "cipolla": 0.22}


## → {"foglie": carte di orto.webp, "solidi": pali, frutti e ortaggi, "terra": le porche} (colore nei vertici)
static func stagione(quale: String, leggera: bool) -> Dictionary:
	var foglie := C.new()
	var solidi := C.new()
	var terra := C.new()
	var caso := RandomNumberGenerator.new()
	caso.seed = hash(quale) & 0xffff
	var piano: Array = PIANO.get(quale, PIANO.estate)
	for r in RIGHE.size():
		for t in TRATTI.size():
			var cosa: String = piano[r][t]
			var tratto := TRATTI[t]
			_porca(terra, caso, tratto, RIGHE[r])
			var passo: float = PASSO[cosa] * (1.4 if leggera else 1.0) * (1.15 if t == 1 else 1.0)
			var x := tratto.y - 0.25
			while x > tratto.x + 0.2:
				var z: float = RIGHE[r] + caso.randf_range(-0.06, 0.06)
				var p := Vector3(x, Quote.altezza(x, z) + 0.05, z)
				Verdure.pianta(cosa, p, caso, foglie, solidi, leggera or t == 1)
				x -= passo * caso.randf_range(0.9, 1.1)
	return {"foglie": foglie.maglia(), "solidi": solidi.maglia(), "terra": terra.maglia()}


## Una porca: un cordone di terra smossa a schiena d'asino, che segue il terreno. In cima è scura e fresca, sui
## fianchi sfuma nel colore della terra asciutta con il bordo frastagliato, così non pare un tappeto appoggiato.
static func _porca(st: C, caso: RandomNumberGenerator, tratto: Vector2, z: float) -> void:
	const PROFILO := [Vector2(-0.42, -0.03), Vector2(-0.25, 0.055), Vector2(0.0, 0.1), Vector2(0.25, 0.05), Vector2(0.42, -0.03)]
	const SECCA := Color(0.58, 0.45, 0.3)
	const FRESCA := Color(0.43, 0.29, 0.19)
	var n := int(ceil((tratto.y - tratto.x) / 0.3))
	var base := st.v.size()
	for i in n + 1:
		var x := lerpf(tratto.x, tratto.y, float(i) / n)
		var testa := 0.0 if i == 0 or i == n else (0.65 if i == 1 or i == n - 1 else 1.0)
		var y := Quote.altezza(x, z)
		for k in PROFILO.size():
			var q: Vector2 = PROFILO[k]
			var fianco := k == 0 or k == PROFILO.size() - 1
			var py := q.y if fianco else q.y * testa + caso.randf_range(-0.015, 0.015)
			var pz := q.x * (0.35 + 0.65 * testa) + caso.randf_range(-0.07, 0.07) * (1.0 if fianco else 0.4)
			var colore := SECCA if fianco or testa == 0.0 else FRESCA
			var luce := caso.randf_range(0.86, 1.12)
			st.vertice(Vector3(x + caso.randf_range(-0.05, 0.05), y + py, z + pz), Vector3(0, 1.0, q.x * 1.8), C.BIANCO, Color(colore.r * luce, colore.g * luce, colore.b * luce, 1.0))
	for i in n:
		for k in PROFILO.size() - 1:
			var a := base + i * PROFILO.size() + k
			var b := a + PROFILO.size()
			st.idx.append_array(PackedInt32Array([a, b + 1, b, a, a + 1, b + 1]))
