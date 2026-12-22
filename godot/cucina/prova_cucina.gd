extends Node3D
## La cucina a mani da sola, senza masseria: `?azione=knead&testo=…` (o --azione=…) e il regista delle prove.

@onready var _mani: CucinaMani = $CucinaMani


func _ready() -> void:
	get_window().content_scale_factor = Preferenze.densita
	get_viewport().msaa_3d = Viewport.MSAA_4X
	if Avvio.parametro("prova") != "":
		add_child((load("res://prove/regista.gd") as GDScript).new())
	Eventi.mondo_pronto.emit.call_deferred()
	prova(Avvio.parametro("azione", "knead"), Avvio.parametro("testo", ""))


func prova(azione: String, testo: String) -> void:
	_mani.comincia({"azione": azione, "testo": testo}, func() -> void: print("PROVA gesto chiuso ", azione))


## Tiene premuto il dito in un punto del piano (metri), per fotografare il gesto a metà
func tieni(x: float, z: float) -> void:
	_mani.gesto.premi(Vector3(x, _mani.gesto.piano, z))


func sposta(x: float, z: float) -> void:
	_mani.gesto.muovi(Vector3(x, _mani.gesto.piano, z))


## Come da tastiera: tasto giù o su
func tasto(giu: bool) -> void:
	_mani.tasto(giu)


func stato() -> String:
	if not _mani.gesto:
		return "nessun gesto"
	return "%.2f" % _mani.gesto.fatto
