extends SceneTree
## Scrive res://ui/tema.tres. Si rilancia quando cambia un colore o una misura:
##   godot --headless --path . -s res://ui/genera_tema.gd

# Colori della carta e della terracotta (parenti di stile.css, con più contrasto)
const CARTA := Color("f6ecd3")  ## fondo del pannello
const FOGLIO := Color("fffaec")  ## riquadri e tasti chiari
const PIETRA := Color("eadbb0")  ## fondi incassati
const BORDO := Color("e0cc9a")
const PIETRA_SCURA := Color("a8854a")
const INCHIOSTRO := Color("2a2016")
const TENUE := Color("62523a")
const TERRA := Color("a8492a")  ## terracotta: l'azione principale
const TERRA_SCURA := Color("8a3920")
const MARE := Color("1d5a73")
const NOTTE := Color("0f3646")
const ULIVO := Color("56653a")
const FICO := Color("b02f5a")
const OMBRA := Color(0.16, 0.1, 0.03, 0.16)
const Stile := preload("res://ui/stile_atlante.gd")

var t := Theme.new()
var _testo: Font
var _medio: Font
var _grasso: Font
var _titolo: Font
var _mano: Font
var _numero: Font


func _init() -> void:
	_caratteri()
	t.default_font = _testo
	t.default_font_size = 16
	_etichette()
	_bottoni()
	_campi()
	_riquadri()
	_scorrimento()
	var errore := ResourceSaver.save(t, "res://ui/tema.tres")
	print("tema.tres: ", error_string(errore))
	quit(0 if errore == OK else 1)


func _carattere(nome: String, ripieghi: Array[Font] = [], opzioni := {}) -> FontVariation:
	var f := FontVariation.new()
	f.base_font = load("res://ui/font/%s.woff2" % nome)
	f.fallbacks = ripieghi
	if not opzioni.is_empty():
		f.opentype_features = opzioni
	return f


func _caratteri() -> void:
	var figtree: Font = load("res://ui/font/figtree-latin-400-normal.woff2")
	_testo = _carattere("figtree-latin-400-normal")
	_medio = _carattere("figtree-latin-600-normal", [figtree])
	_grasso = _carattere("figtree-latin-700-normal", [figtree])
	_titolo = _carattere("gloock-latin-400-normal", [figtree])
	_mano = _carattere("kalam-latin-400-normal", [figtree])
	# cifre tutte larghe uguali: ora e timer non ballano
	_numero = _carattere("figtree-latin-700-normal", [figtree], {TextServerManager.get_primary_interface().name_to_tag("tnum"): 1})


## Un riquadro (StileAtlante: di fila costano una chiamata di disegno sola). Senza niente da vedere è vuoto:
## un riquadro trasparente si disegnava lo stesso e spezzava le chiamate
func _scatola(fondo: Color, raggio: int, margine := Vector2(12, 8), bordo := Color.TRANSPARENT, spessore := 0, ombra := 0, giu := 0) -> StyleBox:
	var s: StyleBox
	if fondo.a == 0.0 and (spessore == 0 or bordo.a == 0.0) and ombra == 0:
		s = StyleBoxEmpty.new()
	else:
		var a: StileAtlante = Stile.new()
		a.fondo = fondo
		a.raggio = raggio
		a.orlo = bordo
		a.spessore = spessore
		a.ombra = ombra
		a.ombra_giu = giu
		a.colore_ombra = OMBRA
		s = a
	s.content_margin_left = margine.x
	s.content_margin_right = margine.x
	s.content_margin_top = margine.y
	s.content_margin_bottom = margine.y
	return s


## L'anello del fuoco resta di StyleBoxFlat: se ne vede uno alla volta, e solo a chi usa la tastiera
func _fuoco(raggio: int, colore := FICO) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.draw_center = false
	s.set_corner_radius_all(raggio + 3)
	s.set_content_margin_all(0)
	s.border_color = colore
	s.set_border_width_all(3)
	s.set_expand_margin_all(3)
	s.corner_detail = 8
	return s


func _variante(nome: StringName, base: StringName) -> void:
	t.set_type_variation(nome, base)


func _etichetta(nome: StringName, carattere: Font, misura: int, colore: Color, interlinea := 2) -> void:
	_variante(nome, &"Label")
	t.set_font(&"font", nome, carattere)
	t.set_font_size(&"font_size", nome, misura)
	t.set_color(&"font_color", nome, colore)
	t.set_constant(&"line_spacing", nome, interlinea)


func _etichette() -> void:
	t.set_color(&"font_color", &"Label", INCHIOSTRO)
	_etichetta(&"Titolo", _titolo, 22, INCHIOSTRO, -3)
	_etichetta(&"Sottotitolo", _titolo, 19, TERRA_SCURA, -1)
	_etichetta(&"Testo", _testo, 16, INCHIOSTRO)
	_etichetta(&"Muto", _testo, 14, TENUE)
	_etichetta(&"Piccolo", _medio, 13, TENUE)
	_etichetta(&"Mano", _mano, 18, INCHIOSTRO, -5)
	_etichetta(&"Numero", _numero, 18, INCHIOSTRO)
	_etichetta(&"Chiaro", _medio, 14, FOGLIO)
	_etichetta(&"Sopra", _grasso, 12, FICO)  # il nome sopra il fumetto, le etichette delle sezioni
	_etichetta(&"Forte", _grasso, 16, INCHIOSTRO)
	_etichetta(&"Ingresso", _titolo, 46, FOGLIO, -6)
	_etichetta(&"IngressoSotto", _mano, 22, FOGLIO)
	for v: StringName in [&"Ingresso", &"IngressoSotto"]:
		t.set_color(&"font_outline_color", v, Color(NOTTE, 0.55))
		t.set_constant(&"outline_size", v, 10)
		t.set_color(&"font_shadow_color", v, Color(NOTTE, 0.45))
		t.set_constant(&"shadow_offset_y", v, 3)


## Un bottone con i suoi stati; `stati` = [normale, sopra, premuto] e colore del testo per normale e premuto
func _bottone(nome: StringName, fondi: Array, testi: Array, raggio: int, margine: Vector2, ombra := 0, bordo := Color.TRANSPARENT, spessore := 0) -> void:
	if nome != &"Button":
		_variante(nome, &"Button")
	var normale := _scatola(fondi[0], raggio, margine, bordo, spessore, ombra, 2 if ombra > 0 else 0)
	var sopra := _scatola(fondi[1], raggio, margine, bordo, spessore, ombra + 2 if ombra > 0 else 0, 3 if ombra > 0 else 0)
	var premuto := _scatola(fondi[2], raggio, margine, bordo, spessore)
	var spento := _scatola(Color(fondi[0], fondi[0].a * 0.45), raggio, margine, Color(bordo, bordo.a * 0.5), spessore)
	t.set_stylebox(&"normal", nome, normale)
	t.set_stylebox(&"hover", nome, sopra)
	t.set_stylebox(&"pressed", nome, premuto)
	t.set_stylebox(&"hover_pressed", nome, premuto)
	t.set_stylebox(&"disabled", nome, spento)
	t.set_stylebox(&"focus", nome, _fuoco(raggio))
	for c: StringName in [&"font_color", &"font_hover_color", &"font_focus_color", &"icon_normal_color", &"icon_hover_color", &"icon_focus_color"]:
		t.set_color(c, nome, testi[0])
	for c: StringName in [&"font_pressed_color", &"font_hover_pressed_color", &"icon_pressed_color", &"icon_hover_pressed_color"]:
		t.set_color(c, nome, testi[1])
	t.set_color(&"font_disabled_color", nome, Color(testi[0], 0.65))
	t.set_color(&"icon_disabled_color", nome, Color(testi[0], 0.65))
	t.set_font(&"font", nome, _medio)
	t.set_font_size(&"font_size", nome, 15)
	t.set_constant(&"h_separation", nome, 8)
	t.set_constant(&"icon_max_width", nome, 20)


func _bottoni() -> void:
	_bottone(&"Button", [FOGLIO, Color("ffffff"), PIETRA], [INCHIOSTRO, INCHIOSTRO], 14, Vector2(14, 9), 3, BORDO, 1)
	_bottone(&"Velato", [FOGLIO, Color("ffffff"), PIETRA], [INCHIOSTRO, INCHIOSTRO], 14, Vector2(14, 9), 3, BORDO, 1)
	_bottone(&"Pieno", [TERRA, Color("b85332"), TERRA_SCURA], [FOGLIO, FOGLIO], 14, Vector2(18, 10), 5)
	t.set_font(&"font", &"Pieno", _grasso)
	t.set_font_size(&"font_size", &"Pieno", 16)
	_bottone(&"Link", [Color.TRANSPARENT, Color(MARE, 0.08), Color(MARE, 0.16)], [MARE, MARE], 12, Vector2(8, 8))
	_bottone(&"Chip", [FOGLIO, Color("ffffff"), ULIVO], [INCHIOSTRO, FOGLIO], 22, Vector2(14, 8), 0, BORDO, 1)
	t.set_font_size(&"font_size", &"Chip", 14)
	# i tasti minori della scheda, in una riga sola: figura sopra e una parola sotto
	_bottone(&"Tessera", [FOGLIO, Color("ffffff"), ULIVO], [INCHIOSTRO, FOGLIO], 14, Vector2(1, 5), 0, BORDO, 1)
	t.set_font_size(&"font_size", &"Tessera", 12)
	t.set_constant(&"h_separation", &"Tessera", 1)
	_bottone(&"Icona", [Color.TRANSPARENT, Color(INCHIOSTRO, 0.07), Color(INCHIOSTRO, 0.14)], [INCHIOSTRO, TERRA], 22, Vector2(10, 10))
	t.set_constant(&"icon_max_width", &"Icona", 22)
	# barra in alto: pillole scure semitrasparenti sopra la scena
	_bottone(&"Barra", [Color(NOTTE, 0.82), Color(NOTTE, 0.94), Color(MARE, 0.95)], [FOGLIO, FOGLIO], 22, Vector2(12, 8), 4, Color(1, 0.96, 0.85, 0.16), 1)
	t.set_font_size(&"font_size", &"Barra", 14)
	t.set_stylebox(&"focus", &"Barra", _fuoco(22, Color("ffd45c")))
	_bottone(&"BarraStretta", [Color(NOTTE, 0.82), Color(NOTTE, 0.94), Color(MARE, 0.95)], [FOGLIO, FOGLIO], 22, Vector2(7, 8), 4, Color(1, 0.96, 0.85, 0.16), 1)
	t.set_font_size(&"font_size", &"BarraStretta", 14)
	t.set_constant(&"h_separation", &"BarraStretta", 4)
	t.set_constant(&"icon_max_width", &"BarraStretta", 18)
	t.set_stylebox(&"focus", &"BarraStretta", _fuoco(22, Color("ffd45c")))
	# schede del pannello: icona sopra, nome sotto
	_bottone(&"Scheda", [Color.TRANSPARENT, Color(FOGLIO, 0.6), FOGLIO], [TENUE, TERRA_SCURA], 12, Vector2(2, 2))
	t.set_font_size(&"font_size", &"Scheda", 12)
	t.set_constant(&"h_separation", &"Scheda", 0)
	t.set_constant(&"icon_max_width", &"Scheda", 20)
	var accesa: StileAtlante = t.get_stylebox(&"pressed", &"Scheda")
	accesa.ombra = 3
	accesa.ombra_giu = 1
	# voce di un elenco (menu «Dove va la nonna»)
	_bottone(&"Voce", [Color.TRANSPARENT, PIETRA, Color("ddc98f")], [INCHIOSTRO, INCHIOSTRO], 10, Vector2(12, 8))
	# le tessere dei luoghi: icona disegnata sopra, nome sotto
	_bottone(&"Luogo", [FOGLIO, Color("ffffff"), PIETRA], [INCHIOSTRO, INCHIOSTRO], 14, Vector2(6, 6), 3, BORDO, 1)
	t.set_font_size(&"font_size", &"Luogo", 13)
	t.set_constant(&"h_separation", &"Luogo", 2)
	t.set_constant(&"icon_max_width", &"Luogo", 26)
	for c: StringName in [&"icon_normal_color", &"icon_hover_color", &"icon_focus_color"]:
		t.set_color(c, &"Luogo", TERRA_SCURA)
	# il tasto trasparente sopra una carta intera
	_bottone(&"SopraCarta", [Color.TRANSPARENT, Color(1, 0.95, 0.8, 0.12), Color(0.3, 0.15, 0.02, 0.1)], [INCHIOSTRO, INCHIOSTRO], 16, Vector2.ZERO)
	_bottone(&"Interruttore", [Color.TRANSPARENT, Color.TRANSPARENT, Color.TRANSPARENT], [INCHIOSTRO, INCHIOSTRO], 18, Vector2.ZERO)


func _campi() -> void:
	t.set_stylebox(&"normal", &"LineEdit", _scatola(FOGLIO, 14, Vector2(14, 10), BORDO, 2))
	t.set_stylebox(&"focus", &"LineEdit", _fuoco(12, TERRA))
	t.set_stylebox(&"read_only", &"LineEdit", _scatola(PIETRA, 14, Vector2(14, 10)))
	t.set_color(&"font_color", &"LineEdit", INCHIOSTRO)
	t.set_color(&"font_placeholder_color", &"LineEdit", Color(TENUE, 0.85))
	t.set_color(&"caret_color", &"LineEdit", TERRA)
	t.set_color(&"selection_color", &"LineEdit", Color(TERRA, 0.3))
	t.set_font_size(&"font_size", &"LineEdit", 16)
	var binario := _scatola(PIETRA, 5, Vector2(0, 4))
	var pieno := _scatola(TERRA, 5, Vector2(0, 4))
	t.set_stylebox(&"slider", &"HSlider", binario)
	t.set_stylebox(&"grabber_area", &"HSlider", pieno)
	t.set_stylebox(&"grabber_area_highlight", &"HSlider", pieno)
	t.set_stylebox(&"focus", &"HSlider", _fuoco(8))
	t.set_icon(&"grabber", &"HSlider", load("res://ui/icone/manopola.svg"))
	t.set_stylebox(&"background", &"ProgressBar", _scatola(PIETRA, 6, Vector2(0, 0), BORDO, 1))
	t.set_stylebox(&"fill", &"ProgressBar", _scatola(TERRA, 6, Vector2(0, 0)))
	t.set_color(&"font_color", &"ProgressBar", INCHIOSTRO)
	t.set_color(&"font_outline_color", &"ProgressBar", FOGLIO)
	t.set_constant(&"outline_size", &"ProgressBar", 4)
	t.set_font_size(&"font_size", &"ProgressBar", 12)
	t.set_icon(&"grabber_highlight", &"HSlider", load("res://ui/icone/manopola-su.svg"))


func _riquadri() -> void:
	var tutti := {
		&"Riquadro": _scatola(FOGLIO, 16, Vector2(14, 12), BORDO, 1, 4, 2),
		&"Carta": _scatola(FOGLIO, 16, Vector2.ZERO, BORDO, 1, 7, 3),
		&"Avviso": _scatola(Color("fbe6dc"), 16, Vector2(14, 12), Color("e3b29c"), 1),
		&"Festa": _scatola(Color("fff0c2"), 16, Vector2(14, 12), Color("e5c65c"), 2, 4, 2),
		&"Menu": _scatola(FOGLIO, 18, Vector2(8, 8), BORDO, 1, 18, 8),
		&"Conferma": _scatola(FOGLIO, 22, Vector2(20, 18), BORDO, 1, 24, 10),
		&"Brindisi": _scatola(INCHIOSTRO, 22, Vector2(18, 10), Color.TRANSPARENT, 0, 10, 4),
		&"Fumetto": _scatola(FOGLIO, 20, Vector2(16, 10), BORDO, 1, 12, 5),
		&"Foglio": _scatola(CARTA, 24, Vector2.ZERO, Color("fdf6e4"), 1, 20, 2),
		&"FumettoDentro": _scatola(FOGLIO, 16, Vector2(12, 6), BORDO, 1, 4, 2),
		&"FumettoStretto": _scatola(FOGLIO, 14, Vector2(10, 0), BORDO, 1, 8, 3),
		&"Segmenti": _scatola(PIETRA, 16, Vector2(3, 3)),
		&"Etichetta": _scatola(PIETRA, 12, Vector2(9, 3)),
	}
	for nome: StringName in tutti:
		_variante(nome, &"PanelContainer")
		t.set_stylebox(&"panel", nome, tutti[nome])
	t.set_stylebox(&"panel", &"TooltipPanel", _scatola(INCHIOSTRO, 8, Vector2(10, 6)))
	t.set_color(&"font_color", &"TooltipLabel", FOGLIO)


func _scorrimento() -> void:
	for tipo: StringName in [&"VScrollBar", &"HScrollBar"]:
		var vuoto := _scatola(Color.TRANSPARENT, 2, Vector2(2, 2))
		t.set_stylebox(&"scroll", tipo, vuoto)
		t.set_stylebox(&"scroll_focus", tipo, vuoto)
		t.set_stylebox(&"grabber", tipo, _scatola(Color(PIETRA_SCURA, 0.35), 2, Vector2(2, 2)))
		t.set_stylebox(&"grabber_highlight", tipo, _scatola(Color(PIETRA_SCURA, 0.75), 2, Vector2(2, 2)))
		t.set_stylebox(&"grabber_pressed", tipo, _scatola(PIETRA_SCURA, 2, Vector2(2, 2)))
	t.set_stylebox(&"panel", &"ScrollContainer", StyleBoxEmpty.new())
	t.set_stylebox(&"focus", &"ScrollContainer", StyleBoxEmpty.new())
