class_name Musica
extends Node
## Brani veri in pubblico dominio, gli stessi del gioco three.js (musica/CREDITS.md là), scaricati solo a musica
## accesa, uno alla volta. «auto» segue l'ora, la stagione e la festa; il cambio d'ora non taglia un brano a metà.
## Sul web li suona il browser (musica_web.gd): un MP3 di tre minuti suonato da Godot andrebbe decodificato tutto
## in memoria (decine di MB e uno scatto di secondi); altrove un lettore di Godot (musica_nativa.gd).

const BRANI := {
	"mare": {"nome": "Seaside Village", "autore": "Karate Studios", "file": "seaside-village.mp3", "fasi": [&"alba", &"giorno"], "stagioni": ["primavera", "estate"]},
	"bossa": {"nome": "Bossa Town", "autore": "Karate Studios", "file": "bossa-town.mp3", "fasi": [&"giorno"], "stagioni": ["primavera", "estate"]},
	"villaggio": {"nome": "Quiet Village", "autore": "Holizna", "file": "quiet-village.mp3", "fasi": [&"alba", &"tramonto", &"notte"], "stagioni": ["autunno", "inverno", "primavera"]},
	"casa": {"nome": "A Place I Call Home", "autore": "Tsorthan Grove", "file": "a-place-i-call-home.mp3", "fasi": [&"tramonto", &"notte"], "stagioni": ["autunno", "inverno"]},
	"calabrese": {"nome": "Tarantella calabrese (1923)", "autore": "Alessandro Verrecchia e Frank Di Meo", "file": "tarantella-calabrese-1923.mp3", "fasi": [&"giorno", &"tramonto"], "stagioni": ["estate", "autunno"]},
	"zampogna": {"nome": "Tarantella con zampogna (1917)", "autore": "Michele Lentine e Antonio Papariello", "file": "tarantella-zampogna-1917.mp3", "fasi": [&"giorno", &"tramonto"], "stagioni": ["inverno", "autunno"]},
}
const DISSOLVI_S := 2.0
const DISSOLVI_FASE_S := 6.0  ## fra il giorno e la notte il cambio è lento
const RIDUZIONE := 0.8  ## la musica sta un passo indietro anche al volume pieno (come nel gioco di prima)

var corrente := ""
var _motore: Node  ## musica_web.gd o musica_nativa.gd
var _volume := 0.0


func _ready() -> void:
	var motore: GDScript = load("res://audio/musica_web.gd" if OS.has_feature("web") else "res://audio/musica_nativa.gd")
	_motore = motore.new()
	_motore.finito.connect(_finito)
	add_child(_motore)
	Eventi.fase_cambiata.connect(func(_a: Variant = null) -> void: fase_nuova())


## È cambiata l'ora: in «auto», se il brano non va più bene per questa fase, si passa in dissolvenza a uno che va bene
func fase_nuova() -> void:
	if not Suoni.canali.musica.on or corrente == "" or Suoni.canali.musica.modo != "auto":
		return
	if not adatti(Ambiente.fase, Ambiente.stagione, Ambiente.festa).has(corrente):
		_suona(_scelta(), DISSOLVI_FASE_S)


## I brani adatti adesso: quelli dell'ora, e fra questi quelli della stagione se ce ne sono.
## Nei giorni di festa si balla: di giorno e al tramonto suonano le tarantelle.
static func adatti(fase: StringName, stagione: StringName, festa: StringName) -> Array[String]:
	var ora: Array[String] = []
	for k: String in BRANI:
		if BRANI[k].fasi.has(fase):
			ora.append(k)
	if ora.is_empty():
		ora.assign(BRANI.keys())
	if festa != &"" and fase in [&"giorno", &"tramonto"]:
		return ["calabrese", "zampogna"]
	var di_stagione: Array[String] = ora.filter(func(k: String) -> bool: return BRANI[k].stagioni.has(String(stagione)))
	return di_stagione if not di_stagione.is_empty() else ora


## `cambia`: si è appena scelto un altro brano
func aggiorna(cambia: bool) -> void:
	if not Suoni.canali.musica.on:
		if corrente != "":
			corrente = ""
			_motore.ferma(0.6)
		return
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


func traccia() -> Dictionary:
	return {"nome": BRANI[corrente].nome, "autore": BRANI[corrente].autore} if BRANI.has(corrente) else {}


func _scelta() -> String:
	var modo: String = Suoni.canali.musica.modo
	if BRANI.has(modo):
		return modo
	var lista := adatti(Ambiente.fase, Ambiente.stagione, Ambiente.festa)
	if lista.size() > 1:
		lista.erase(corrente)
	return lista.pick_random()


func _suona(k: String, dissolvi: float = DISSOLVI_S) -> void:
	corrente = k
	var indirizzo := Rete.gioco("musica/" + BRANI[k].file)
	_motore.suona(indirizzo, BRANI.has(Suoni.canali.musica.modo), dissolvi, _volume)
	Suoni.cambiati.emit()


func _finito() -> void:
	if Suoni.canali.musica.on and corrente != "":
		_suona(_scelta())
