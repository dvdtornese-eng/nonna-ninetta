extends GutTest
## Ciò che serve alle prove dei suoni (verdi e ancora aperte): qui non ci sono prove.
## Copertura dei suoni, senza casse: ogni gesto, passo, avviso, stagione e frase della nonna ha il suo suono o la sua
## voce; nessun file resta inutilizzato; niente clic ai bordi né salti alla giunta dei cicli.
## I nomi si leggono dal codice e dai dati, così un gesto o una frase nuovi senza audio fanno fallire la prova.
## Facoltativo: NN_RICETTE=<json del ricettario intero, scritto da voci/semi.php> controlla anche ogni suo testo.
## Non giudica come suona: timbro e volumi vanno ascoltati su un telefono vero.

const INDICE := preload("res://audio/indice_voce.gd")
const EFFETTI := "res://audio/effetti/"
const RICETTE_PROVA := "res://prove/dati/ricettario.json"
## Un clic è un file che parte o finisce lontano dallo zero: si guardano i primi e gli ultimi 8 campioni
## (0,2 ms a 44,1 kHz). Più in là c'è già l'attacco vero di passi e piatti, che è secco apposta.
const BORDO := 8
const CLIC := 0.05

var _canali: Dictionary
var _sbloccato: bool
var _dentro: bool
var _stagione: StringName
var _tempo: StringName


func before_each() -> void:
	_canali = Suoni.canali.duplicate(true)
	_sbloccato = Suoni.sbloccato
	_dentro = Suoni.dentro
	_stagione = Ambiente.stagione
	_tempo = Ambiente.tempo
	Suoni.canali.effetti = {"on": true, "vol": 0.6}
	Suoni.sbloccato = true
	Suoni.effetti._quando.clear()


func after_each() -> void:
	Suoni.zitta()
	Suoni.canali = _canali
	Suoni.sbloccato = _sbloccato
	Suoni.dentro = _dentro
	Ambiente.stagione = _stagione
	Ambiente.tempo = _tempo


# ---------- che cosa chiede il codice ----------


func _sorgenti(cartella: String = "res://") -> PackedStringArray:
	var out := PackedStringArray()
	for f: String in DirAccess.get_files_at(cartella):
		if f.ends_with(".gd"):
			out.append(cartella.path_join(f))
	for d: String in DirAccess.get_directories_at(cartella):
		if d not in ["addons", "prove", "esporta", ".godot"]:
			out.append_array(_sorgenti(cartella.path_join(d)))
	return out


## Il primo gruppo di ogni corrispondenza, in tutti i file dati (senza le righe di commento)
func _trovati(schema: String, file: PackedStringArray) -> Array[String]:
	var re := RegEx.create_from_string(schema)
	var commento := RegEx.create_from_string("(?m)^\\s*#.*$")
	var out: Array[String] = []
	for f: String in file:
		for m in re.search_all(commento.sub(FileAccess.get_file_as_string(f), "", true)):
			if not out.has(m.get_string(1)):
				out.append(m.get_string(1))
	return out


func _costante(script: String, nome: String) -> Variant:
	return (load(script) as GDScript).get_script_constant_map()[nome]


## Il nome del suono che risponde a un gesto (le stesse regole di EffettiSonori.gesto)
func _suono_di(gesto: StringName) -> StringName:
	return &"versa" if gesto == &"versa_vino" else EffettiSonori.ALTRI_NOMI.get(gesto, gesto)


## Tutti i nomi che qualcuno chiede davvero: clip della nonna, chiamate scritte nel codice, animali, timer e festa
func _chiesti() -> Array[StringName]:
	var nomi: Array[StringName] = [&"timer", &"festa"]
	var momenti: Dictionary = _costante("res://nonna/oggetti.gd", "MOMENTI")
	for clip: StringName in momenti:
		for m: Array in momenti[clip]:
			nomi.append(m[1])
	for s: String in _trovati("(?:gesto\\.emit|momento|suono|suona|suona_qui|continuo|effetto)\\(\\s*&\"([a-z_]+)\"", _sorgenti()):
		nomi.append(StringName(s))
	for v: Array in (_costante("res://audio/effetti_sonori.gd", "VERSATE") as Dictionary).values():  # il getto che accompagna un gesto
		nomi.append(v[0])
	for specie: StringName in _costante("res://animali/animali.gd", "MACCHIE"):
		nomi.append(specie)
	var out: Array[StringName] = []
	for n: StringName in nomi:
		if n != &"sblocca" and not out.has(_suono_di(n)):
			out.append(_suono_di(n))
	return out


## Le frasi fisse scritte nel codice (dialoghi.json lo controlla già test_suono)
func _frasi_del_codice() -> Array[String]:
	var tutti := _sorgenti()
	var gesti := _sorgenti("res://cucina/gesti")
	var out: Array[String] = []
	out.append_array(_costante("res://cucina/cucina_mani.gd", "FRASI"))
	out.append_array(_trovati("frase_fine\\s*=\\s*\"([^\"]+)\"", gesti))
	out.append_array(_trovati("(?:nonna_dice|\\bdi)\\(\\s*\"([^\"]+)\"\\s*[,)]", tutti))
	out.append_array(_trovati("_esito\\(\"([^\"%]+)\"\\)", PackedStringArray(["res://dati/risposte.gd"])))
	out.append_array(_trovati("d\\.trovate else \"([^\"]+)\"", PackedStringArray(["res://ui/viste/proponi.gd"])))
	return out


func _ricette(percorso: String) -> Array:
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(percorso))
	return v.ricette if v is Dictionary else []


func _campioni(flusso: AudioStream, quanti: int) -> PackedVector2Array:
	var p := flusso.instantiate_playback()
	p.start(0.0)
	return p.mix_audio(1.0, quanti)


func _massimo(f: PackedVector2Array, da: int, a: int) -> float:
	var m := 0.0
	for i in range(maxi(da, 0), mini(a, f.size())):
		m = maxf(m, absf(f[i].x))
	return m


func _e_ciclo(file: String) -> bool:
	return file.begins_with("amb_") or EffettiSonori.CONTINUI.any(func(n: StringName) -> bool: return file == "%s_1.ogg" % n)
