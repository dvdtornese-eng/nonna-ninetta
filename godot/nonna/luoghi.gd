extends RefCounted
## I luoghi della masseria e le strade fra loro (dal gioco three.js, mondo.js «Postazioni e percorsi»).
## La nonna va da un punto all'altro sul percorso più corto: fuori i punti seguono i sentieri del plastico, dentro
## girano intorno al tavolo (le corsie sono misurate perché non tagli mobili, D-100). L'arco fra «porta_fuori» e
## «porta_dentro» è il passaggio di casa, fatto dietro il velo nero.
## Angoli come nel gioco di prima: la direzione f guarda verso (sin f, cos f), cioè è la rotation.y di Godot.

## fuori: [x, z, direzione dello sguardo, camera relativa alla nonna]
const FUORI := {
	&"pozzo": [0.0, 0.7, PI, Vector3(2.8, 1.6, -0.7)],
	&"orto": [-12.15, 2.3, -PI / 2.0, Vector3(-1.2, 1.5, -2.6)],
	&"uliveto": [2.75, 28.0, -PI / 2.0, Vector3(-1.25, 1.6, -2.0)],
	&"belvedere": [5.0, 31.5, 0.0, Vector3(2.8, 1.55, -0.8)],
	&"porta_fuori": [12.25, -5.5, PI, Vector3(2.0, 1.7, 3.1)],
}
const SNODI_FUORI := {
	&"piazza": Vector2(5.0, 0.5), &"verso_orto": Vector2(-4.5, 4.0), &"sentiero": Vector2(8.0, 5.0),
	&"sentiero_sud": Vector2(8.0, 23.5), &"costa": Vector2(6.5, 27.5),
	# davanti al pozzo, un passo a sud: chi passa o parte verso est gira qui, al largo della bacinella
	&"sud_pozzo": Vector2(0.2, 1.55),
}
## dentro: [x, z, direzione, camera relativa alla stanza] come gli Empty ST_* e CAM_* di interni.glb
const DENTRO := {
	&"tavola": [0.0, 1.05, PI, Vector3(1.6, 1.75, 2.5)],
	# girata di 0,08 rad attorno all'asse della pentola (le mani la trovano uguale): di lei si vede un po' più di fianco
	&"focolare": [-0.076, -1.311, PI - 0.08, Vector3(1.9, 1.7, 0.6)],
	&"forno": [-2.0, -0.7, PI + PI / 6.0, Vector3(-0.6, 1.7, 1.2)],
	&"dispensa": [-2.3, 1.3, -PI / 2.0, Vector3(-0.4, 1.7, 2.4)],
	&"sala": [6.7, 1.2, PI, Vector3(8.3, 1.75, 2.4)],
	&"cantina": [-7.1, 1.2, 0.0, Vector3(-5.5, 1.75, -0.1)],
	&"porta_dentro": [0.0, 2.2, 0.0, Vector3(1.5, 1.8, -0.8)],
	&"tagliere": [0.0, 1.05, PI, Vector3(1.6, 1.75, 2.5)],
}
## quanto la postazione si avvicina al mobile (le mani arrivano agli oggetti) e quanto si sposta di lato
const VICINO := {&"focolare": 0.44, &"tavola": 0.16, &"sala": 0.84, &"forno": 0.15, &"tagliere": 0.16, &"cantina": 0.15, &"dispensa": 0.2}
const LATO := {&"tagliere": -0.52}
## dove il gesto si vede male dalla camera di Blender, la camera del luogo è questa (relativa alla nonna)
const CAMERA_GESTO := {
	&"tavola": Vector3(-1.35, 1.6, -1.85), &"sala": Vector3(2.3, 1.9, -1.25), &"forno": Vector3(1.65, 1.6, -0.65), &"focolare": Vector3(2.5, 1.75, 0.5), &"dispensa": Vector3(-0.45, 1.75, 1.2),
	&"tagliere": Vector3(0.5, 1.5, -1.65), &"cantina": Vector3(1.7, 2.1, 1.7),
}
## quando si siede a riposare la si guarda dall'altro capo del sedile: da quello di sempre il vaso e il bracciolo le
## coprivano le gambe e di lei restava il grembiule bianco, come una bolla (collaudo, giro 12)
const CAMERA_SEDUTA := {&"belvedere": Vector3(-2.4, 1.9, 1.0)}
const SNODI_DENTRO := {
	&"k_sud": Vector2(0, 1.7), &"k_se": Vector2(1.9, 1.4), &"k_ne": Vector2(1.9, -0.65), &"k_so": Vector2(-1.8, 1.5),
	&"k_no": Vector2(-1.8, -0.65), &"k_n": Vector2(0, -0.65), &"arco_est": Vector2(3, 0), &"sala_ovest": Vector2(4.6, 0),
	&"sala_s": Vector2(6.1, 1), &"k_ov": Vector2(-2.2, -0.3), &"arco_ovest": Vector2(-3, -0.3), &"cantina_est": Vector2(-4.6, 0),
}
const ARCHI := [
	["pozzo", "sud_pozzo"], ["sud_pozzo", "piazza"], ["sud_pozzo", "verso_orto"], ["piazza", "porta_fuori"], ["pozzo", "verso_orto"], ["verso_orto", "orto"], ["piazza", "sentiero"],
	["sentiero", "sentiero_sud"], ["sentiero_sud", "costa"], ["costa", "uliveto"], ["costa", "belvedere"],
	["porta_dentro", "k_sud"], ["k_sud", "tavola"], ["k_sud", "tagliere"], ["k_se", "tagliere"], ["tavola", "tagliere"], ["k_sud", "k_se"],
	["k_sud", "k_so"], ["k_se", "k_ne"], ["k_ne", "k_n"], ["k_n", "k_no"], ["k_n", "focolare"], ["k_se", "arco_est"], ["k_ne", "arco_est"],
	["arco_est", "sala_ovest"], ["sala_ovest", "sala_s"], ["sala_s", "sala"], ["k_so", "dispensa"], ["k_so", "k_no"], ["k_no", "forno"],
	["k_so", "k_ov"], ["k_no", "k_ov"], ["k_ov", "arco_ovest"], ["arco_ovest", "cantina_est"], ["cantina_est", "cantina"],
]
const PORTA := ["porta_fuori", "porta_dentro"]
## la bacinella di terracotta accanto al pozzo (og_conca, nel mondo): le strade le girano attorno (MAC-12)
const BACINELLA := Vector2(0.446, 0.614)
const BACINELLA_R := 0.212  ## m
## lo sgabello di casa accanto al focolare, visto dall'alto (x, z)
const SGABELLO := Rect2(0.65, -1.74, 0.71, 0.7)
## le stanze in fila lungo x (per tenere la camera dentro i muri)
const STANZE := [Vector2(-3.6, 3.6), Vector2(3.95, 9.4), Vector2(-8.6, -3.95)]

## che cosa fa la nonna quando ci arriva nel giro
const ATTO_GIRO := {
	&"tavola": &"knead", &"tagliere": &"cut", &"focolare": &"stir", &"forno": &"oven", &"orto": &"pick", &"pozzo": &"water",
	&"belvedere": &"wait", &"sala": &"plate", &"cantina": &"pour", &"uliveto": &"pick", &"dispensa": &"touch",
}
## i luoghi con un gesto tutto loro: [clip, atti per cui la clip vale]
const GESTO := {
	&"pozzo": [&"Pozzo", [&"water"]], &"orto": [&"Orto", [&"pick"]],
	&"focolare": [&"Focolare", [&"stir", &"fry", &"taste", &"pour", &"wait", &"shape"]],
	&"tavola": [&"Tavola", [&"knead", &"roll", &"shape", &"sprinkle"]], &"belvedere": [&"Belvedere", [&"wait", &"plate"]],
	&"sala": [&"Sala", [&"plate"]], &"forno": [&"Forno", [&"oven"]], &"tagliere": [&"Taglia", [&"cut"]],
	&"cantina": [&"Cantina", [&"pour"]],
	&"dispensa": [&"Dispensa", [&"touch", &"wait"]], &"uliveto": [&"Uliveto", [&"pick"]],
}
## il secondo lavoro di un luogo: [clip, atti]; i suoi dati (libera, testa, mira) hanno il nome della clip in coda
## «Asciuga» c'è solo quando il passo parla di asciugare, «Sera» (senza atti suoi) prende il posto di «Belvedere»
## quando non c'è sole: lo decide gesti.qui()
const GESTO_ALTRO := {
	&"focolare": [&"Legna", [&"wood"]], &"orto": [&"Semina", [&"sow"]],
	&"cantina": [&"Asciuga", [&"wait"]], &"belvedere": [&"Sera", []],
}
## gli atti che in un luogo hanno una clip tutta loro, al posto di quella del luogo: impastare non è stendere,
## mescolare non è assaggiare. I dati di scena portano il nome della clip in coda (libera_Stendi…).
const GESTO_ATTO := {
	&"tavola": {&"roll": &"Stendi", &"shape": &"Forma", &"sprinkle": &"Spargi", &"stir": &"Ciotola"},
	&"focolare": {&"fry": &"Friggi", &"shape": &"Friggi", &"taste": &"Assaggia", &"pour": &"Aggiungi"},
}
## nel giro i lavori di un luogo si danno il cambio, uno per visita (altrove fa sempre quello di ATTO_GIRO)
const GIRO_ATTI := {
	&"tavola": [&"knead", &"sprinkle", &"roll", &"shape"], &"focolare": [&"stir", &"wood", &"taste", &"pour", &"fry"],
	&"orto": [&"pick", &"sow"],
}
## altrove, o per atti senza gesto proprio
## Versare e attingere hanno sempre la brocca o il secchio nel loro luogo (focolare, pozzo, cantina): altrove
## «Versa» era una mano piatta tesa senza niente dentro, meglio che aspetti
const CLIP_ATTO := {
	&"wait": &"Idle", &"water": &"Idle", &"pick": &"Prendi", &"cut": &"Tocca", &"plate": &"Tocca", &"pour": &"Idle",
	&"stir": &"Tocca", &"knead": &"Tocca", &"roll": &"Tocca", &"shape": &"Tocca", &"fry": &"Tocca", &"taste": &"Tocca",
	&"oven": &"Tocca", &"cheer": &"Idle", &"sprinkle": &"Tocca", &"touch": &"Tocca", &"sit": &"Idle",
}
## con i gesti generici la testa sta un poco china sul lavoro (radianti)
const TESTA_CHINA := {
	&"knead": 0.35, &"roll": 0.35, &"shape": 0.35, &"cut": 0.35, &"sprinkle": 0.3, &"stir": 0.3, &"fry": 0.3, &"pick": 0.2,
	&"pour": 0.25, &"plate": 0.15,
}

static var _nodi: Dictionary = {}
static var _archi: Dictionary = {}
static var _stazioni: Dictionary = {}


## nome → {p: Vector3, dentro: bool}
static func nodi() -> Dictionary:
	if _nodi.is_empty():
		_prepara()
	return _nodi


## nome → Array di [vicino: StringName, porta: bool]
static func archi() -> Dictionary:
	nodi()
	return _archi


## nome → {faccia: float, camera: Vector3, dentro: bool}: le postazioni (le porte sono solo passaggi)
static func stazioni() -> Dictionary:
	nodi()
	return _stazioni


static func _nodo(nome: StringName, x: float, z: float, dentro: bool) -> void:
	var y := Quote.INTERNI_Y if dentro else Quote.altezza(x, z)
	_nodi[nome] = {"p": Vector3(x, y, z), "dentro": dentro}
	_archi[nome] = []


static func _prepara() -> void:
	for k: StringName in FUORI:
		var v: Array = FUORI[k]
		_nodo(k, v[0], v[1], false)
		_stazioni[k] = {"faccia": float(v[2]), "camera": v[3] as Vector3, "dentro": false}
	for k: StringName in SNODI_FUORI:
		_nodo(k, SNODI_FUORI[k].x, SNODI_FUORI[k].y, false)
	for k: StringName in DENTRO:
		var v: Array = DENTRO[k]
		var f: float = v[2]
		var vicino: float = VICINO.get(k, 0.0)
		var lato: float = LATO.get(k, 0.0)
		var x: float = v[0] + sin(f) * vicino + cos(f) * lato
		var z: float = v[1] + cos(f) * vicino - sin(f) * lato
		_nodo(k, x, z, true)
		var camera: Vector3 = v[3]
		var relativa: Vector3 = CAMERA_GESTO[k] if CAMERA_GESTO.has(k) else Vector3(camera.x - x, camera.y, camera.z - z)
		_stazioni[k] = {"faccia": f, "camera": relativa, "dentro": true}
	for k: StringName in SNODI_DENTRO:
		_nodo(k, SNODI_DENTRO[k].x, SNODI_DENTRO[k].y, true)
	for a: Array in ARCHI:
		_collega(a[0], a[1], false)
	_collega(PORTA[0], PORTA[1], true)
	for k: String in PORTA:
		_stazioni.erase(StringName(k))


static func _collega(a: String, b: String, porta: bool) -> void:
	_archi[StringName(a)].append([StringName(b), porta])
	_archi[StringName(b)].append([StringName(a), porta])


## La strada più corta (Dijkstra): i nodi dopo «da» fino ad «a» compreso
static func percorso(da: StringName, a: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	var n := nodi()
	if not n.has(da) or not n.has(a):
		return out
	var dist := {}
	var prima := {}
	var restano := {}
	for k: StringName in n:
		dist[k] = INF
		restano[k] = true
	dist[da] = 0.0
	while not restano.is_empty():
		var u := &""
		for k: StringName in restano:
			if u == &"" or dist[k] < dist[u]:
				u = k
		restano.erase(u)
		if u == a or dist[u] == INF:
			break
		for arco: Array in _archi[u]:
			var v: StringName = arco[0]
			var peso: float = 2.0 if arco[1] else (n[u].p as Vector3).distance_to(n[v].p)
			if dist[u] + peso < dist[v]:
				dist[v] = dist[u] + peso
				prima[v] = u
	if dist[a] == INF:
		return out
	var c := a
	while c != da:
		out.push_front(c)
		c = prima[c]
	return out


static func passa_porta(a: StringName, b: StringName) -> bool:
	for arco: Array in archi().get(a, []):
		if arco[0] == b and arco[1]:
			return true
	return false


static func stanza(x: float) -> Vector2:
	for s: Vector2 in STANZE:
		if x >= s.x - 0.3 and x <= s.y + 0.3:
			return s
	return STANZE[0]
