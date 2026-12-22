extends Node
## Giocatore finto, parte 1 di 4: stato, errori del motore, diario dei guasti e delle note, foto.
## Le altre: giocatore_tasti.gd (i controlli), giocatore_mosse.gd (le mosse), giocatore_finto.gd (il giro).

const Dita := preload("res://prove/prova_giocatore_dita.gd")
const SILENZIO_MASSIMO := 4000  ## fotogrammi senza un passo del giocatore: si è piantato lui


## Raccoglie gli errori del motore mentre si gioca
class Registro extends Logger:
	var errori: Array[String] = []  ## errori di script del gioco
	var miei: Array[String] = []  ## errori di script del giocatore: la prova non vale
	var altri: Dictionary = {}  ## altri errori del motore → quante volte
	var chiusura := Mutex.new()

	func _log_error(_function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, script_backtraces: Array[ScriptBacktrace]) -> void:
		var testo := "%s:%d %s" % [file, line, rationale if rationale != "" else code]
		chiusura.lock()
		if error_type == ERROR_TYPE_SCRIPT:
			var pila := str(script_backtraces[0].format()) if not script_backtraces.is_empty() else ""
			if file.contains("prove/prova_giocatore_"):
				miei.append(testo)
			elif errori.size() < 20 and not testo in errori:
				errori.append(testo + ("\n" + pila if pila != "" else ""))
		elif error_type == ERROR_TYPE_ERROR:
			altri[testo] = int(altri.get(testo, 0)) + 1
		chiusura.unlock()


var dita: Dita
var rng := RandomNumberGenerator.new()
var seme := 1
var limite := 40000
var esplora := 120
var verboso := false
var cartella_foto := ""
var registro := Registro.new()
var conti: Dictionary = {}  ## segnale → quante volte
var guasti: Dictionary = {}  ## chiave → descrizione
var note: Dictionary = {}  ## da guardare, ma non fanno fallire
var tollerati: Dictionary = {}  ## tasto che non fa niente, e perché va bene
var premuti: Dictionary = {}
var viste: Dictionary = {}
var gesti: Dictionary = {}  ## azione → fotogrammi serviti
var diario: Array[String] = []
var azioni := 0
var obiettivo := "avvio"
var obiettivi := 0
var riusciti := 0
var _ultimo_segno := 0
var _schermi: Dictionary = {}
var _orari := RegEx.create_from_string("\\d{1,2}:\\d{2}")
var _finito := false


func _vista() -> StringName:
	return Gioco.interfaccia.vista() if Gioco.interfaccia else &""


func _dove() -> String:
	if not Gioco.interfaccia:
		return "?"
	var m := _mani()
	var extra := ""
	if m and m.gesto:
		extra = ", gesto %s" % m.gesto.passo.get("azione", "?")
	if Gioco.nonna and Gioco.nonna.dentro:
		extra += ", in casa"
	if not get_tree().get_nodes_in_group(&"sopra_tutto").is_empty():
		extra += ", con una finestrella davanti"
	var slug: String = Gioco.interfaccia.slug()
	return "%s%s (pannello %s%s)" % [_vista(), "/" + slug if slug != "" else "", Gioco.interfaccia.pannello.stato, extra]


func _mani() -> CucinaMani:
	return get_tree().get_first_node_in_group(&"cucina_mani") as CucinaMani


func _annota(testo: String) -> void:
	_segno()
	var riga := "f%d %s" % [dita.fotogramma, testo]
	diario.append(riga)
	if verboso:
		print("GIOCATORE   ", riga)


func _segno() -> void:
	_ultimo_segno = dita.fotogramma


func _guasto(chiave: String, tipo: String, testo: String) -> void:
	if guasti.has(chiave):
		return
	guasti[chiave] = "%s: %s [f%d]\n      prima: %s" % [tipo, testo, dita.fotogramma, " · ".join(diario.slice(-6))]
	print("GIOCATORE GUASTO ", guasti[chiave])


func _nota(chiave: String, testo: String) -> void:
	if note.has(chiave):
		return
	note[chiave] = testo
	print("GIOCATORE NOTA ", testo, " [f%d]" % dita.fotogramma)


## Solo con uno schermo (strumenti/giocatore.sh --foto): si disegna un fotogramma e si salva
func _foto(nome: String) -> void:
	if cartella_foto == "" or DisplayServer.get_name() == "headless":
		return
	RenderingServer.force_draw()
	get_viewport().get_texture().get_image().save_png(cartella_foto.path_join("%d-%s.png" % [seme, nome.validate_filename()]))
	await dita.aspetta(1)
