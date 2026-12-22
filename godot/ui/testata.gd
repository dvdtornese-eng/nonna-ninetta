class_name PanelHeader
extends HBoxContainer
## La riga del titolo del pannello, con il tasto per tornare indietro quando la vista è dentro un'altra.

signal indietro()

const RIGHE := 2  ## il titolo sta in due righe...
const CORPO_MINIMO := 17  ## ...scrivendolo più piccolo, ma mai sotto questa grandezza: sotto va a capo ancora

var tasto: Button
var titolo: Label

var _adatta_in_corso := false


func _init() -> void:
	add_theme_constant_override(&"separation", 4)
	custom_minimum_size.y = 40
	tasto = Pezzi.bottone_icona(&"indietro", "Indietro", func() -> void: indietro.emit())
	add_child(tasto)
	titolo = Pezzi.titolo("")
	titolo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	titolo.resized.connect(_adatta)
	titolo.theme_changed.connect(_adatta)  # testo grande scelto a pagina aperta
	add_child(titolo)


func metti(testo: String, con_indietro: bool) -> void:
	titolo.text = testo
	tasto.visible = con_indietro
	_adatta()


## Il titolo non si taglia mai: se a grandezza piena passa le due righe, o una parola si spezzerebbe, si rimpicciolisce
func _adatta() -> void:
	if _adatta_in_corso or not titolo.is_inside_tree() or titolo.size.x <= 0.0:
		return
	_adatta_in_corso = true
	titolo.remove_theme_font_size_override(&"font_size")
	var pieno := titolo.get_theme_font_size(&"font_size")
	var corpo := pieno
	var font := titolo.get_theme_font(&"font")
	while corpo > CORPO_MINIMO and not _ci_sta(font, corpo):
		corpo -= 1
	if corpo < pieno:
		titolo.add_theme_font_size_override(&"font_size", corpo)
	_adatta_in_corso = false


func _ci_sta(font: Font, corpo: int) -> bool:
	for parola in titolo.text.split(" ", false):
		if font.get_string_size(parola, HORIZONTAL_ALIGNMENT_LEFT, -1, corpo).x > titolo.size.x:
			return false
	return font.get_multiline_string_size(titolo.text, HORIZONTAL_ALIGNMENT_LEFT, titolo.size.x, corpo).y <= font.get_height(corpo) * RIGHE + 1.0
