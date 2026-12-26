class_name Musica
extends Node
## I brani stanno in apps/nonna-ninetta/musica/ (CREDITS.md là): quattro composti per questo gioco (brani.py) e
## sei in pubblico dominio, scaricati solo a musica accesa, uno alla volta. «auto» segue l'ora e la stagione e fra
## un brano e l'altro lascia respirare la masseria; il cambio d'ora non taglia un brano a metà.
## Sul web li suona il browser (musica_web.gd): un MP3 di tre minuti suonato da Godot andrebbe decodificato tutto
## in memoria (decine di MB e uno scatto di secondi); altrove un lettore di Godot (musica_nativa.gd).

const _TUTTE := ["primavera", "estate", "autunno", "inverno"]
const BRANI := {
	"alba": {"nome": "Alba in masseria", "autore": "Nonna Ninetta", "file": "alba-in-masseria.mp3", "fasi": [&"alba", &"giorno"], "stagioni": _TUTTE},
	"pizzica": {"nome": "Pizzica della nonna", "autore": "Nonna Ninetta", "file": "pizzica-della-nonna.mp3", "fasi": [&"giorno", &"tramonto"], "stagioni": _TUTTE},
	"serenata": {"nome": "Serenata sotto la pergola", "autore": "Nonna Ninetta", "file": "serenata-sotto-la-pergola.mp3", "fasi": [&"tramonto", &"notte"], "stagioni": _TUTTE},
	"barchetta": {"nome": "Barchetta al tramonto", "autore": "Nonna Ninetta", "file": "barchetta-al-tramonto.mp3", "fasi": [&"tramonto", &"notte"], "stagioni": _TUTTE},
	"mare": {"nome": "Seaside Village", "autore": "Karate Studios", "file": "seaside-village.mp3", "fasi": [&"alba", &"giorno"], "stagioni": ["primavera", "estate"]},
	"bossa": {"nome": "Bossa Town", "autore": "Karate Studios", "file": "bossa-town.mp3", "fasi": [&"giorno"], "stagioni": ["primavera", "estate"]},
	"villaggio": {"nome": "Quiet Village", "autore": "Holizna", "file": "quiet-village.mp3", "fasi": [&"alba", &"giorno", &"tramonto", &"notte"], "stagioni": ["autunno", "inverno", "primavera"]},
	"casa": {"nome": "A Place I Call Home", "autore": "Tsorthan Grove", "file": "a-place-i-call-home.mp3", "fasi": [&"tramonto", &"notte"], "stagioni": ["autunno", "inverno"]},
	"natale": {"nome": "Pastorale di Natale", "autore": "Nonna Ninetta", "file": "pastorale-di-natale.mp3", "fasi": [&"alba", &"giorno", &"tramonto", &"notte"], "stagioni": ["inverno"], "festa": "natale"},
	"calabrese": {"nome": "Tarantella calabrese (1923)", "autore": "Alessandro Verrecchia e Frank Di Meo", "file": "tarantella-calabrese-1923.mp3", "fasi": [&"giorno", &"tramonto"], "stagioni": ["estate", "autunno"], "a_mano": true},
	"zampogna": {"nome": "Tarantella con zampogna (1917)", "autore": "Michele Lentine e Antonio Papariello", "file": "tarantella-zampogna-1917.mp3", "fasi": [&"giorno", &"tramonto"], "stagioni": ["inverno", "autunno"], "a_mano": true},
}
const DISSOLVI_S := 2.0
const RIPROVA_S := 20.0  ## se un brano non arriva
const DISSOLVI_FASE_S := 6.0  ## fra il giorno e la notte il cambio è lento
const RIDUZIONE := 0.8  ## la musica sta un passo indietro anche al volume pieno (come nel gioco di prima)
const RESPIRO_S := 12.0  ## fra un brano e l'altro, in «auto», restano solo i suoni della masseria

signal canzone_scelta()

var _caso := RandomNumberGenerator.new()  ## suo: non sposta le scelte del gioco (le prove fissano il seme)
var corrente := ""
var tua := {}  ## la canzone di chi gioca: {"url": blob:…, "nome"}. Sta solo in questo dispositivo, fino alla chiusura
var _scelta_js: JavaScriptObject  ## la richiamata del selettore va tenuta viva
var _motore: Node  ## musica_web.gd o musica_nativa.gd
var _volume := 0.0
var respiro_s := RESPIRO_S  ## le prove lo accorciano
var _ultimi: Array[String] = []  ## gli ultimi due suonati: in «auto» non tornano subito
var _turno := 0  ## cambia a ogni brano avviato: un'attesa di prima non deve più far niente
var _in_respiro := false  ## fra due brani: non suona niente e il cambio d'ora aspetta


func _ready() -> void:
	var motore: GDScript = load("res://audio/musica_web.gd" if OS.has_feature("web") else "res://audio/musica_nativa.gd")
	_motore = motore.new()
	_motore.finito.connect(_finito)
	if _motore.has_signal(&"mancato"):
		_motore.connect(&"mancato", _mancato)
	add_child(_motore)
	Eventi.fase_cambiata.connect(func(_a: Variant = null) -> void: fase_nuova())


## È cambiata l'ora: in «auto», se il brano non va più bene per questa fase, si passa in dissolvenza a uno che va bene
func fase_nuova() -> void:
	if not Suoni.canali.musica.on or corrente == "" or _in_respiro or Suoni.canali.musica.modo != "auto":
		return
	if not adatti(Ambiente.fase, Ambiente.stagione, Ambiente.festa).has(corrente):
		_suona(_scelta(), DISSOLVI_FASE_S)


## I brani adatti adesso: quelli dell'ora, e fra questi quelli della stagione se ce ne sono. I due dischi del 1917 e
## del 1923 frusciano molto più degli altri: restano da scegliere a mano. (Prima, per tutto il periodo di Natale,
## di giorno e al tramonto suonavano solo loro.)
static func adatti(fase: StringName, stagione: StringName, festa: StringName = &"") -> Array[String]:
	var ora: Array[String] = []
	for k: String in BRANI:
		if BRANI[k].fasi.has(fase) and not BRANI[k].get("a_mano", false) and BRANI[k].get("festa", String(festa)) == String(festa):
			ora.append(k)
	if ora.is_empty():
		ora.assign(BRANI.keys())
	var di_stagione: Array[String] = ora.filter(func(k: String) -> bool: return BRANI[k].stagioni.has(String(stagione)))
	return di_stagione if not di_stagione.is_empty() else ora


## `cambia`: si è appena scelto un altro brano
func aggiorna(cambia: bool) -> void:
	if not Suoni.canali.musica.on:
		if corrente != "":
			corrente = ""
			_in_respiro = false
			_motore.ferma(0.6)
		return
	if corrente == "file":
		_motore.ripeti(_ripeti())
	if not Suoni.sbloccato or (corrente != "" and not cambia):
		return
	_suona(_scelta())


func volume(v: float) -> void:
	_volume = v * RIDUZIONE
	_motore.volume(_volume)


func pausa(si: bool) -> void:
	_motore.pausa(si)


## Dentro un tocco o un clic: il browser lascia preparare i lettori
func gesto() -> void:
	if _motore.has_method(&"gesto"):
		_motore.gesto()


## Apre il selettore di file del dispositivo (solo nel browser): il file non parte per nessun server
func scegli_canzone() -> void:
	if not OS.has_feature("web"):
		return
	_scelta_js = JavaScriptBridge.create_callback(func(a: Array) -> void:
		var parti := str(a[0]).split("\n", true, 1)
		if parti.size() == 2:
			tua_canzone(parti[0], parti[1]))
	JavaScriptBridge.get_interface("NinettaPonte").scegliCanzone(_scelta_js)


func tua_canzone(url: String, nome: String) -> void:
	tua = {"url": url, "nome": nome.get_basename()}
	corrente = ""  # anche se era già la tua: è un file nuovo
	Suoni.imposta("musica", "on", true)
	Suoni.imposta("musica", "modo", "file")
	canzone_scelta.emit()


func _ripeti() -> bool:
	return bool(Suoni.canali.musica.get("ripeti", true))


func traccia() -> Dictionary:
	if _in_respiro:
		return {}
	if corrente == "file":
		return {"nome": tua.nome, "autore": "la tua canzone"}
	return {"nome": BRANI[corrente].nome, "autore": BRANI[corrente].autore} if BRANI.has(corrente) else {}


func _scelta() -> String:
	var modo: String = Suoni.canali.musica.modo
	if BRANI.has(modo) or (modo == "file" and not tua.is_empty()):
		return modo
	var lista := adatti(Ambiente.fase, Ambiente.stagione, Ambiente.festa)
	for k: String in lista:
		if BRANI[k].has("festa") and not _ultimi.has(k):
			return k  # nelle feste il suo brano viene per primo e torna uno ogni tre
	for i in range(_ultimi.size() - 1, -1, -1):  # prima il più recente
		if lista.size() > 1:
			lista.erase(_ultimi[i])
	return lista[_caso.randi() % lista.size()]


func _suona(k: String, dissolvi: float = DISSOLVI_S) -> void:
	corrente = k
	_in_respiro = false
	_turno += 1
	_ultimi.erase(k)
	_ultimi.append(k)
	if _ultimi.size() > 2:
		_ultimi.pop_front()
	if k == "file":
		_motore.suona(tua.url, _ripeti(), dissolvi, _volume)
	else:
		_motore.suona(Rete.gioco("musica/" + BRANI[k].file), BRANI.has(Suoni.canali.musica.modo), dissolvi, _volume)
	Suoni.cambiati.emit()


## Il brano non è arrivato: si riprova più tardi, magari con la rete tornata
func _mancato() -> void:
	corrente = ""
	get_tree().create_timer(RIPROVA_S).timeout.connect(aggiorna.bind(false))


func _finito() -> void:
	if corrente == "file":
		Suoni.imposta("musica", "modo", "auto")  # «ripeti» spento: finita la tua, torna la musica della masseria
		return
	if not Suoni.canali.musica.on or corrente == "":
		return
	if Suoni.canali.musica.modo != "auto":
		_suona(_scelta())
		return
	_motore.ferma(0.1)  # sennò, tornando sulla scheda, il brano finito ripartirebbe
	_in_respiro = true
	Suoni.cambiati.emit()
	var turno := _turno
	get_tree().create_timer(respiro_s).timeout.connect(func() -> void:
		if turno == _turno and Suoni.canali.musica.on and corrente != "":
			_suona(_scelta()))
