extends "res://cucina/gesti/friggi.gd"
## Tuffare e lessare: i pezzi si calano nell'acqua e, quando vengono a galla, si tirano su con la schiumarola.
## Per il brodo restano dentro e con la schiumarola si leva la schiuma. La pentola è quella della frittura.

const PRONTO_S := 1.4  ## dopo quanto un pezzo viene a galla
const SCOLO := Vector3(0.235, 0.0, 0.035)  ## il piatto di coccio dove si scolano

var schiuma := false  ## per il brodo si schiuma e basta
var cosa: StringName = &"patata"
var _eta := PackedFloat32Array()
var _fuori := 0

## parole del passo (o del titolo, o degli ingredienti) → che cosa si cala; vince chi sta più in alto
const COSE := [
	[&"tarallo", "tarall"], [&"spaghetti", "spaghett|linguine|vermicell"], [&"maccheroni", "maccheron"],
	[&"tagliatelle", "tagliatell"], [&"frisa", "fris(a|e)\\b"], [&"uovo", "uov(a|o)\\b"], [&"polpo", "polp[oi]\\b"],
	[&"pesce", "pesc[ei]\\b|cernia|trigli|baccal"],
	[&"carne", "carne|gallina|pollo|vitell|lesso\\b"], [&"cipollina", "cipolline"], [&"fagiolino", "fagiolin"],
	[&"carciofo", "carciof"], [&"cardo", "cardon"], [&"foglie", "spinac|cavol|cicori|bietol|rap[ae]\\b|verdur|lattug|zangun"],
	[&"patata", "patat"], [&"pasta", "pasta\\b|tria\\b|sagn"], [&"sedano", "odori|sedano"],
]
## [quanti, grandezza]
const MISURE := {&"tarallo": [6, 1.0], &"spaghetti": [6, 1.0], &"maccheroni": [10, 1.0], &"tagliatelle": [9, 1.2], &"frisa": [3, 0.52],
	&"uovo": [6, 1.0], &"polpo": [1, 1.6], &"carne": [6, 1.3], &"cipollina": [9, 1.0], &"fagiolino": [9, 1.0], &"carciofo": [8, 1.2],
	&"cardo": [9, 1.0], &"foglie": [9, 0.62], &"patata": [8, 1.25], &"pasta": [10, 1.0], &"sedano": [6, 0.7], &"pesce": [3, 1.3]}


static func che_cosa(testo: String, nome: String, ingredienti_ricetta: String) -> StringName:
	for dove: String in [testo, nome, ingredienti_ricetta]:
		# nel passo si salta «acqua», e si guarda che cosa ci va dentro
		for c: Array in COSE:
			if Cibo.dice(dove, c[1]):
				return c[0]
	return &"patata"


## Acqua fredda se lo dice il passo e non parla di bollire: allora non si lessa
static func acqua_fredda(testo: String) -> bool:
	return Cibo.dice(testo, "acqua (fredda|fresca)") and not Cibo.dice(testo, "(bollent|bollore|bollire|lessa|cottura|cuoci|schium)")


## Il brodo: quello che ci si mette resta dentro
static func si_schiuma(testo: String) -> bool:
	return Cibo.dice(testo, "(metti la carne|la gallina|schium|odori|cipolla steccata)")


func prepara() -> void:
	var testo := testo_passo()
	schiuma = si_schiuma(testo)
	cosa = che_cosa(testo, ricetta_nome, ingredienti)
	if schiuma and Cibo.dice(testo, "(carne|gallina)"):
		cosa = &"carne"
	super()
	_gocce = Color("d6ecf2")
	istruzione = "Tocca l'acqua: cala dentro"
	raggio = 0.25
	centro.x = 0.0 if schiuma else 0.035
	_bolli()
	PEZZI = MISURE[cosa][0]
	_forma = Vector3.ONE * float(MISURE[cosa][1])
	_giri.resize(PEZZI)
	_salto.resize(PEZZI)
	_eta.resize(PEZZI)
	_mm.instance_count = 0
	_mm.mesh = _maglia(cosa)
	_mm.instance_count = PEZZI
	_mm.visible_instance_count = 0
	_in_mano.mesh = _mm.mesh
	_tinte = [_tinta(), _tinta(), _tinta()]
	if not schiuma:
		var coccio := Forme.coccio()
		Forme.ombra(self, 0.19, 0.19, SCOLO + Vector3(0, -0.011, 0), 0.6)
		Forme.pezzo(self, Forme.tornio([Vector2(0.001, -0.008), Vector2(0.055, -0.006), Vector2(0.078, 0.008), Vector2(0.074, 0.01), Vector2(0.052, 0.0), Vector2(0.001, 0.001)], 32), coccio, SCOLO)


## Non è olio: acqua che bolle, col suo pelo fitto di giri (le bolle grosse lo gonfiano), gli spruzzi chiari e il
## vapore fin da subito
func _bolli() -> void:
	_olio.shader = load("res://cucina/bollore.gdshader")
	var giri: Array = []
	for k in 21:
		giri.append(Vector2(maxf(0.001, R * (1.0 - k / 20.0)), 0.039))
	(get_node(^"Pelo") as MeshInstance3D).mesh = Forme.tornio(giri, 56)
	((_bolle.mesh as QuadMesh).material as StandardMaterial3D).albedo_color = Color(0.93, 0.97, 1.0, 0.8)
	_fumo.emitting = not calmo


## Le foglie di spinaci e le tagliatelle verdi hanno il loro colore
func _tinta() -> Color:
	if cosa == &"tagliatelle" and Cibo.dice(ricetta_nome + " " + testo_passo(), "verd"):
		return Color(0.62, 0.95, 0.5)
	if cosa == &"carne" and ha_parola(["gallina", "pollo"]):
		return Color(1.3, 1.25, 1.1)
	return Color.WHITE


static func _maglia(quale_cosa: StringName) -> ArrayMesh:
	match quale_cosa:
		&"tarallo":
			return _anello(0.021, 0.0075, Color("e9d59c"))
		&"spaghetti":
			return _fascio(14, 0.11, 0.0011, Color("edcf7a"))
		&"maccheroni":
			return _fascio(1, 0.036, 0.0075, Color("e9c870"))
		&"tagliatelle", &"pasta":
			return Cibo.maglia(&"tria")
		&"frisa":
			return Cibo.maglia(&"frisa")
		&"uovo":
			return Cibo._palla(Vector3(0.017, 0.021, 0.017), Color("e2c9a6"), Color("f3e4cc"), 0.02, 91, 16)
		&"polpo":
			return _polpo()
		&"carne":
			return Cibo.maglia(&"carne")
		&"pesce":
			return Cibo.maglia(&"pesce")
		&"cipollina":
			return Cibo._palla(Vector3(0.015, 0.012, 0.015), Color("d8c49c"), Color("f6efdc"), 0.05, 93, 14)
		&"fagiolino":
			return _fascio(3, 0.075, 0.0033, Color("5f8e2c"))
		&"carciofo":
			return Cibo.maglia(&"carciofo")
		&"cardo":
			return _fascio(2, 0.045, 0.0062, Color("c9d6a2"))
		&"foglie":
			return Cibo.maglia(&"cicoria")
		&"sedano":
			return Cibo.maglia(&"sedano")
	return Cibo.maglia(&"patata")


## Il materiale delle maglie fatte qui legge i colori dei vertici
static func _anello(r: float, spessore: float, c: Color) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 25:
		for j in 9:
			var a := TAU * i / 24.0
			var b := TAU * j / 8.0
			var d := r + cos(b) * spessore
			st.set_color(c.darkened(0.08 * float((i * 3 + j) % 5 == 0)))
			st.add_vertex(Vector3(cos(a) * d, sin(b) * spessore, sin(a) * d))
	for i in 24:
		for j in 8:
			var q := i * 9 + j
			for k: int in [q, q + 1, q + 9, q + 1, q + 10, q + 9]:
				st.add_index(k)
	st.generate_normals()
	return st.commit()


## Un mazzetto di bastoncini un poco curvi (spaghetti, fagiolini, coste, un maccherone)
static func _fascio(quanti: int, lungo: float, spessore: float, c: Color) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base := 0
	for n in quanti:
		var sfalsa := Vector3(Cibo.caso(n, 41), Cibo.caso(n, 42) * 0.3, Cibo.caso(n, 43)) * spessore * sqrt(quanti) * 1.6
		var curva := Cibo.caso(n, 44) * lungo * 0.12
		for i in 9:
			var t := i / 8.0 - 0.5
			var asse := Vector3(t * lungo, 0, curva * (1.0 - t * t * 4.0)) + sfalsa
			for j in 6:
				var a := TAU * j / 6.0
				st.set_color(c.darkened(0.1 * float(n % 3 == 0)))
				st.add_vertex(asse + Vector3(0, sin(a), cos(a)) * spessore)
		for i in 8:
			for j in 6:
				var q := base + i * 6 + j
				var r := base + i * 6 + (j + 1) % 6
				for k: int in [q, r, q + 6, r, r + 6, q + 6]:
					st.add_index(k)
		base += 54
	st.generate_normals()
	return st.commit()


## Il polpo: il sacco e otto braccia che si arricciano
static func _polpo() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.append_from(Cibo._palla(Vector3(0.02, 0.016, 0.02), Color("8c3c50"), Color("b8657a"), 0.12, 95, 14), 0, Transform3D(Basis.IDENTITY, Vector3(0, 0.006, 0)))
	var braccio := _fascio(1, 0.04, 0.0045, Color("a44e64"))
	var ricciolo := _anello(0.008, 0.0032, Color("b8657a"))
	for k in 8:
		var a := TAU * k / 8.0
		var giro := Basis(Vector3.UP, -a)
		st.append_from(braccio, 0, Transform3D(giro, Vector3(cos(a), 0, sin(a)) * 0.033))
		st.append_from(ricciolo, 0, Transform3D(giro, Vector3(cos(a), 0, sin(a)) * 0.056))
	return st.commit()


## Calati i pezzi vanno a fondo, poi salgono; tirati su restano sul coccio
func _metti(i: int) -> void:
	var u := clampf(_salto[i] / 0.35, 0.0, 1.0)
	var base := Basis(Vector3.UP, i * 2.4) * Basis.IDENTITY.scaled(_forma)
	var dove := _posti[i]
	if _giri[i] >= 2 and not schiuma:
		var a := i * 2.4
		var r := 0.0 if PEZZI == 1 else 0.038 * sqrt(float(i) / PEZZI)
		dove = SCOLO + Vector3(cos(a) * r, 0.012 + 0.003 * (i % 3), sin(a) * r)
	else:
		var galla := clampf((_eta[i] - PRONTO_S) / 0.3, 0.0, 1.0)
		var dondola := 0.0 if calmo else sin(_eta[i] * 4.0 + i) * 0.0025
		dove.y += lerpf(-0.016, -0.004, galla) + dondola * galla
	_mm.set_instance_transform(i, Transform3D(base, dove + Vector3(0, sin(u * PI) * 0.06, 0)))


func _cala(p: Vector3) -> void:
	var prima := _posti.size()
	super(p)
	if _posti.size() > prima:
		_eta[prima] = 0.0
		suono(&"versa_fine", 250)
		if _posti.size() == PEZZI and fatto < 1.0:
			istruzione = "Leva la schiuma con la schiumarola" if schiuma else "Quando vengono a galla, tirali su"


func _galleggia(i: int) -> bool:
	return _eta[i] >= PRONTO_S


func muovi(p: Vector3) -> void:
	dito = p
	if not premuto:
		return
	if _posti.size() < PEZZI:
		_cala(p)
		return
	for i in PEZZI:
		if _giri[i] < 2 and _galleggia(i) and Vector2(p.x - _posti[i].x, p.z - _posti[i].z).length() < (0.075 if PEZZI == 1 else 0.038):
			tira(i)


## Un pezzo sotto la schiumarola: fuori (o, nel brodo, via la sua schiuma)
func tira(i: int) -> void:
	_giri[i] = 2
	_salto[i] = 0.35
	_fuori += 1
	momento(&"posa", _posti[i], 200)
	suono(&"versa_fine", 250)
	vibra(14)
	sbuffo(&"gocce", _posti[i], Color("cfe6ee"))
	pezzo_fatto(_posti[i])
	fatto = 1.0 if _fuori >= PEZZI else 0.3 + 0.7 * _fuori / PEZZI


## Il dito finto: un giro per calare, poi sopra il primo che galleggia
func guida(t: float) -> Vector3:
	if _posti.size() < PEZZI:
		return super(t)
	for i in _posti.size():
		if _giri[i] < 2:
			return Vector3(_posti[i].x, piano, _posti[i].z)
	return Vector3(0, piano, 0)


func _process(delta: float) -> void:
	for i in _posti.size():
		var si_muove := _salto[i] > 0.0 or (_giri[i] < 2 and (_eta[i] < PRONTO_S + 0.3 or not calmo))
		_eta[i] += delta
		_salto[i] = maxf(0.0, _salto[i] - delta)
		if si_muove:
			_metti(i)
	var meta := Vector3(dito.x, 0.058, dito.z) if premuto and _posti.size() >= PEZZI else RIPOSO_SCHIUMA
	_schiumarola.position = _schiumarola.position.lerp(meta, 1.0 - exp(-delta * 16.0))
	_mani_al_lavoro(delta)
	_passo_schiuma(delta)


## La schiuma sta attorno a ciò che è dentro; nel brodo sparisce dove si passa
func _passo_schiuma(_delta: float) -> void:
	for i in _posti.size():
		var f := 0.85
		if schiuma:
			f = 0.12 if _giri[i] >= 2 else 1.3
		elif _giri[i] >= 2:
			f = 0.0
		_schiuma[i] = Vector4(_posti[i].x, _posti[i].z, f, 0.0)
	_olio.set_shader_parameter(&"pezzi", _schiuma)
	_olio.set_shader_parameter(&"quanti", _posti.size())


func _exit_tree() -> void:
	pass  # niente suoni continui da fermare (la frittura invece ne ha uno)
