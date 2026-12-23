extends Node
## La scena principale: mette insieme le parti. Ogni parte vive nella sua cartella con la sua scena e il suo pacco;
## qui c'è solo l'ordine in cui arrivano. Le scene che non esistono ancora si saltano.

## [scena, pacco, dove]: dove = «fuori», «dentro», «mondo» (sempre visibile) o «interfaccia»
const PARTI := [
	["res://ui/interfaccia.tscn", &"base", "interfaccia"],
	["res://mondo/cielo/cielo.tscn", &"fuori", "mondo"],
	["res://mondo/terra/terra.tscn", &"fuori", "fuori"],
	["res://mondo/mare/mare.tscn", &"fuori", "fuori"],
	["res://camera/camera.tscn", &"fuori", "mondo"],
	["res://nonna/nonna.tscn", &"nonna", "mondo"],
	["res://effetti/effetti.tscn", &"nonna", "mondo"],
	["res://mondo/verde/verde.tscn", &"vita", "fuori"],
	["res://animali/animali.tscn", &"vita", "mondo"],
	["res://casa/casa.tscn", &"casa", "dentro"],
	["res://cucina/cucina.tscn", &"casa", "mondo"],
]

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
		if ResourceLoader.exists(parte[0]):
			_dove[parte[2]].add_child((load(parte[0]) as PackedScene).instantiate())
			await get_tree().process_frame
		if parte[0] == "res://nonna/nonna.tscn":
			await Pacchi.prepara()
			Eventi.mondo_pronto.emit()
	Eventi.tutto_pronto.emit()


func _dentro_fuori(dentro: bool) -> void:
	%Dentro.visible = dentro
	%Fuori.visible = not dentro


## L'interfaccia si misura in punti (come i px del CSS); il mondo si disegna a meno pixel sui telefoni e poi si ingrandisce:
## con uno schermo a densità 3 disegnare tutto a piena misura costerebbe nove volte tanto
func _misura_schermo() -> void:
	get_window().content_scale_factor = Preferenze.densita
	var tetto := 1.0 if Preferenze.leggera() else (1.5 if Preferenze.telefono else 1.75)
	get_viewport().scaling_3d_scale = minf(1.0, tetto / Preferenze.densita)
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED if Preferenze.leggera() else Viewport.MSAA_4X
