extends RefCounted
## La macchina a stati e il fumetto a pagine (nonna.js). Il fumetto lo disegna l'interfaccia: qui si decidono le pagine,
## i tempi (36 lettere al secondo, poi il tempo di leggere) e quando tornare allo stato di base.

const STATI: Array[StringName] = [&"AttivitaQuotidiana", &"SalutoContestuale", &"Cucina", &"Spiegazione", &"Interazione", &"Riposo"]
## da quale stato si può andare in quale: tutto il resto viene rifiutato
const PASSAGGI := {
	&"AttivitaQuotidiana": [&"SalutoContestuale", &"Cucina", &"Spiegazione", &"Interazione", &"Riposo"],
	&"SalutoContestuale": [&"AttivitaQuotidiana", &"Cucina", &"Spiegazione", &"Interazione"],
	&"Cucina": [&"Spiegazione", &"Interazione", &"AttivitaQuotidiana"],
	&"Spiegazione": [&"Cucina", &"AttivitaQuotidiana", &"Interazione", &"Spiegazione"],
	&"Interazione": [&"AttivitaQuotidiana", &"Cucina", &"Spiegazione", &"Interazione"],
	&"Riposo": [&"SalutoContestuale", &"AttivitaQuotidiana", &"Cucina", &"Interazione", &"Spiegazione"],
}
const LETTERE_S := 36.0
const PAGINA_MAX := 84

signal stato_cambiato(da: StringName, a: StringName)
signal pagina_completata()

var stato: StringName = &"AttivitaQuotidiana"
var base: StringName = &"AttivitaQuotidiana"
var pagina := ""
var mostrate := 0.0  ## lettere già «dette» della pagina
var scrive := false
var pensando := false

var _coda: Array[String] = []
var _attesa := 0.0
var _totale := 0
var _indice := 0
var _dopo := Callable()


func vai(nuovo: StringName) -> bool:
	if not STATI.has(nuovo):
		return false
	if nuovo != stato and not PASSAGGI[stato].has(nuovo):
		return false
	var da := stato
	stato = nuovo
	if nuovo == &"Cucina" or nuovo == &"AttivitaQuotidiana":
		base = nuovo
	stato_cambiato.emit(da, nuovo)
	return true


func _torna() -> void:
	if stato in [&"Spiegazione", &"Interazione", &"SalutoContestuale"]:
		vai(base)


## Due righe alla volta: per frasi, e le frasi lunghe spezzate a una virgola o a uno spazio
static func pagine(testo: String) -> Array[String]:
	var out: Array[String] = []
	var re := RegEx.create_from_string("\\s+")
	var pulito := re.sub(testo, " ", true).strip_edges()
	var fine := RegEx.create_from_string("[^.!?]*(?:[.!?]+(?:\\s+|$)|[.!?]+|$)")
	var frasi: Array[String] = []
	var accumulo := ""
	for m in fine.search_all(pulito):
		accumulo += m.get_string()
		# una frase finisce a punto seguito da spazio o dalla fine: «1.5» resta intero
		if accumulo.ends_with(" ") or m.get_end() >= pulito.length():
			if accumulo.strip_edges() != "":
				frasi.append(accumulo.strip_edges())
			accumulo = ""
	if accumulo.strip_edges() != "":
		frasi.append(accumulo.strip_edges())
	for resto: String in frasi:
		while resto.length() > PAGINA_MAX:
			var taglio := resto.rfind(", ", 80)
			if taglio < 30:
				taglio = resto.rfind(" ", 80)
			if taglio < 1:
				taglio = 79
			out.append(resto.substr(0, taglio + 1).strip_edges())
			resto = resto.substr(taglio + 1).strip_edges()
		if resto != "":
			out.append(resto)
	return out


func di(testo: String, opzioni: Dictionary = {}) -> void:
	if testo.strip_edges() == "":
		return
	if opzioni.has("stato"):
		vai(opzioni.stato)
	_coda = pagine(testo)
	_totale = _coda.size()
	_indice = 0
	_dopo = opzioni.get("dopo", Callable())
	pensando = false
	Eventi.discorso.emit(testo)
	_prossima()


func _prossima() -> void:
	if _coda.is_empty():
		var c_era := pagina != ""
		pagina = ""
		scrive = false
		_attesa = 0.0
		var f := _dopo
		_dopo = Callable()
		if c_era:
			Eventi.discorso_finito.emit()
		_torna()
		if f.is_valid():
			f.call()
		return
	pagina = _coda.pop_front()
	_indice += 1
	scrive = true
	mostrate = 0.0
	Eventi.battuta.emit(pagina, _indice, _totale)
	if Preferenze.calmo():
		_completa()


func _completa() -> void:
	mostrate = pagina.length()
	scrive = false
	_attesa = 1.3 + pagina.length() * 0.04
	pagina_completata.emit()


func avanza(dt: float, voce_in_corso: bool) -> void:
	if scrive:
		mostrate += dt * LETTERE_S
		if mostrate >= pagina.length():
			_completa()
	elif _attesa > 0.0:
		_attesa -= dt
		if _attesa <= 0.0:
			if voce_in_corso and _coda.is_empty():
				_attesa = 0.2  # la voce non ha finito di leggere
			else:
				_prossima()


## senza una voce da ascoltare la bocca segue il testo che si scrive: a sillabe, chiusa sulla punteggiatura
func apertura(tempo: float) -> float:
	if not scrive or pagina == "":
		return 0.0
	if pagina[mini(int(mostrate), pagina.length() - 1)] in ".,;:!?…":
		return 0.0
	return 0.04 + 0.7 * pow(sin(tempo * PI * 4.5), 2.0)


func parla_ora() -> bool:
	return scrive or (_attesa > 0.0 and not _coda.is_empty())


func salta() -> void:
	if scrive:
		_completa()
	elif pagina != "":
		_prossima()


func pensa(testo: String) -> void:
	_coda = []
	scrive = false
	_attesa = 0.0
	pagina = ""
	pensando = true
	Eventi.pensa.emit(testo)
