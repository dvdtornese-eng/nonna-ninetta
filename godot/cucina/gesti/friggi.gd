extends GestoMani
## Friggere: si calano i pezzi nell'olio e si girano con la schiumarola finché sono dorati.

const R := 0.15
## tinte sopra il colore del cibo: crudo (chiaro), girato una volta, dorato
const COLORI := [Color(1.12, 1.14, 1.22), Color(1.02, 0.98, 0.9), Color(0.82, 0.68, 0.5)]

var PEZZI := 7
var quale: StringName = &"pittula"
var _forma := Vector3.ONE
var _mm: MultiMesh
var _schiumarola := Node3D.new()
var _bolle: CPUParticles3D
var _fumo: CPUParticles3D
var _posti: Array[Vector3] = []
var _giri := PackedInt32Array()
var _salto := PackedFloat32Array()  ## secondi che restano alla capriola
var _sopra := -1  ## il pezzo sotto la schiumarola


func prepara() -> void:
	istruzione = "Tocca l'olio: cala i pezzi"
	raggio = 0.22
	alto = 0.17
	piano = 0.055
	elevazione = 58.0
	Forme.ombra(self, 0.46, 0.46, Vector3(0, -0.012, 0), 0.6)
	var ferro := Forme.materiale(Color("2e2a28"), 0.4, 0.75)
	Forme.pezzo(self, Forme.tornio([Vector2(0.001, -0.008), Vector2(R * 0.9, -0.006), Vector2(R * 1.1, 0.06), Vector2(R * 1.14, 0.07), Vector2(R * 1.06, 0.068), Vector2(R * 0.92, 0.012), Vector2(0.001, 0.01)], 44), ferro)
	Forme.pezzo(self, Forme.lastra(0.14, 0.032, 0.018, 0.012), Forme.legno(false), Vector3(R * 1.55, 0.062, 0))
	# olio ambrato e lustro nel ferro nero
	var olio := Forme.materiale(Color(0.7, 0.56, 0.08, 0.9), 0.05, 0.1)
	olio.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	Forme.pezzo(self, Forme.tornio([Vector2(R * 1.0, 0.038), Vector2(R * 0.5, 0.039), Vector2(0.001, 0.039)], 40), olio)
	# che cosa si frigge lo dicono le parole del passo
	quale = cibo([&"patata", &"tria", &"pittula", &"melanzana", &"zucchina", &"peperone", &"carne"], &"pittula")
	if ha_parola(["panzerott", "calzon", "raviol"]):
		quale = &"pittula"
		_forma = Vector3(1.45, 0.55, 0.8)
	elif ha_parola(["melanzan", "zucchin", "fett"]) and quale != &"patata":
		_forma = Vector3(1.25, 0.35, 1.1)
		quale = &"pittula"
	elif quale == &"tria":
		_forma = Vector3(0.85, 1.9, 1.45)  # le striscioline si devono vedere nell'olio
		PEZZI = 10
	elif quale == &"patata":
		_forma = Vector3.ONE * 1.15
		PEZZI = 9
	_quanti()
	var tutti := Cibo.mucchio(self, quale, PEZZI)
	tutti.name = "Pezzi"
	_mm = tutti.multimesh
	_mm.visible_instance_count = 0
	_giri.resize(PEZZI)
	_salto.resize(PEZZI)
	add_child(_schiumarola)
	var acciaio := Forme.acciaio()
	var cerchio := TorusMesh.new()
	cerchio.inner_radius = 0.036
	cerchio.outer_radius = 0.043
	cerchio.rings = 28
	cerchio.ring_segments = 6
	Forme.pezzo(_schiumarola, cerchio, acciaio)
	for i in [-1, 0, 1]:
		Forme.pezzo(_schiumarola, Forme.lastra(0.07, 0.004, 0.003, 0.0015, 0.0006), acciaio, Vector3(0, 0, i * 0.018))
	var manico := Forme.pezzo(_schiumarola, Forme.lastra(0.012, 0.2, 0.006, 0.005, 0.0015), acciaio, Vector3(0, 0.05, 0.13))
	manico.rotation.x = deg_to_rad(-27.0)
	_schiumarola.position = Vector3(-0.1, 0.11, 0.12)
	_bolle = Forme.nuvola(self, 70, 0.45, 0.0075, Color(1.0, 0.86, 0.45, 0.8), Vector3.ZERO, 0.012, 60.0)
	_bolle.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
	_fumo = Forme.nuvola(self, 10, 1.6, 0.07, Color(1, 0.96, 0.88, 0.13), Vector3(0, 0.02, 0), 0.07, 18.0, true)
	_fumo.emission_sphere_radius = R * 0.55
	_fumo.position = Vector3(0, 0.09, -0.03)


## Il cucchiaio (cucchiaio.gd) ne vuole un numero suo
func _quanti() -> void:
	pass


func _cala(p: Vector3) -> void:
	var q := Vector3(p.x, 0.045, p.z)
	if _posti.size() >= PEZZI or Vector2(q.x, q.z).length() > R * 0.85:
		return
	for altro in _posti:
		if altro.distance_to(q) < (0.062 if PEZZI <= 7 else 0.048):
			return
	var i := _posti.size()
	_posti.append(q)
	_mm.visible_instance_count = i + 1
	_salto[i] = 0.25
	_mm.set_instance_color(i, COLORI[0])
	_metti(i)
	_punti_bolle()
	sbuffo(&"gocce", q, Color("ffcf52"))
	_fumo.emitting = not calmo
	vibra(15)
	fatto = 0.3 * _posti.size() / PEZZI
	if _posti.size() == PEZZI and fatto < 1.0:
		istruzione = "Girali due volte con la schiumarola"


## Le bolle stanno tutt'attorno ai pezzi
func _punti_bolle() -> void:
	var punti := PackedVector3Array()
	for p in _posti:
		for k in 10:
			punti.append(Vector3(p.x + cos(TAU * k / 10.0) * 0.033, 0.042, p.z + sin(TAU * k / 10.0) * 0.033))
	_bolle.emission_points = punti
	_bolle.emitting = not calmo


func _metti(i: int) -> void:
	var u := clampf(_salto[i] / 0.35, 0.0, 1.0)
	var base := Basis(Vector3.UP, i * 2.4) * Basis(Vector3.RIGHT, (_giri[i] - u) * PI) * Basis.IDENTITY.scaled(_forma)
	_mm.set_instance_transform(i, Transform3D(base, _posti[i] + Vector3(0, sin(u * PI) * 0.045, 0)))


func premi(p: Vector3) -> void:
	super(p)
	_cala(p)


func muovi(p: Vector3) -> void:
	super(p)
	if not premuto:
		return
	if _posti.size() < PEZZI:
		_cala(p)
		return
	var sotto := -1
	for i in PEZZI:
		if Vector2(p.x - _posti[i].x, p.z - _posti[i].z).length() < 0.034:
			sotto = i
	if sotto >= 0 and sotto != _sopra and _giri[sotto] < 2 and _salto[sotto] <= 0.0:
		_giri[sotto] += 1
		_salto[sotto] = 0.35
		_mm.set_instance_color(sotto, COLORI[_giri[sotto]])
		momento(&"posa", p, 200)
		vibra(12)
		sbuffo(&"gocce", _posti[sotto], Color("ffcf52"))
		if _giri[sotto] >= 2:
			pezzo_fatto(_posti[sotto])
		var tutti := 0
		for g in _giri:
			tutti += g
		fatto = 1.0 if tutti >= PEZZI * 2 else 0.3 + 0.7 * tutti / (PEZZI * 2)
	_sopra = sotto


## Il dito finto: prima un giro largo per calare, poi va sul primo pezzo da girare e torna indietro
func guida(t: float) -> Vector3:
	if _posti.size() < PEZZI:
		return Vector3(cos(t * 3.0), 0, sin(t * 3.0)) * (0.11 if fmod(t, 4.2) < 2.1 else 0.035) + Vector3(0, piano, 0)
	for i in PEZZI:
		if _giri[i] < 2:
			return Vector3(_posti[i].x, piano, _posti[i].z) if fmod(t, 0.6) < 0.3 else Vector3(0, piano, R)
	return Vector3(0, piano, 0)


func accenno(t: float) -> Vector3:
	return Vector3(cos(t * 3.5) * 0.09, piano, sin(t * 3.5) * 0.09)


func _process(delta: float) -> void:
	# l'olio frigge di continuo, più forte con più pezzi dentro
	continuo(&"friggere", 0.0 if _posti.is_empty() else 0.4 + 0.6 * _posti.size() / PEZZI)
	for i in _posti.size():
		if _salto[i] > 0.0:
			_salto[i] = maxf(0.0, _salto[i] - delta)
			_metti(i)
	var meta := Vector3(dito.x, 0.062, dito.z) if premuto else Vector3(-0.1, 0.11, 0.12)
	_schiumarola.position = _schiumarola.position.lerp(meta, 1.0 - exp(-delta * 16.0))


func _exit_tree() -> void:
	continuo(&"friggere", 0.0)
