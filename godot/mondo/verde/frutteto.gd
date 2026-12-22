extends RefCounted
## Fico, mandorlo e melograno fatti in codice: un tronco vero con le sue branche, carte di foglie attorno alle punte,
## rametti nudi d'inverno, frutti e fiori di stagione. I posti restano quelli di vegetazione.glb.
## Caselle di foglie.webp (atlante.py): fico (2,1) · mandorlo foglie (0,2), fiori (1,2) · melograno (2,2) · rametti (1,3).

const C := preload("res://mondo/verde/costruttore.gd")

const CELLA := Vector2(0.25, 0.25)
const RAMETTI := Rect2(0.25, 0.75, 0.25, 0.25)

## steli dal piede, raggio e lunghezza del primo tratto, angolo dalla verticale (rad), figli per biforcazione,
## livelli, carte di foglie (piena, leggera), lato di una carta (m), casella, quota e raggio della chioma
const SPECIE := {
	"fico": {"steli": 4, "raggio": 0.135, "lungo": 1.15, "apre": [0.55, 1.0], "figli": 3, "livelli": 2, "carte": [250, 140],
		"lato": [0.44, 0.6], "casella": Rect2(0.5, 0.25, 0.25, 0.25), "seme": 5, "tronco_alto": 0.0, "su": 0.25,
		"tinta": Color(0.76, 0.83, 0.72)},
	"mandorlo": {"steli": 3, "raggio": 0.1, "lungo": 1.0, "apre": [0.3, 0.65], "figli": 3, "livelli": 2, "carte": [330, 160],
		"lato": [0.36, 0.48], "casella": Rect2(0.0, 0.5, 0.25, 0.25), "seme": 12, "tronco_alto": 0.95, "su": 0.6,
		"tinta": Color(0.96, 1.0, 0.94)},
	"melograno": {"steli": 6, "raggio": 0.055, "lungo": 1.1, "apre": [0.15, 0.6], "figli": 3, "livelli": 2, "carte": [420, 200],
		"lato": [0.27, 0.38], "casella": Rect2(0.5, 0.5, 0.25, 0.25), "seme": 21, "tronco_alto": 0.0, "su": 0.55,
		"tinta": Color(1.0, 1.02, 0.9)},
}


## → {"tronco", "foglie", "rami", "frutti", "fiori"}: ArrayMesh (senza materiale: lo mette verde.gd)
static func albero(specie: String, leggera: bool) -> Dictionary:
	var s: Dictionary = SPECIE[specie]
	var caso := RandomNumberGenerator.new()
	caso.seed = s.seme
	var legno := C.new()
	var punte: Array[Dictionary] = [] # {p: punta, da: inizio del rametto}
	var piede := Vector3.ZERO
	if s.tronco_alto > 0.0:
		var cima := Vector3(caso.randf_range(-0.08, 0.08), s.tronco_alto, caso.randf_range(-0.08, 0.08))
		legno.tubo(C.curva(PackedVector3Array([Vector3(0, -0.2, 0), Vector3(0.05, s.tronco_alto * 0.5, 0.02), cima]), 5), s.raggio * 1.7, s.raggio * 1.15, 7, Color.WHITE, 0.12)
		piede = cima - Vector3(0, 0.05, 0)
	var giro0 := caso.randf() * TAU
	for i: int in s.steli:
		var a: float = giro0 + i * TAU / s.steli + caso.randf_range(-0.35, 0.35)
		var apre: float = caso.randf_range(s.apre[0], s.apre[1])
		var verso := Vector3(cos(a) * sin(apre), cos(apre), sin(a) * sin(apre))
		var da: Vector3 = piede + (Vector3(cos(a), 0, sin(a)) * s.raggio * 0.6 if s.tronco_alto == 0.0 else Vector3.ZERO)
		if s.tronco_alto == 0.0:
			da.y = -0.15
		_ramo(legno, punte, caso, s, da, verso, s.lungo * caso.randf_range(0.85, 1.15), s.raggio * caso.randf_range(0.8, 1.1), s.livelli)
	# radici affioranti: il piede non è un palo piantato
	if s.tronco_alto == 0.0 or specie == "mandorlo":
		for i in 5:
			var a := i * TAU / 5.0 + caso.randf() * 0.6
			var f := Vector3(cos(a), 0, sin(a))
			legno.tubo(C.curva(PackedVector3Array([f * 0.04 + Vector3(0, 0.14, 0), f * 0.24 + Vector3(0, 0.03, 0), f * 0.44 + Vector3(0, -0.09, 0)]), 4), s.raggio * 0.9, 0.012, 4, Color.WHITE)

	var centro := Vector3.ZERO
	for q: Dictionary in punte:
		centro += q.p / punte.size()
	var raggio := 0.1
	for q: Dictionary in punte:
		raggio = maxf(raggio, centro.distance_to(q.p))

	var foglie := C.new()
	var quante: int = s.carte[1 if leggera else 0]
	var ingrandisci := 1.22 if leggera else 1.0
	for k in quante:
		var q: Dictionary = punte[k % punte.size()]
		var lungo: float = caso.randf()
		var p: Vector3 = (q.da as Vector3).lerp(q.p, 0.45 + 0.65 * lungo)
		var scarto := Vector3(caso.randfn(), caso.randfn() * 0.7, caso.randfn()).normalized() * caso.randf_range(0.04, 0.36)
		_carta_foglie(foglie, caso, p + scarto, centro, raggio, s, ingrandisci)

	var rami := C.new()
	for k in punte.size():
		var q: Dictionary = punte[k]
		var fuori: Vector3 = ((q.p as Vector3) - (q.da as Vector3)).normalized()
		var lato := fuori.cross(Vector3(caso.randfn(), caso.randfn(), caso.randfn())).normalized()
		var lungo: float = caso.randf_range(0.5, 0.75) * (0.75 if specie == "fico" else 1.0)
		var base: Vector3 = (q.p as Vector3) - fuori * 0.12
		rami.carta(base + fuori * lungo * 0.5, lato * lungo * 0.45, fuori * lungo * 0.5, lato.cross(fuori) + Vector3.UP * 0.4, RAMETTI)

	return {"tronco": legno.maglia(null, true), "foglie": foglie.maglia(), "rami": rami.maglia(),
		"frutti": _frutti(specie, caso, punte, centro), "fiori": _fiori(specie, caso, punte, centro, raggio, s)}


## Un ramo dritto a metà e poi piegato verso l'alto, che si biforca `livelli` volte
static func _ramo(legno: C, punte: Array[Dictionary], caso: RandomNumberGenerator, s: Dictionary, da: Vector3, verso: Vector3, lungo: float, r: float, livelli: int) -> void:
	var piega := Vector3(caso.randfn(0.0, 0.14), s.su * caso.randf_range(0.2, 0.55), caso.randfn(0.0, 0.14))
	var mezzo := da + verso * lungo * 0.5 + Vector3(caso.randfn(0.0, 0.05), 0, caso.randfn(0.0, 0.05))
	var fine := mezzo + (verso + piega).normalized() * lungo * 0.5
	var fino := livelli == 0
	legno.tubo(C.curva(PackedVector3Array([da, mezzo, fine]), 3 if fino else 6), r, r * 0.62, 3 if fino else (4 if livelli == 1 else 6), Color.WHITE, 0.0 if fino else 0.08, caso.randf() * TAU)
	if fino:
		punte.append({"p": fine, "da": da})
		return
	var figli: int = s.figli
	for i in figli:
		var asse := (fine - mezzo).normalized()
		var lato := asse.cross(Vector3.UP if absf(asse.y) < 0.95 else Vector3.RIGHT).normalized().rotated(asse, i * TAU / figli + caso.randf_range(-0.5, 0.5))
		var nuovo: Vector3 = (asse + lato * caso.randf_range(0.55, 1.0) + Vector3.UP * s.su * 0.5).normalized()
		var parte := fine if i < figli - 1 else da.lerp(fine, 0.6)
		_ramo(legno, punte, caso, s, parte, nuovo, lungo * caso.randf_range(0.58, 0.78), r * 0.55, livelli - 1)
	punte.append({"p": fine, "da": mezzo})


static func _carta_foglie(st: C, caso: RandomNumberGenerator, p: Vector3, centro: Vector3, raggio: float, s: Dictionary, ingrandisci: float) -> void:
	var fuori := (p - centro).normalized()
	# metà carte quasi in piano (viste dall'alto e da sotto), metà in piedi verso fuori
	var normale := (Vector3.UP * 1.2 + fuori * 0.6 if caso.randf() < 0.55 else fuori + Vector3.UP * 0.25)
	normale = (normale + Vector3(caso.randfn(), caso.randfn(), caso.randfn()) * 0.6).normalized()
	var dx := normale.cross(Vector3(caso.randfn(), caso.randfn(), caso.randfn())).normalized()
	var mezzo: float = caso.randf_range(s.lato[0], s.lato[1]) * 0.5 * ingrandisci
	var fondo := clampf((p.distance_to(centro) / raggio - 0.25) / 0.7, 0.0, 1.0)
	var luce := (0.5 + 0.5 * smoothstep(0.0, 1.0, fondo)) * (0.92 + 0.16 * clampf((p.y - centro.y) / raggio + 0.5, 0.0, 1.0))
	var t: Color = s.tinta
	st.carta(p, dx * mezzo, normale.cross(dx) * mezzo, fuori + normale * 0.3 + Vector3.UP * 0.15, s.casella, Color(t.r * luce, t.g * luce, t.b * luce))


static func _frutti(specie: String, caso: RandomNumberGenerator, punte: Array[Dictionary], centro: Vector3) -> ArrayMesh:
	var st := C.new()
	for k in {"fico": 40, "mandorlo": 30, "melograno": 22}[specie]:
		var q: Dictionary = punte[(k * 7) % punte.size()]
		var fuori: Vector3 = ((q.p as Vector3) - centro).normalized()
		var p: Vector3 = (q.da as Vector3).lerp(q.p, caso.randf_range(0.6, 1.0)) + fuori * caso.randf_range(0.05, 0.22) - Vector3(0, caso.randf_range(0.02, 0.14), 0)
		match specie:
			"fico": # viola e verdi a goccia
				var maturo := Color(0.34, 0.14, 0.3) if caso.randf() < 0.55 else Color(0.5, 0.56, 0.2)
				st.palla(p, Vector3(0.042, 0.056, 0.042), 2, 5, maturo.darkened(0.15), maturo.lightened(0.1))
			"mandorlo": # malli verde grigio
				st.palla(p, Vector3(0.022, 0.036, 0.016), 2, 4, Color(0.55, 0.62, 0.42), Color(0.66, 0.7, 0.5))
			"melograno": # palle rosse con la coroncina
				var r := caso.randf_range(0.055, 0.075)
				var rosso := Color(0.72, 0.09, 0.07, 0.4).lerp(Color(0.9, 0.42, 0.14, 0.4), caso.randf() * 0.7)
				st.palla(p, Vector3(r, r * 0.95, r), 3, 7, rosso.darkened(0.12), rosso)
				for j in 3:
					var a := j * TAU / 3.0
					st.nastro(PackedVector3Array([p + Vector3(0, -r * 0.85, 0), p + Vector3(cos(a) * 0.022, -r - 0.028, sin(a) * 0.022)]), 0.02, Color(0.5, 0.16, 0.06))
	return st.maglia()


static func _fiori(specie: String, caso: RandomNumberGenerator, punte: Array[Dictionary], centro: Vector3, raggio: float, s: Dictionary) -> ArrayMesh:
	var st := C.new()
	if specie == "mandorlo": # la nuvola bianca e rosa, sui rami ancora senza foglie
		var fiori := Rect2(0.25, 0.5, 0.25, 0.25)
		for k in 360:
			var q: Dictionary = punte[k % punte.size()]
			var p: Vector3 = (q.da as Vector3).lerp(q.p, caso.randf_range(0.45, 1.1)) + Vector3(caso.randfn(), caso.randfn(), caso.randfn()).normalized() * caso.randf_range(0.02, 0.24)
			var t: Dictionary = s.duplicate()
			t.casella = fiori
			t.tinta = Color(1.08, 1.06, 1.08)
			t.lato = [0.24, 0.36]
			_carta_foglie(st, caso, p, centro, raggio, t, 1.0)
	elif specie == "melograno": # fiori scarlatti a coppetta
		for k in 46:
			var q: Dictionary = punte[(k * 5) % punte.size()]
			var fuori: Vector3 = ((q.p as Vector3) - centro).normalized()
			var p: Vector3 = (q.p as Vector3) + fuori * caso.randf_range(0.04, 0.2) + Vector3(caso.randfn(), caso.randfn(), caso.randfn()) * 0.1
			st.palla(p, Vector3(0.022, 0.03, 0.022), 2, 5, Color(0.8, 0.16, 0.05), Color(1.0, 0.38, 0.08))
	return st.maglia()
