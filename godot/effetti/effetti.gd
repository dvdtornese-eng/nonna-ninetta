class_name Effetti
extends Node3D
## Gli effetti della masseria. Due famiglie:
## — a colpi (farina, taglio, acqua, scintille, terra, semi, passi…): ascoltano `Eventi.gesto` e `Eventi.passo_nonna`
##   e usano la riserva di `Particelle` (un disegno);
## — continui (fumo, vapore, pioggia, gocce, polvere al sole, foglie): tutti negli shader, un disegno ciascuno.
## Qualità leggera: quantità dimezzate. Movimento ridotto (`calmo`): tutto fermo e spento.

## bocche dei comignoli (poco sopra la lastra) e quanto fumano
const COMIGNOLI := [[Vector3(9.2, 9.68, -35.2), 1.0], [Vector3(20.6, 9.38, -37.4), 0.65]]
## cornicioni e cime dei muri sul lato sud: x iniziale, x finale, quota, z
const CORNICI := [[-10.0, -5.6, 6.45, -9.98], [-5.4, -0.8, 6.45, -9.58], [3.0, 7.4, 3.05, -7.4], [9.2, 14.8, 5.95, -7.36], [17.8, 20.4, 3.05, -7.4], [22.0, 25.6, 7.05, -3.13]]
## chiome che perdono foglie d'autunno: x, z, quota della chioma, raggio
const CHIOME := [[3.6, 9.5, 2.3, 1.3], [3.9, 15.0, 2.4, 1.3], [3.5, 20.5, 2.2, 1.2], [12.6, 9.0, 2.4, 1.3], [12.8, 17.0, 2.0, 1.1], [-1.6, 29.1, 2.3, 1.3], [12.6, 28.5, 2.2, 1.3], [21.0, 29.0, 2.0, 1.1], [17.7, 6.0, 2.4, 1.4], [-14.0, 29.5, 2.2, 1.2], [-8.0, 6.5, 1.0, 1.6], [-16.0, 6.5, 1.0, 1.6]]
const AIA := AABB(Vector3(-4.0, 0.2, -8.0), Vector3(18.0, 2.8, 13.0))
## punti di casa, in coordinate della stanza: valgono finché non c'è la casa; poi si leggono dal suo modello (`_allinea_casa`)
const PENTOLA := Vector3(0.1, 0.8, -2.25)
const BRACE := Vector3(0.09, 0.53, -2.25)
const BOCCA := Vector3(-2.29, 0.95, -1.2)
const GestiCasa := preload("res://effetti/gesti_casa.gd")

## l'unico in scena: chi vuole un effetto preciso (la cucina) passa da qui e controlla che non sia null
static var attivo: Effetti

var particelle := Particelle.new()
var _fuori := Node3D.new()
var _dentro := Node3D.new()
var _q := 1.0  ## quantità: 1 piena, 0,5 leggera
var _calmo := false
var _in_casa := false
var _getti: Array[Getto] = []
var _brace := BRACE
var _bocca := BOCCA
var _allineata := false
var _acc_brace := 0.0
var _acc_scintille := 0.0
var _acc_addosso := 0.0
var _controllo := 0.0

var _camini: MultiMeshInstance3D
var _pioggia: MultiMeshInstance3D
var _schizzi: MultiMeshInstance3D
var _gocce: MultiMeshInstance3D
var _polvere: MultiMeshInstance3D
var _foglie: MultiMeshInstance3D
var _vapore: MultiMeshInstance3D
var _lanterne := preload("res://effetti/lanterne.gd").new()


## Un getto che dura un po' (acqua versata, secchio che sgocciola, mestolo che fuma)
class Getto:
	var resta := 0.0
	var ritmo := 0.0
	var acc := 0.0
	var tipo: StringName
	var da := Vector3.ZERO
	var verso := Vector3.ZERO
	var sparso := 0.0
	var terra := 0.0
	var finche := Callable()  ## se c'è e dice falso non nasce niente (la clip è tornata indietro)


func _enter_tree() -> void:
	attivo = self
	add_to_group(&"effetti")


func _exit_tree() -> void:
	if attivo == self:
		attivo = null


func _ready() -> void:
	_q = 0.5 if Preferenze.leggera() else 1.0
	add_child(particelle)
	particelle.prepara(int(420 * _q))
	add_child(_fuori)
	_dentro.position.y = Quote.INTERNI_Y
	_dentro.visible = false
	add_child(_dentro)
	for i in 6:
		_getti.append(Getto.new())
	_crea_continui()
	_fuori.add_child(_lanterne)
	Eventi.gesto.connect(gesto)
	Eventi.passo_nonna.connect(_passo)
	Eventi.dentro_fuori.connect(_dentro_fuori)
	Eventi.ambiente_cambiato.connect(_aggiorna)
	Preferenze.cambiate.connect(_preferenze)
	_preferenze()
	_dentro_fuori(Gioco.nonna != null and Gioco.nonna.dentro)


func _preferenze() -> void:
	_calmo = Preferenze.calmo()
	if _calmo:
		particelle.svuota()
		for g in _getti:
			g.resta = 0.0
	_aggiorna()


func _dentro_fuori(dentro: bool) -> void:
	_in_casa = dentro
	_dentro.visible = dentro
	_fuori.visible = not dentro
	particelle.svuota()
	for g in _getti:
		g.resta = 0.0


## Che cosa si vede all'aperto secondo tempo, stagione e ora
func _aggiorna() -> void:
	var piove := Ambiente.tempo == &"pioggia" and not _calmo
	_pioggia.visible = piove
	_schizzi.visible = piove
	_gocce.visible = piove
	_polvere.visible = not piove and not _calmo and Ambiente.giorno_k > 0.15 and Ambiente.stagione != &"inverno"
	_foglie.visible = Ambiente.stagione == &"autunno" and not _calmo
	_camini.visible = not _calmo
	_vapore.visible = not _calmo
	_luci()


## La brace, la pentola sopra e la bocca del forno dove le ha davvero il modello della casa
func _allinea_casa() -> void:
	var casa := Casa.attiva
	if _allineata or casa == null or not casa.is_inside_tree():
		return
	var brace := casa.to_local(casa.punto(&"brace_cima"))
	var bocca := casa.to_local(casa.punto(&"TOCCO_forno_bocca"))
	# un segno che manca nel modello torna l'origine della stanza: allora restano le misure di riserva
	if brace.length() > 0.1:
		_brace = brace
		_vapore.position = brace + Vector3(0.0, 0.27, 0.0) - PENTOLA
	if bocca.length() > 0.1:
		_bocca = bocca
	_allineata = true


## La luce che tinge fumo e particelle: segue l'ora (e un po' il cielo coperto)
func _luci() -> void:
	var c := Color(0.2, 0.25, 0.4).lerp(Color(1.0, 0.97, 0.92), Ambiente.giorno_k)
	c = c.lerp(Color(1.0, 0.68, 0.46), Ambiente.crepuscolo_k * 0.7 * maxf(Ambiente.giorno_k, 0.3))
	if Ambiente.tempo != &"sereno":
		c = c.lerp(Color(c.v, c.v, c.v * 1.05) * 0.82, 0.6)
	particelle.luce_fuori = c
	(_camini.material_override as ShaderMaterial).set_shader_parameter(&"luce", c)
	for m: MultiMeshInstance3D in [_pioggia, _schizzi, _gocce]:
		(m.material_override as ShaderMaterial).set_shader_parameter(&"colore", Color(0.78, 0.85, 0.95) * c.lerp(Color.WHITE, 0.25))
	(_polvere.material_override as ShaderMaterial).set_shader_parameter(&"forza", 0.55 * Ambiente.giorno_k * (1.0 if Ambiente.tempo == &"sereno" else 0.35))


func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	_controllo -= dt
	if _controllo <= 0.0:
		_controllo = 0.4
		_aggiorna()
		_allinea_casa()
	if _fuori.visible:
		_lanterne.aggiorna(Ambiente.secondi)
	if _calmo:
		return
	for g in _getti:
		if g.resta <= 0.0:
			continue
		g.resta -= dt
		if g.finche.is_valid() and not g.finche.call():
			continue
		g.acc += dt * g.ritmo * _q
		while g.acc >= 1.0:
			g.acc -= 1.0
			var v := g.verso + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * g.sparso
			particelle.nasci(Famiglie.di(g.tipo), g.da, v, g.terra)
	if _in_casa:
		_focolare(dt)
	elif _pioggia.visible and Gioco.nonna != null:
		_addosso(dt, Gioco.nonna.global_position)


## La pioggia che batte su testa e spalle della nonna: sennò sembra che lei resti asciutta
func _addosso(dt: float, piedi: Vector3) -> void:
	_acc_addosso += dt * 14.0 * _q
	while _acc_addosso >= 1.0:
		_acc_addosso -= 1.0
		var alta := randf_range(1.38, 1.62)  # fra le spalle e la cima della testa (m)
		var p := piedi + Vector3(randf_range(-0.2, 0.2), alta, randf_range(-0.16, 0.16))
		particelle.nasci(Famiglie.di(&"goccia"), p, Vector3(randf_range(-0.35, 0.35), randf_range(0.3, 0.8), randf_range(-0.35, 0.35)), p.y - 0.3, 0.6)


## Le scintille e le braci che salgono dal focolare, a colpetti
func _focolare(dt: float) -> void:
	var p := _dentro.position + _brace
	_acc_brace += dt * 3.0 * _q
	while _acc_brace >= 1.0:
		_acc_brace -= 1.0
		particelle.nasci(Famiglie.di(&"brace"), p + Vector3(randf_range(-0.14, 0.14), 0.0, randf_range(-0.1, 0.1)), Vector3(randf_range(-0.05, 0.05), randf_range(0.1, 0.3), randf_range(-0.03, 0.05)))
	_acc_scintille -= dt
	if _acc_scintille <= 0.0:
		_acc_scintille = randf_range(0.25, 1.6)
		for i in randi_range(2, 7):
			particelle.nasci(Famiglie.di(&"scintilla"), p + Vector3(randf_range(-0.1, 0.1), 0.02, randf_range(-0.06, 0.06)), Vector3(randf_range(-0.25, 0.25), randf_range(0.45, 1.15), randf_range(-0.1, 0.25)))


func _getto(tipo: StringName, da: Vector3, verso: Vector3, sparso: float, ritmo: float, durata: float, terra: float, finche := Callable()) -> void:
	var scelto := _getti[0]
	for g in _getti:
		if g.resta < scelto.resta:
			scelto = g
	scelto.tipo = tipo
	scelto.da = da
	scelto.verso = verso
	scelto.sparso = sparso
	scelto.ritmo = ritmo
	scelto.resta = durata
	scelto.acc = 0.0
	scelto.terra = terra
	scelto.finche = finche


## Ferma i getti di un tipo; vero se ce n'era uno acceso
func _ferma(tipo: StringName) -> bool:
	var acceso := false
	for g in _getti:
		if g.tipo == tipo and g.resta > 0.0:
			g.resta = 0.0
			acceso = true
	return acceso


## n particelle da un punto, con velocità «base» sparpagliata di «sparso»
func _scoppio(tipo: StringName, p: Vector3, n: int, base: Vector3, sparso: Vector3, terra: float = -1.0e9, attorno: float = 0.02, scala: float = 1.0) -> void:
	var r := Famiglie.di(tipo)
	for i in maxi(1, roundi(n * _q)):
		var v := base + Vector3(randf_range(-1, 1) * sparso.x, randf_range(-1, 1) * sparso.y, randf_range(-1, 1) * sparso.z)
		particelle.nasci(r, p + Vector3(randf_range(-1, 1), randf_range(-0.3, 0.3), randf_range(-1, 1)) * attorno, v, terra, scala)


## La quota su cui si posano le cose lanciate da «p»: il piano di lavoro in casa, il terreno fuori
func _suolo(p: Vector3) -> float:
	if p.y < -100.0:
		var h := p.y - Quote.INTERNI_Y
		return Quote.INTERNI_Y + (0.83 if h > 0.6 else 0.01)
	return Quote.altezza(p.x, p.z) + 0.012


func gesto(nome: StringName, p: Vector3) -> void:
	if _calmo:
		return
	var terra := _suolo(p)
	match nome:
		&"farina":
			_scoppio(&"farina", p, 22, Vector3(0, -0.1, 0), Vector3(0.35, 0.3, 0.35), terra)
			_scoppio(&"nube_farina", p, 3, Vector3(0, 0.08, 0), Vector3(0.16, 0.08, 0.16), -1.0e9, 0.04)
		&"taglio":
			_scoppio(&"verdura", p, 5, Vector3(0, 0.9, 0.1), Vector3(0.55, 0.3, 0.5), terra)
			_scoppio(&"pomodoro", p, 2, Vector3(0, 0.7, 0.1), Vector3(0.45, 0.3, 0.4), terra)
		&"legna":
			_scoppio(&"scintilla", p, 26, Vector3(0, 1.0, 0.1), Vector3(0.55, 0.6, 0.35), -1.0e9, 0.08)
			_scoppio(&"truciolo", p, 7, Vector3(0, 0.9, 0.2), Vector3(0.7, 0.4, 0.5), terra, 0.08)
			_scoppio(&"fumo_legna", p, 4, Vector3(0, 0.25, 0.05), Vector3(0.15, 0.1, 0.1), -1.0e9, 0.08)
		&"mescola":
			_scoppio(&"vapore", p, 3, Vector3(0, 0.3, 0), Vector3(0.1, 0.08, 0.1), -1.0e9, 0.05)
		&"vapore":
			_scoppio(&"vapore", p, 9, Vector3(0, 0.45, 0), Vector3(0.18, 0.2, 0.18), -1.0e9, 0.08, 1.2)
		&"zappa":
			_scoppio(&"zolla", p, 14, Vector3(0, 1.5, 0), Vector3(0.9, 0.6, 0.9), terra, 0.08)
			_scoppio(&"polvere", p, 5, Vector3(0, 0.3, 0), Vector3(0.5, 0.15, 0.5), -1.0e9, 0.1)
		&"semina":
			var avanti := Gioco.nonna.global_basis.z if Gioco.nonna else Vector3.BACK
			_scoppio(&"seme", p, 16, avanti * 1.1 + Vector3(0, 0.7, 0), Vector3(0.6, 0.45, 0.6), terra)
		&"soffia":
			var avanti := Gioco.nonna.global_basis.z if Gioco.nonna else Vector3.BACK
			_scoppio(&"nube_farina", p, 6, avanti * 0.9, Vector3(0.25, 0.15, 0.25))
			_scoppio(&"farina", p, 14, avanti * 1.2, Vector3(0.4, 0.3, 0.4), terra)
		&"passo_ghiaia":
			_scoppio(&"sasso", p + Vector3(0, 0.03, 0), 6, Vector3(0, 0.8, 0), Vector3(0.55, 0.3, 0.55), terra, 0.06)
			_scoppio(&"polvere", p + Vector3(0, 0.04, 0), 2, Vector3(0, 0.12, 0), Vector3(0.25, 0.08, 0.25), -1.0e9, 0.05, 0.6)
		&"gallina", &"gallo":
			_scoppio(&"piuma", p, 7, Vector3(0, 0.6, 0), Vector3(0.7, 0.5, 0.7), terra - 0.25, 0.1)
		&"pulcino":
			_scoppio(&"piuma", p, 3, Vector3(0, 0.3, 0), Vector3(0.25, 0.2, 0.25), terra - 0.05, 0.03, 0.45)
		&"asino", &"cane":
			if p.y > -100.0:
				var giu := Vector3(p.x, Quote.altezza(p.x, p.z) + 0.05, p.z)
				_scoppio(&"polvere", giu, 6, Vector3(0, 0.25, 0), Vector3(0.6, 0.1, 0.6), -1.0e9, 0.25)
		_:
			GestiCasa.fai(self, nome, p, terra)


# ---------------------------------------------------------------- per chi cucina
# Posizioni globali, `forza` 1 = un gesto normale (0,3 un pizzico, 2 una manata). Niente allocazioni: si possono
# chiamare anche a ogni fotogramma mentre il dito trascina (con forza piccola). `terra` = quota del piano su cui si
# posano le cose; se non si dà, il piano di lavoro in casa o il terreno fuori.

func farina(pos: Vector3, forza: float = 1.0, terra: float = NAN) -> void:
	if _calmo or forza <= 0.0:
		return
	var suolo := _suolo(pos) if is_nan(terra) else terra
	var s := sqrt(forza)
	_scoppio(&"farina", pos, ceili(16.0 * forza), Vector3(0, -0.05, 0), Vector3(0.3, 0.3, 0.3) * s, suolo, 0.03 * s)
	_scoppio(&"nube_farina", pos, ceili(3.0 * forza), Vector3(0, 0.08, 0), Vector3(0.14, 0.07, 0.14), -1.0e9, 0.04, 0.6 + 0.4 * s)


func vapore(pos: Vector3, forza: float = 1.0) -> void:
	if _calmo or forza <= 0.0:
		return
	_scoppio(&"vapore", pos, ceili(5.0 * forza), Vector3(0, 0.4, 0), Vector3(0.12, 0.15, 0.12), -1.0e9, 0.06, 0.7 + 0.4 * sqrt(forza))


## Gocce colorate che saltano e ricadono (olio, sugo, acqua, vino)
func schizzo(pos: Vector3, colore: Color, forza: float = 1.0, terra: float = NAN) -> void:
	if _calmo or forza <= 0.0:
		return
	var suolo := _suolo(pos) if is_nan(terra) else terra
	var s := sqrt(forza)
	var r := Famiglie.di(&"goccia")
	for i in maxi(1, roundi(14.0 * forza * _q)):
		var a := randf() * TAU
		var lancio := randf_range(0.15, 0.75) * s
		particelle.nasci(r, pos, Vector3(cos(a) * lancio, randf_range(0.6, 1.5) * s, sin(a) * lancio), suolo, 0.55 + 0.25 * s, colore)


## Pezzetti che cadono e restano sul piano (pane, verdure, formaggio)
func briciole(pos: Vector3, colore: Color, quante: int = 8, terra: float = NAN) -> void:
	if _calmo or quante <= 0:
		return
	var suolo := _suolo(pos) if is_nan(terra) else terra
	var r := Famiglie.di(&"verdura")
	for i in maxi(1, roundi(quante * _q)):
		var v := Vector3(randf_range(-0.45, 0.45), randf_range(0.35, 1.0), randf_range(-0.45, 0.45))
		particelle.nasci(r, pos + Vector3(randf_range(-0.02, 0.02), 0.0, randf_range(-0.02, 0.02)), v, suolo, 0.7, colore)


func _passo(p: Vector3, dentro: bool) -> void:
	if _calmo or dentro:
		return
	if Ambiente.tempo == &"pioggia":
		_scoppio(&"goccia", p + Vector3(0, 0.03, 0), 6, Vector3(0, 0.9, 0), Vector3(0.6, 0.3, 0.6), p.y, 0.05, 0.8)
		_scoppio(&"cerchio", p + Vector3(0, 0.015, 0), 1, Vector3.ZERO, Vector3.ZERO, -1.0e9, 0.0, 0.8)
	else:
		# d'estate la terra secca si alza di più, d'inverno quasi niente
		var quanta: float = {&"estate": 1.0, &"primavera": 0.7, &"autunno": 0.6, &"inverno": 0.35}[Ambiente.stagione]
		_scoppio(&"polvere", p + Vector3(0, 0.04, 0), 3, Vector3(0, 0.14, 0), Vector3(0.3, 0.08, 0.3), -1.0e9, 0.05, 0.35 + 0.5 * quanta)


# ---------------------------------------------------------------- continui

func _nuvola(padre: Node3D, shader: String, n: int, parametri: Dictionary, posa: Callable, colori := false) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.use_colors = true  # senza, il renderer Compatibility passa COLOR nero
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	mm.mesh = q
	mm.instance_count = n
	var tutto := AABB()
	for i in n:
		var d: Array = posa.call(i)
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, d[0]))
		mm.set_instance_custom_data(i, d[1])
		mm.set_instance_color(i, d[2] if colori else Color.WHITE)
		var a := AABB(d[0], Vector3.ZERO)
		tutto = a if i == 0 else tutto.merge(a)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://effetti/%s.gdshader" % shader)
	mat.set_shader_parameter(&"atlante", load(Particelle.ATLANTE))
	for k: String in parametri:
		mat.set_shader_parameter(k, parametri[k])
	var m := MultiMeshInstance3D.new()
	m.multimesh = mm
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.custom_aabb = tutto.grow(14.0)
	padre.add_child(m)
	return m


func _crea_continui() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var a_caso := func() -> Color: return Color(r.randf(), r.randf(), r.randf(), r.randf())

	var bocche: Array = []
	for c: Array in COMIGNOLI:
		var n := int(26 * float(c[1]) * _q)
		for i in n:
			bocche.append([c[0], Color((i + r.randf() * 0.5) / n, r.randf(), c[1])])
	_camini = _nuvola(_fuori, "fumo", bocche.size(), {"vita": 9.0, "salita": 4.2, "deriva": 5.5, "misura": Vector2(0.55, 3.1),
		"colore": Color(0.52, 0.48, 0.45), "colore_fine": Color(0.9, 0.89, 0.88), "alfa": 0.34, "agita": 0.75, "entra": 0.015, "slancio": 1.2},
		func(i: int) -> Array: return [bocche[i][0], bocche[i][1]])
	_camini.custom_aabb = AABB(Vector3(2, 8, -46), Vector3(28, 12, 18))

	var nv := int(22 * _q)
	_vapore = _nuvola(_dentro, "fumo", nv, {"vita": 2.2, "salita": 0.6, "deriva": 0.05, "misura": Vector2(0.06, 0.34),
		"colore": Color(0.92, 0.93, 0.95), "colore_fine": Color(0.85, 0.86, 0.9), "alfa": 0.3, "agita": 0.12, "forma": Vector2(0.72, 1.35), "luce": Color(1.0, 0.9, 0.78)},
		func(i: int) -> Array: return [PENTOLA + Vector3(r.randf_range(-0.05, 0.05), 0.0, r.randf_range(-0.05, 0.05)), Color(float(i) / nv, r.randf(), 1.0)])

	_pioggia = _nuvola(_fuori, "pioggia", int(1100 * _q), {}, func(_i: int) -> Array: return [Vector3.ZERO, a_caso.call()])
	_pioggia.custom_aabb = AABB(Vector3(-200, -10, -200), Vector3(400, 60, 400))
	_schizzi = _nuvola(_fuori, "schizzi", int(300 * _q), {"quote": _tessitura_quote(), "plastico": Vector4(Quote.PLASTICO.position.x, Quote.PLASTICO.position.y, Quote.PLASTICO.size.x, Quote.PLASTICO.size.y)},
		func(_i: int) -> Array: return [Vector3.ZERO, a_caso.call()])
	_schizzi.custom_aabb = _pioggia.custom_aabb

	var lunghezza := 0.0
	for c: Array in CORNICI:
		lunghezza += float(c[1]) - float(c[0])
	var bordi: Array = []
	var passo := 0.55 / _q
	for c: Array in CORNICI:
		var x := float(c[0]) + r.randf() * passo
		while x < float(c[1]):
			var z := float(c[3]) + 0.04
			bordi.append([Vector3(x, c[2], z), Color(r.randf(), r.randf(), Quote.altezza(x, z + 0.1))])
			x += passo * r.randf_range(0.6, 1.4)
	_gocce = _nuvola(_fuori, "gocce", bordi.size(), {}, func(i: int) -> Array: return [bordi[i][0], bordi[i][1]])

	_polvere = _nuvola(_fuori, "polvere", int(220 * _q), {}, func(_i: int) -> Array:
		return [AIA.position + AIA.size * Vector3(r.randf(), r.randf() * r.randf(), r.randf()), a_caso.call()])

	var gialle := [Color(0.72, 0.5, 0.1), Color(0.6, 0.28, 0.06), Color(0.45, 0.33, 0.08), Color(0.5, 0.16, 0.05)]
	var foglie: Array = []
	for c: Array in CHIOME:
		for i in int(12 * _q):
			var a := r.randf() * TAU
			var d := sqrt(r.randf()) * float(c[3])
			var x := float(c[0]) + cos(a) * d
			var z := float(c[1]) + sin(a) * d
			var y := Quote.altezza(x, z)
			foglie.append([Vector3(x, y + float(c[2]) * r.randf_range(0.7, 1.1), z), Color(r.randf(), r.randf(), y + 0.008), gialle[r.randi() % 4]])
	_foglie = _nuvola(_fuori, "foglie", foglie.size(), {}, func(i: int) -> Array: return foglie[i], true)


## Le altezze del terreno come tessitura, per gli schizzi a terra
func _tessitura_quote() -> ImageTexture:
	var img := Image.create(144, 193, false, Image.FORMAT_RF)
	var p := Quote.PLASTICO
	for k in 193:
		for i in 144:
			img.set_pixel(i, k, Color(Quote.altezza(p.position.x + (i + 0.5) * p.size.x / 144.0, p.position.y + (k + 0.5) * p.size.y / 193.0), 0, 0))
	return ImageTexture.create_from_image(img)
