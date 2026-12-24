extends GestoMani
## Rigirare con le mani la carne nella teglia: a ogni passata i pezzi si voltano e si ungono di condimento.

const PEZZI := 8
const VOLTE := 2
const LARGO := Vector2(0.17, 0.12)  ## mezza teglia

var _carne: MultiMesh
var _giri := PackedInt32Array()
var _salto := PackedFloat32Array()
var _sotto := -1


func prepara() -> void:
	istruzione = "Passa le dita e rigira la carne"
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
	var carne := Cibo.mucchio(self, &"carne", PEZZI)
	_carne = carne.multimesh
	_giri.resize(PEZZI)
	_salto.resize(PEZZI)
	for i in PEZZI:
		_metti(i)
		_carne.set_instance_color(i, Color(1.2, 1.18, 1.18))
	# gli aromi che il passo nomina, sparsi fra i pezzi
	var aromi := Cibo.quali(testo_passo(), [&"cipolla", &"aglio", &"pomodoro", &"patata"])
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
	var base := Basis(Vector3.UP, i * 2.4) * Basis(Vector3.RIGHT, (_giri[i] - u) * PI)
	_carne.set_instance_transform(i, Transform3D(base, posto(i) + Vector3(0, 0.026 + sin(u * PI) * 0.04, 0)))


func premi(p: Vector3) -> void:
	super(p)
	_sotto = -1
	_volta(p)


func muovi(p: Vector3) -> void:
	super(p)
	if premuto:
		_volta(p)


func _volta(p: Vector3) -> void:
	var sotto := -1
	for i in PEZZI:
		if Vector2(p.x - posto(i).x, p.z - posto(i).z).length() < 0.038:
			sotto = i
	if sotto >= 0 and sotto != _sotto and _giri[sotto] < VOLTE and _salto[sotto] <= 0.0:
		_giri[sotto] += 1
		_salto[sotto] = 0.35
		_carne.set_instance_color(sotto, Color(1.2, 1.18, 1.18).lerp(Color(0.9, 0.82, 0.7), float(_giri[sotto]) / VOLTE))
		suono(&"impasto", 250)
		vibra(12)
		sbuffo(&"gocce", posto(sotto) + Vector3(0, 0.02, 0), Color("d9751f"))
		if _giri[sotto] >= VOLTE:
			pezzo_fatto(posto(sotto))
		var tutti := 0
		for g in _giri:
			tutti += g
		fatto = 1.0 if tutti >= PEZZI * VOLTE else float(tutti) / (PEZZI * VOLTE)
	_sotto = sotto


## Il dito finto va sul primo pezzo da voltare e torna indietro
func guida(t: float) -> Vector3:
	for i in PEZZI:
		if _giri[i] < VOLTE:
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
