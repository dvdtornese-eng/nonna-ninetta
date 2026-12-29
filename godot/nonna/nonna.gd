class_name Nonna
extends Node3D
## La nonna: dove sta, dove va, che gesto fa, che cosa dice. Qui c'è l'ordine di ogni fotogramma e ciò che usano gli
## altri reparti; il resto è diviso per compito (luoghi, percorso, cammino, animazioni, saluto, sguardo, piedi,
## oggetti, gesti, giro, parlato, velo). Vedi nonna/LEGGIMI.md.
## Dipende da: Quote, Ambiente, Eventi, Preferenze, Gioco, Suoni, Pacchi.

const Luoghi := preload("res://nonna/luoghi.gd")
const Accanto := preload("res://nonna/accanto.gd")
const Feste := preload("res://nonna/feste.gd")
const Richiamo := preload("res://nonna/richiamo.gd")
const Cammino := preload("res://nonna/cammino.gd")
const Animazioni := preload("res://nonna/animazioni.gd")
const Saluto := preload("res://nonna/saluto.gd")
const Sguardo := preload("res://nonna/sguardo.gd")
const Piedi := preload("res://nonna/piedi.gd")
const Respiro := preload("res://nonna/respiro.gd")
const Seduta := preload("res://nonna/seduta.gd")
const Oggetti := preload("res://nonna/oggetti.gd")
const TaglioScelta := preload("res://cucina/taglio_scelta.gd")
const Parlato := preload("res://nonna/parlato.gd")
const Velo := preload("res://nonna/velo.gd")
const Gesti := preload("res://nonna/gesti.gd")
const Giro := preload("res://nonna/giro.gd")
const Piatto := preload("res://nonna/piatto.gd")
const Viso := preload("res://nonna/viso.gd")
const Mani := preload("res://nonna/mani.gd")
const Pause := preload("res://nonna/pause.gd")
const MODELLO := "res://modelli/nonna-ninetta.glb"
const MODELLO_HD := "res://modelli/nonna-ninetta-hd.glb"  ## solo le immagini grandi, per la qualità piena

const SCALA := 0.95
const CURIOSA_M := 11.0  ## m: entro tanto si accorge di chi la guarda (la vista di partenza sta a 9,5 m)
const CURIOSA_GIRO_S := 11.0  ## s: ogni tanto…
const CURIOSA_DURA_S := 3.5  ## s: …per tanto
const CURIOSA_ANGOLO := 1.6  ## rad: anche di fianco, la vista di partenza al pozzo sta a 79°
## lavori in cui la testa è del gesto da capo a fondo ma guardare chi gioca ci sta: al pozzo non lo faceva mai
const OCCHIATA: Array[StringName] = [&"Pozzo"]
## Durante un passo di ricetta, se chi guarda le vede la schiena (al forno, al pozzo), dopo un po' di lavoro si
## volta un momento verso di lui e poi riprende (collaudo, giro 11)
const DI_SPALLE := deg_to_rad(95.0)
const SBIECO := deg_to_rad(25.0)  ## non si pianta di fronte: resta un poco di tre quarti
const VOLTA_DOPO := 5.0  ## s di lavoro prima di voltarsi la prima volta
const VOLTA_OGNI := 12.0
const VOLTA_STA := 3.0
const ALZA_NELL_ORTO := 1.05  ## chinata sulla cicoria, da sopra di lei restava solo la crocchia (collaudo, giro 13)
const SBIRCIA_DA := 1.0  ## rad: nell'orto, da quanto di lato rispetto a lei chi guarda la fa girare un poco
const ALZA_AL_TAGLIO := 0.75  ## rad (ne arrivano quattro quinti: 34°)
const RIPOSO_DOPO := 180.0  ## s senza un tocco prima di sedersi al belvedere
const RIPOSO_DURA := 75.0  ## s al belvedere: «un minuto», poi riprende il giro (prima ci restava per sempre)
## al belvedere si siede: un passo davanti al sedile di pietra, voltata al mare, arrivandoci di fianco
const SEDILE := Vector2(2.75, 33.23)  ## un dito più avanti: la schiena entrava nello schienale
const SEDILE_FIANCO := Vector2(4.2, 33.6)
## lo sgabello accanto al focolare (quando piove riposa lì): il posto davanti, di tre quarti verso la stanza
const SGABELLO := Vector2(1.19, -1.13)
const SGABELLO_VERSO := 0.6
const SGABELLO_FIANCO := Vector2(1.42, -0.79)
const SECONDO_TOCCO := 40.0  ## s entro cui un altro tocco vale «vai da un'altra parte»
const LASCIA_S := 0.8  ## s di dissolvenza, almeno, dal lavoro alla strada (dal binocolo la mano scendeva di scatto)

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
var risposta_ia := false  ## quello che sta dicendo l'ha scritto l'IA (opzione «ia» di di())
var tempo := 0.0

var _cammino := Cammino.new()
var _anim := Animazioni.new()
var _saluto := Saluto.new()
var _sguardo := Sguardo.new()
var _piedi := Piedi.new()
var _respiro := Respiro.new()
var _seduta := Seduta.new()
var _oggetti := Oggetti.new()
var _parlato := Parlato.new()
var gesti := Gesti.new()
var viso := Viso.new()
var _giro := Giro.new()
var _piatto := Piatto.new()
var mani := Mani.new()
var pause := Pause.new()
var _feste := Feste.new()
var _richiamo := Richiamo.new()  ## il braccio che si alza quando ha le mani sul lavoro
var _velo: CanvasLayer
var _modello: Node3D
var _scheletro: Skeleton3D
var _mano := -1
var _testa := -1

var _forzata: Dictionary = {}
var _passo := 1.0  ## lunghezza del passo (1 = quella della clip Walking)
var _pronta := false  ## la masseria si vede
var _fermo := 0.0  ## s dall'ultimo tocco
var _riposo_t := 0.0  ## s che sta riposando, arrivata
var _sveglia_t := -10.0
var _salto_t := -1.0  ## quando è comparsa l'ultima volta
var _tocco_t := -999.0
var _guarda_t := 0.0
var _al_passo := false  ## si sta cucinando un passo di ricetta
var _spalle_t := 0.0  ## da quanto lavora con la schiena a chi guarda
var _sosta_t := 0.0  ## s che è ferma con chi gioca vicino
var _curiosa := false  ## sta dando un'occhiata a chi gioca
var _oltre_t := 0.0
var _mani_punto := Vector3.ZERO  ## dove lavorano le mani di chi gioca
var _cenno_t := 0.0  ## s al prossimo cenno di approvazione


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
	_cammino.mani_libere = gesti.mani_libere
	_cammino.trattenuta = func() -> bool: return (_saluto.attivo() and _saluto.in_corso.tutto) or gesti.in_mano()
	_cammino.casa_pronta = func() -> bool: return Pacchi.pronto(&"casa")
	_cammino.riprova_salto = salta
	_cammino.comparsa = _comparsa
	gesti.prepara(_cammino, _anim, _saluto, _oggetti)
	gesti.polsi = func() -> Array[Vector3]: return [_nel_mondo(_scheletro.find_bone("mixamorig_LeftHand")), mano_destra()]
	_giro.prepara(self)
	_feste.prepara(self)
	pause.prepara(self)
	for g: StringName in Gesti.GIRI:
		_cammino.piano.durate[g] = _anim.durata(g)
	_parlato.stato_cambiato.connect(_su_stato)
	_parlato.pagina_completata.connect(func() -> void: pagina_completata.emit())
	_piedi.appoggio.connect(_su_appoggio)
	Eventi.battuta.connect(_su_battuta)
	Eventi.dentro_fuori.connect(_oggetti.mostra)
	Eventi.mondo_pronto.connect(func() -> void: _pronta = true)
	Eventi.passo_ricetta.connect(_su_passo_ricetta)
	Eventi.vista_cambiata.connect(_su_vista)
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
	viso.prepara(_scheletro)
	if not Preferenze.leggera():
		Pacchi.appena(&"nitido", _veste_hd)
	_anim.prepara(_modello, _scheletro)
	_sguardo.prepara(_scheletro)
	_piedi.prepara(_scheletro, SCALA)
	_respiro.prepara(_scheletro)
	_seduta.prepara(_scheletro, SCALA)
	_oggetti.prepara(_modello, SCALA)
	_piatto.prepara(self, _scheletro, _anim, _oggetti)
	_richiamo.prepara(_scheletro, _modello, _anim, _saluto)
	_mano = _scheletro.find_bone("mixamorig_RightHand")
	_testa = _scheletro.find_bone("mixamorig_Head")


## In qualità piena il viso e il grembiule prendono le immagini grandi (2048 il colore, 1024 le normali), dopo l'apertura
func _veste_hd() -> void:
	if not ResourceLoader.exists(MODELLO_HD):
		return
	var hd := (load(MODELLO_HD) as PackedScene).instantiate()
	var fonte := hd.find_child("nonna_hd", true, false) as MeshInstance3D
	var grande := fonte.mesh.surface_get_material(0) as BaseMaterial3D if fonte else null
	hd.free()
	if grande:
		viso.immagini(grande.albedo_texture, grande.normal_texture)


# --- ciò che usano gli altri reparti

## Manda la nonna in un luogo a fare un atto (vuoto = quello del luogo). Se ha le mani occupate prima finisce.
func vai_a(dove: StringName, che_cosa: StringName = &"") -> void:
	gesti.osserva = false
	_richiamo.lascia()
	_posa_piatto()
	if Preferenze.calmo():
		salta(dove, che_cosa)
		return
	# mentre si cucina chi gioca aspetta il passo: se è lontana non si fa tutta la strada a piedi
	if Gioco.in_cucina and che_cosa != &"plate":
		_cammino.sbrigati(dove, che_cosa)
	else:
		_cammino.vai(dove, che_cosa)


## ricompare in dissolvenza a due passi dalla meta: si riparte puliti (ossa, piedi, cose in mano, camera)
func _comparsa() -> void:
	_oggetti.scorda()
	mani.scorda()
	pause.scorda()
	_saluto.in_corso = {}
	_anim.strati.clear()
	_anim.pila.clear()
	_anim.suona(gesti.clip_ora(false, tempo), 0.0)
	_piedi.scorda()
	position = _cammino.pos
	rotation.y = _cammino.faccia
	if Gioco.camera:
		Gioco.camera.salta_dietro()


## Porta il piatto in sala (o al belvedere, «dove») e lo serve: è la fine di una ricetta
func servi(dove: StringName = &"sala") -> void:
	if not Luoghi.stazioni().has(dove):
		return
	vai_a(dove, &"plate")
	_piatto.comincia()
	gesti.al_posto = &""
	_feste.rimanda_piatto()


## Ricetta finita: festeggia con chi ha cucinato
func festeggia() -> void:
	_feste.festeggia()


## Un aiuto mentre si cucina: ci mette lena e incoraggia
func sprona() -> void:
	_feste.sprona()


func _posa_piatto(subito: bool = false) -> void:
	_piatto.togli(subito)
	gesti.al_posto = &""


## arrivata col piatto: in sala lo posa e lo offre, al belvedere si volta e lo porge
func _servire() -> void:
	if _piatto.fase == &"porta" and not _cammino.occupata() and _cammino.voluto.is_empty():
		if _cammino.luogo == &"sala":
			_piatto.fase = &"serve"
			gesti.al_posto = &"Serve"
		elif _cammino.luogo == &"belvedere":
			_piatto.fase = &"offre"
			gesti.al_posto = &"Idle"
			_cammino.accosta(Vector2(position.x, position.z), PI)
	elif _piatto.fase == &"serve" and _anim.corrente() == &"Serve" and _anim.voce().t >= _anim.durata(&"Serve") - 0.05:
		_piatto.fase = &"servito"
		gesti.al_posto = &"Idle"
	if _piatto.fase == &"servito" or _piatto.fase == &"offre":
		_guarda_t = maxf(_guarda_t, 1.0)


## Compare subito nel luogo (movimento ridotto, prove)
func salta(dove: StringName, che_cosa: StringName = &"") -> void:
	if not Luoghi.stazioni().has(dove):
		return
	_seduta.azzera()
	gesti.osserva = false
	_posa_piatto(true)
	_oggetti.scorda()
	mani.scorda()
	pause.scorda()
	_saluto.in_corso = {}
	_anim.strati.clear()
	_forzata = {}
	_cammino.salta(dove, che_cosa)
	_salto_t = tempo
	_anim.pila.clear()
	_anim.suona(gesti.clip_ora(false, tempo), 0.0)
	_piedi.scorda()
	_posa(0.0)
	if Gioco.camera:
		Gioco.camera.salta_dietro()


## Toglie (o rimette) gli oggetti og_* del luogo dove sta: la cucina ci mette i suoi
func nascondi_oggetti(si: bool) -> void:
	_oggetti.nascondi(luogo if si else &"")


## I luoghi dove può andare
func luoghi() -> Array[StringName]:
	var out: Array[StringName] = []
	out.assign(Luoghi.stazioni().keys())
	return out


## Dice un testo nel fumetto (e con la voce); opzioni: stato, perche, dopo (Callable), ia (risposta dell'IA)
func di(testo: String, opzioni: Dictionary = {}) -> void:
	if testo == "":
		return
	risposta_ia = bool(opzioni.get("ia", false))
	if opzioni.get("perche", "") == "gesto compiuto":
		_feste.applaudi_dopo()  # adesso è nascosta dietro le mani di chi gioca
	_parlato.di(testo, opzioni)
	# dopo: il fumetto ha già ricevuto il discorso, qui gli si dice se va segnato
	var fumetto: Object = Gioco.interfaccia.get("fumetto") if Gioco.interfaccia else null
	if risposta_ia and fumetto and fumetto.has_method("segna_ia"):
		fumetto.call("segna_ia", true)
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


## La frase della festa: «c'è» con una ricetta, «ci sono» con due (collaudo, giro 9). La registrazione: voci/testi.py
static func frase_festa(oggi: String, titoli: Array) -> String:
	if titoli.is_empty():
		return oggi + "."
	var verbo := "c'è" if titoli.size() == 1 else "ci sono"
	return "%s. Nel ricettario %s %s, che le fonti legano a questa festa." % [oggi, verbo, " e ".join(titoli)]


## Il saluto dell'arrivo (ora, stagione, tempo, festa: vedi nonna.js saluto())
func saluto_arrivo(contesto: Dictionary) -> void:
	var ora: int = contesto.get("ora", int(Ambiente.ora * 24.0))
	var fascia := "mattina" if ora >= 5 and ora < 12 else ("pomeriggio" if ora >= 12 and ora < 18 else ("sera" if ora >= 18 and ora < 23 else "notte"))
	var parti: Array[String] = [_caso(dialoghi.saluti[fascia])]
	var festa: Dictionary = contesto.get("festa") if contesto.get("festa") is Dictionary else {}
	var meteo := str(contesto.get("tempo", ""))
	var stagione := str(contesto.get("stagione", ""))
	var oggi := str(festa.get("oggi", ""))  # «Oggi è Natale», «Oggi è la vigilia di Natale», «Sono le feste di Natale»
	if oggi != "":
		var titoli: Array = (festa.get("ricette", []) as Array).map(func(r: Dictionary) -> String: return r.titolo)
		parti.append(frase_festa(oggi, titoli))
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
	viso.espressione(&"sorpresa", 0.7)  # toccata: alza gli occhi, poi sorride
	if _parlato.base == &"AttivitaQuotidiana" and tempo - _tocco_t < SECONDO_TOCCO:
		var k := cambia()
		if k != &"":
			_tocco_t = -999.0
			var frasi: Array = dialoghi.vado.get(String(k), dialoghi.giro.get(String(k), dialoghi.tocco))
			_giro.zitto()
			di(_caso(frasi), {"stato": &"Interazione"})
			return
	_tocco_t = tempo
	var frase := _caso(_giro.pioggia.frasi(&"tocco", dialoghi.tocco))
	saluta(frase)
	di(frase, {"stato": &"Interazione"})


## Saluta (mano, risata, «vieni»… o col capo); rende il nome scelto. La frase, se c'è, suggerisce il gesto
func saluta(frase: String = "") -> StringName:
	_guarda_t = maxf(_guarda_t, 4.0)
	if _saluto.attivo() or not _forzata.is_empty() or _cammino.porta_attiva:
		return &""
	var g := gesti.qui()
	var nel_gesto: bool = not _cammino.in_moto and g != &"" and _anim.corrente() == g
	var occhio := _occhio()
	var nome: StringName
	if nel_gesto and not gesti.in_intervallo("libera", _anim.voce().t, 0.0, 0.0):
		nome = &"Cenno"
	else:
		var r := _saluto.reazione(frase)
		if r != &"" and _anim.clip.has(r):
			nome = StringName(String(r) + "T") if nel_gesto else r
		elif nel_gesto:
			nome = &"SalutoT"
		else:
			nome = &"SalutoS" if to_local(occhio).x > 0.0 else &"SalutoD"
	_saluto.comincia(_anim, _cammino.piano, nome, _anim.voce() if nel_gesto else {})
	if _saluto.in_corso.tutto:
		var verso := atan2(occhio.x - _cammino.pos.x, occhio.z - _cammino.pos.z)
		_guarda_t = _saluto.prepara_volta(_anim, _cammino.piano, rotation.y, verso, _cammino.faccia)
	elif nome == &"Cenno":
		_oltre_t = 3.2
		# al lavoro il solo «sì» non si vede: alza la mano che non tiene niente
		if not _cammino.occupata():
			_richiamo.comincia(_saluto.in_corso, to_local(occhio).x > 0.0)
	return nome


## Va in un altro luogo scelto da lei; rende quale (vuoto se non può)
func cambia() -> StringName:
	if _cammino.porta_attiva or not _pronta or gesti.osserva:
		return &""
	return _giro.cambia()


## «Fammi vedere»: rifà da capo il gesto del passo
func rifai() -> void:
	guarda_chi_gioca(3.0)
	_spalle_t = 0.0
	lascia_mani()  # se stava guardando le mani di chi gioca, torna al suo posto e lo fa
	_saluto.interrompi()
	# per strada il gesto comincerà da sé all'arrivo
	if _cammino.occupata():
		return
	var g := gesti.qui()
	if g == &"":
		# luogo senza un gesto suo: ricomincia il movimento dell'atto
		g = Luoghi.CLIP_ATTO.get(_cammino.atto, &"Tocca")
		_anim.suona(g, 0.35)
	if _anim.corrente() == g:
		_anim.ricomincia(0.5)
	else:
		_anim.suona(g, 0.5)
	if g == &"Tavola":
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
		di(_caso(_giro.pioggia.frasi(&"sveglia", dialoghi.sveglia)), {"stato": &"SalutoContestuale"})
	return riposava


## Il giro della masseria acceso o spento
func giro(si: bool) -> void:
	_giro.attivo = si


func giro_acceso() -> bool:
	return _giro.attivo


func scheletro() -> Skeleton3D:
	return _scheletro


## Ferma la nonna su un istante di una clip (prove); nome vuoto la libera
func forza_clip(nome: StringName, istante: float = 0.0) -> void:
	_forzata = {} if nome == &"" else {"nome": nome, "t": istante}
	_saluto.in_corso = {}
	_oggetti.scorda()
	mani.scorda()
	pause.scorda()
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
	return gesti.mira()


## La masseria si vede e lei può muoversi
func pronta() -> bool:
	return _pronta


## Non sta camminando, parlando né salutando: può pensare a dove andare
func libera() -> bool:
	return not gesti.osserva and not _cammino.occupata() and _cammino.voluto.is_empty() and not sta_parlando() and not _saluto.attivo()


func clip_corrente() -> StringName:
	return _anim.corrente()


## La voce del miscelatore per la clip di adesso (tempo e giri fatti)
func voce_clip() -> Dictionary:
	return _anim.voce()


func luogo_di_prima() -> StringName:
	return _cammino.prima


## Dove guarda il corpo (rad) e a che velocità cammina (m/s)
func direzione() -> float:
	return rotation.y


func velocita() -> float:
	return _cammino.v


## Sta accanto a chi cucina, guarda le mani al punto dato (nel mondo) e ogni tanto approva col capo. Se è proprio lì
## davanti si fa di lato con due passi. La cucina la porta prima nel luogo (salta o vai_a), poi chiama questa.
func guarda_mani(punto: Vector3) -> void:
	_mani_punto = punto
	_cenno_t = 2.5
	if gesti.osserva:
		return
	gesti.osserva = true
	_saluto.in_corso = {}
	_anim.strati.clear()
	if _cammino.occupata():
		return
	var qui := Vector2(position.x, position.z)
	var dove: Vector2 = Accanto.posto(punto, qui, _cammino.luogo, rotation.y, dentro)
	var verso := atan2(punto.x - dove.x, punto.z - dove.y)
	_cammino.accosta(dove, verso)
	if tempo == _salto_t:  # ci è appena comparsa: non attraversa l'inquadratura camminando
		_cammino.arriva_subito(dove)
		_piedi.scorda()
		_posa(0.0)


## Torna al suo posto e al suo lavoro
func lascia_mani() -> void:
	if not gesti.osserva:
		return
	gesti.osserva = false
	if not is_nan(_cammino.faccia_fine):
		var p: Vector3 = Luoghi.nodi()[_cammino.luogo].p
		var f: float = Luoghi.stazioni()[_cammino.luogo].faccia
		_cammino.accosta(Vector2(p.x, p.z), f, Accanto.tappa(Vector2(p.x, p.z), f))


func _approva(dt: float) -> void:
	_cenno_t -= dt
	if _cenno_t <= 0.0 and not _saluto.attivo() and not _cammino.occupata():
		_cenno_t = randf_range(4.0, 6.0)
		_saluto.comincia(_anim, _cammino.piano, &"Cenno", {})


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
	viso.umore(_umore_viso())
	viso.avanza(dt, Suoni.bocca() if Suoni.sta_parlando() else _parlato.apertura(tempo), Preferenze.calmo())
	_segui_cucina()
	if _fermo > RIPOSO_DOPO and _parlato.stato == &"AttivitaQuotidiana" and not sta_parlando():
		_fermo = 0.0
		di(_caso(_giro.pioggia.frasi(&"riposo", dialoghi.riposo)), {"stato": &"Riposo"})
	_riposa(dt)
	if gesti.osserva:
		_approva(dt)
	_voltati(dt)
	_saluto.avanza(dt, _anim)
	_richiamo.avanza(dt)
	_feste.avanza()
	if _seduta.k < 0.02:  # prima si alza, poi cammina
		_cammino.avanza(dt)
	_siediti()
	_servire()
	_piatto.strato(dt)
	# le parole vanno con le mani quando non ha niente da fare con loro: non lavora, non saluta, non porta il piatto
	var lavora := gesti.qui() != &"" and _anim.corrente() == gesti.qui()
	var sinistra := lavora and gesti.sinistra_libera()
	mani.strato(dt, _anim, sta_parlando() and (not lavora or sinistra) and not _saluto.attivo() and _piatto.fase in [&"", &"servito", &"resta"], sinistra)
	_giro.avanza(dt)
	gesti.anticipa = _piatto.fase != &"porta"
	pause.avanza(dt)
	# passi più corti quando va piano (curve, casa, partenza): un piede a terra gira meno intorno a lei
	var meta_passo := lerpf(0.62, 1.0, clampf((_cammino.v - 0.45) / 0.85, 0.0, 1.0)) if _cammino.in_moto and _cammino.v > 0.0 else 1.0
	_passo = move_toward(_passo, meta_passo, dt * 0.7)
	var lavoro := _anim.corrente()
	gesti.scegli(sta_parlando(), tempo, _passo)
	# dal lavoro alla strada: braccia, schiena e ciò che ha in mano tornano su senza scatti (chinata nell'orto
	# andavano a 5 m/s)
	var ora := _anim.corrente()
	if ora != lavoro and (ora == &"Walking" or ora in Gesti.GIRI) and not (lavoro in [&"Walking", &"Idle"] or lavoro in Gesti.GIRI):
		_anim.voce().fusione = maxf(_anim.voce().fusione, LASCIA_S)
	_anim.avanza(dt)
	_posa(dt)


## posa: miscuglio delle clip, posto nel mondo, sguardo, piedi, oggetti
func _posa(dt: float) -> void:
	position = _cammino.pos
	rotation.y = _cammino.faccia
	if not _cammino.in_moto and _saluto.attivo() and not _saluto.in_corso.giri.is_empty():
		rotation.y = _saluto.direzione()
	_anim.applica()
	_richiamo.applica(_occhio())
	_oggetti.resta(gesti)
	_oggetti.riponi(_anim.peso(&"Forno"))
	_oggetti.sfoltisci()
	if _forzata.is_empty():
		if not Preferenze.calmo():
			_respiro.applica(dt, not _cammino.occupata() and gesti.qui() == &"")
		_guarda(dt)
		# con le mani sugli oggetti il bacino non scende quasi: resta tutto dove la scena l'ha messo
		var cala := 0.015 if not _cammino.occupata() and gesti.qui() != &"" else 0.12
		_piedi.fermi_sul_posto = not _cammino.occupata()
		_piedi.applica(maxf(dt, 0.001), position, not _cammino.dentro, cala, _passo, Vector3(sin(rotation.y), 0, cos(rotation.y)))
		var qui := Vector2(position.x, position.z)
		if qui.distance_to(SEDILE) > 0.6 and qui.distance_to(SGABELLO) > 0.6:
			_seduta.azzera()  # ricomparsa altrove: non ci arriva a metà seduta
		_seduta.applica(dt, _al_posto_di(_sedile()))
		# gli occhi su chi gioca; mentre guarda le mani di chi cucina, sulle mani
		viso.segui(_scheletro, _testa, _mani_punto if gesti.osserva and not sta_parlando() and not _saluto.attivo() else _occhio())
	_oggetti.ritendi_corda()
	_piatto.segui(dt)
	if dt > 0.0 and _forzata.is_empty():
		_oggetti.annuncia(_anim.voce(), mano_destra())
		gesti.annuncia(_anim.voce(), mano_destra())


## Di spalle mentre cucina un passo: ogni tanto, a mani libere, si volta verso chi guarda
func _voltati(dt: float) -> void:
	if _saluto.attivo():
		return
	var g := gesti.qui()
	if not _al_passo or g == &"" or _anim.corrente() != g or _cammino.occupata() or not _cammino.voluto.is_empty() \
			or gesti.osserva or Preferenze.calmo():
		_spalle_t = 0.0
		return
	var occhio := _occhio()
	var a := angle_difference(rotation.y, atan2(occhio.x - _cammino.pos.x, occhio.z - _cammino.pos.z))
	if absf(a) < DI_SPALLE:
		_spalle_t = 0.0
		return
	_spalle_t += dt
	if _spalle_t < VOLTA_DOPO or not gesti.mani_libere() or gesti.in_mano():
		return
	_spalle_t = VOLTA_DOPO - VOLTA_OGNI
	_guarda_t = _saluto.volta(_anim, _cammino.piano, _anim.voce(), VOLTA_STA, rotation.y, rotation.y + a - signf(a) * SBIECO, _cammino.faccia)


# --- lo sguardo

## La faccia di fondo: sorride salutando e servendo, è cordiale quando parla, concentrata sul lavoro
func _umore_viso() -> StringName:
	if _saluto.attivo() or _curiosa or _piatto.fase in [&"serve", &"offre", &"servito"]:
		return &"sorriso"
	if sta_parlando() or _guarda_t > 0.0:
		return &"cordiale"
	# al belvedere e in sala non lavora: guarda il mare, apparecchia con calma
	var lavora := not _cammino.occupata() and gesti.qui() != &"" and _anim.corrente() == gesti.qui() and not _cammino.luogo in [&"belvedere", &"sala"]
	if gesti.osserva or lavora:
		return &"concentrata"
	return &""


func _occhio() -> Vector3:
	return Gioco.camera.global_position if Gioco.camera else to_global(Vector3(0, 1.5, 3))


func _guarda(dt: float) -> void:
	var parla := sta_parlando()
	var guarda := parla or _guarda_t > 0.0
	_guarda_t = maxf(0.0, _guarda_t - dt)
	var oltre := _oltre_t > 0.0
	_oltre_t = maxf(0.0, _oltre_t - dt)
	var occhio := _occhio()
	if gesti.osserva and not parla and _guarda_t <= 0.0:
		# guarda le mani; al momento del cenno alza gli occhi su chi gioca
		guarda = true
		if not _saluto.attivo():
			occhio = _mani_punto
	var loc := to_local(occhio)
	var vuole := 0
	if guarda:
		vuole = 2 if oltre else (1 if absf(atan2(loc.x, loc.z)) < 1.75 else 0)
	# ferma, con chi gioca vicino e davanti: ogni tanto alza la testa piano verso di lui, poi torna al lavoro
	var vicino := not _cammino.occupata() and not gesti.osserva and loc.length() < CURIOSA_M and absf(atan2(loc.x, loc.z)) < CURIOSA_ANGOLO
	_sosta_t = _sosta_t + dt if vicino else 0.0
	_curiosa = not guarda and vicino and fmod(_sosta_t, CURIOSA_GIRO_S) > CURIOSA_GIRO_S - CURIOSA_DURA_S
	if _curiosa:
		vuole = 1
	# chinata nell'orto, vista di spalle o di fianco era una palla di capelli (collaudo, giro 14): piano, gira un poco
	# il capo dalla parte di chi guarda. Di fronte no: il viso si vede già, gli occhi restano sulla cicoria
	var sbircia := vuole == 0 and _anim.peso(&"Orto") > 0.5 and absf(atan2(loc.x, loc.z)) > SBIRCIA_DA
	if sbircia:
		vuole = 1
	# negli intervalli «testa» della scena la testa la muove il lavoro (la mano alla fronte, il mestolo alla bocca)
	var occupata := false
	var g := gesti.qui()
	# chiamando con la mano alzata guarda in faccia chi la chiama, anche se il lavoro terrebbe la testa
	if vuole > 0 and g != &"" and _anim.corrente() == g and not _richiamo.attivo() and not (_saluto.attivo() and _saluto.in_corso.tutto):
		if gesti.in_intervallo("testa", _anim.voce().t, 0.3, 0.15):
			if _saluto.attivo() and _saluto.in_corso.nome == &"Cenno":
				occupata = true
			elif not g in OCCHIATA:
				vuole = 0
	# nelle piccole cose la testa è loro: la mano sta al mento e ai capelli dove la testa la aspetta
	if _guarda_t <= 0.0 and gesti.pausa != &"Idle" and _anim.corrente() == gesti.pausa:
		vuole = 0
	# il «sì» mentre parla segue la voce quando c'è, se no le lettere
	var annuisce := 0.0
	if parla:
		annuisce = 0.14 * Suoni.bocca() if Suoni.sta_parlando() else 0.07 * sin(tempo * 5.5)
	var china := 0.0
	if _anim.corrente() in [&"Tocca", &"Prendi", &"Versa"]:
		china = Luoghi.TESTA_CHINA.get(_cammino.atto, 0.0)
	# al tagliere la clip la tiene così china che di lei, dall'alto, si vedeva solo la crocchia (collaudo, giro 8)
	china -= ALZA_AL_TAGLIO * _anim.peso(&"Taglia") + ALZA_NELL_ORTO * _anim.peso(&"Orto")
	var cenno: bool = _saluto.attivo() and _saluto.in_corso.nome == &"Cenno" and _saluto.in_corso.t < _saluto.in_corso.dur - 0.35
	_sguardo.applica(dt, vuole, occupata, occhio, annuisce, china, cenno, _curiosa or sbircia)


# --- che cosa succede intorno

func _su_battuta(_testo: String, _indice: int, _totale: int) -> void:
	mani.pagina()


## dove si siede a riposare: [posto davanti al sedile, direzione, passo di fianco], [] se non è il momento o il posto.
## Al belvedere sul sedile; quando piove sullo sgabello accanto al fuoco. Non con chi ha chiesto meno movimento
func _sedile() -> Array:
	if _parlato.stato != &"Riposo" or _cammino.occupata() or Preferenze.calmo():
		return []
	if _cammino.luogo == &"belvedere":
		return [SEDILE, 0.0, SEDILE_FIANCO]
	if _cammino.luogo == &"focolare" and _cammino.atto == &"sit":
		return [SGABELLO, SGABELLO_VERSO, SGABELLO_FIANCO]
	return []


## Da dove si guarda da seduta (al posto di «posto», la vista del luogo quando è in piedi)
func camera_seduta(posto: Vector3) -> Vector3:
	return Luoghi.CAMERA_SEDUTA.get(_cammino.luogo, posto) if _seduta.k > 0.5 else posto


func _al_posto_di(s: Array) -> bool:
	return not s.is_empty() and Vector2(position.x, position.z).distance_to(s[0]) < 0.12 and absf(angle_difference(rotation.y, s[1])) < 0.12


## arrivata a riposare, fa i due passi fino al sedile; di lì torna sulla strada passando di fianco
func _siediti() -> void:
	var s := _sedile()
	if not s.is_empty() and not _cammino.in_moto and Vector2(position.x, position.z).distance_to(s[0]) >= 0.12:
		_cammino.accosta(s[0], s[1], s[2])
		_cammino.rientro = s[2]


## riposato il suo minuto, si rimette in moto (e fra tre minuti si riposa di nuovo)
func _riposa(dt: float) -> void:
	if _parlato.stato != &"Riposo":
		_riposo_t = 0.0
	elif not _cammino.occupata() and not sta_parlando():
		_riposo_t += dt
		if _riposo_t >= RIPOSO_DURA:
			_fermo = 0.0
			vai_stato(&"AttivitaQuotidiana", "riposata")


func _su_stato(da: StringName, a: StringName) -> void:
	if a == &"Cucina":
		giro(false)
	elif a == &"AttivitaQuotidiana":
		giro(true)
	elif a == &"Riposo":
		giro(false)
		var dove := _giro.pioggia.dove_riposa()
		vai_a(dove, &"sit" if dove == &"focolare" else &"wait")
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
	_al_passo = true
	_spalle_t = 0.0
	_saluto.rientra()
	var dove := StringName(str(passo.get("stazione", passo.get("luogo", ""))))
	var che_cosa := StringName(str(passo.get("atto", passo.get("azione", "wait"))))
	var testo := str(passo.get("testo", ""))
	gesti.sagne = "asciug" in testo.to_lower()
	# resta finché si cucina quel passo: così anche «Fammi vedere» ritrova sul tagliere il cibo giusto
	_oggetti.sul_tagliere(TaglioScelta.scegli(testo) if che_cosa == &"cut" else &"")
	if dove == &"":
		return
	if Preferenze.calmo():
		salta(dove, che_cosa)
		return
	gesti.osserva = false
	_richiamo.lascia()
	_posa_piatto()
	_cammino.sbrigati(dove, che_cosa)


## lasciata la cucina, sul tagliere tornano le sue zucchine
func _su_vista(vista: StringName, _slug: String) -> void:
	if vista != &"cucina":
		_al_passo = false
		_oggetti.sul_tagliere(&"")


func _su_ricetta_finita(slug: String) -> void:
	_al_passo = false
	_saluto.rientra()
	# nel tardo pomeriggio di una bella giornata si mangia al belvedere, se no in sala
	var ora := Ambiente.ora * 24.0
	_piatto.cucinato(Ricettario.ricetta(slug))
	servi(&"belvedere" if ora > 17.0 and ora < 20.0 and Ambiente.tempo != &"pioggia" else &"sala")
	var frase := str(Ricettario.ricetta(slug).get("frase_fine", ""))
	di(frase if frase != "" else str(dialoghi.cucina.fine), {"stato": &"Spiegazione"})


## Il timer suona: non basta il fumetto, si volta e chiama con la mano
func _su_timer(_slug: String) -> void:
	attivita()
	saluta("Vieni")
	viso.espressione(&"sorpresa", 0.7)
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
