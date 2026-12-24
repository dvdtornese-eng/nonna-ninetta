class_name TimerInCorso
extends Node
## I timer dei passi avviati, di qualunque ricetta: continuano cambiando passo o uscendo dalla cucina, suonano
## ovunque si sia e si ritrovano dopo una ricarica (dentro nn-cucina-<slug>, voce «timer»). Vive in Ricettario.

signal cambiati()  ## avviato, fermato, tolto o finito

const CHIAVE := "timer"
const OGNI := 0.25  ## secondi fra due controlli: basta per un orologio che mostra i secondi

var _timer: Dictionary = {}  ## "slug|passo" → {slug, passo, t: TimerCucina}
var _aspetta := 0.0


func _ready() -> void:
	set_process(false)


static func _chiave(slug: String, passo: int) -> String:
	return "%s|%d" % [slug, passo]


## Il timer di un passo: quello avviato, o uno nuovo fermo (che si tiene solo se parte)
func timer(slug: String, passo: int, secondi: float) -> TimerCucina:
	var v: Dictionary = _timer.get(_chiave(slug, passo), {})
	return v.t if not v.is_empty() else TimerCucina.new(secondi)


## Avvia, pausa, riprendi, rifai
func tocco(slug: String, passo: int, t: TimerCucina) -> void:
	t.tocco()
	_timer[_chiave(slug, passo)] = {"slug": slug, "passo": passo, "t": t}
	_cambiato(slug)


func azzera(slug: String, passo: int, t: TimerCucina) -> void:
	t.azzera()
	_timer.erase(_chiave(slug, passo))
	_cambiato(slug)


## Via tutti i timer di una ricetta (servita in tavola, o si ricomincia da capo)
func togli(slug: String) -> void:
	for k: String in _timer.keys():
		if _timer[k].slug == slug:
			_timer.erase(k)
	_cambiato(slug)


## Quelli avviati di una ricetta, in ordine di passo: [{slug, passo, t}]
func di(slug: String) -> Array:
	var v := _timer.values().filter(func(x: Dictionary) -> bool: return x.slug == slug)
	v.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.passo < b.passo)
	return v


## Quelli avviati di tutte le ricette, il più vicino a scadere per primo (per la Casa)
func tutti() -> Array:
	var v := _timer.values()
	v.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.t.resta() < b.t.resta())
	return v


## Rimette in piedi i timer salvati (dopo una ricarica)
func riprendi(ricette: Array) -> void:
	for r: Dictionary in ricette:
		var slug := str(r.slug)
		var salvati: Variant = CucinaSalvata.leggi(slug).get(CHIAVE)
		if not salvati is Dictionary:
			continue
		for passo: String in salvati:
			var k := _chiave(slug, int(passo))
			if salvati[passo] is Dictionary and not _timer.has(k):
				_timer[k] = {"slug": slug, "passo": int(passo), "t": TimerCucina.da_salvato(salvati[passo])}
	_sveglia()
	_attiva()
	cambiati.emit()


## Si dimentica tutto senza toccare ciò che è salvato (per le prove)
func svuota() -> void:
	_timer.clear()
	Sveglia.togli()
	set_process(false)


func _cambiato(slug: String) -> void:
	var salvati := {}
	for v: Dictionary in di(slug):
		salvati[str(v.passo)] = (v.t as TimerCucina).salva()
	# si scrive solo se la cucina di quella ricetta c'è ancora: non la si fa rinascere
	if not CucinaSalvata.leggi(slug).is_empty():
		CucinaSalvata.scrivi(slug, {CHIAVE: salvati})
	_sveglia()
	_attiva()
	cambiati.emit()


## Con la scheda nascosta il gioco è fermo: la pagina suona per il timer più vicino
func _sveglia() -> void:
	var primo := {}
	for v: Dictionary in _timer.values():
		if v.t.stato == &"corre" and (primo.is_empty() or v.t.resta() < primo.t.resta()):
			primo = v
	if primo.is_empty():
		Sveglia.togli()
	else:
		Sveglia.metti(primo.t.resta(), "Tempo! " + _nome(primo.slug))


func _attiva() -> void:
	set_process(_timer.values().any(func(v: Dictionary) -> bool: return v.t.stato == &"corre"))


func _process(delta: float) -> void:
	_aspetta -= delta
	if _aspetta > 0.0:
		return
	_aspetta = OGNI
	controlla()


## Fa suonare quelli arrivati in fondo
func controlla() -> void:
	for v: Dictionary in _timer.values():
		if v.t.scaduto():
			_suona(v.slug, v.passo)
			_cambiato(v.slug)


func _suona(slug: String, passo: int) -> void:
	Ponte.vibra(900)
	Ponte.annuncia("Tempo! %s, passo %d." % [_nome(slug), passo + 1], true)
	Eventi.avviso.emit("Tempo! %s, passo %d." % [_nome(slug), passo + 1])
	Eventi.timer_finito.emit(slug)  # il suono e le parole della nonna partono da qui


func _nome(slug: String) -> String:
	return str(Ricettario.ricetta(slug).get("titolo", "La cucina"))
