extends RefCounted
## Il giro quotidiano: quando ha finito il lavoro di un posto ne sceglie un altro, e ogni tanto racconta dove va.
## Dipende da: luoghi e la nonna (nonna.gd).

const Luoghi := preload("res://nonna/luoghi.gd")

var attivo := true

var _n: Nonna
var _resto_t := 8.0  ## s prima di ripartire, dove non c'è un gesto
var _giri_di: StringName = &""
var _giri := 1
var _racconto: Array = []  ## [s che mancano, testo]: la frase del giro, detta un po' dopo la partenza
var _ultima_battuta := -999.0
var _visite: Dictionary = {}  ## luogo → quante volte ci è andata: dove i lavori sono due, si alternano


func prepara(nonna: Nonna) -> void:
	_n = nonna


func avanza(dt: float) -> void:
	_cammina(dt)
	_racconta(dt)


## non raccontare più la frase rimasta indietro
func zitto() -> void:
	_racconto = []


## Va in un altro luogo scelto da lei; rende quale (vuoto se non c'è)
func cambia() -> StringName:
	var k := _prossimo_luogo()
	if k == &"":
		return &""
	_resto_t = 14.0 + randf() * 12.0
	_giri_di = &""
	_n.vai_a(k, atto_di(k))
	return k


## che cosa va a fare in un luogo: una volta il lavoro di sempre, la volta dopo l'altro (se c'è)
func atto_di(k: StringName) -> StringName:
	var volta: int = _visite.get(k, 0)
	_visite[k] = volta + 1
	if Luoghi.GESTO_ALTRO.has(k) and volta % 2 == 1:
		return Luoghi.GESTO_ALTRO[k][1][0]
	return Luoghi.ATTO_GIRO.get(k, &"wait")


func _cammina(dt: float) -> void:
	if not attivo or not _n.pronta() or Gioco.in_cucina or Preferenze.calmo() or not _n.libera():
		return
	var g := _n.gesti.qui()
	var via := false
	if g != &"" and _n.clip_corrente() == g:
		# dove ha un gesto suo riparte quando l'ha finito (una volta, a volte due), mai a metà
		var voce := _n.voce_clip()
		if _giri_di != _n.luogo:
			_giri_di = _n.luogo
			_giri = 2 if randf() < 0.35 else 1
			voce.cicli = 0
		via = voce.cicli >= _giri and voce.t < 0.9
	else:
		_resto_t -= dt
		via = _resto_t <= 0.0
	if not via:
		return
	var k := cambia()
	if k != &"" and _n.stato == &"AttivitaQuotidiana" and _n.tempo - _ultima_battuta > 45.0 and randf() < 0.5:
		_ultima_battuta = _n.tempo
		var frasi: Array = _n.dialoghi.giro.get(String(k), [""])
		_racconto = [3.5, str(frasi.pick_random())]


func _racconta(dt: float) -> void:
	if _racconto.is_empty():
		return
	_racconto[0] -= dt
	if _racconto[0] <= 0.0:
		var testo: String = _racconto[1]
		_racconto = []
		if _n.stato == &"AttivitaQuotidiana" and not _n.sta_parlando():
			_n.di(testo)


## dove va adesso: non dove sta e, se può, non dove stava prima; più spesso resta dalla stessa parte della porta
func _prossimo_luogo() -> StringName:
	var nodi := Luoghi.nodi()
	var qui: Dictionary = nodi.get(_n.luogo, {})
	var tutte: Array[StringName] = []
	for k: StringName in Luoghi.GESTO:
		if k == _n.luogo or (nodi[k].dentro and not Pacchi.pronto(&"casa")):
			continue
		if not qui.is_empty() and (nodi[k].p as Vector3).distance_to(qui.p) < 1.0:
			continue
		tutte.append(k)
	var nuove := tutte.filter(func(k: StringName) -> bool: return k != _n.luogo_di_prima())
	var rosa: Array = nuove if not nuove.is_empty() else tutte
	var stessa := rosa.filter(func(k: StringName) -> bool: return nodi[k].dentro == _n.dentro)
	var scelta: Array = stessa if not stessa.is_empty() and randf() < 0.7 else rosa
	return &"" if scelta.is_empty() else scelta.pick_random()
