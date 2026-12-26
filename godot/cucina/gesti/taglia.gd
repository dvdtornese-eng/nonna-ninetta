extends GestoMani
## Tagliare: il coltello segue il dito; a ogni passata sull'ortaggio si stacca una fetta che cade di lato.
## Che cosa si taglia lo dicono le parole del passo (taglio_scelta.gd); com'è fatto, taglio_forme.gd.

const Scelta := preload("res://cucina/taglio_scelta.gd")
const Cose := preload("res://cucina/taglio_forme.gd")
const FETTE := Cose.FETTE

var quale: StringName = &"ortaggio"
var _forma := 0
var _fette: Array[MeshInstance3D] = []
var _coltello := Node3D.new()
var _lunetta := false  ## il passo vuole la mezzaluna: due pomoli, una mano per parte
var _succo: CPUParticles3D
var _ombra: MeshInstance3D
var _lato := 0.0  ## da che parte del filo stava il dito
var _colpo := 0.0
var _lungo := 0.18
var _alto := 0.09  ## quanto è alto sul tagliere
var _fondo := 0.045  ## mezza misura da davanti a dietro
var _tagliate := 0
var _insieme: MeshInstance3D  ## i pezzi fermi, uniti in un disegno solo
var _ferme: Array[MeshInstance3D] = []


static func scegli(testo: String) -> StringName:
	return Scelta.scegli(testo)


## «tagliale per il lungo»: di che cosa lo dice la ricetta
static func di_che_cosa(testo: String, nome: String, ingredienti_ricetta: String) -> StringName:
	return Scelta.di_che_cosa(testo, nome, ingredienti_ricetta)


## Le fette in anticipo (vedi scalda.gd)
static func scalda(nome: StringName) -> bool:
	return Cose.scalda(nome)


func prepara() -> void:
	istruzione = "Taglia: coltello avanti e indietro"
	alto = 0.135
	elevazione = 55.0
	piano = 0.04
	quale = di_che_cosa(testo_passo(), ricetta_nome, ingredienti)
	_forma = Cose.forma(quale)
	_lungo = Cose.lungo(quale)
	_alto = Cose.alto(quale)
	_fondo = Cose.fondo(quale)
	if _forma == Cose.MUCCHIO:
		istruzione = ("Spezza" if quale == &"biscotti_secchi" else "Trita") + ": coltello avanti e indietro"
		_lunetta = Cibo.dice(testo_passo(), "(lunetta|mezzaluna)")
		if _lunetta:
			istruzione = "Trita con la lunetta: avanti e indietro"
	elif _forma == Cose.RICCI:
		istruzione = "Apri i ricci: coltello avanti e indietro"
	# la vista sta su quello che succede: la cosa intera e le fette che si coricano alla sua destra (fino a x = 0,19)
	var da := -_lungo / 2.0 - 0.02
	centro = Vector3((da + 0.2) / 2.0, 0.035, 0.0)
	raggio = (0.2 - da) / 2.0 + 0.032
	var largo_tagliere := maxf(0.3, _fondo * 2.0 + 0.09)
	Forme.pezzo(self, Forme.lastra(0.48, largo_tagliere, 0.035, 0.035, 0.008), Forme.legno(), Vector3(0.02, -0.0175, 0))
	Forme.ombra(self, 0.58, largo_tagliere + 0.1, Vector3(0.02, -0.034, 0))
	_ombra = Forme.ombra(self, _lungo * 1.3, _fondo * 2.6, Vector3(-0.01, 0.001, 0), 0.5)
	var mat := Forme.materiale(Color.WHITE, 0.42)
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if quale in [&"torta", &"biscotto", &"cialda", &"pasta_cruda"]:  # da forno e impasti: opachi e con la grana
		mat = Cibo.granoso()
	var passo_x := _lungo / FETTE
	if _forma == Cose.RICCI:  # tre ricci: si aprono uno alla volta, da destra
		for k in 3:
			_fette.append(Forme.pezzo(self, Cose.riccio(false), mat, Vector3((k - 1) * 0.078, 0, 0.012 if k == 1 else -0.012)))
	else:
		for i in FETTE:
			_fette.append(Forme.pezzo(self, Cose.fetta(quale, i), mat, Vector3(-_lungo / 2.0 + passo_x * (i + 0.5), 0, 0)))
	_ferme = _fette.duplicate()
	_unisci()
	_fai_coltello()
	if quale == &"verza":  # due foglie esterne aperte sul tagliere: senza, il cespo pareva un frutto
		for k in 2:
			var lato := 1.0 if k == 0 else -1.0
			var f := Forme.pezzo(self, Cibo.foglia(0.11, 0.085, Color("3f6e30"), Color("d8e8b0"), 0.16, 3 + k), Cibo.materiale(0.6),
				Vector3(-0.03, 0.004, 0.072 * lato))
			f.rotation.y = (0.35 if k == 0 else PI + 0.45)
	if quale == &"aglio":  # due spicchi già staccati dietro la testa: così si capisce che cos'è
		for k in 2:
			var spicchio := Forme.pezzo(self, Cibo.maglia(&"aglio"), Cibo.materiale(0.5), Vector3(-0.022 + k * 0.042, 0.01, 0.058 + k * 0.008))
			spicchio.rotation.y = 0.6 + k * 1.9
			spicchio.scale = Vector3.ONE * 1.7
	if quale in [&"pomodoro", &"peperone", &"peperone_giallo", &"melanzana", &"zucchina"]:
		_fai_picciolo()
	# pochi schizzi piccoli della polpa: le briciole del mondo, così da vicino, sembravano coriandoli
	_succo = Forme.nuvola(self, 14, 0.42, 0.0065, Color(str(Cose.COSE[quale][4])), Vector3(0, -1.5, 0), 0.36, 70.0)
	_succo.one_shot = true
	_succo.explosiveness = 1.0


func _fai_coltello() -> void:
	add_child(_coltello)
	if _lunetta:
		_fai_lunetta()
		return
	var lama := Forme.pezzo(_coltello, Forme.lastra(0.19, 0.05, 0.0035, 0.018, 0.0012), Forme.acciaio(), Vector3(0, 0.025, -0.015))
	lama.rotation = Vector3(deg_to_rad(90.0), deg_to_rad(90.0), 0)
	Forme.pezzo(_coltello, Forme.lastra(0.026, 0.11, 0.022, 0.011), Forme.legno(false), Vector3(0, 0.035, 0.13))
	_coltello.position = Vector3(_lungo / 2.0, _alto * 1.1, 0.03)
	# un filo inclinato, così si vede il piatto della lama
	_coltello.rotation.z = -0.5


## La mezzaluna: una lama curva con un pomolo di legno a ciascun capo
func _fai_lunetta() -> void:
	const MEZZA := 0.085
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var filo := func(k: float) -> Vector3: return Vector3(0, 0.004 + 0.056 * k * k, -0.015 + k * MEZZA)
	var dorso := func(k: float) -> Vector3: return Vector3(0, 0.046 + 0.022 * k * k, -0.015 + k * MEZZA)
	for i in 16:
		var a := -1.0 + i / 8.0
		var b := a + 0.125
		var q: Array[Vector3] = [filo.call(a), filo.call(b), dorso.call(b), dorso.call(a)]
		for giro: Array in [[0, 1, 2, 0, 2, 3], [0, 2, 1, 0, 3, 2]]:  # le due facce
			for v: int in giro:
				st.set_normal(Vector3.RIGHT if giro[1] == 1 else Vector3.LEFT)
				st.add_vertex(q[v])
	Forme.pezzo(_coltello, st.commit(), Forme.acciaio())
	var pomolo := Forme.tornio([Vector2(0.001, -0.026), Vector2(0.01, -0.024), Vector2(0.012, 0.0), Vector2(0.015, 0.02), Vector2(0.001, 0.028)], 16)
	for capo: float in [-1.0, 1.0]:
		Forme.pezzo(_coltello, pomolo, Forme.legno(false), Vector3(0, 0.085, -0.015 + capo * MEZZA))
	_coltello.position = Vector3(_lungo / 2.0, _alto * 1.1, 0.03)
	_coltello.rotation.z = -1.05  # coricata quasi di piatto: da sopra si vede la mezzaluna, non il dorso


## Il picciolo con le sue foglioline, in punta: è quello che fa di una palla rossa un pomodoro
func _fai_picciolo() -> void:
	var ciuffo := Node3D.new()
	ciuffo.position = Vector3(-_lungo / 2.0 + _lungo * 0.09, _alto * 0.81, 0)
	ciuffo.rotation.z = deg_to_rad(48.0)
	add_child(ciuffo)
	var verde := Forme.materiale(Color("3f6a20"), 0.7)
	verde.cull_mode = BaseMaterial3D.CULL_DISABLED
	var foglia := Cibo.foglia(0.034, 0.011, Color("2f5416"), Color("5b8a2e"), 0.2, 0)
	for k in 5:
		var f := Forme.pezzo(ciuffo, foglia, Cibo.materiale(0.7))
		f.rotation.y = TAU * k / 5.0 + 0.4
		f.position = Vector3(cos(f.rotation.y), 0.0, -sin(f.rotation.y)) * 0.013
	var gambo := CylinderMesh.new()
	gambo.top_radius = 0.0028
	gambo.bottom_radius = 0.0042
	gambo.height = 0.017
	gambo.radial_segments = 8
	Forme.pezzo(ciuffo, gambo, verde, Vector3(0, 0.008, 0)).rotation.z = 0.25


## La sinistra tiene fermo l'ortaggio con le dita a uncino, la destra impugna il coltello
func _mani_al_lavoro(delta: float) -> void:
	# le dita tengono la coda, da dietro, col braccio che esce di lato: la cosa che si taglia resta in vista
	var x := maxf(_taglio_x() - 0.03, -_lungo / 2.0) if _forma == Cose.RICCI else lerpf(-_lungo / 2.0, _taglio_x(), 0.2)
	if fatto >= 1.0:
		scosta(-1, delta)
	elif not _lunetta:
		porta_mano(-1, &"artiglio", &"punta", Vector3(x, maxf(0.018, _alto * 0.86), -_fondo * 0.3), ManiNonna.base_mano(-1, 84.0, 14.0, 6.0), delta, 12.0)
	var b := _coltello.basis
	if _lunetta:
		impugna(1, _coltello.position + b * Vector3(0, 0.083, 0.07), b * Vector3.UP, Vector3(-0.8, -0.55, -0.4), delta, 30.0)
		impugna(-1, _coltello.position + b * Vector3(0, 0.083, -0.1), b * Vector3.UP, Vector3(0.8, -0.55, 0.4), delta, 30.0)
		return
	impugna(1, _coltello.position + b * Vector3(0, 0.035, 0.138), b * Vector3.FORWARD, Vector3(-0.8, -0.35, -0.5), delta, 30.0)


## La x del prossimo taglio (si comincia dalla coda, a destra)
func _taglio_x() -> float:
	if _forma == Cose.RICCI:
		return _fette[maxi(0, 2 - int(_tagliate / 6.0))].position.x
	return _lungo / 2.0 - _lungo / FETTE * (_tagliate + 1)


## Una fetta arrivata al suo posto torna nel disegno unico
func _posata(f: MeshInstance3D) -> void:
	_ferme.append(f)
	_unisci()


## Tutte le fette ferme (e la cosa ancora intera) diventano una maglia sola: diciotto disegni sarebbero troppi
func _unisci() -> void:
	if _insieme == null:
		_insieme = MeshInstance3D.new()
		_insieme.material_override = _fette[0].material_override
		_insieme.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_insieme)
	var st := SurfaceTool.new()
	for f in _ferme:
		f.visible = false
		st.append_from(f.mesh, 0, f.transform)
	_insieme.mesh = st.commit() if not _ferme.is_empty() else null


func premi(p: Vector3) -> void:
	super(p)
	_lato = signf(p.z)


func muovi(p: Vector3) -> void:
	super(p)
	if not premuto or absf(p.z) < 0.018:
		return
	var lato := signf(p.z)
	if _lato != 0.0 and lato != _lato:
		taglia()
	_lato = lato


func taglia() -> void:
	if _tagliate >= FETTE - 1:
		return
	var x := _taglio_x()
	_tagliate += 1
	_colpo = 1.0
	var passo_x := _lungo / FETTE
	if _forma == Cose.RICCI:
		if _tagliate % 6 == 5:  # sei colpi a riccio: al sesto giro si apre
			var k := 2 - int(_tagliate / 6.0)
			_fette[k].mesh = Cose.riccio(true)
			_unisci()
			pezzo_fatto(_fette[k].position + Vector3(0, _alto, 0))
	else:
		var i := FETTE - _tagliate
		if _forma == Cose.MUCCHIO:
			_trita(i)
			if _tagliate == FETTE - 1:
				_trita(0)  # l'ultima striscia non resta intera
		else:
			_corica(i)
	if not calmo and _forma != Cose.RICCI:
		_succo.position = Vector3(x + passo_x, _alto * 0.5, 0)
		_succo.restart()
	suono(&"coltello", 100)
	vibra(18)
	if _forma != Cose.RICCI:
		var resta := 1.0 - float(_tagliate) / FETTE
		_ombra.scale.x = resta
		_ombra.position.x = -_lungo / 2.0 * (1.0 - resta) - 0.01
	avanza(1.01 / (FETTE - 1))


## La fetta si corica in fila, ognuna appoggiata alla precedente, come sul tagliere di chi sa tagliare
func _corica(i: int) -> void:
	var passo_x := _lungo / FETTE
	var meta := Vector3(_lungo / 2.0 + 0.022 + (_tagliate - 1) * minf(passo_x, 0.12 / FETTE), passo_x / 2.0 + 0.0008, 0.0)
	meta.x = minf(meta.x, 0.19)
	_porta(_fette[i], meta, Vector3(0, 0, deg_to_rad(-72.0)))


## La striscia del mucchio diventa trito e il coltello lo spinge da parte, in un monticello
func _trita(i: int) -> void:
	var f := _fette[i]
	f.mesh = Cose.fetta(quale, i, true)
	var caso := Vector2(Cibo.caso(i, 31), Cibo.caso(i, 32)) * 0.5
	var meta := Vector3(_lungo / 2.0 + 0.055 + caso.x * 0.05, 0.0012 * (i % 4), caso.y * 0.04)
	_porta(f, meta, Vector3.ZERO)


## Porta un pezzo al suo posto con un saltello, poi torna nel disegno unico
func _porta(f: MeshInstance3D, meta: Vector3, giro: Vector3) -> void:
	_ferme.erase(f)
	f.visible = true
	_unisci()
	if calmo:
		f.position = meta
		f.rotation = giro
		_posata(f)
		return
	var t := create_tween().set_parallel()
	var da := f.position
	# salta un poco, si corica e rimbalza
	var salto := func(u: float) -> void: f.position = da.lerp(meta, u) + Vector3(0, sin(u * PI) * 0.045, 0)
	t.tween_method(salto, 0.0, 1.0, 0.34).set_trans(Tween.TRANS_SINE)
	t.tween_property(f, "rotation", giro, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.chain().tween_property(f, "position:y", meta.y + 0.008, 0.07)
	t.chain().tween_property(f, "position:y", meta.y, 0.07)
	t.chain().tween_callback(_posata.bind(f))


func guida(t: float) -> Vector3:
	return Vector3(_taglio_x(), piano, sin(t * 7.0) * 0.07)


func _process(delta: float) -> void:
	_colpo = maxf(0.0, _colpo - delta * 5.0)
	var su := _alto + 0.008
	var meta := Vector3(clampf(dito.x, _taglio_x() - 0.015, _taglio_x() + 0.015) if premuto else _taglio_x(), su, 0.03)
	if premuto:
		# il filo scende quando il dito ci passa sopra
		meta.y = lerpf(0.004, su, clampf(absf(dito.z) / 0.08, 0.0, 1.0))
		meta.z = 0.03 + dito.z * 0.35
	if _colpo > 0.4:
		meta.y = 0.002
	_coltello.position = _coltello.position.lerp(meta, 1.0 - exp(-delta * 22.0))
	_mani_al_lavoro(delta)
