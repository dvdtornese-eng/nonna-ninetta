extends RefCounted
## L'orto della nonna, a porche di terra smossa, con le verdure di stagione che si riconoscono: d'estate pomodori,
## melanzane, peperoni, zucchine, angurie, meloni e basilico; d'autunno zucche, verze e finocchi; d'inverno cime di
## rapa, cavolfiori, cicorie e carciofi; in primavera fave in fiore, piselli, carciofi, lattughe e cipolle.
## Le porche lunghe stanno a ovest di dove raccoglie la nonna, ma da lì la vista guarda a sud: intorno a lei, dove
## si vede (anche sul telefono), ci sono le aiuole corte di VICINE, fuori dalla strada per cui arriva.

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

## Le aiuole intorno alla nonna: x (da, a) e z. Il muretto è a z 4,43; la sua strada passa a z 2,3-2,8.
const VICINE: Array[Vector3] = [
	Vector3(-12.45, -11.35, 3.36), Vector3(-11.25, -10.15, 3.36), Vector3(-12.45, -11.45, 3.95), Vector3(-11.35, -9.95, 3.95), # alle sue spalle
	Vector3(-13.45, -12.9, 2.85), Vector3(-14.7, -12.95, 3.65), # al suo fianco
	Vector3(-11.7, -10.0, 1.1), Vector3(-11.7, -10.0, 1.68), # davanti, di qua dalla strada (si vede dagli schermi larghi)
]
## La terra smossa sotto le aiuole, a righe intere (x da, a e z): le colture si danno il cambio sulla stessa porca
const PORCHE_VICINE: Array[Vector3] = [
	Vector3(-12.55, -10.05, 3.36), Vector3(-12.55, -9.85, 3.95), Vector3(-13.5, -12.85, 2.85), Vector3(-14.75, -12.9, 3.65),
	Vector3(-11.8, -9.9, 1.1), Vector3(-11.8, -9.9, 1.68),
]
const PIANO_VICINE := {
	"estate": ["lattuga", "lattuga", "peperone", "pomodoro", "cipolla", "cipolla", "cipolla", "lattuga"],
	"autunno": ["finocchio", "lattuga", "verza", "cima", "finocchio", "verza", "cicoria", "cavolfiore"],
	"inverno": ["finocchio", "lattuga", "verza", "cima", "verza", "cima", "lattuga", "cavolfiore"],
	"primavera": ["lattuga", "cipolla", "carciofo_giovane", "fava", "lattuga", "fava", "cipolla", "lattuga"],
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
	var vicine: Array = PIANO_VICINE.get(quale, PIANO_VICINE.estate)
	for i in VICINE.size():
		var a := VICINE[i]
		var cosa: String = vicine[i]
		# fitte e un poco a zig zag, come si piantano davvero: una riga piena dice «orto» anche da lontano
		var passo: float = PASSO[cosa] * (1.15 if leggera else 0.78)
		var x := a.y - 0.12
		var lato := 1.0
		while x > a.x + 0.06:
			var z := a.z + lato * 0.07 + caso.randf_range(-0.03, 0.03)
			Verdure.pianta(cosa, Vector3(x, Quote.altezza(x, z) + 0.06, z), caso, foglie, solidi, leggera)
			x -= passo * caso.randf_range(0.92, 1.08)
			lato = -lato
	for a in PORCHE_VICINE:
		_porca(terra, caso, Vector2(a.x, a.y), a.z)
		_zolle(terra, caso, Vector2(a.x, a.y), a.z, 8 if leggera else 13)
	return {"foglie": foglie.maglia(), "solidi": solidi.maglia(), "terra": terra.maglia()}


## Vero sulla terra smossa di un'aiuola vicina (erba.gd lì non fa nascere ciuffi)
static func sulla_porca(x: float, z: float) -> bool:
	for a in PORCHE_VICINE:
		if x > a.x - 0.05 and x < a.y + 0.05 and absf(z - a.z) < 0.33:
			return true
	return false


## Le zolle sulla porca e intorno: senza, la terra da vicino era una pennellata piatta
static func _zolle(st: C, caso: RandomNumberGenerator, tratto: Vector2, z: float, al_metro: int) -> void:
	for i in int((tratto.y - tratto.x) * al_metro):
		var x := caso.randf_range(tratto.x + 0.05, tratto.y - 0.05)
		var d := caso.randf_range(-0.4, 0.4)
		var r := caso.randf_range(0.012, 0.032)
		var luce := caso.randf_range(0.75, 1.35)
		var y := Quote.altezza(x, z) + 0.09 * (1.0 - absf(d) / 0.42)
		st.palla(Vector3(x, y, z + d), Vector3(r, r * 0.7, r * caso.randf_range(0.7, 1.3)), 2, 4, Color(0.6 * luce, 0.48 * luce, 0.37 * luce, 1.0))


## Una porca: un cordone di terra smossa a schiena d'asino, che segue il terreno. In cima è scura e fresca, sui
## fianchi sfuma nel colore della terra asciutta con il bordo frastagliato, così non pare un tappeto appoggiato.
static func _porca(st: C, caso: RandomNumberGenerator, tratto: Vector2, z: float) -> void:
	const PROFILO := [Vector2(-0.42, -0.03), Vector2(-0.25, 0.055), Vector2(0.0, 0.1), Vector2(0.25, 0.05), Vector2(0.42, -0.03)]
	const SECCA := Color(0.66, 0.55, 0.42)
	const FRESCA := Color(0.52, 0.42, 0.33)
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
