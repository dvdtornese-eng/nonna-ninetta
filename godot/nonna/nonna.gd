class_name Nonna
extends Node3D
## La nonna: dove sta, dove va, che gesto fa, che cosa dice. Qui c'è l'ordine di ogni fotogramma e ciò che usano gli
## altri reparti; il resto è diviso per compito (luoghi, percorso, cammino, animazioni, saluto, sguardo, piedi,
## oggetti, parlato, velo). Vedi nonna/LEGGIMI.md.
## Dipende da: Quote, Ambiente, Eventi, Preferenze, Gioco, Suoni, Pacchi.

const Luoghi := preload("res://nonna/luoghi.gd")
const Cammino := preload("res://nonna/cammino.gd")
const Animazioni := preload("res://nonna/animazioni.gd")
const Saluto := preload("res://nonna/saluto.gd")
const Sguardo := preload("res://nonna/sguardo.gd")
const Piedi := preload("res://nonna/piedi.gd")
const Oggetti := preload("res://nonna/oggetti.gd")
const Parlato := preload("res://nonna/parlato.gd")
const Velo := preload("res://nonna/velo.gd")
const MODELLO := "res://modelli/nonna-ninetta.glb"

const SCALA := 0.95
## la velocità a cui la clip Walking (0,8 s) non fa scivolare i piedi a velocità 1, misurata sul modello scalato
const PASSO_NATURALE := 1.735
const RIPOSO_DOPO := 180.0  ## s senza un tocco prima di sedersi al belvedere
const SECONDO_TOCCO := 40.0  ## s entro cui un altro tocco vale «vai da un'altra parte»
const GIRI := [&"GiraS45", &"GiraS90", &"GiraS135", &"GiraD45", &"GiraD90", &"GiraD135", &"Gira180"]

## la pagina del fumetto è tutta «detta» (per chi la scrive lettera per lettera: vedi caratteri_mostrati)
signal pagina_completata()

var luogo: StringName:
	get: return _cammino.luogo
var atto: StringName:
	get: return _cammino.atto
var dentro: bool:
	get: return _cammino.dentro
var in_cammino: bool:
	get: return _cammino.occupata()
var stato: StringName:
	get: return _parlato.stato

var dialoghi: Dictionary = {}
var tempo := 0.0

var _cammino := Cammino.new()
var _anim := Animazioni.new()
var _saluto := Saluto.new()
var _sguardo := Sguardo.new()
var _piedi := Piedi.new()
var _oggetti := Oggetti.new()
var _parlato := Parlato.new()
var _velo: CanvasLayer
var _modello: Node3D
var _scheletro: Skeleton3D
var _mano := -1
var _testa := -1

var _forzata: Dictionary = {}
var _passo := 1.0  ## lunghezza del passo (1 = quella della clip Walking)
var _giro_attivo := true
var _pronta := false  ## la masseria si vede
var _fermo := 0.0  ## s dall'ultimo tocco
var _sveglia_t := -10.0
var _tocco_t := -999.0
var _ultima_battuta_giro := -999.0
var _guarda_t := 0.0
var _oltre_t := 0.0
var _resto_t := 8.0  ## s prima di ripartire, dove non c'è un gesto
var _giri_di: StringName = &""
var _giri := 1
var _racconto: Array = []  ## [s che mancano, testo]: la frase del giro, detta un po' dopo la partenza


func _enter_tree() -> void:
	Gioco.nonna = self


func _exit_tree() -> void:
	if Gioco.nonna == self:
		Gioco.nonna = null


func _ready() -> void:
	dialoghi = JSON.parse_string(FileAccess.get_file_as_string("res://dati/dialoghi.json"))
	_monta_modello()
	_velo = Velo.new()
	add_child(_velo)
	_cammino.velo = _velo
	_cammino.mani_libere = _mani_libere
	_cammino.casa_pronta = func() -> bool: return Pacchi.pronto(&"casa")
	for g: StringName in GIRI:
		_cammino.piano.durate[g] = _anim.durata(g)
	_parlato.stato_cambiato.connect(_su_stato)
	_parlato.pagina_completata.connect(func() -> void: pagina_completata.emit())
	_piedi.appoggio.connect(_su_appoggio)
	Eventi.dentro_fuori.connect(_oggetti.mostra)
	Eventi.mondo_pronto.connect(func() -> void: _pronta = true)
	Eventi.passo_ricetta.connect(_su_passo_ricetta)
	Eventi.ricetta_finita.connect(_su_ricetta_finita)
	Eventi.timer_finito.connect(_su_timer)
	_oggetti.mostra(false)
	salta(&"pozzo", &"water")


func _monta_modello() -> void:
	_modello = (load(MODELLO) as PackedScene).instantiate()
	_modello.scale = Vector3.ONE * SCALA
	add_child(_modello)
	_scheletro = _modello.find_child("Skeleton3D", true, false)
	for m: MeshInstance3D in _scheletro.find_children("*", "MeshInstance3D", true, false):
		# la scatola della maglia resta quella della posa di riposo: allargata, non sparisce quando si china o si allunga
		m.custom_aabb = m.mesh.get_aabb().grow(0.8)
	_anim.prepara(_modello, _scheletro)
	_sguardo.prepara(_scheletro)
	_piedi.prepara(_scheletro, SCALA)
	_oggetti.prepara(_modello, SCALA)
	_mano = _scheletro.find_bone("mixamorig_RightHand")
	_testa = _scheletro.find_bone("mixamorig_Head")


# --- ciò che usano gli altri reparti

## Manda la nonna in un luogo a fare un atto (vuoto = quello del luogo). Se ha le mani occupate prima finisce.
func vai_a(dove: StringName, che_cosa: StringName = &"") -> void:
	if Preferenze.calmo():
		salta(dove, che_cosa)
		return
	_cammino.vai(dove, che_cosa)


## Compare subito nel luogo (movimento ridotto, prove)
func salta(dove: StringName, che_cosa: StringName = &"") -> void:
	if not Luoghi.stazioni().has(dove):
		return
	_saluto.in_corso = {}
	_anim.strati.clear()
	_forzata = {}
	_cammino.salta(dove, che_cosa)
	_anim.pila.clear()
	_anim.suona(_clip_ora(false), 0.0)
	_piedi.scorda()
	_posa(0.0)
	if Gioco.camera:
		Gioco.camera.salta_dietro()


## I luoghi dove può andare
func luoghi() -> Array[StringName]:
	var out: Array[StringName] = []
	out.assign(Luoghi.stazioni().keys())
	return out


## Dice un testo nel fumetto (e con la voce); opzioni: stato, perche, dopo (Callable)
func di(testo: String, opzioni: Dictionary = {}) -> void:
	if testo == "":
		return
	_parlato.di(testo, opzioni)
	guarda_chi_gioca(6.0)


func sta_parlando() -> bool:
	return _parlato.parla_ora()


## Finisce la pagina del fumetto o passa alla prossima
func salta_battuta() -> void:
	_parlato.salta()


## La pagina del fumetto di adesso («» = niente fumetto)
func pagina_corrente() -> String:
	return _parlato.pagina


## Quante lettere della pagina si vedono (per Label.visible_characters)
func caratteri_mostrati() -> int:
	return int(_parlato.mostrate)


func pensa(testo: String = "Fammi pensare") -> void:
	_parlato.pensa(testo)
	guarda_chi_gioca(6.0)


## Cambia stato secondo la tabella dei passaggi; false se non si può
func vai_stato(nuovo: StringName, _perche: String = "") -> bool:
	return _parlato.vai(nuovo)


## Il saluto dell'arrivo (ora, stagione, tempo, festa: vedi nonna.js saluto())
func saluto_arrivo(contesto: Dictionary) -> void:
	var ora: int = contesto.get("ora", int(Ambiente.ora * 24.0))
	var fascia := "mattina" if ora >= 5 and ora < 12 else ("pomeriggio" if ora >= 12 and ora < 18 else ("sera" if ora >= 18 and ora < 23 else "notte"))
	var parti: Array[String] = [_caso(dialoghi.saluti[fascia])]
	var festa: Dictionary = contesto.get("festa") if contesto.get("festa") is Dictionary else {}
	var meteo := str(contesto.get("tempo", ""))
	var stagione := str(contesto.get("stagione", ""))
	if festa.get("nome", "") != "":
		var titoli: Array = (festa.get("ricette", []) as Array).map(func(r: Dictionary) -> String: return r.titolo)
		if titoli.is_empty():
			parti.append("Oggi è %s." % festa.nome)
		else:
			parti.append("Oggi è %s. Nel ricettario c'è %s, che le fonti legano a questa festa." % [festa.nome, " e ".join(titoli)])
	elif dialoghi.tempo.has(meteo):
		parti.append(dialoghi.tempo[meteo])
	elif dialoghi.stagioni.has(stagione):
		parti.append(dialoghi.stagioni[stagione])
	# non interrompe: resta dov'è e continua il suo lavoro
	di(" ".join(parti), {"stato": &"SalutoContestuale"})


## Il tocco di chi gioca: prima saluta, poi cambia posto
func tocco() -> void:
	if attivita() or tempo - _sveglia_t < 0.6:
		return
	guarda_chi_gioca(4.0)
	if _parlato.base == &"AttivitaQuotidiana" and tempo - _tocco_t < SECONDO_TOCCO:
		var k := cambia()
		if k != &"":
			_tocco_t = -999.0
			var frasi: Array = dialoghi.vado.get(String(k), dialoghi.giro.get(String(k), dialoghi.tocco))
			_racconto = []
			di(_caso(frasi), {"stato": &"Interazione"})
			return
	_tocco_t = tempo
	saluta()
	di(_caso(dialoghi.tocco), {"stato": &"Interazione"})


## Saluta con la mano o col capo; rende il nome del saluto scelto
func saluta() -> StringName:
	_guarda_t = maxf(_guarda_t, 4.0)
	if _saluto.attivo() or not _forzata.is_empty() or _cammino.porta_attiva:
		return &""
	var g := _gesto_qui()
	var nel_gesto: bool = not _cammino.in_moto and g != &"" and _anim.corrente() == g
	var occhio := _occhio()
	var nome: StringName
	if nel_gesto:
		nome = &"SalutoT" if _in_intervallo("libera", _anim.voce().t, 0.0, 0.0) else &"Cenno"
	else:
		nome = &"SalutoS" if to_local(occhio).x > 0.0 else &"SalutoD"
	_saluto.comincia(_anim, _cammino.piano, nome, _anim.voce() if nel_gesto else {})
	if nome == &"SalutoT":
		var verso := atan2(occhio.x - _cammino.pos.x, occhio.z - _cammino.pos.z)
		_guarda_t = _saluto.prepara_volta(_anim, _cammino.piano, rotation.y, verso, _cammino.faccia)
	elif nome == &"Cenno":
		_oltre_t = 3.2
	return nome


## Va in un altro luogo scelto da lei; rende quale (vuoto se non può)
func cambia() -> StringName:
	if _cammino.porta_attiva or not _pronta:
		return &""
	var k := _prossimo_luogo()
	if k == &"":
		return &""
	_resto_t = 14.0 + randf() * 12.0
	_giri_di = &""
	vai_a(k, Luoghi.ATTO_GIRO.get(k, &"wait"))
	return k


## «Fammi vedere»: rifà da capo il gesto del passo
func rifai() -> void:
	guarda_chi_gioca(3.0)
	var g := _gesto_qui()
	if g != &"" and _anim.corrente() == g and not _saluto.attivo():
		_anim.ricomincia(0.5)
	Eventi.gesto.emit(&"farina", mano_destra())


## Si volta verso chi gioca per qualche secondo
func guarda_chi_gioca(secondi: float = 4.0) -> void:
	_guarda_t = maxf(_guarda_t, secondi)


## Qualcuno ha toccato o scritto: non è più sola. True se l'ha svegliata dal riposo
func attivita() -> bool:
	var riposava := _parlato.stato == &"Riposo"
	_fermo = 0.0
	if riposava:
		_sveglia_t = tempo
		di(_caso(dialoghi.sveglia), {"stato": &"SalutoContestuale"})
	return riposava


## Il giro della masseria acceso o spento
func giro(si: bool) -> void:
	_giro_attivo = si


## Ferma la nonna su un istante di una clip (prove); nome vuoto la libera
func forza_clip(nome: StringName, istante: float = 0.0) -> void:
	_forzata = {} if nome == &"" else {"nome": nome, "t": istante}
	_saluto.in_corso = {}
	if nome == &"":
		_anim.pila.clear()
	else:
		_anim.ferma_su(nome, istante)
		_piedi.scorda()
		_posa(0.0)


func testa() -> Vector3:
	return _nel_mondo(_testa)


func mano_destra() -> Vector3:
	return _nel_mondo(_mano)


## Il punto che la camera deve guardare durante il gesto di un luogo (scritto nella scena), o null
func mira_camera() -> Variant:
	var g := _gesto_qui()
	if g == &"" or _cammino.occupata() or _anim.corrente() != g or (_saluto.attivo() and _saluto.in_corso.tutto):
		return null
	var mira: Variant = _oggetti.dato(_cammino.luogo, "mira", null)
	if not mira is Array:
		return null
	# più punti nel tempo ([[t, x, y, z], …]): in cantina giù mentre è accovacciata, su quando annusa
	if mira[0] is Array:
		var t: float = _anim.voce().t
		var m: Array = mira[0]
		for e: Array in mira:
			if e[0] <= t:
				m = e
		mira = m.slice(1)
	return _oggetti.nel_mondo(_cammino.luogo, Vector3(mira[0], mira[1], mira[2]))


## Dove guarda il corpo (rad) e a che velocità cammina (m/s)
func direzione() -> float:
	return rotation.y


func velocita() -> float:
	return _cammino.v


# --- il fotogramma

func _process(delta: float) -> void:
	passo_mondo(minf(delta, 0.05))


## Un passo di «dt» secondi (le prove lo chiamano con passi fissi)
func passo_mondo(dt: float) -> void:
	if not _forzata.is_empty():
		_oggetti.ritendi_corda()
		return
	tempo += dt
	_fermo += dt
	_parlato.avanza(dt, Suoni.sta_parlando())
	_segui_cucina()
	if _fermo > RIPOSO_DOPO and _parlato.stato == &"AttivitaQuotidiana" and not sta_parlando():
		_fermo = 0.0
		di(_caso(dialoghi.riposo), {"stato": &"Riposo"})
	_saluto.avanza(dt, _anim)
	_cammino.avanza(dt)
	_giro_libero(dt)
	_racconta(dt)
	# passi più corti quando va piano (curve, casa, partenza): un piede a terra gira meno intorno a lei
	var meta_passo := lerpf(0.62, 1.0, clampf((_cammino.v - 0.45) / 0.85, 0.0, 1.0)) if _cammino.in_moto and _cammino.v > 0.0 else 1.0
	_passo = move_toward(_passo, meta_passo, dt * 0.7)
	_scegli_clip()
	_anim.avanza(dt)
	_posa(dt)


## posa: miscuglio delle clip, posto nel mondo, sguardo, piedi, oggetti
func _posa(dt: float) -> void:
	position = _cammino.pos
	rotation.y = _cammino.faccia
	if not _cammino.in_moto and _saluto.attivo() and not _saluto.in_corso.giri.is_empty():
		rotation.y = _saluto.direzione()
	_anim.applica()
	if _forzata.is_empty():
		_guarda(dt)
		# con le mani sugli oggetti il bacino non scende quasi: resta tutto dove la scena l'ha messo
		var cala := 0.015 if not _cammino.occupata() and _gesto_qui() != &"" else 0.12
		_piedi.fermi_sul_posto = not _cammino.occupata()
		_piedi.applica(maxf(dt, 0.001), position, not _cammino.dentro, cala, _passo, Vector3(sin(rotation.y), 0, cos(rotation.y)))
	_oggetti.ritendi_corda()
	if dt > 0.0 and _forzata.is_empty():
		_oggetti.annuncia(_anim.voce(), mano_destra())


func _gesto_qui() -> StringName:
	var g: Array = Luoghi.GESTO.get(_cammino.luogo, [])
	return g[0] if not g.is_empty() and g[1].has(_cammino.atto) and _anim.clip.has(g[0]) else &""


func _clip_ora(parla: bool) -> StringName:
	var p := _cammino.pezzo()
	if _cammino.in_moto and not p.is_empty() and p.tipo == &"gira":
		return p.clip if p.clip != &"" else &"Idle"
	if _cammino.occupata():
		return &"Walking"
	var g := _gesto_qui()
	if g != &"":
		return g
	if parla and (_cammino.atto == &"wait" or fmod(tempo, 6.0) / 6.0 < 0.62):
		return &"Parla"
	return Luoghi.CLIP_ATTO.get(_cammino.atto, &"Tocca")


## quanto dura il passaggio da una clip all'altra: corto fra camminata e giri a passi (i piedi devono combaciare),
## più lungo quando comincia o lascia il gesto di un luogo (il busto si china, le mani vanno agli oggetti)
func _sfuma(a: StringName, b: StringName) -> float:
	if (a == &"Walking" and GIRI.has(b)) or (GIRI.has(a) and b == &"Walking"):
		return 0.25
	var gesti := Luoghi.GESTO.values().map(func(g: Array) -> StringName: return g[0])
	if gesti.has(b):
		return 0.5
	if gesti.has(a) and b == &"Walking":
		return 0.45
	if a == &"Walking" and b == &"Idle":
		return 0.4
	return 0.35


func _scegli_clip() -> void:
	var st := _clip_ora(sta_parlando())
	var prima := _anim.corrente()
	if st != prima:
		_saluto.interrompi()
		_anim.suona(st, _sfuma(prima, st) if prima != &"" else 0.0)
	# la camminata va al passo della velocità: i piedi non scivolano
	var v := _anim.voce()
	if v.is_empty():
		return
	if v.nome == &"Walking":
		v.vel = maxf(0.06, _cammino.v / (PASSO_NATURALE * _passo))
	elif not _saluto.attivo():
		# aspettando le mani libere, un gesto lungo accelera un poco (mai durante il saluto, che lo ferma)
		v.vel = 1.35 if v.nome == _gesto_qui() and not _cammino.voluto.is_empty() and _attesa_libera() > 4.0 else 1.0


# --- gesti: quando si può lasciare il lavoro

func _in_intervallo(dato: String, t: float, prima: float, dopo: float) -> bool:
	for x: Array in _oggetti.dato(_cammino.luogo, dato, []):
		if t >= x[0] - prima and t <= x[1] + dopo:
			return true
	return false


func _mani_libere() -> bool:
	if _saluto.attivo() and _saluto.in_corso.tutto:
		return false  # finisce di salutare, poi va
	var g := _gesto_qui()
	if g == &"" or _anim.corrente() != g or (_oggetti.dato(_cammino.luogo, "libera", []) as Array).is_empty():
		return true
	return _in_intervallo("libera", _anim.voce().t, 0.0, 0.0)


func _attesa_libera() -> float:
	var t: float = _anim.voce().t
	var d := _anim.durata(_anim.corrente())
	var m := INF
	for x: Array in _oggetti.dato(_cammino.luogo, "libera", []):
		var a: float = x[0]
		m = minf(m, a - t if a >= t else a + d - t)
	return m


# --- il giro quotidiano

func _giro_libero(dt: float) -> void:
	if not _giro_attivo or not _pronta or Gioco.in_cucina or Preferenze.calmo():
		return
	if _cammino.occupata() or not _cammino.voluto.is_empty() or sta_parlando() or _saluto.attivo():
		return
	var g := _gesto_qui()
	var via := false
	if g != &"" and _anim.corrente() == g:
		# dove ha un gesto suo riparte quando l'ha finito (una volta, a volte due), mai a metà
		if _giri_di != _cammino.luogo:
			_giri_di = _cammino.luogo
			_giri = 2 if randf() < 0.35 else 1
			_anim.voce().cicli = 0
		via = _anim.voce().cicli >= _giri and _anim.voce().t < 0.9
	else:
		_resto_t -= dt
		via = _resto_t <= 0.0
	if not via:
		return
	_resto_t = 14.0 + randf() * 12.0
	_giri_di = &""
	var k := _prossimo_luogo()
	if k != &"":
		vai_a(k, Luoghi.ATTO_GIRO.get(k, &"wait"))
		if _parlato.stato == &"AttivitaQuotidiana" and tempo - _ultima_battuta_giro > 45.0 and randf() < 0.5:
			_ultima_battuta_giro = tempo
			_racconto = [3.5, _caso(dialoghi.giro.get(String(k), [""]))]


func _racconta(dt: float) -> void:
	if _racconto.is_empty():
		return
	_racconto[0] -= dt
	if _racconto[0] <= 0.0:
		var testo: String = _racconto[1]
		_racconto = []
		if _parlato.stato == &"AttivitaQuotidiana" and not sta_parlando():
			di(testo)


## dove va adesso: non dove sta e, se può, non dove stava prima; più spesso resta dalla stessa parte della porta
func _prossimo_luogo() -> StringName:
	var nodi := Luoghi.nodi()
	var qui: Dictionary = nodi.get(_cammino.luogo, {})
	var tutte: Array[StringName] = []
	for k: StringName in Luoghi.GESTO:
		if k == _cammino.luogo or (nodi[k].dentro and not Pacchi.pronto(&"casa")):
			continue
		if not qui.is_empty() and (nodi[k].p as Vector3).distance_to(qui.p) < 1.0:
			continue
		tutte.append(k)
	var nuove := tutte.filter(func(k: StringName) -> bool: return k != _cammino.prima)
	var rosa: Array = nuove if not nuove.is_empty() else tutte
	var stessa := rosa.filter(func(k: StringName) -> bool: return nodi[k].dentro == _cammino.dentro)
	var scelta: Array = stessa if not stessa.is_empty() and randf() < 0.7 else rosa
	return &"" if scelta.is_empty() else scelta[randi() % scelta.size()]


# --- lo sguardo

func _occhio() -> Vector3:
	return Gioco.camera.global_position if Gioco.camera else to_global(Vector3(0, 1.5, 3))


func _guarda(dt: float) -> void:
	var parla := sta_parlando()
	var guarda := parla or _guarda_t > 0.0
	_guarda_t = maxf(0.0, _guarda_t - dt)
	var oltre := _oltre_t > 0.0
	_oltre_t = maxf(0.0, _oltre_t - dt)
	var occhio := _occhio()
	var loc := to_local(occhio)
	var vuole := 0
	if guarda:
		vuole = 2 if oltre else (1 if absf(atan2(loc.x, loc.z)) < 1.75 else 0)
	# negli intervalli «testa» della scena la testa la muove il lavoro (la mano alla fronte, il mestolo alla bocca)
	var occupata := false
	var g := _gesto_qui()
	if vuole > 0 and g != &"" and _anim.corrente() == g and not (_saluto.attivo() and _saluto.in_corso.tutto):
		if _in_intervallo("testa", _anim.voce().t, 0.3, 0.15):
			if _saluto.attivo() and _saluto.in_corso.nome == &"Cenno":
				occupata = true
			else:
				vuole = 0
	# il «sì» mentre parla segue la voce quando c'è, se no le lettere
	var annuisce := 0.0
	if parla:
		annuisce = 0.14 * Suoni.bocca() if Suoni.sta_parlando() else 0.07 * sin(tempo * 5.5)
	var china := 0.0
	if _anim.corrente() in [&"Tocca", &"Prendi", &"Versa"]:
		china = Luoghi.TESTA_CHINA.get(_cammino.atto, 0.0)
	var cenno: bool = _saluto.attivo() and _saluto.in_corso.nome == &"Cenno" and _saluto.in_corso.t < _saluto.in_corso.dur - 0.35
	_sguardo.applica(dt, vuole, occupata, occhio, annuisce, china, cenno)


# --- che cosa succede intorno

func _su_stato(da: StringName, a: StringName) -> void:
	if a == &"Cucina":
		giro(false)
	elif a == &"AttivitaQuotidiana":
		giro(true)
	elif a == &"Riposo":
		giro(false)
		vai_a(&"belvedere", &"wait")
	Eventi.stato_nonna.emit(da, a)


func _segui_cucina() -> void:
	if Gioco.in_cucina and _parlato.base != &"Cucina":
		vai_stato(&"Cucina", "si cucina")
	elif not Gioco.in_cucina and _parlato.base == &"Cucina":
		_parlato.base = &"AttivitaQuotidiana"
		vai_stato(&"AttivitaQuotidiana", "fine della cucina")
		giro(true)


func _su_passo_ricetta(_slug: String, _indice: int, passo: Dictionary) -> void:
	attivita()
	var dove := StringName(str(passo.get("stazione", passo.get("luogo", ""))))
	var che_cosa := StringName(str(passo.get("atto", passo.get("azione", "wait"))))
	if dove != &"":
		vai_a(dove, che_cosa)


func _su_ricetta_finita(slug: String) -> void:
	vai_a(&"sala", &"plate")
	var frase := str(Ricettario.ricetta(slug).get("frase_fine", ""))
	di(frase if frase != "" else str(dialoghi.cucina.fine), {"stato": &"Spiegazione"})


func _su_timer(_slug: String) -> void:
	di(str(dialoghi.cucina.timer), {"stato": &"Spiegazione"})


func _su_appoggio(dove: Vector3) -> void:
	if not _cammino.in_moto:
		return
	Eventi.passo_nonna.emit(dove, _cammino.dentro)
	if not _cammino.dentro:
		Eventi.gesto.emit(&"passo_ghiaia", dove)


func _input(event: InputEvent) -> void:
	if (event is InputEventMouseButton or event is InputEventScreenTouch) and event.pressed:
		attivita()


func _nel_mondo(osso: int) -> Vector3:
	return _scheletro.global_transform * _scheletro.get_bone_global_pose(osso).origin


func _caso(a: Array) -> String:
	return str(a[randi() % a.size()]) if not a.is_empty() else ""
