class_name Effetti
extends Node3D
## Gli effetti della masseria. Due famiglie:
## — a colpi (farina, taglio, acqua, scintille, terra, semi, passi…): ascoltano `Eventi.gesto` e `Eventi.passo_nonna`
##   e usano la riserva di `Particelle` (un disegno);
## — continui (fumo, vapore, pioggia, polvere al sole, foglie, petali, lucciole): tutti negli shader, un disegno
##   ciascuno, montati in `continui.gd`. I lampi (`lampi.gd`) non disegnano niente.
## Qualità leggera: quantità dimezzate, senza polvere al sole, petali e lucciole. Movimento ridotto (`calmo`):
## tutto fermo e spento.

## punti di casa, in coordinate della stanza: valgono finché non c'è la casa; poi si leggono dal suo modello (`_allinea_casa`)
const SOPRA_ASSE := 0.02  ## m: il coltello del taglio sopra i pezzetti posati sull'asse (og_asse_taglio)
const PENTOLA := Vector3(0.1, 0.8, -2.25)
const BRACE := Vector3(0.09, 0.53, -2.25)
const BOCCA := Vector3(-2.29, 0.95, -1.2)
const GestiCasa := preload("res://effetti/gesti_casa.gd")
const Continui := preload("res://effetti/continui.gd")
const TaglioScelta := preload("res://cucina/taglio_scelta.gd")
const TaglioForme := preload("res://cucina/taglio_forme.gd")
const Cibo := preload("res://cucina/cibo.gd")

## l'unico in scena: chi vuole un effetto preciso (la cucina) passa da qui e controlla che non sia null
static var attivo: Effetti

var _caso := RandomNumberGenerator.new()  ## suo: non sposta le scelte del gioco (le prove fissano il seme)
var particelle := Particelle.new()
var _fuori := Node3D.new()
var _dentro := Node3D.new()
var _q := 1.0  ## quantità: 1 piena, 0,5 leggera
var _leggera := false  ## in cache: sul web `leggera()` chiede al browser
var _calmo := false
var _in_casa := false
var _getti: Array[Getto] = []
var _brace := BRACE
var _tagliato: Array[Color] = []  ## [polpa, buccia] di ciò che si taglia nel passo in corso; vuoto = verdure a caso
var _bocca := BOCCA
var _allineata := false
var _acc_brace := 0.0
var _acc_scintille := 0.0
var _acc_addosso := 0.0
var _controllo := 0.0
var _da_scaldare := 3  ## fotogrammi iniziali in cui le lucciole si disegnano anche da spente

var _camini: MultiMeshInstance3D
var _pioggia: MultiMeshInstance3D
## anelli a terra e gocce dei cornicioni stanno nello stesso disegno della pioggia
var _schizzi: MultiMeshInstance3D:
	get:
		return _pioggia
var _gocce: MultiMeshInstance3D:
	get:
		return _pioggia
var _polvere: MultiMeshInstance3D
var _foglie: MultiMeshInstance3D
var _vapore: MultiMeshInstance3D
var _petali: MultiMeshInstance3D
var _lucciole: MultiMeshInstance3D
var _lampi := preload("res://effetti/lampi.gd").new()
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
	add_child(_lampi)
	Eventi.gesto.connect(gesto)
	Eventi.passo_nonna.connect(_passo)
	Eventi.passo_ricetta.connect(_su_passo_ricetta)
	Eventi.vista_cambiata.connect(func(vista: StringName, _slug: String) -> void:
		if vista != &"cucina":
			_tagliato.clear())
	Eventi.dentro_fuori.connect(_dentro_fuori)
	Eventi.ambiente_cambiato.connect(_aggiorna)
	Preferenze.cambiate.connect(_preferenze)
	_preferenze()
	_dentro_fuori(Gioco.nonna != null and Gioco.nonna.dentro)


func _preferenze() -> void:
	_calmo = Preferenze.calmo()
	_leggera = Preferenze.leggera()
	_lampi.calmo = _calmo
	if _calmo:
		particelle.svuota()
		for g in _getti:
			g.resta = 0.0
	_aggiorna()


func _dentro_fuori(dentro: bool) -> void:
	_in_casa = dentro
	_lampi.in_casa = dentro
	_dentro.visible = dentro
	_fuori.visible = not dentro
	particelle.svuota()
	for g in _getti:
		g.resta = 0.0


## Che cosa si vede all'aperto secondo tempo, stagione e ora
func _aggiorna() -> void:
	var piove := Ambiente.tempo == &"pioggia" and not _calmo
	_pioggia.visible = piove
	# in leggera la polvere al sole è troppo rada per vedersi: un disegno in meno
	_polvere.visible = not piove and not _calmo and not _leggera and Ambiente.giorno_k > 0.15 and Ambiente.stagione != &"inverno"
	_petali.visible = Ambiente.stagione == &"primavera" and Ambiente.tempo != &"pioggia" and not _calmo and not _leggera
	# le lucciole di primavera, dalla sera (mai all'alba); quelle delle notti d'estate le fa `animali/volanti.gd`
	var buio := smoothstep(0.08, -0.12, Ambiente.alto) if Ambiente.ora > 0.5 else Ambiente.notte_k  # all'alba svaniscono piano
	_lucciole.visible = Ambiente.stagione == &"primavera" and Ambiente.tempo != &"pioggia" and not _calmo and not _leggera and buio > 0.02
	(_lucciole.material_override as ShaderMaterial).set_shader_parameter(&"forza", 1.5 * buio)
	_foglie.visible = Ambiente.stagione == &"autunno" and not _calmo
	_camini.visible = not _calmo
	_vapore.visible = not _calmo
	_luci()


## Dietro la schermata d'attesa le lucciole si disegnano una volta, spente (forza 0): sennò il loro shader si
## compilerebbe al primo tramonto, con un intoppo
func _scalda() -> void:
	_da_scaldare -= 1
	if _da_scaldare == 0:
		_aggiorna()
	elif Ambiente.stagione == &"primavera" and not _calmo and not _leggera:
		_lucciole.visible = true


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
	# il fumo sta contro il cielo: di giorno e al tramonto va schiarito, sennò pare quello di un incendio
	(_camini.material_override as ShaderMaterial).set_shader_parameter(&"luce", c.lerp(Color.WHITE, 0.6 * Ambiente.giorno_k))
	(_pioggia.material_override as ShaderMaterial).set_shader_parameter(&"colore", Color(0.78, 0.85, 0.95) * c.lerp(Color.WHITE, 0.25))
	(_polvere.material_override as ShaderMaterial).set_shader_parameter(&"forza", 0.55 * Ambiente.giorno_k * (1.0 if Ambiente.tempo == &"sereno" else 0.35))


func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	if _da_scaldare > 0:
		_scalda()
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
			var v := g.verso + Vector3(_caso.randf_range(-1, 1), _caso.randf_range(-1, 1), _caso.randf_range(-1, 1)) * g.sparso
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
		var alta := _caso.randf_range(1.38, 1.62)  # fra le spalle e la cima della testa (m)
		var p := piedi + Vector3(_caso.randf_range(-0.2, 0.2), alta, _caso.randf_range(-0.16, 0.16))
		particelle.nasci(Famiglie.di(&"goccia"), p, Vector3(_caso.randf_range(-0.35, 0.35), _caso.randf_range(0.3, 0.8), _caso.randf_range(-0.35, 0.35)), p.y - 0.3, 0.6)


## Le scintille e le braci che salgono dal focolare, a colpetti
func _focolare(dt: float) -> void:
	# durante un gesto si guarda la pentola da sopra: le braci che salgono parevano fiamme sull'olio
	if CucinaMani.attiva != null and CucinaMani.attiva.gesto != null:
		return
	var p := _dentro.position + _brace
	_acc_brace += dt * 3.0 * _q
	while _acc_brace >= 1.0:
		_acc_brace -= 1.0
		particelle.nasci(Famiglie.di(&"brace"), p + Vector3(_caso.randf_range(-0.14, 0.14), 0.0, _caso.randf_range(-0.1, 0.1)), Vector3(_caso.randf_range(-0.05, 0.05), _caso.randf_range(0.1, 0.3), _caso.randf_range(-0.03, 0.05)))
	_acc_scintille -= dt
	if _acc_scintille <= 0.0:
		_acc_scintille = _caso.randf_range(0.25, 1.6)
		for i in _caso.randi_range(2, 7):
			particelle.nasci(Famiglie.di(&"scintilla"), p + Vector3(_caso.randf_range(-0.1, 0.1), 0.02, _caso.randf_range(-0.06, 0.06)), Vector3(_caso.randf_range(-0.25, 0.25), _caso.randf_range(0.45, 1.15), _caso.randf_range(-0.1, 0.25)))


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
func _scoppio(tipo: StringName, p: Vector3, n: int, base: Vector3, sparso: Vector3, terra: float = -1.0e9, attorno: float = 0.02, scala: float = 1.0, tinta := Color(0, 0, 0, 0)) -> void:
	var r := Famiglie.di(tipo)
	for i in maxi(1, roundi(n * _q)):
		var v := base + Vector3(_caso.randf_range(-1, 1) * sparso.x, _caso.randf_range(-1, 1) * sparso.y, _caso.randf_range(-1, 1) * sparso.z)
		particelle.nasci(r, p + Vector3(_caso.randf_range(-1, 1), _caso.randf_range(-0.3, 0.3), _caso.randf_range(-1, 1)) * attorno, v, terra, scala, tinta)


## La quota su cui si posano le cose lanciate da «p»: il piano di lavoro in casa, il terreno fuori
func _suolo(p: Vector3) -> float:
	if p.y < -100.0:
		var h := p.y - Quote.INTERNI_Y
		return Quote.INTERNI_Y + (0.83 if h > 0.6 else 0.01)
	return Quote.altezza(p.x, p.z) + 0.012


## Il colore dei pezzetti lo decide il passo di taglio, con la stessa scelta del gesto di cucina
func _su_passo_ricetta(_slug: String, _indice: int, passo: Dictionary) -> void:
	_tagliato.clear()
	if str(passo.get("azione", "")) != "cut":
		return
	var c := Cibo.contesto(passo, Ricettario.ricette)
	var cosa: Array = TaglioForme.COSE.get(TaglioScelta.di_che_cosa(str(passo.get("testo", "")), c[0], c[1]), [])
	if not cosa.is_empty():
		_tagliato.assign([Color(str(cosa[4])), Color(str(cosa[3]))])


func gesto(nome: StringName, p: Vector3) -> void:
	if _calmo:
		return
	var terra := _suolo(p)
	match nome:
		&"farina":
			_scoppio(&"farina", p, 22, Vector3(0, -0.1, 0), Vector3(0.35, 0.3, 0.35), terra)
			_scoppio(&"nube_farina", p, 3, Vector3(0, 0.08, 0), Vector3(0.16, 0.08, 0.16), -1.0e9, 0.04)
		&"taglio":
			# `p` è il coltello, poco sopra l'asse: i pezzetti saltano appena e restano sul legno, lontani dal grembiule
			var asse := p.y - SOPRA_ASSE
			var salto := Vector3(0.0, 0.32, -0.1)
			var sparso := Vector3(0.38, 0.1, 0.2)  # la lama corre lungo z: di lato (x) escono da sotto
			# di ciò che si taglia: polpa, con qualche scheggia di buccia (vuoto = verdure a caso)
			_scoppio(&"verdura", p, 5, salto, sparso, asse, 0.015, 1.0, _tagliato[0] if not _tagliato.is_empty() else Color(0, 0, 0, 0))
			_scoppio(&"pomodoro" if _tagliato.is_empty() else &"verdura", p, 2, salto, sparso, asse, 0.015, 1.0, _tagliato[1] if not _tagliato.is_empty() else Color(0, 0, 0, 0))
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
		var a := _caso.randf() * TAU
		var lancio := _caso.randf_range(0.15, 0.75) * s
		particelle.nasci(r, pos, Vector3(cos(a) * lancio, _caso.randf_range(0.6, 1.5) * s, sin(a) * lancio), suolo, 0.55 + 0.25 * s, colore)


## Pezzetti che cadono e restano sul piano (pane, verdure, formaggio)
func briciole(pos: Vector3, colore: Color, quante: int = 8, terra: float = NAN) -> void:
	if _calmo or quante <= 0:
		return
	var suolo := _suolo(pos) if is_nan(terra) else terra
	var r := Famiglie.di(&"verdura")
	for i in maxi(1, roundi(quante * _q)):
		var v := Vector3(_caso.randf_range(-0.45, 0.45), _caso.randf_range(0.35, 1.0), _caso.randf_range(-0.45, 0.45))
		particelle.nasci(r, pos + Vector3(_caso.randf_range(-0.02, 0.02), 0.0, _caso.randf_range(-0.02, 0.02)), v, suolo, 0.7, colore)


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

func _crea_continui() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 5
	_camini = Continui.camini(_fuori, _q, r)
	_vapore = Continui.vapore(_dentro, _q, r, PENTOLA)
	_pioggia = Continui.pioggia(_fuori, _q, r)
	_polvere = Continui.polvere(_fuori, _q, r)
	_foglie = Continui.foglie(_fuori, _q, r)
	_petali = Continui.petali(_fuori, r)
	_lucciole = Continui.lucciole(_fuori, r)
