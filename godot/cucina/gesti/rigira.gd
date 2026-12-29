extends GestoMani
## Le mani nella teglia. La carne si rigira (a ogni passata i pezzi si voltano e si ungono), gli strati della
## tajèddha si dispongono (prima le patate, poi le cozze), i carciofi si passano nell'uovo: dice il passo quale.

const PEZZI := 8
const VOLTE := 2
const LARGO := Vector2(0.17, 0.12)  ## mezza teglia
const DITO := 0.066  ## fin dove arriva il dito: anche passando fra le due file si prendono i pezzi

var _carne: MultiMesh
var _giri := PackedInt32Array()
var _salto := PackedFloat32Array()
var _sotto := -1
var modo := &"carne"  ## &"carne", &"strati" o &"carciofi"
var _sopra: MultiMesh  ## negli strati, il secondo giro: le cozze sulle patate
var _verdi: MultiMesh  ## negli strati con le zucchine, una fetta su due
const FETTE := 4  ## fette per posto: si coprono l'una con l'altra, sennò gli strati parevano pezzi in fila


func prepara() -> void:
	var testo := testo_passo()
	if Cibo.dice(testo, "strato"):
		modo = &"strati"
	elif Cibo.dice(testo, "carciof"):
		modo = &"carciofi"
	istruzione = {&"carne": "Passa le dita e rigira la carne", &"strati": "Passa le dita e disponi gli strati",
		&"carciofi": "Passa le dita e rigira i carciofi nell'uovo"}[modo]
	raggio = 0.24
	alto = 0.17
	piano = 0.035
	elevazione = 58.0
	Forme.ombra(self, 0.52, 0.4, Vector3(0, -0.008, 0), 0.6)
	var ferro := Forme.coccio()  # la teglia di coccio: la carne ci si legge bene
	Forme.pezzo(self, Forme.lastra(LARGO.x * 2.0, LARGO.y * 2.0, 0.008, 0.03), ferro, Vector3(0, 0.002, 0))
	for lato: float in [-1.0, 1.0]:
		Forme.pezzo(self, Forme.lastra(0.014, LARGO.y * 2.0, 0.036, 0.006), ferro, Vector3(lato * LARGO.x, 0.018, 0))
		Forme.pezzo(self, Forme.lastra(LARGO.x * 2.0, 0.014, 0.036, 0.006), ferro, Vector3(0, 0.018, lato * LARGO.y))
	_giri.resize(PEZZI)
	_salto.resize(PEZZI)
	if modo == &"carciofi":  # l'uovo sbattuto sul fondo della teglia
		Forme.pezzo(self, Forme.lastra(LARGO.x * 1.9, LARGO.y * 1.86, 0.006, 0.05), Forme.materiale(Color("e9a91c"), 0.12), Vector3(0, 0.008, 0))
	_carne = Cibo.mucchio(self, {&"carne": &"carne", &"strati": &"fetta_patata", &"carciofi": &"spicchio_cotto"}[modo],
		PEZZI * (FETTE if modo == &"strati" else 1)).multimesh
	if modo == &"strati":
		_sopra = Cibo.mucchio(self, &"cozza" if Cibo.dice(testo, "cozz") else &"pomodoro", PEZZI * 2).multimesh
		if ha_parola(["zucchin"]):
			_verdi = Cibo.mucchio(self, &"fetta_zucchina", PEZZI * FETTE).multimesh
	for i in PEZZI:
		_metti(i)
	for i in _carne.instance_count:
		_carne.set_instance_color(i, _tinta(0))
	# gli aromi che il passo nomina, sparsi fra i pezzi
	var aromi: Array[StringName] = []
	if modo == &"carne":
		aromi = Cibo.quali(testo, [&"cipolla", &"aglio", &"pomodoro", &"patata"])
	var k := 0
	for nome in aromi:
		var n := Cibo.mucchio(self, nome, 11 if nome == &"cipolla" else 6)
		for i in n.multimesh.instance_count:
			k += 1
			var p := Vector3((fmod(k * 0.618, 1.0) - 0.5) * LARGO.x * 1.75, 0.016 + 0.004 * (k % 3), (fmod(k * 0.414, 1.0) - 0.5) * LARGO.y * 1.7)
			n.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, k * 2.2), p))


func posto(i: int) -> Vector3:
	return Vector3((i % 4 - 1.5) * 0.076 + 0.008 * sin(i * 9.0), 0.0, (i / 4 - 0.5) * 0.1 + 0.008 * cos(i * 5.0))


func _metti(i: int) -> void:
	var u := clampf(_salto[i] / 0.35, 0.0, 1.0)
	if modo == &"strati":  # i pezzi non ci sono finché non li posi: cadono al loro posto
		var cade := 0.05 * u
		for j in FETTE:  # le fette a ventaglio; con le zucchine le dispari sono verdi
			var k := i * FETTE + j
			var dove := posto(i) + Vector3((j % 2 - 0.5) * 0.034 + 0.006 * sin(k * 3.1), 0.012 + 0.0012 * j + (cade if _giri[i] == 1 else 0.0), (j / 2 - 0.5) * 0.044)
			var verde := _verdi != null and (j == 1 or j == 2)
			var piena := Basis(Vector3.UP, k * 2.4).scaled_local(Vector3.ONE * (1.2 if _giri[i] > 0 else 0.001))
			_carne.set_instance_transform(k, Transform3D(piena.scaled_local(Vector3.ONE * (0.001 if verde else 1.0)), dove))
			if _verdi:
				_verdi.set_instance_transform(k, Transform3D(piena.scaled_local(Vector3.ONE * (1.0 if verde else 0.001)), dove))
		for j in 2:
			var b := Basis(Vector3.UP, i * 2.4 + j * 2.0).scaled_local(Vector3.ONE * (1.0 if _giri[i] > 1 else 0.001))
			_sopra.set_instance_transform(i * 2 + j, Transform3D(b, posto(i) + Vector3((j - 0.5) * 0.03, 0.022 + (cade if _giri[i] == 2 else 0.0), (0.5 - j) * 0.03)))
		return
	var base := Basis(Vector3.UP, i * 2.4) * Basis(Vector3.RIGHT, (_giri[i] - u) * PI)
	if modo == &"carciofi":
		base = base.scaled_local(Vector3.ONE * 1.25)
	_carne.set_instance_transform(i, Transform3D(base, posto(i) + Vector3(0, 0.026 + sin(u * PI) * 0.04, 0)))


## Il colore di un pezzo dopo tanti giri
func _tinta(giri: int) -> Color:
	if modo == &"strati":
		return Color.WHITE
	var prima := Color(1.2, 1.18, 1.18) if modo == &"carne" else Color.WHITE
	return prima.lerp(Color(0.9, 0.82, 0.7) if modo == &"carne" else Color(1.35, 1.1, 0.5), float(giri) / VOLTE)


func premi(p: Vector3) -> void:
	super(p)
	_sotto = -1
	_volta(p)


func muovi(p: Vector3) -> void:
	super(p)
	if premuto:
		_volta(p)


func _volta(p: Vector3) -> void:
	# fra quelli vicini al dito tocca al più indietro, e a parità al più vicino
	var sotto := -1
	var meglio := INF
	for i in PEZZI:
		var d := Vector2(p.x - posto(i).x, p.z - posto(i).z).length()
		if d < DITO and _giri[i] < VOLTE and _giri[i] + d < meglio:
			meglio = _giri[i] + d
			sotto = i
	if sotto >= 0 and sotto != _sotto and _salto[sotto] <= 0.0:
		_giri[sotto] += 1
		_salto[sotto] = 0.35
		if modo == &"strati":
			_metti(sotto)
		else:
			_carne.set_instance_color(sotto, _tinta(_giri[sotto]))
		suono(&"impasto", 250)
		vibra(12)
		sbuffo(&"gocce", posto(sotto) + Vector3(0, 0.02, 0), Color("d9751f" if modo == &"carne" else "f0c03a"))
		if _giri[sotto] >= VOLTE:
			pezzo_fatto(posto(sotto))
		var tutti := 0
		for g in _giri:
			tutti += g
		fatto = 1.0 if tutti >= PEZZI * VOLTE else float(tutti) / (PEZZI * VOLTE)
	_sotto = sotto


## Il dito finto va sul primo pezzo da voltare e torna indietro
func guida(t: float) -> Vector3:
	# prima il giro più indietro: negli strati si finiscono le patate e poi si posano le cozze
	var meno := VOLTE
	for g in _giri:
		meno = mini(meno, g)
	for i in PEZZI:
		if _giri[i] < VOLTE and _giri[i] == meno:
			return posto(i) + Vector3(0, piano, 0) if fmod(t, 0.6) < 0.3 else Vector3(0, piano, LARGO.y * 1.4)
	return Vector3(0, piano, 0)


func accenno(t: float) -> Vector3:
	return Vector3(sin(t * 4.0) * 0.12, piano, sin(t * 9.0) * 0.03)


## Due mani nella teglia: quella dal lato del dito volta i pezzi, l'altra aspetta sul bordo
func _mani_al_lavoro(delta: float) -> void:
	var finito := fatto >= 1.0
	for lato: int in [1, -1]:
		var dove := Vector3(0.23 * lato, 0.075, 0.1)
		var china := 14.0
		var lavora := premuto and (dito.x >= 0.0) == (lato > 0)
		if lavora:
			dove = Vector3(dito.x + 0.018 * lato, 0.05, dito.z + 0.008)
			china = 22.0
		elif finito:
			dove = Vector3((raggio + 0.2) * lato, 0.09, 0.15)
		porta_mano(lato, &"artiglio", &"punta", dove, ManiNonna.base_mano(lato, 74.0, china, 6.0), delta, 18.0)


func _process(delta: float) -> void:
	_mani_al_lavoro(delta)
	for i in PEZZI:
		if _salto[i] > 0.0:
			_salto[i] = maxf(0.0, _salto[i] - delta)
			_metti(i)
