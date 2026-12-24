extends GestoMani
## Infornare: la pala porta la teglia dentro il forno acceso, esce vuota e il chiusino si chiude.

const Stampini := preload("res://cucina/gesti/stampini.gd")

const DENTRO := -0.14  ## dove sparisce la teglia (dietro la bocca)
const FUORI := 0.3
const PARTENZA_CHIUSINO := 0.34  ## più in là, sugli schermi in piedi, usciva a metà

var _pala := Node3D.new()
var _teglia := Node3D.new()
var _chiusino := Node3D.new()
var _fase := 0  ## 0 dentro, 1 fuori la pala, 2 chiusino


func prepara() -> void:
	istruzione = "Inforna: trascina in su"
	raggio = 0.255
	alto = 0.27
	piano = 0.04
	elevazione = 34.0
	centro = Vector3(0, 0.08, 0.14)
	if not in_casa:
		var muro := Forme.materiale(Color("d9cbb0"), 0.95)
		Forme.pezzo(self, Forme.lastra(1.2, 0.9, 0.04, 0.02), muro, Vector3(0, 0.2, -0.04)).rotation.x = deg_to_rad(90.0)
		var bocca := BoccaForno.new(Vector3.ZERO, Vector3.BACK)
		add_child(bocca)
		bocca.position = Vector3(0, 0, 0.013)
	# il davanzale di pietra davanti alla bocca
	Forme.pezzo(self, Forme.lastra(0.56, 0.1, 0.04, 0.02), Forme.materiale(Color("b59a6c"), 0.95), Vector3(0, -0.032, 0.06))
	add_child(_pala)
	Forme.pezzo(_pala, Forme.lastra(0.27, 0.25, 0.014, 0.04), Forme.legno(), Vector3.ZERO)
	Forme.pezzo(_pala, Forme.lastra(0.03, 0.34, 0.018, 0.012), Forme.legno(), Vector3(0, 0, 0.28))
	Forme.ombra(_pala, 0.36, 0.34, Vector3(0.012, -0.0095, 0.012), 0.55)
	add_child(_teglia)
	Forme.pezzo(_teglia, Forme.lastra(0.25, 0.21, 0.012, 0.025), Forme.materiale(Color("6a625a"), 0.4, 0.55), Vector3(0, 0.013, 0))
	_carica()
	_pala.position = Vector3(0, 0.0, FUORI)
	_teglia.position = _pala.position
	add_child(_chiusino)
	# ferro battuto poco lucido (senza riflessi il metallo pieno viene nero), con la cornice e quattro chiodi
	var ferro := Forme.materiale(Color("5a4c40"), 0.6, 0.3)
	Forme.pezzo(_chiusino, Forme.lastra(0.44, 0.38, 0.022, 0.1), ferro).rotation.x = deg_to_rad(90.0)
	var chiaro := Forme.materiale(Color("7d6b58"), 0.5, 0.3)
	Forme.pezzo(_chiusino, Forme.lastra(0.36, 0.3, 0.008, 0.08), chiaro, Vector3(0, 0, 0.013)).rotation.x = deg_to_rad(90.0)
	Forme.pezzo(_chiusino, Forme.lastra(0.33, 0.27, 0.008, 0.07), ferro, Vector3(0, 0, 0.016)).rotation.x = deg_to_rad(90.0)
	for x: float in [-0.13, 0.13]:
		for y: float in [-0.1, 0.1]:
			Forme.pezzo(_chiusino, Forme.tornio(Forme.sagoma_palla(0.012, 0.008, 6), 12), chiaro, Vector3(x, y, 0.022)).rotation.x = deg_to_rad(90.0)
	Forme.pezzo(_chiusino, Forme.lastra(0.13, 0.03, 0.035, 0.012), Forme.legno(false), Vector3(0, 0.02, 0.03))
	_chiusino.position = Vector3(PARTENZA_CHIUSINO, 0.17, 0.045)
	_chiusino.visible = false
	suono(&"forno_apre")
	var braci := Forme.nuvola(self, 16, 1.3, 0.009, Color(1.0, 0.55, 0.15), Vector3(0, 0.09, 0), 0.12, 45.0)
	Forme.splendi(braci)
	braci.emission_sphere_radius = 0.09
	braci.position = Vector3(0, 0.07, -0.02)
	braci.emitting = not calmo


## Che cosa si inforna, dalle parole del passo e dal nome della ricetta; vince la prima riga che combacia.
## Si guarda prima il nome della ricetta: «versa in una teglia» lo dicono anche le torte e i biscotti
const FORME := [
	[&"stampini", "pasticciott"],
	[&"cartocci", "cartocc"],
	[&"crostata", "crostat"],
	[&"taralli", "(tarall|puddhich|buccellat)"],
	[&"ciambella", "ciambell"],
	[&"plum", "plum"],
	[&"rettangolo", "(b[uû]che\\b|cassett)"],  # «bucherella» non è una bûche
	[&"biscotti", "(mustacciol|ricciarell|amarett|cavallucc|biscott|dolcett|pirottin|fich)"],
	[&"torta", "(torta|pan(e)? di spagna|budino|latte br|pasticcio|bagnomaria)"],
	[&"polpette", "polpett"],
	[&"melanzane", "melanzan"],
	[&"peperoni", "peperon"],
	[&"fette", "fette di pane"],
	[&"pane", "(friselle|frisell|focacc|pucc)"],
	[&"teglia", "(teglia|tiella|taj|tegame|parmigiana|pirofila|carne|agnello|costolett|patat|pangrattato)"],
]


static func che_cosa(testo: String, nome: String) -> StringName:
	for dove: String in [nome, testo]:
		for c: Array in FORME:
			if Cibo.dice(dove, c[1]):
				return c[0]
	return &"torta"


func _carica() -> void:
	match che_cosa(testo_passo(), ricetta_nome):
		&"stampini":
			_stampini()
		&"teglia":
			_teglia_piena()
		&"polpette":
			_sugo(Color("a5301a"))
			_in_fila(&"polpetta", 9, 0.036)
		&"melanzane":
			var n := Cibo.mucchio(_teglia, &"melanzana", 3)
			for i in 3:
				n.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, PI / 2.0 + (i - 1) * 0.12), Vector3((i - 1) * 0.074, 0.046, 0)))
		&"peperoni":
			_peperoni()
		&"pane":
			var cupola := Forme.tornio(Forme.sagoma_palla(0.036, 0.028, 8), 18)
			for i in 6:
				Forme.pezzo(_teglia, cupola, Forme.materiale(Color("d6a45c"), 0.7), _posto_di(i, 6) + Vector3(0, 0.036, 0))
		&"fette":
			for i in 6:
				var f := Forme.pezzo(_teglia, Cibo.maglia(&"pane"), Cibo.materiale(0.8), _posto_di(i, 6) + Vector3(0, 0.028, 0))
				f.scale = Vector3(0.46, 0.8, 0.66)
		&"cartocci":
			_cartocci()
		&"crostata":
			_crostata()
		&"taralli":
			_taralli()
		&"ciambella":
			_ciambella()
		&"plum":
			_plum()
		&"rettangolo":
			Forme.pezzo(_teglia, Forme.lastra(0.22, 0.17, 0.022, 0.012, 0.006), Forme.materiale(_impasto(), 0.75), Vector3(0, 0.03, 0))
		&"biscotti":
			_biscotti()
		_:
			_torta()


## Sei (o nove) posti in file da tre sulla teglia
static func _posto_di(i: int, quanti: int) -> Vector3:
	if quanti > 6:
		return Vector3((i % 3 - 1) * 0.078, 0.0, (i / 3 - 1) * 0.063)
	return Vector3((i % 3 - 1) * 0.078, 0.0, (i / 3 - 0.5) * 0.09)


func _in_fila(cosa: StringName, quanti: int, y: float) -> void:
	var n := Cibo.mucchio(_teglia, cosa, quanti)
	for i in quanti:
		n.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, i * 2.2), _posto_di(i, quanti) + Vector3(0, y, 0)))


func _sugo(colore: Color) -> void:
	Forme.pezzo(_teglia, Forme.lastra(0.228, 0.19, 0.008, 0.022), Forme.materiale(colore, 0.25), Vector3(0, 0.021, 0))


## Il colore dell'impasto, dal nome della ricetta
func _impasto() -> Color:
	var n := ricetta_nome + " " + testo_passo()
	for c: Array in [["(cioccolat|cacao|nutella)", "5c331d"], ["zucca", "e0892a"], ["(ricotta|latte br|budino)", "f1e2b4"], ["(maccheron|pasticcio)", "d99a3c"]]:
		if Cibo.dice(n, c[0]):
			return Color(str(c[1]))
	return Color("e8b554")


## La tortiera di latta, raggio `r`
func _tortiera(r: float) -> void:
	Forme.pezzo(_teglia, Forme.tornio([Vector2(0.001, 0.0), Vector2(r, 0.0), Vector2(r * 1.07, 0.032), Vector2(r * 1.02, 0.033), Vector2(r * 0.96, 0.006), Vector2(0.001, 0.007)], 40),
		Forme.materiale(Color("8d877c"), 0.35, 0.65), Vector3(0, 0.019, 0))


func _torta() -> void:
	_tortiera(0.098)
	var tinta := _impasto()
	Forme.pezzo(_teglia, Forme.tornio([Vector2(0.001, 0.0), Vector2(0.094, 0.0), Vector2(0.096, 0.02), Vector2(0.088, 0.028), Vector2(0.05, 0.034), Vector2(0.001, 0.036)], 40),
		Forme.materiale(tinta, 0.6), Vector3(0, 0.025, 0))
	if Cibo.dice(ricetta_nome, "mel[ae]"):  # le fette di mela a corona
		var fetta := Forme.lastra(0.018, 0.044, 0.006, 0.008, 0.002)
		var buccia := Forme.materiale(Color("f6e3a4"), 0.5)
		for i in 10:
			var a := TAU * i / 10.0
			var m := Forme.pezzo(_teglia, fetta, buccia, Vector3(cos(a) * 0.056, 0.06, sin(a) * 0.056))
			m.rotation.y = -a + PI / 2.0 + 0.3
	elif Cibo.dice(ricetta_nome, "(mandorl|rustica)"):
		var n := Cibo.mucchio(_teglia, &"grano", 46)
		Cibo.spargi(n, 0.07, 0.06, 0.002, 1.3)


func _crostata() -> void:
	_tortiera(0.098)
	var frolla := Forme.materiale(Color("e6b45c"), 0.55)
	Forme.pezzo(_teglia, Forme.tornio([Vector2(0.001, 0.0), Vector2(0.092, 0.0), Vector2(0.001, 0.012)], 40), Forme.materiale(Color("8e1a24"), 0.15), Vector3(0, 0.03, 0))
	var bordo := TorusMesh.new()
	bordo.inner_radius = 0.084
	bordo.outer_radius = 0.1
	bordo.rings = 44
	bordo.ring_segments = 8
	Forme.pezzo(_teglia, bordo, frolla, Vector3(0, 0.046, 0))
	for verso: float in [-1.0, 1.0]:  # la griglia di strisce
		for k in range(-2, 3):
			var lunga := 2.0 * sqrt(0.088 * 0.088 - pow(k * 0.034, 2.0))
			var striscia := Forme.pezzo(_teglia, Forme.lastra(0.011, lunga, 0.006, 0.003, 0.002), frolla)
			var giro := Basis(Vector3.UP, verso * PI / 4.0)
			striscia.transform = Transform3D(giro, giro * Vector3(k * 0.034, 0, 0) + Vector3(0, 0.046 + 0.002 * verso, 0))


func _ciambella() -> void:
	_tortiera(0.098)
	var anello := TorusMesh.new()
	anello.inner_radius = 0.028
	anello.outer_radius = 0.093
	anello.rings = 40
	anello.ring_segments = 14
	Forme.pezzo(_teglia, anello, Forme.materiale(_impasto(), 0.6), Vector3(0, 0.05, 0))


func _plum() -> void:
	Forme.pezzo(_teglia, Forme.lastra(0.2, 0.11, 0.046, 0.016), Forme.materiale(Color("8d877c"), 0.35, 0.65), Vector3(0, 0.042, 0))
	var colmo := Forme.pezzo(_teglia, Forme.tornio(Forme.sagoma_palla(1.0, 1.0, 10), 24), Forme.materiale(_impasto(), 0.6), Vector3(0, 0.064, 0))
	colmo.scale = Vector3(0.09, 0.028, 0.046)


## Taralli, buccellati e puddhiche: anelli di pasta; nelle puddhiche al centro c'è l'uovo col guscio
func _taralli() -> void:
	var uovo := Cibo.dice(ricetta_nome, "puddhich")
	var anello := TorusMesh.new()
	anello.inner_radius = 0.016
	anello.outer_radius = 0.036
	anello.rings = 28
	anello.ring_segments = 12
	var pasta := Forme.materiale(Color("e0ac55"), 0.4)
	for i in 6:
		Forme.pezzo(_teglia, anello, pasta, _posto_di(i, 6) + Vector3(0, 0.029, 0))
		if uovo:
			var u := Forme.pezzo(_teglia, Cibo.maglia(&"uovo"), Cibo.materiale(0.45), _posto_di(i, 6) + Vector3(0, 0.038, 0))
			u.rotation.y = i * 1.9


func _biscotti() -> void:
	var n := ricetta_nome + " " + testo_passo()
	if Cibo.dice(n, "fich"):
		for i in 9:
			var f := Forme.pezzo(_teglia, Cibo._palla(Vector3(0.022, 0.017, 0.022), Color("4a2838"), Color("8a5a48"), 0.2, 67, 14), Cibo.materiale(0.6), _posto_di(i, 9) + Vector3(0, 0.036, 0))
			f.rotation.y = i * 1.3
		return
	var tinta := Color("e2a84e")
	var forma: Mesh = Forme.tornio(Forme.sagoma_palla(0.028, 0.02, 8), 20)
	var scala := Vector3(1.15, 1.0, 0.8)
	var giro := 0.25
	if Cibo.dice(n, "mustacciol"):  # rombi scuri
		forma = Forme.lastra(0.036, 0.036, 0.015, 0.004, 0.003)
		tinta = Color("6b3a1c")
		scala = Vector3(1.0, 1.0, 1.0)
		giro = PI / 4.0
	elif Cibo.dice(n, "ricciarell"):
		tinta = Color("f4ead2")
		scala = Vector3(1.3, 0.8, 0.7)
	elif Cibo.dice(n, "(amarett|cavallucc)"):
		tinta = Color("c98e4a") if Cibo.dice(n, "amarett") else Color("ecdcb8")
		scala = Vector3(1.0, 1.0, 1.0)
	var pirottini := Cibo.dice(n, "(dolcett|pirottin)")
	if pirottini:
		tinta = Color("a86428")
		scala = Vector3(0.95, 1.2, 0.95)
	var pasta := Forme.materiale(tinta, 0.65)
	var carta := Forme.materiale(Color("f2ead8"), 0.9)
	for i in 9:
		var dove := _posto_di(i, 9)
		if pirottini:
			Forme.pezzo(_teglia, Forme.tornio([Vector2(0.001, 0.0), Vector2(0.022, 0.0), Vector2(0.031, 0.022), Vector2(0.028, 0.022), Vector2(0.02, 0.003), Vector2(0.001, 0.003)], 28), carta, dove + Vector3(0, 0.019, 0))
		var m := Forme.pezzo(_teglia, forma, pasta, dove + Vector3(0, 0.03 if not pirottini else 0.036, 0))
		m.scale = scala
		m.rotation.y = giro


## Le triglie chiuse nella carta, con le due punte attorcigliate
func _cartocci() -> void:
	var carta := Forme.materiale(Color("e6d5ae"), 0.85)
	var punta := CylinderMesh.new()
	punta.top_radius = 0.003
	punta.bottom_radius = 0.016
	punta.height = 0.032
	punta.radial_segments = 8
	for i in 3:
		var dove := Vector3(0, 0.036, (i - 1) * 0.063)
		var pancia := Forme.pezzo(_teglia, Forme.tornio(Forme.sagoma_palla(1.0, 1.0, 8), 14), carta, dove)
		pancia.scale = Vector3(0.078, 0.022, 0.028)
		for lato: float in [-1.0, 1.0]:
			var p := Forme.pezzo(_teglia, punta, carta, dove + Vector3(lato * 0.09, 0, 0))
			p.rotation.z = -lato * PI / 2.0


func _peperoni() -> void:
	var tinte := [["b5200f", "e8481c"], ["d99a0c", "f6c72a"], ["b5200f", "e8481c"]]
	var gambo := CylinderMesh.new()
	gambo.top_radius = 0.004
	gambo.bottom_radius = 0.006
	gambo.height = 0.022
	for i in 3:
		var dove := Vector3((i - 1) * 0.076, 0.05, 0)
		Forme.pezzo(_teglia, Cibo._palla(Vector3(0.033, 0.03, 0.058), Color(str(tinte[i][0])), Color(str(tinte[i][1])), 0.14, 63 + i, 16), Cibo.materiale(0.3), dove)
		var g := Forme.pezzo(_teglia, gambo, Forme.materiale(Color("46661f"), 0.7), dove + Vector3(0, 0.008, -0.064))
		g.rotation.x = -PI / 2.0


## I pasticciotti crudi e lucidi d'uovo, ognuno nel suo stampino ovale come li si è appena chiusi
func _stampini() -> void:
	var latta := Stampini.metallo()
	var forma := Stampini.latta_a_coste()
	var cupola := Stampini.coperchio()
	var orlo := Stampini.pizzicato()
	var cruda := Stampini.pasta_frolla()
	cruda.vertex_color_use_as_albedo = true
	cruda.albedo_color = Color("f0bd58")  # spennellati: gialli d'uovo e lustri
	cruda.roughness = 0.22
	for i in 6:
		var stampo := Node3D.new()
		stampo.position = Vector3((i % 3 - 1) * 0.081, 0.019, (i / 3 - 0.5) * 0.092)
		stampo.scale = Vector3(1.34, 1.12, 0.96) * 0.57
		_teglia.add_child(stampo)
		Forme.pezzo(stampo, forma, latta)
		Forme.pezzo(stampo, cupola, cruda, Vector3(0, 0.027, 0)).scale.y = 0.9
		Forme.pezzo(stampo, orlo, cruda, Vector3(0, 0.03, 0)).scale.y = 0.8


## Carne, cipolla e pomodorini stesi nella teglia; le patate solo quando il passo le ha aggiunte
func _teglia_piena() -> void:
	# con le patate la carne ha già fatto la sua mezz'ora; col pangrattato e il grill è dorato tutto
	var gia := ha_parola(["patat", "pangrattato"])
	var cose: Array = [[&"carne_cotta" if gia else &"carne", 6, 0.031]]
	if gia:
		cose.append([&"patata_rosolata" if ha_parola(["pangrattato", "grill"]) else &"patata", 14, 0.033])
	else:
		cose.append([&"cipolla", 10, 0.04])
		cose.append([&"pomodoro", 6, 0.035])
	var k := 0
	for c: Array in cose:
		var n := Cibo.mucchio(_teglia, c[0], c[1])
		for i in n.multimesh.instance_count:
			k += 1
			var dove := Vector3((fmod(k * 0.618, 1.0) - 0.5) * 0.2, c[2], (fmod(k * 0.414, 1.0) - 0.5) * 0.15)
			if str(c[0]).begins_with("carne"):
				dove = Vector3((i % 3 - 1) * 0.07, c[2], (i / 3 - 0.5) * 0.085)
			n.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, k * 2.2), dove))
	if ha_parola(["pangrattato"]):
		var pane := Cibo.mucchio(_teglia, &"grano", 60)
		Cibo.spargi(pane, 0.095, 0.05, 0.006, 0.7)


func muovi(p: Vector3) -> void:
	var d := p - dito
	super(p)
	if not premuto:
		return
	if _fase < 2 and absf(d.z) > 0.004:
		suono(&"pala", 900)  # il legno che striscia sulla pietra
	match _fase:
		0:
			_pala.position.z = clampf(_pala.position.z + minf(d.z, 0.0) * 0.6, DENTRO, FUORI)
			_teglia.position.z = _pala.position.z
			fatto = maxf(fatto, 0.45 * (FUORI - _pala.position.z) / (FUORI - DENTRO))
			if _pala.position.z <= DENTRO:
				_fase = 1
				istruzione = "Via la pala: trascina in giù"
				suono(&"tonfo")
				vibra(25)
				sbuffo(&"stelle", Vector3(0, 0.1, 0), Color(1.0, 0.55, 0.15))
		1:
			_pala.position.z = clampf(_pala.position.z + maxf(d.z, 0.0) * 0.8, DENTRO, FUORI + 0.12)
			fatto = maxf(fatto, 0.45 + 0.25 * (_pala.position.z - DENTRO) / (FUORI - DENTRO + 0.12))
			if _pala.position.z >= FUORI + 0.119:
				_fase = 2
				fatto = 0.7
				_pala.visible = false
				_chiusino.visible = true
				# bocca e chiusino di fianco: la vista si allarga da quella parte
				centro = Vector3(0.17, 0.08, 0.1)
				raggio = 0.41
				istruzione = "Chiudi: chiusino a sinistra"
				vibra(20)
		2:
			_chiusino.position.x = clampf(_chiusino.position.x + minf(d.x, 0.0) * 0.8, 0.0, PARTENZA_CHIUSINO)
			fatto = maxf(fatto, 0.7 + 0.3 * (1.0 - _chiusino.position.x / PARTENZA_CHIUSINO))
			if _chiusino.position.x <= 0.005:
				fatto = 1.0
				suono(&"forno_chiude")
				vibra(40)
				sbuffo(&"stelle", Vector3(0, 0.3, 0.07))


func guida(t: float) -> Vector3:
	# il dito finto ripete il gesto della fase: un colpo alla volta, poi rialza il dito
	var u := fmod(t, 0.8) / 0.8
	var p: Vector3 = [Vector3(0, piano, 0.25 - u * 0.3), Vector3(0, piano, -0.05 + u * 0.3), Vector3(0.15 - u * 0.3, piano, 0.1)][_fase]
	if u < 0.1:
		dito = p
	return p


## Le mani sul manico della pala, poi la destra sul pomello del chiusino
func _mani_al_lavoro(delta: float) -> void:
	if _fase < 2:
		for lato: int in [1, -1]:
			var dove := _pala.position + Vector3(0.0, 0.016, 0.31 if lato > 0 else 0.19)
			impugna(lato, dove, Vector3(0, 0, -1), Vector3(-0.9 * lato, -0.42, -0.1), delta, 30.0)
		return
	if _mani.has(-1):
		porta_mano(-1, &"presa", &"presa", Vector3(-0.3, 0.05, 0.36), ManiNonna.base_mano(-1, 40.0, 10.0, 0.0), delta, 9.0)
	if fatto >= 1.0:  # chiuso: la mano se ne torna da dove è venuta
		porta_mano(1, &"presa", &"presa", Vector3(0.62, 0.1, 0.2), ManiNonna.base_mano(1, 80.0, 4.0, 0.0), delta, 7.0)
		return
	impugna(1, _chiusino.position + Vector3(0.012, 0.022, 0.052), Vector3(-1, 0, 0), Vector3(-0.85, 0.25, -0.45), delta, 16.0)


## Il chiusino, spinto, ha un piccolo dondolio di ferro
func _process(delta: float) -> void:
	_mani_al_lavoro(delta)
	_chiusino.rotation.z = sin(Time.get_ticks_msec() * 0.02) * 0.02 if premuto and _fase == 2 and not calmo else 0.0


func accenno(t: float) -> Vector3:
	var u := fmod(t, 0.75) / 0.75
	return [Vector3(0, piano, 0.28 - u * 0.3), Vector3(0, piano, u * 0.3), Vector3(PARTENZA_CHIUSINO - u * 0.3, piano + 0.13, 0.06)][_fase]
