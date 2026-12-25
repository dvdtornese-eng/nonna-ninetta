extends GestoMani
## Friggere: si calano i pezzi nell'olio e si girano con la schiumarola finché sono dorati.

const R := 0.15
## tinte sopra il colore del cibo: crudo (chiaro), girato una volta, dorato
const COLORI := [Color(1.12, 1.14, 1.22), Color(1.02, 0.98, 0.9), Color(0.82, 0.68, 0.5)]
## la tria parte color pasta e finisce color oro (la sua maglia è già dorata)
const COLORI_TRIA := [Color(1.1, 1.36, 2.3), Color(1.13, 1.26, 1.85), Color(0.93, 0.76, 0.6)]
const RIPOSO_SCHIUMA := Vector3(0.115, 0.074, 0.145)  ## appoggiata all'orlo, davanti a destra: ciò che cuoce resta in vista
const GIRO_SCHIUMA := 68.0  ## il manico esce di lato, verso la mano destra (gradi)
const GIRO_CORICATO := 100.0  ## telefono coricato: il manico gira appena indietro, così il pugno resta nello schermo
const ALTO_CORICATO := 0.22  ## e la camera si scosta: stretta in altezza stava addosso, restava sospesa la sola manica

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
var _lato := 1  ## la mano che cala
var _tinte: Array = COLORI
var _olio := ShaderMaterial.new()
var _gocce := Color("ffcf52")  ## di che colore sono gli schizzi (lessa.gd li vuole d'acqua)
var _schiuma := PackedVector4Array()
var _in_mano: MeshInstance3D  ## il prossimo pezzo, fra le dita


func _coricato() -> bool:
	if not is_inside_tree():
		return false
	var s := get_viewport().get_visible_rect().size
	return s.y < 500.0 and s.x > s.y * 1.5


func prepara() -> void:
	istruzione = "Tocca l'olio: cala i pezzi"
	raggio = 0.22
	alto = ALTO_CORICATO if _coricato() else 0.17
	piano = 0.055
	elevazione = 58.0
	Forme.ombra(self, 0.46, 0.46, Vector3(0, -0.012, 0), 0.6)
	var ferro := Forme.materiale(Color("3b342f"), 0.35, 0.75)
	Forme.pezzo(self, Forme.tornio([Vector2(0.001, -0.008), Vector2(R * 0.9, -0.006), Vector2(R * 1.1, 0.06), Vector2(R * 1.14, 0.07), Vector2(R * 1.06, 0.068), Vector2(R * 0.92, 0.012), Vector2(0.001, 0.01)], 44), ferro)
	# il filo dell'orlo consumato dall'uso: senza, il bordo nero pareva un anello disegnato
	var orlo := TorusMesh.new()
	orlo.inner_radius = R * 1.075
	orlo.outer_radius = R * 1.15
	orlo.rings = 48
	orlo.ring_segments = 8
	var lucido := Forme.materiale(Color("9a8b7e"), 0.4, 0.35)
	lucido.emission_enabled = true
	lucido.emission = Color("2c170c")  # il riflesso della brace: nel browser il ferro pieno restava nero
	Forme.pezzo(self, orlo, lucido, Vector3(0, 0.069, 0))
	# il manico a sinistra: la destra ha da fare con la schiumarola
	Forme.pezzo(self, Forme.lastra(0.14, 0.032, 0.018, 0.012), Forme.legno(false), Vector3(-R * 1.55, 0.062, 0))
	_olio.shader = load("res://cucina/olio.gdshader")
	_olio.set_shader_parameter(&"raggio", R)
	_olio.set_shader_parameter(&"mosso", 0.0 if calmo else 1.0)
	_schiuma.resize(12)
	Forme.pezzo(self, Forme.tornio([Vector2(R * 1.0, 0.038), Vector2(R * 0.5, 0.039), Vector2(0.001, 0.039)], 40), _olio).name = "Pelo"
	# che cosa si frigge lo dicono le parole del passo
	quale = cibo([&"patata", &"tria", &"pittula", &"melanzana", &"zucchina", &"peperone", &"carne", &"cipolla", &"aglio", &"carciofo",
		&"pesce", &"triglia", &"baccala", &"gambero", &"seppia", &"polpo"], &"pittula")
	if ha_parola(["panzerott", "calzon", "raviol"]):
		quale = &"pittula"
		_forma = Vector3(1.45, 0.55, 0.8)
	elif ha_parola(["melanzan", "zucchin", "fett"]) and quale != &"patata":
		_forma = Vector3(1.25, 0.35, 1.1)
		quale = &"pittula"
	elif quale == &"tria":
		_forma = Vector3(1.65, 1.8, 1.65)  # i riccioli si devono vedere nell'olio
		_tinte = COLORI_TRIA
		PEZZI = 10
	elif quale == &"patata":
		_forma = Vector3.ONE * 1.15
		PEZZI = 9
	elif quale in [&"cipolla", &"aglio"]:  # il soffritto: tanti pezzetti
		PEZZI = 18
	elif quale in Cibo.PESCI:
		_forma = Vector3.ONE * 1.2
		PEZZI = 5
	_quanti()
	var tutti := Cibo.mucchio(self, &"tria_fritta" if quale == &"tria" else quale, PEZZI)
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
	# il manico lungo di una schiumarola vera: la mano resta fuori dal tegame, sopra ciò che cuoce passa solo il ferro
	var manico := Forme.pezzo(_schiumarola, Forme.lastra(0.012, 0.21, 0.006, 0.005, 0.0015), acciaio, Vector3(0, 0.054, 0.135))
	manico.rotation.x = deg_to_rad(-27.0)
	# l'impugnatura di legno in fondo al ferro: c'è qualcosa da stringere
	var impugnatura := Forme.pezzo(_schiumarola, Forme.lastra(0.02, 0.078, 0.018, 0.009, 0.006), Forme.legno(false), Vector3(0, 0.083, 0.192))
	impugnatura.rotation.x = deg_to_rad(-27.0)
	_schiumarola.position = RIPOSO_SCHIUMA
	_schiumarola.rotation.y = deg_to_rad(GIRO_CORICATO if _coricato() else GIRO_SCHIUMA)
	_in_mano = Forme.pezzo(self, _mm.mesh, Cibo.materiale(0.6))
	_in_mano.visible = false
	_bolle = Forme.nuvola(self, 24, 0.45, 0.006, Color(1.0, 0.9, 0.55, 0.8), Vector3.ZERO, 0.02, 60.0)
	_bolle.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
	_fumo = Forme.nuvola(self, 10, 1.6, 0.07, Color(1, 0.96, 0.88, 0.13), Vector3(0, 0.02, 0), 0.07, 18.0, true)
	_fumo.emission_sphere_radius = R * 0.55
	_fumo.position = Vector3(0, 0.09, -0.03)
	_mani_al_lavoro(1.0)


## La mano dalla parte del dito cala i pezzi uno alla volta; quando son tutti dentro la destra prende la schiumarola
func _mani_al_lavoro(delta: float) -> void:
	_in_mano.visible = _posti.size() < PEZZI
	if _in_mano.visible:
		_lato = dalla_parte(dito.x, _lato) if premuto else 1
		# fra un pezzo e l'altro la mano aspetta fuori dal tegame
		var su := Vector3(dito.x + 0.012 * _lato, 0.115, dito.z) if premuto else Vector3(0.23, 0.12, 0.08)
		porta_mano(_lato, &"pizzico", &"pizzico", su, ManiNonna.base_mano(_lato, DI_LATO, 14.0, -12.0), delta, 18.0)
		scosta(-_lato, delta)
		var m: MeshInstance3D = _mani.get(_lato)
		if m:
			_in_mano.transform = Transform3D(Basis(Vector3.UP, _posti.size() * 2.4).scaled(_forma), m.transform * ManiNonna.punto(m, &"pizzico") - Vector3(0, 0.012, 0))
			(_in_mano.material_override as StandardMaterial3D).albedo_color = _tinte[0]
		return
	scosta(-1, delta)
	var b := _schiumarola.basis
	impugna(1, _schiumarola.position + b * Vector3(0, 0.084, 0.193), b * -Vector3(0, 0.454, 0.891), Vector3(-1.0, -0.35, -0.15), delta, 22.0)


## Il cucchiaio (cucchiaio.gd) ne vuole un numero suo
func _quanti() -> void:
	pass


func _cala(p: Vector3) -> void:
	var q := Vector3(p.x, 0.045, p.z)
	if _posti.size() >= PEZZI or Vector2(q.x, q.z).length() > R * 0.85:
		return
	for altro in _posti:
		if altro.distance_to(q) < _spazio():
			return
	var i := _posti.size()
	_posti.append(q)
	_mm.visible_instance_count = i + 1
	_salto[i] = 0.25
	_mm.set_instance_color(i, _tinte[0])
	_metti(i)
	_punti_bolle()
	sbuffo(&"gocce", q, _gocce)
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
	# mezzi immersi nell'olio
	_mm.set_instance_transform(i, Transform3D(base, _posti[i] + Vector3(0, sin(u * PI) * 0.045 - 0.006, 0)))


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
		_mm.set_instance_color(sotto, _tinte[_giri[sotto]])
		momento(&"posa", p, 200)
		vibra(12)
		sbuffo(&"gocce", _posti[sotto], _gocce)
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


## La mano che fa vedere dice quello che dice la scritta: finché si cala, «tocca qui» nel primo posto libero (un giro
## in tondo pareva «mescola»); poi la passata sul primo pezzo da girare
func accenno(t: float) -> Vector3:
	if _posti.size() < PEZZI:
		return _posto_libero()
	for i in PEZZI:
		if _giri[i] < 2:
			return Vector3(_posti[i].x + lerpf(-0.055, 0.055, clampf(t / 1.5, 0.0, 1.0)), piano, _posti[i].z)
	return Vector3(0, piano, 0)


## Dove sta il prossimo pezzo senza toccare gli altri, dal mezzo del tegame in fuori
func _posto_libero() -> Vector3:
	for k in 40:
		var q := Vector3(cos(k * 2.39996 + 1.2), 0, sin(k * 2.39996 + 1.2)) * R * 0.78 * sqrt((k + 0.5) / 40.0)
		if _posti.all(func(a: Vector3) -> bool: return Vector2(a.x - q.x, a.z - q.z).length() >= _spazio()):
			return Vector3(q.x, piano, q.z)
	return Vector3(0, piano, 0)


## Quanto stanno distanti due pezzi nell'olio: meno se sono tanti
func _spazio() -> float:
	return 0.062 if PEZZI <= 7 else 0.048


func _process(delta: float) -> void:
	# l'olio frigge di continuo, più forte con più pezzi dentro
	continuo(&"friggere", 0.0 if _posti.is_empty() else 0.4 + 0.6 * _posti.size() / PEZZI)
	for i in _posti.size():
		if _salto[i] > 0.0:
			_salto[i] = maxf(0.0, _salto[i] - delta)
			_metti(i)
	_muovi_attrezzo(delta)
	_mani_al_lavoro(delta)
	_passo_schiuma(delta)


## Dove va la schiumarola (il cucchiaio ha il suo): si muove prima la cosa e poi la mano, sennò restano scollate
func _muovi_attrezzo(delta: float) -> void:
	var meta := Vector3(dito.x, 0.058, dito.z) if premuto and _posti.size() >= PEZZI else RIPOSO_SCHIUMA
	_schiumarola.position = _schiumarola.position.lerp(meta, 1.0 - exp(-delta * 16.0))


## La schiuma segue i pezzi: furiosa appena cadono, poi si calma; riparte quando si girano
func _passo_schiuma(delta: float) -> void:
	for i in _posti.size():
		var voluta := 1.0 if _salto[i] > 0.0 else (0.62 if _giri[i] < 2 else 0.45)
		var f := maxf(voluta, _schiuma[i].z - delta * 0.25) if _schiuma[i].z > 0.0 else 1.35
		_schiuma[i] = Vector4(_posti[i].x, _posti[i].z, f, 0.0)
	_olio.set_shader_parameter(&"pezzi", _schiuma)
	_olio.set_shader_parameter(&"quanti", _posti.size())


func _exit_tree() -> void:
	continuo(&"friggere", 0.0)
