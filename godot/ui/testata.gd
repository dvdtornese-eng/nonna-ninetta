class_name PanelHeader
extends HBoxContainer
## La riga del titolo del pannello, con il tasto per tornare indietro quando la vista è dentro un'altra.

signal indietro()

var tasto: Button
var titolo: Label


func _init() -> void:
	add_theme_constant_override(&"separation", 4)
	custom_minimum_size.y = 40
	tasto = Pezzi.bottone_icona(&"indietro", "Indietro", func() -> void: indietro.emit())
	add_child(tasto)
	titolo = Pezzi.titolo("")
	titolo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	titolo.max_lines_visible = 2
	titolo.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	add_child(titolo)


func metti(testo: String, con_indietro: bool) -> void:
	titolo.text = testo
	tasto.visible = con_indietro
	# il titolo senza tasto parte allineato al contenuto
	titolo.position.x = 0.0
