extends GestoMani
## Infornare: la pala porta la teglia dentro il forno acceso, esce vuota e il chiusino si chiude.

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


## Che cosa si inforna: melanzane, la teglia con carne e patate, pane, pasticciotti (dal passo, se no dalla ricetta)
func _carica() -> void:
	var cosa := cibo([&"melanzana", &"carne", &"patata", &"pasticciotto", &"pane"], &"pasticciotto")
	if ha_parola(["patat", "pangrattato"]) and cibo([&"carne"]) == &"carne":
		cosa = &"carne"
	if ha_parola(["friselle", "frisell", "focacc", "pucc"]):
		cosa = &"pane"
	if cosa in [&"carne", &"patata"] or (ha_parola(["teglia", "tiella", "tegame", "parmigiana", "pirofila"]) and cosa != &"pasticciotto"):
		_teglia_piena()
		return
	var quanti := 3 if cosa == &"melanzana" else 6
	if cosa == &"pane":
		var mm_pane := MultiMesh.new()
		mm_pane.transform_format = MultiMesh.TRANSFORM_3D
		mm_pane.mesh = Forme.tornio(Forme.sagoma_palla(1.0, 1.0, 8), 18)
		mm_pane.instance_count = quanti
		for i in quanti:
			mm_pane.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3(0.036, 0.028, 0.036)), Vector3((i % 3 - 1) * 0.078, 0.036, (i / 3 - 0.5) * 0.09)))
		var forme := MultiMeshInstance3D.new()
		forme.multimesh = mm_pane
		forme.material_override = Forme.materiale(Color("d6a45c"), 0.7)
		_teglia.add_child(forme)
		return
	var n := Cibo.mucchio(_teglia, cosa, quanti)
	for i in quanti:
		var t := Transform3D(Basis.IDENTITY, Vector3((i % 3 - 1) * 0.078, 0.033, (i / 3 - 0.5) * 0.09))
		if cosa == &"melanzana":
			t = Transform3D(Basis(Vector3.UP, PI / 2.0 + (i - 1) * 0.12), Vector3((i - 1) * 0.074, 0.046, 0))
		n.multimesh.set_instance_transform(i, t)
	if cosa == &"pasticciotto":
		# crudi e lucidi d'uovo, ognuno nel suo stampino ovale
		n.multimesh.mesh = Cibo.maglia(&"pasticciotto", 1)
		var latta := Forme.materiale(Color("b9b4a8"), 0.35, 0.8)
		var stampo := Forme.tornio([Vector2(0.001, 0.0), Vector2(0.027, 0.0), Vector2(0.0385, 0.016), Vector2(0.042, 0.017), Vector2(0.0355, 0.008), Vector2(0.001, 0.006)], 28)
		for i in quanti:
			var dove := Vector3((i % 3 - 1) * 0.082, 0.019, (i / 3 - 0.5) * 0.092)
			Forme.pezzo(_teglia, stampo, latta, dove).scale = Vector3(1.0, 1.0, 0.74)
			n.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3(1.02, 1.0, 1.02)), dove + Vector3(0, 0.003, 0)))
			n.multimesh.set_instance_color(i, Cibo.tinta(i, 0.3))


## Carne, cipolla e pomodorini stesi nella teglia; le patate solo quando il passo le ha aggiunte
func _teglia_piena() -> void:
	var cose: Array = [[&"carne", 6, 0.031]]
	if ha_parola(["patat", "pangrattato"]):
		cose.append([&"patata", 14, 0.033])
	else:
		cose.append([&"cipolla", 10, 0.04])
		cose.append([&"pomodoro", 6, 0.035])
	var k := 0
	for c: Array in cose:
		var n := Cibo.mucchio(_teglia, c[0], c[1])
		for i in n.multimesh.instance_count:
			k += 1
			var dove := Vector3((fmod(k * 0.618, 1.0) - 0.5) * 0.2, c[2], (fmod(k * 0.414, 1.0) - 0.5) * 0.15)
			if c[0] == &"carne":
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


## Il chiusino, spinto, ha un piccolo dondolio di ferro
func _process(_delta: float) -> void:
	_chiusino.rotation.z = sin(Time.get_ticks_msec() * 0.02) * 0.02 if premuto and _fase == 2 and not calmo else 0.0


func accenno(t: float) -> Vector3:
	var u := fmod(t, 0.75) / 0.75
	return [Vector3(0, piano, 0.28 - u * 0.3), Vector3(0, piano, u * 0.3), Vector3(PARTENZA_CHIUSINO - u * 0.3, piano + 0.13, 0.06)][_fase]
