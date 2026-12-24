extends Node
## La scena principale: mette insieme le parti. Ogni parte vive nella sua cartella con la sua scena e il suo pacco;
## qui c'è solo l'ordine in cui arrivano. Le scene che non esistono ancora si saltano.

## [scena, pacco, dove, bocconi]: dove = «fuori», «dentro», «mondo» (sempre visibile) o «interfaccia». I bocconi sono le cose
## pesanti delle parti che arrivano a gioco aperto, modelli (senza «-leggera») e script: si leggono prima, uno per fotogramma
const PARTI := [
	["res://ui/interfaccia.tscn", &"base", "interfaccia"],
	["res://mondo/cielo/cielo.tscn", &"fuori", "mondo"],
	["res://mondo/terra/terra.tscn", &"fuori", "fuori"],
	["res://mondo/mare/mare.tscn", &"fuori", "fuori"],
	["res://camera/camera.tscn", &"fuori", "mondo"],
	["res://nonna/nonna.tscn", &"nonna", "mondo"],
	["res://effetti/effetti.tscn", &"nonna", "mondo"],
	["res://mondo/verde/verde.tscn", &"vita", "fuori", ["vegetazione", "mondo/verde/geometrie.gd", "mondo/verde/costruttore.gd",
		"mondo/verde/verdure.gd", "mondo/verde/alberi.gd", "mondo/verde/erba.gd", "mondo/verde/piante_basse.gd", "mondo/verde/verde.gd"]],
	["res://animali/animali.tscn", &"vita", "mondo", ["asino", "cane", "gatto", "gallina", "gallo", "pulcino",
		"animali/quadrupede.gd", "animali/asino.gd", "animali/gatto.gd", "animali/pennuto.gd", "animali/animali.gd"]],
	["res://casa/casa.tscn", &"casa", "dentro", ["interni", "interni-forno", "interni-oggetti", "interni-ricordi",
		"casa/forme.gd", "casa/modello.gd", "casa/dettagli.gd", "casa/casa.gd"]],
	["res://cucina/cucina.tscn", &"casa", "mondo", ["cucina/cibo.gd", "cucina/cucina_mani.gd"]],
]

const BOCCONE_US := 4000  ## letto per tanto così, si lascia passare un fotogramma
const TIENI_S := 5.0

var _letti: Array[Resource] = []
@onready var _dove := {"fuori": %Fuori, "dentro": %Dentro, "mondo": %Mondo, "interfaccia": %Interfaccia}


func _ready() -> void:
	_misura_schermo()
	Preferenze.cambiate.connect(_misura_schermo)
	add_child((load("res://nucleo/qualita_auto.gd") as GDScript).new())
	Gioco.fuori = %Fuori
	Gioco.dentro = %Dentro
	%Dentro.position.y = Quote.INTERNI_Y
	%Dentro.visible = false
	Eventi.dentro_fuori.connect(_dentro_fuori)
	if Avvio.parametro("prova") != "":
		add_child((load("res://prove/regista.gd") as GDScript).new())
	var mancati: Array[StringName] = []
	for parte: Array in PARTI:
		if Avvio.parametro("senza").split(",").has(str(parte[0]).get_file().get_basename()):
			continue
		# un pacco che non è arrivato non si richiede a ogni sua parte: l'avviso con «Ricarica» lo dà Pacchi, una volta
		if parte[1] in mancati:
			continue
		if not await Pacchi.apri(parte[1]):
			mancati.append(parte[1])
			continue
		if parte.size() > 3:
			for boccone: String in parte[3]:
				await _a_bocconi(boccone)
		if ResourceLoader.exists(parte[0]):
			_dove[parte[2]].add_child((load(parte[0]) as PackedScene).instantiate())
			await get_tree().process_frame
		if parte[0] == "res://nonna/nonna.tscn":
			await Pacchi.prepara()
			Eventi.mondo_pronto.emit()
	Eventi.tutto_pronto.emit()
	# la casa si monta nei fotogrammi dopo: fino ad allora ciò che si è letto deve restare in memoria
	await get_tree().create_timer(TIENI_S).timeout
	_letti.clear()


## Legge un modello (o uno script) un pezzo per fotogramma: prima le immagini e i materiali che usa, poi lui, che li trova già pronti.
## Tutto insieme erano fino a due decimi di secondo col gioco fermo, proprio mentre si comincia a guardarsi intorno
func _a_bocconi(nome: String) -> void:
	var percorso := "res://" + nome if nome.ends_with(".gd") else "res://modelli/%s.glb" % nome
	var leggero := "res://modelli/%s-leggera.glb" % nome
	if Preferenze.leggera() and ResourceLoader.exists(leggero):
		percorso = leggero
	if not ResourceLoader.exists(percorso):
		return
	var inizio := Time.get_ticks_usec()
	for pezzo in _pezzi_di(percorso, {}):
		if ResourceLoader.has_cached(pezzo) or not ResourceLoader.exists(pezzo):
			continue
		_letti.append(load(pezzo))
		if Time.get_ticks_usec() - inizio > BOCCONE_US:
			await get_tree().process_frame
			inizio = Time.get_ticks_usec()


## Ciò che serve a una risorsa, dalle cose più in fondo fino a lei
static func _pezzi_di(percorso: String, visti: Dictionary) -> PackedStringArray:
	var tutti := PackedStringArray()
	visti[percorso] = true
	for voce in ResourceLoader.get_dependencies(percorso):
		# «uid::tipo::percorso», oppure il percorso da solo
		var sotto := voce.get_slice("::", 2) if voce.contains("::") else voce
		if sotto != "" and not visti.has(sotto):
			tutti.append_array(_pezzi_di(sotto, visti))
	tutti.append(percorso)
	return tutti


func _dentro_fuori(dentro: bool) -> void:
	%Dentro.visible = dentro
	%Fuori.visible = not dentro


## L'interfaccia si misura in punti (come i px del CSS); il mondo si disegna a meno pixel sui telefoni e poi si ingrandisce:
## con uno schermo a densità 3 disegnare tutto a piena misura costerebbe nove volte tanto
func _misura_schermo() -> void:
	get_window().content_scale_factor = Preferenze.densita
	# un telefono si guarda da vicino: sotto i due punti si vedono i gradini. Se non ce la fa scende qualita_auto.gd
	var tetto := (1.35 if Preferenze.telefono else 1.0) if Preferenze.leggera() else (2.0 if Preferenze.telefono else 1.75)
	get_viewport().scaling_3d_scale = minf(1.0, tetto / Preferenze.densita)
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED if Preferenze.leggera() and not Preferenze.telefono else Viewport.MSAA_2X  # 4X: stessi bordi a occhio, 20 MB in più a 1440×900
