extends GestoMani
## Impiattare: si porta il mestolo (o la paletta, per i pezzi asciutti: pasticciotti, pittule, frise…) sopra il
## piatto e nasce il piatto di quella ricetta; poi, se ci va, il filo d'olio (o la grattata, il prezzemolo, lo
## zucchero) disegnato in tondo.

const Portata := preload("res://cucina/portata.gd")
## il manico esce in basso a sinistra, verso la mano
const GIRO_MESTOLO := -0.3

var sopra_cosa := "olio"
var _paletta := false  ## pezzi asciutti: si posano uno a uno con la paletta, non col mestolo
var _posti: Array = []  ## con la paletta, ogni pezzo nell'ordine in cui si posa: [MultiMesh, indice, posto]
var _via := 0.0  ## il mestolo, finita la porzione, se ne va
var _mestolo := Node3D.new()
var _porzione := Node3D.new()
var _fondo: MeshInstance3D
var _pezzi: Array[MultiMeshInstance3D] = []
var _nel_mestolo: Node3D
var _goccia: MeshInstance3D
var _olio: MultiMeshInstance3D
var _fase := 0  ## 0 mestolata, 1 sopra
var _sopra := 0.0
var _gocce := 0
var _ultimo := Vector3.INF
var _riga: Array = []  ## la riga del piatto (vedi portata.gd)


func prepara() -> void:
	istruzione = "Mestolo sul piatto: tieni premuto"
	sola_andata = true
	raggio = 0.2
	alto = 0.17
	piano = 0.04
	elevazione = 55.0
	var p := Portata.riga_di(ricetta_nome, testo_passo(), ingredienti)
	_riga = p
	_paletta = str(p[1]) == "" and p[4] == &"piatto"
	if _paletta:
		istruzione = "Paletta sul piatto: tieni premuto"
	sopra_cosa = p[3]
	# l'olio nominato per friggere non è un filo a crudo
	if sopra_cosa == "" and ha_parola(["olio"]) and not (p[0] in ["pittul", "pasticciott"]) \
			and not Cibo.dice(testo_passo(), "(fritt\\w* [^.]*olio|olio bollente|olio caldo)"):
		sopra_cosa = "olio"
	Forme.ombra(self, 0.42, 0.42, Vector3(0, -0.008, 0), 0.55)
	Portata.stoviglia(self, p[4])
	add_child(_porzione)
	var fatta := Portata.porzione(_porzione, p)
	_fondo = fatta.fondo
	_pezzi = fatta.pezzi
	var m: StandardMaterial3D = fatta.materiale
	_porzione.visible = false
	add_child(_mestolo)
	if _paletta:
		_fai_paletta()
	else:
		_fai_mestolo(m)
	_mestolo.position = Vector3(-0.12, 0.12, 0.08)
	_mestolo.rotation.y = GIRO_MESTOLO
	if sopra_cosa != "":
		_prepara_sopra()


## Il mestolo di legno con dentro quello che si serve
func _fai_mestolo(m: StandardMaterial3D) -> void:
	var coppa := [Vector2(0.001, -0.028), Vector2(0.026, -0.022), Vector2(0.042, 0.004), Vector2(0.038, 0.006), Vector2(0.024, -0.012), Vector2(0.001, -0.016)]
	var legno := Forme.legno().duplicate() as StandardMaterial3D
	legno.cull_mode = BaseMaterial3D.CULL_DISABLED
	Forme.pezzo(_mestolo, Forme.tornio(coppa, 28), legno)
	if m:
		_nel_mestolo = Forme.pezzo(_mestolo, Forme.tornio(Forme.sagoma_palla(0.032, 0.014, 8), 20), m, Vector3(0, -0.005, 0))
	else:
		var primo: StringName = Portata.COTTI.get(_riga[2][0][0], _riga[2][0][0])
		var uno := Forme.pezzo(_mestolo, Cibo.maglia(primo), Cibo.veste(primo))
		uno.scale = Vector3.ONE * 0.85
		_nel_mestolo = uno
	var manico := Forme.pezzo(_mestolo, Forme.lastra(0.018, 0.19, 0.015, 0.008, 0.005), legno, Vector3(0, 0.04, 0.12))
	manico.rotation.x = deg_to_rad(-24.0)


## La paletta di legno col pezzo sopra: pasticciotti, pittule e frise si posano, non si versano
func _fai_paletta() -> void:
	var legno := Forme.legno()
	Forme.pezzo(_mestolo, Forme.lastra(0.092, 0.105, 0.006, 0.024, 0.0015), legno, Vector3(0, -0.006, 0.0))
	var manico := Forme.pezzo(_mestolo, Forme.lastra(0.022, 0.15, 0.016, 0.01, 0.005), legno, Vector3(0, 0.012, 0.118))
	manico.rotation.x = deg_to_rad(-13.0)
	var primo: StringName = Portata.COTTI.get(_riga[2][0][0], _riga[2][0][0])
	var uno := Forme.pezzo(_mestolo, Cibo.maglia(primo), Cibo.veste(primo), Vector3(0, -0.003, -0.004))
	var sta: float = {&"frisa": 0.55, &"bistecca": 0.75}.get(primo, 0.5 if _riga[0] == "purc?edd" else 1.15)
	uno.scale = Vector3.ONE * sta
	uno.rotation.y = 0.5
	_nel_mestolo = uno
	# i pezzi del piatto, per farli scendere uno alla volta al loro posto
	for n in _pezzi:
		for i in n.multimesh.instance_count:
			_posti.append([n.multimesh, i, n.multimesh.get_instance_transform(i)])


## Dal piatto caldo sale il vapore (la frisa e i carciofi canditi si mangiano freddi)
func _fuma() -> void:
	if calmo or _riga[0] in ["fris", "carciof", "purc?edd", "composta", "latte br", "vitello tonnato"]:
		return
	var vapore := Forme.nuvola(self, 9, 2.2, 0.07, Color(1, 0.97, 0.92, 0.15), Vector3(0, 0.015, 0), 0.05, 16.0, true)
	vapore.emission_sphere_radius = 0.055
	vapore.position = Vector3(0, 0.07, -0.02)
	vapore.emitting = true


func _prepara_sopra() -> void:
	var d: Array = Portata.SOPRA[sopra_cosa]
	var mat := Forme.materiale(d[1], 0.06 if sopra_cosa == "olio" else 0.6, 0.25 if sopra_cosa == "olio" else 0.0)
	var goccia := SphereMesh.new()
	goccia.radius = 0.5
	goccia.height = 1.0
	goccia.radial_segments = 6
	goccia.rings = 2
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = goccia
	mm.use_colors = sopra_cosa == "confettini"
	mm.instance_count = 270
	if mm.use_colors:
		Portata.variopinti(mm, mat)
	mm.visible_instance_count = 0
	_olio = MultiMeshInstance3D.new()
	_olio.multimesh = mm
	_olio.material_override = mat
	_olio.custom_aabb = AABB(Vector3(-0.2, 0, -0.2), Vector3(0.4, 0.15, 0.4))
	add_child(_olio)
	var c := CylinderMesh.new()
	c.top_radius = 0.004
	c.bottom_radius = 0.0025
	c.height = 0.1
	c.radial_segments = 8
	_goccia = Forme.pezzo(self, c if sopra_cosa == "olio" else null, mat)
	_goccia.visible = false
	if sopra_cosa == "olio":
		# l'oliera di rame col beccuccio lungo, sopra il filo
		var rame := Forme.materiale(Color("c8773c"), 0.3, 0.75)
		var oliera := Node3D.new()
		oliera.position = Vector3(0.062, 0.072, 0)
		oliera.rotation.z = 0.42
		_goccia.add_child(oliera)
		Forme.pezzo(oliera, Forme.tornio([Vector2(0.001, -0.032), Vector2(0.03, -0.03), Vector2(0.031, 0.012), Vector2(0.014, 0.027), Vector2(0.012, 0.038), Vector2(0.001, 0.042)], 24), rame)
		var becco := CylinderMesh.new()
		becco.top_radius = 0.0035
		becco.bottom_radius = 0.008
		becco.height = 0.07
		becco.radial_segments = 8
		Forme.pezzo(oliera, becco, rame, Vector3(-0.047, 0.012, 0)).rotation.z = deg_to_rad(68.0)
		var manico := TorusMesh.new()
		manico.inner_radius = 0.018
		manico.outer_radius = 0.025
		manico.rings = 20
		manico.ring_segments = 6
		Forme.pezzo(oliera, manico, rame, Vector3(0.033, 0.0, 0)).rotation.x = PI / 2.0
	elif sopra_cosa == "formaggio":
		# lo spicchio di ricotta dura che si grattugia
		var spicchio := Forme.pezzo(_goccia, Forme.lastra(0.06, 0.036, 0.026, 0.012, 0.004), Forme.materiale(Color("f4ead0"), 0.7), Vector3(0.016, 0.045, 0))
		spicchio.rotation = Vector3(0, 0.5, 0.45)
	elif sopra_cosa == "prezzemolo":
		for k in 7:
			var foglia := Forme.pezzo(_goccia, Cibo.maglia(&"basilico"), Cibo.materiale(0.6), Vector3(0.012 + 0.009 * cos(k * 0.9), 0.045 + 0.003 * k, 0.009 * sin(k * 0.9)))
			foglia.rotation = Vector3(0.5, k * 0.9, 0.3)
			foglia.scale = Vector3.ONE * 0.6
	else:
		# la ciotolina da cui si prende il pizzico
		var ciotola := Forme.pezzo(_goccia, Forme.tornio([Vector2(0.001, -0.012), Vector2(0.02, -0.01), Vector2(0.033, 0.01), Vector2(0.029, 0.011), Vector2(0.018, -0.004), Vector2(0.001, -0.005)], 24), Forme.smalto(), Vector3(0.022, 0.045, 0))
		ciotola.rotation.z = deg_to_rad(40.0)


## La sinistra porta il mestolo (o la paletta) per il manico; la destra l'oliera, o il pizzico di quello che va sopra
func _mani_al_lavoro(delta: float) -> void:
	if _mestolo.visible:
		var b := _mestolo.basis
		var presa := Vector3(0, 0.03, 0.17) if _paletta else Vector3(0, 0.06, 0.165)
		impugna(-1, _mestolo.position + b * presa, b * -Vector3(0, 0.3 if _paletta else 0.41, 0.93), Vector3(1.0, -0.35, -0.15), delta, 24.0)
	elif _mani.has(-1):
		(_mani[-1] as Node3D).visible = false
	var serve := _goccia != null and _goccia.visible
	if serve:
		if sopra_cosa == "olio":
			impugna(1, _goccia.position + Vector3(0.112, 0.094, 0), Vector3(-0.41, 0.91, 0), Vector3(-1, 0, -0.25), delta, 26.0)
		else:
			var dove := _goccia.position + (Vector3(0.03, 0.06, 0.0) if sopra_cosa == "formaggio" else Vector3(0.0, 0.035, 0.0))
			porta_mano(1, &"pizzico", &"pizzico", dove, ManiNonna.base_mano(1, 72.0, 18.0, -12.0), delta, 26.0)
	if _mani.has(1):
		(_mani[1] as Node3D).visible = serve


func muovi(p: Vector3) -> void:
	super(p)
	var lontano := Vector2(p.x, p.z).length()
	if _fase != 1 or _olio == null or not premuto or lontano > 0.12:
		return
	var q := Vector3(p.x, Portata.su(_riga, lontano) + (0.006 if _pezzi.is_empty() else 0.022), p.z)
	if _ultimo == Vector3.INF:
		_ultimo = q
	var mm := _olio.multimesh
	var misura: Vector3 = Portata.SOPRA[sopra_cosa][2]
	var fitto := 0.0058 if sopra_cosa == "olio" else 0.009
	while _ultimo.distance_to(q) > fitto and _gocce < mm.instance_count:
		_ultimo = _ultimo.move_toward(q, fitto)
		var sparso := Vector3(sin(_gocce * 1.3), 0.0, cos(_gocce * 0.9)) * 0.0022 if sopra_cosa == "olio" else Vector3(sin(_gocce * 7.0), sin(_gocce * 3.0) * 0.2, cos(_gocce * 5.0)) * 0.012
		var base := Basis(Vector3.UP, _gocce * 2.3).scaled_local(misura)
		mm.set_instance_transform(_gocce, Transform3D(base, _ultimo + sparso))
		_gocce += 1
		mm.visible_instance_count = _gocce
		avanza(0.5 * fitto / 1.5)


func rilascia() -> void:
	super()
	_ultimo = Vector3.INF


## La prima volta: dal mestolo al centro del piatto
func accenno(t: float) -> Vector3:
	if _fase == 0:
		return Vector3(-0.11, piano, 0.14).lerp(Vector3(0, piano, 0), minf(1.0, t / 0.9))
	return guida(t)


func guida(t: float) -> Vector3:
	if _fase == 0:
		return Vector3(0, piano, 0)
	return Vector3(cos(t * 3.0) * 0.06, piano, sin(t * 3.0) * 0.06)


## La porzione cresce man mano che il mestolo si vuota: prima il fondo, poi i pezzi uno a uno
func _cresci(k: float) -> void:
	_porzione.visible = true
	if _fondo:
		var largo := 0.56 if _fondo.position.y > 0.0 else 1.0
		_fondo.scale = Vector3(largo * (0.3 + 0.7 * k), k * (0.85 if largo < 1.0 else 1.0), largo * (0.3 + 0.7 * k))
	if not _paletta:
		for n in _pezzi:
			n.multimesh.visible_instance_count = ceili(k * n.multimesh.instance_count)
		return
	for n in _pezzi:
		n.multimesh.visible_instance_count = 0
	for g in _posti.size():
		var q := clampf(k * _posti.size() - g, 0.0, 1.0)
		if q <= 0.0:
			break
		var mm: MultiMesh = _posti[g][0]
		var posto: Transform3D = _posti[g][2]
		# scende dalla paletta e si assesta
		mm.set_instance_transform(_posti[g][1], posto.translated(Vector3(0, 0.05 * (1.0 - q) * (1.0 - q), 0)))
		mm.visible_instance_count = maxi(mm.visible_instance_count, int(_posti[g][1]) + 1)


func _process(delta: float) -> void:
	if _goccia:
		_goccia.visible = _fase == 1 and premuto
		continuo(&"versa", 0.35 if _goccia.visible and sopra_cosa == "olio" else 0.0)
		_goccia.position = Vector3(dito.x, 0.11, dito.z)
	var meta := Vector3(-0.128, 0.05, 0.125)  # di fianco al piatto: più avanti, col telefono sdraiato usciva dallo schermo
	if _fase == 0:
		if premuto:
			meta = Vector3(dito.x, 0.12, dito.z)
			var sopra := Vector2(_mestolo.position.x, _mestolo.position.z).length() < 0.06
			_sopra = _sopra + delta if sopra else 0.0
			if _paletta:  # la paletta si inclina appena: il pezzo scivola, non si rovescia
				_mestolo.rotation.x = -clampf(_sopra * 1.4, 0.0, 0.34)
			else:
				_mestolo.rotation.z = clampf(_sopra * 2.6, 0.0, 1.9)
			if _sopra > 0.25:
				var k := clampf((_sopra - 0.25) / 0.9, 0.0, 1.0)
				_cresci(k)
				_nel_mestolo.visible = k < (0.7 if _paletta else 0.6)
				fatto = maxf(fatto, k * (0.5 if sopra_cosa != "" else 1.0))
				suono(&"piatto", 2000)
				if k >= 1.0:
					_fase = 1
					sola_andata = false
					pezzo_fatto(Vector3(0, 0.03, 0))
					_fuma()
					if sopra_cosa != "":
						istruzione = Portata.SOPRA[sopra_cosa][0]
					vibra(20)
	else:
		# finito di servire, il mestolo esce di scena: fermo in aria sembrava una palla sospesa
		_via = 1.0 if calmo else minf(1.0, _via + delta * 2.2)
		meta = Vector3(-0.34, 0.1, 0.34)
		_mestolo.rotation = _mestolo.rotation.lerp(Vector3(0, GIRO_MESTOLO, 0), 1.0 - exp(-delta * 6.0))
		_mestolo.visible = _via < 1.0
	_mestolo.position = _mestolo.position.lerp(meta, 1.0 - exp(-delta * 9.0))
	_mani_al_lavoro(delta)


func _exit_tree() -> void:
	continuo(&"versa", 0.0)
