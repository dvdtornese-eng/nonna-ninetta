class_name TimerCucina
extends RefCounted
## Il timer di un passo. Conta con l'orologio, non con i fotogrammi: se la scheda va in secondo piano il browser
## ferma il gioco, ma al ritorno il tempo è giusto. Stati: ferma, corre, pausa, finito.

var totale := 0.0  ## secondi
var stato: StringName = &"ferma"
var orologio: Callable = func() -> float: return Time.get_unix_time_from_system()  ## le prove lo cambiano

var _resta := 0.0
var _fine := 0.0


func _init(secondi: float = 0.0) -> void:
	totale = secondi
	_resta = secondi


func resta() -> float:
	return maxf(0.0, _fine - float(orologio.call())) if stato == &"corre" else _resta


## Ciò che serve a ritrovarlo dopo una ricarica: la fine in secondi dall'epoca, non il conto alla rovescia
func salva() -> Dictionary:
	return {"stato": String(stato), "tot": totale, "resta": _resta, "fine": _fine}


static func da_salvato(d: Dictionary) -> TimerCucina:
	var t := TimerCucina.new(float(d.get("tot", 0)))
	t.stato = StringName(str(d.get("stato", "ferma")))
	t._resta = float(d.get("resta", t.totale))
	t._fine = float(d.get("fine", 0))
	return t


## Il tasto grande: Avvia, Pausa, Riprendi o Rifai secondo lo stato
func tocco() -> void:
	match stato:
		&"corre":
			_resta = resta()
			stato = &"pausa"
		&"pausa":
			_fine = float(orologio.call()) + _resta
			stato = &"corre"
		_:
			_fine = float(orologio.call()) + totale
			stato = &"corre"


func azzera() -> void:
	_resta = totale
	stato = &"ferma"


## Da chiamare spesso: torna true una volta sola, quando il tempo è finito
func scaduto() -> bool:
	if stato == &"corre" and resta() <= 0.0:
		_resta = 0.0
		stato = &"finito"
		return true
	return false


func etichetta() -> String:
	return {&"ferma": "Avvia", &"corre": "Pausa", &"pausa": "Riprendi", &"finito": "Rifai"}[stato]


func descrizione() -> String:
	return "Timer di %s: %s" % [Formati.secondi(int(totale)), {&"ferma": "fermo", &"corre": "in corso", &"pausa": "in pausa", &"finito": "finito"}[stato]]
