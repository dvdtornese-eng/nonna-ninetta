extends GestoMani
## Tagliare: il coltello segue il dito; a ogni passata sull'ortaggio si stacca una fetta che cade di lato.
## L'ortaggio si sceglie dalle parole del passo (cipolla, pomodoro…): se non ce n'è una nota, è un ortaggio qualunque.

## nome: [parole, lunghezza, raggio, buccia, polpa, cuore, forma] — forma 0 tonda, 1 lunga, 2 foglie
const ORTAGGI := {
	&"cipolla": [["cipoll"], 0.14, 0.062, "b06a3a", "f2e9dc", "c9a8c8", 0],
	&"pomodoro": [["pomodor"], 0.13, 0.058, "b3261a", "e0553a", "f2a04a", 0],
	&"zucchina": [["zucchin"], 0.23, 0.034, "3f6b28", "e8e6b8", "cfd68f", 1],
	&"aglio": [["aglio", "spicchi"], 0.1, 0.038, "e9e0d2", "f7f1df", "e8dfb8", 0],
	&"cicoria": [["cicori", "rape", "verdur", "erbe", "bietol", "foglie"], 0.24, 0.042, "3e6b2a", "8fb155", "d8e2ae", 2],
	&"carota": [["carot"], 0.2, 0.026, "d8711f", "ee9436", "f4b660", 1],
	&"patata": [["patat"], 0.15, 0.05, "a9824f", "ecd998", "e6cf85", 0],
	&"peperone": [["peperoni", "peperone "], 0.16, 0.055, "b8281c", "d9552e", "f0d79a", 0],
	&"melanzana": [["melanzan"], 0.21, 0.048, "3b1c43", "ece3c0", "d6c795", 1],
	&"ortaggio": [[], 0.18, 0.045, "7c8f36", "e9e3b4", "d5cd90", 1],
}
const FETTE := 18
const SEME := Color("f6dc92")

static var _gia: Dictionary = {}  ## le fette già fatte, per ortaggio: rifarle costa un decimo di secondo

var quale: StringName = &"ortaggio"
var _fette: Array[MeshInstance3D] = []
var _coltello := Node3D.new()
var _succo: CPUParticles3D
var _ombra: MeshInstance3D
var _lato := 0.0  ## da che parte del filo stava il dito
var _colpo := 0.0
var _lungo := 0.18
var _r := 0.045
var _tagliate := 0
var _insieme: MeshInstance3D  ## i pezzi fermi, uniti in un disegno solo
var _ferme: Array[MeshInstance3D] = []


static func scegli(testo: String) -> StringName:
	var t := testo.to_lower()
	var primo: StringName = &"ortaggio"
	var dove := 100000
	for nome: StringName in ORTAGGI:
		for parola: String in ORTAGGI[nome][0]:
			var i := Cibo._trova(t, parola)  # dall'inizio di parola: «aglio» non è dentro «taglio»
			if i >= 0 and i < dove:
				dove = i
				primo = nome
	return primo


## «tagliale per il lungo»: di che cosa lo dice la ricetta
static func di_che_cosa(testo: String, nome: String, ingredienti_ricetta: String) -> StringName:
	var trovato := scegli(testo)
	for altro: String in [nome, ingredienti_ricetta]:
		if trovato == &"ortaggio":
			trovato = scegli(altro)
	return trovato


## La fetta `i` di quell'ortaggio (fatta una volta, poi tenuta)
static func fetta(nome: StringName, i: int) -> ArrayMesh:
	if not _gia.has(nome):
		var vuote: Array[ArrayMesh] = []
		vuote.resize(FETTE)
		_gia[nome] = vuote
	var fette: Array[ArrayMesh] = _gia[nome]
	if fette[i] == null:
		var d: Array = ORTAGGI[nome]
		var passo_x: float = d[1] / FETTE
		var x: float = -d[1] / 2.0 + passo_x * i
		fette[i] = _fetta(x, x + passo_x, d, nome)
	return fette[i]


## Una fetta alla volta, in anticipo (vedi scalda.gd): rende vero quando ci sono tutte
static func scalda(nome: StringName) -> bool:
	for i in FETTE:
		if not _gia.has(nome) or (_gia[nome] as Array)[i] == null:
			fetta(nome, i)
			return i == FETTE - 1
	return true


func prepara() -> void:
	istruzione = "Taglia: coltello avanti e indietro"
	alto = 0.135
	elevazione = 55.0
	piano = 0.04
	quale = di_che_cosa(testo_passo(), ricetta_nome, ingredienti)
	var d: Array = ORTAGGI[quale]
	_lungo = d[1]
	_r = d[2]
	# la vista sta su quello che succede: l'ortaggio e le fette che si coricano alla sua destra (fino a x = 0,19)
	var da := -_lungo / 2.0 - 0.02
	centro = Vector3((da + 0.2) / 2.0, 0.035, 0.0)
	raggio = (0.2 - da) / 2.0 + 0.032
	Forme.pezzo(self, Forme.lastra(0.48, 0.3, 0.035, 0.035, 0.008), Forme.legno(), Vector3(0.02, -0.0175, 0))
	Forme.ombra(self, 0.58, 0.4, Vector3(0.02, -0.034, 0))
	_ombra = Forme.ombra(self, _lungo * 1.3, _r * 2.6, Vector3(-0.01, 0.001, 0), 0.5)
	var mat := Forme.materiale(Color.WHITE, 0.42)
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i in FETTE:
		var passo_x := _lungo / FETTE
		var m := Forme.pezzo(self, fetta(quale, i), mat, Vector3(-_lungo / 2.0 + passo_x * (i + 0.5), 0, 0))
		_fette.append(m)
	_ferme = _fette.duplicate()
	_unisci()
	_fai_coltello()
	if quale in [&"pomodoro", &"peperone", &"melanzana", &"zucchina"]:
		_fai_picciolo()
	# pochi schizzi piccoli della polpa: le briciole del mondo, così da vicino, sembravano coriandoli
	_succo = Forme.nuvola(self, 14, 0.42, 0.0065, Color(str(d[4])), Vector3(0, -1.5, 0), 0.36, 70.0)
	_succo.one_shot = true
	_succo.explosiveness = 1.0


## Raggio dell'ortaggio alla posizione t (0 punta, 1 coda)
static func _profilo(t: float, forma: int, r_max: float) -> float:
	var k := clampf(t, 0.0, 1.0) * 2.0 - 1.0
	if forma == 0:
		return r_max * sqrt(maxf(0.06, 1.0 - k * k * 0.93))
	return r_max * (0.45 + 0.55 * pow(maxf(0.0, 1.0 - pow(absf(k), 4.0)), 0.5)) * (1.0 - 0.14 * maxf(0.0, k))


## Una fetta fra x0 e x1: buccia fuori, le due facce tagliate con gli anelli. Colori nei vertici: un solo disegno.
static func _fetta(x0: float, x1: float, d: Array, nome: StringName) -> ArrayMesh:
	var lungo: float = d[1]
	var alto_r: float = d[2]
	var buccia := Color(str(d[3]))
	var polpa := Color(str(d[4]))
	var cuore := Color(str(d[5]))
	var forma: int = d[6]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var meta := (x0 + x1) / 2.0
	var spicchi := 30
	var punto := func(x: float, a: float, k: float) -> Vector3:
		var r := _profilo(x / lungo + 0.5, forma, alto_r) * k
		var schiaccia := 1.0
		if forma == 2:
			# un mazzo di foglie: bordo frastagliato e basso
			r *= 0.78 + 0.3 * absf(sin(a * 4.0 + x * 60.0))
			schiaccia = 0.6
		elif nome == &"peperone":
			r *= 1.0 + 0.09 * cos(a * 4.0)
		return Vector3(x - meta, alto_r * schiaccia + sin(a) * r * schiaccia, cos(a) * r)
	var tri := func(c: Color, a: Vector3, b: Vector3, e: Vector3) -> void:
		for v: Vector3 in [a, b, e]:
			st.set_color(c)
			st.add_vertex(v)
	for j in spicchi:
		var a0 := TAU * j / spicchi
		var a1 := TAU * (j + 1) / spicchi
		var tinta := buccia.lightened(0.07 * float((j * 7) % 3 == 0)).darkened(0.06 * float((j * 5) % 4 == 0))
		if nome == &"pomodoro":  # la buccia liscia, che verso il picciolo vira all'arancio
			tinta = buccia.lerp(Color("d9661c"), clampf(-meta / lungo * 1.5 - 0.25, 0.0, 0.55)).lightened(0.03 * sin(j * 1.7 + meta * 90.0))
		st.set_smooth_group(0)  # la buccia è tonda, non a facce
		for s in 3:
			var u := lerpf(x0, x1, s / 3.0)
			var w := lerpf(x0, x1, (s + 1) / 3.0)
			tri.call(tinta, punto.call(u, a0, 1.0), punto.call(u, a1, 1.0), punto.call(w, a0, 1.0))
			tri.call(tinta, punto.call(w, a0, 1.0), punto.call(u, a1, 1.0), punto.call(w, a1, 1.0))
		st.set_smooth_group(-1)  # il taglio è piatto
		for x: float in [x0, x1]:
			var anelli := [[0.0, cuore], [0.28, polpa], [0.47, cuore if nome in [&"cipolla", &"cicoria"] else polpa], [0.56, polpa], [0.73, cuore], [0.82, polpa], [0.91, buccia], [1.0, buccia]]
			for n in anelli.size() - 1:
				var c: Color = anelli[n][1]
				if nome == &"pomodoro":
					c = _colore_pomodoro(n, j, polpa, cuore, buccia)
				if forma == 2:
					c = [polpa, cuore, buccia.lightened(0.2), buccia][(j * 3 + n * 5) % 4]
				var k0: float = anelli[n][0]
				var k1: float = anelli[n + 1][0]
				tri.call(c, punto.call(x, a0, k0), punto.call(x, a0, k1), punto.call(x, a1, k1))
				tri.call(c, punto.call(x, a0, k0), punto.call(x, a1, k1), punto.call(x, a1, k0))
	st.generate_normals()
	return st.commit()


## Il pomodoro non è fatto ad anelli (così sembrava una cipolla rossa): tre logge col gelatinoso e i semi, la parete
## di polpa tutto intorno e fra una loggia e l'altra. `n` è la corona dal centro, `j` lo spicchio (su 30)
static func _colore_pomodoro(n: int, j: int, polpa: Color, cuore: Color, buccia: Color) -> Color:
	if n >= 6:
		return buccia
	if n == 0:
		return polpa.lightened(0.25)
	if n >= 4 or j % 10 >= 7:
		return polpa
	return SEME if n == 2 and j % 10 in [2, 4] else cuore


func _fai_coltello() -> void:
	add_child(_coltello)
	var lama := Forme.pezzo(_coltello, Forme.lastra(0.19, 0.05, 0.0035, 0.018, 0.0012), Forme.acciaio(), Vector3(0, 0.025, -0.015))
	lama.rotation = Vector3(deg_to_rad(90.0), deg_to_rad(90.0), 0)
	Forme.pezzo(_coltello, Forme.lastra(0.026, 0.11, 0.022, 0.011), Forme.legno(false), Vector3(0, 0.035, 0.13))
	_coltello.position = Vector3(_lungo / 2.0, _r * 2.2, 0.03)
	# un filo inclinato, così si vede il piatto della lama
	_coltello.rotation.z = -0.5


## Il picciolo con le sue foglioline, in punta: è quello che fa di una palla rossa un pomodoro
func _fai_picciolo() -> void:
	var ciuffo := Node3D.new()
	ciuffo.position = Vector3(-_lungo / 2.0 + _lungo * 0.09, _r * 1.62, 0)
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
	var dove := Vector3(maxf(_taglio_x() - 0.03, -_lungo / 2.0), _r * 1.6, -0.004)
	porta_mano(-1, &"artiglio", &"punta", dove, ManiNonna.base_mano(-1, 46.0, 16.0, 8.0), delta, 12.0)
	var b := _coltello.basis
	impugna(1, _coltello.position + b * Vector3(0, 0.035, 0.14), Vector3(0.55, 0.0, -0.83), Vector3(-0.8, -0.35, -0.5), delta, 30.0)


## La x del prossimo taglio (si comincia dalla coda, a destra)
func _taglio_x() -> float:
	return _lungo / 2.0 - _lungo / FETTE * (_tagliate + 1)


## Una fetta arrivata al suo posto torna nel disegno unico
func _posata(f: MeshInstance3D) -> void:
	_ferme.append(f)
	_unisci()


## Tutte le fette ferme (e l'ortaggio ancora intero) diventano una maglia sola: diciotto disegni sarebbero troppi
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
	var f := _fette[FETTE - 1 - _tagliate]
	_tagliate += 1
	_colpo = 1.0
	var passo_x := _lungo / FETTE
	# la fetta si corica in fila, ognuna appoggiata alla precedente, come sul tagliere di chi sa tagliare
	var meta := Vector3(_lungo / 2.0 + 0.022 + (_tagliate - 1) * minf(passo_x, 0.12 / FETTE), passo_x / 2.0 + 0.0008, 0.0)
	meta.x = minf(meta.x, 0.19)
	var giro := Vector3(0, 0, deg_to_rad(-72.0))
	_ferme.erase(f)
	f.visible = true
	_unisci()
	if calmo:
		f.position = meta
		f.rotation = giro
		_posata(f)
	else:
		var t := create_tween().set_parallel()
		var da := f.position
		# la fetta salta un poco, si corica e rimbalza
		var salto := func(u: float) -> void: f.position = da.lerp(meta, u) + Vector3(0, sin(u * PI) * 0.045, 0)
		t.tween_method(salto, 0.0, 1.0, 0.34).set_trans(Tween.TRANS_SINE)
		t.tween_property(f, "rotation", giro, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.chain().tween_property(f, "position:y", meta.y + 0.008, 0.07)
		t.chain().tween_property(f, "position:y", meta.y, 0.07)
		t.chain().tween_callback(_posata.bind(f))
		_succo.position = Vector3(_taglio_x() + passo_x, _r, 0)
		_succo.restart()
	suono(&"coltello", 100)
	vibra(18)
	var resta := 1.0 - float(_tagliate) / FETTE
	_ombra.scale.x = resta
	_ombra.position.x = -_lungo / 2.0 * (1.0 - resta) - 0.01
	avanza(1.01 / (FETTE - 1))


func guida(t: float) -> Vector3:
	return Vector3(_taglio_x(), piano, sin(t * 7.0) * 0.07)


func _process(delta: float) -> void:
	_colpo = maxf(0.0, _colpo - delta * 5.0)
	var meta := Vector3(clampf(dito.x, _taglio_x() - 0.015, _taglio_x() + 0.015) if premuto else _taglio_x(), _r * 2.1, 0.03)
	if premuto:
		# il filo scende sull'ortaggio quando il dito ci passa sopra
		meta.y = lerpf(0.004, _r * 2.1, clampf(absf(dito.z) / 0.08, 0.0, 1.0))
		meta.z = 0.03 + dito.z * 0.35
	if _colpo > 0.4:
		meta.y = 0.002
	_coltello.position = _coltello.position.lerp(meta, 1.0 - exp(-delta * 22.0))
	_mani_al_lavoro(delta)
