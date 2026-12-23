extends GutTest
## Ogni vista e l'interfaccia sopra il mondo, alle misure di telefono, tablet e computer, senza grafica.
## Cinque regole: FUORI (fuori dallo schermo), SOPRA (comandi sovrapposti o coperti), PICCOLO (bersagli sotto i 44 punti),
## TAGLIATO (testo che non ci sta), TACCA (testo o comandi nei margini della tacca e della barra di casa).
## Le regole non si allentano: un rosso è un difetto da correggere. L'elenco intero va in user://schermi.txt
## (o nel file indicato da SCHERMI_ESITI).
## È un ambiente finto: interfaccia e cucina delle mani in una SubViewport, nonna finta, nessun mondo 3D.

## «tacca» = sopra,sotto,sinistra,destra in punti, come `?tacca=`: valori tipici, non letti da un dispositivo vero.
## L'ultima richiesta è 2880×1800 a densità 2; si prova sia così (in punti) sia come Retina vera (1440×900 punti).
const MISURE: Array = [
	{"punti": Vector2i(320, 568), "densita": 1.0, "tocco": true, "tacca": "20,0,0,0"},
	{"punti": Vector2i(390, 844), "densita": 1.0, "tocco": true, "tacca": "47,34,0,0"},
	{"punti": Vector2i(390, 664), "densita": 1.0, "tocco": true, "tacca": "0,0,0,0"},  # iPhone in Safari con le barre: qui la ricetta mandava in blocco il gioco (23/12)
	{"punti": Vector2i(360, 640), "densita": 1.0, "tocco": true, "tacca": "0,0,0,0"},
	{"punti": Vector2i(844, 390), "densita": 1.0, "tocco": true, "tacca": "0,21,47,47"},
	{"punti": Vector2i(820, 1180), "densita": 1.0, "tocco": true, "tacca": "24,20,0,0"},
	{"punti": Vector2i(1180, 820), "densita": 1.0, "tocco": true, "tacca": "24,20,0,0"},
	{"punti": Vector2i(1280, 720), "densita": 1.0, "tocco": false, "tacca": "0,0,0,0"},
	{"punti": Vector2i(1440, 900), "densita": 2.0, "tocco": false, "tacca": "0,0,0,0"},
	{"punti": Vector2i(2880, 1800), "densita": 2.0, "tocco": false, "tacca": "0,0,0,0"},
]
const BASE := "res://prove/dati/ricettario.json"
const ALTRE := "res://prove/dati/ricette-interfaccia.json"
const LUNGA := "prova-titolo-lungo"  ## una ricetta di prova col titolo più lungo di quelli veri
const TITOLO_LUNGO := "Titolo lungo di prova: pignata di piselli secchi con pane fritto e cicorielle selvatiche"
const PARTI_UI: Array[String] = ["barra", "pannello", "testata", "chat", "fumetto", "menu_luoghi", "conferma", "invito_voce", "avvisi", "cucina_mani", "ingresso", "interfaccia"]
## Per far presto, tutte le ricette complete si aprono solo alla misura più stretta; altrove quelle coi testi più difficili
const STRETTA := "320x568"
const DIFFICILI: Array = [LUNGA, "pignata-piselli-secchi", "grano-ceci-peperoni", "pasticciotto", "ciceri-e-tria", "frisa"]
const AZIONI: Array[String] = ["knead", "cut", "stir", "pour", "roll", "shape", "plate", "oven", "fry", "pick", "taste"]

var _finestra: SubViewport
var _ui: Control
var _mani: Node
var _punti := Vector2.ZERO
var _sicuro := Rect2()
var _misura := ""
var _dove := ""
var _difetti := {}  ## regola → {chiave → {misure: {}, esempio: String}}
var _controlli := 0
var _base: Array = []  ## le ricette complete
var _prima := {}


class NonnaFinta extends Nonna:
	func luoghi() -> Array[StringName]:
		return [&"tavola", &"focolare", &"forno", &"dispensa", &"sala", &"cantina", &"pozzo", &"orto", &"uliveto", &"belvedere"]
	func di(_testo: String, _opzioni: Dictionary = {}) -> void:
		pass
	func vai_a(_dove: StringName, _che_cosa: StringName = &"") -> void:
		pass
	func salta(_dove: StringName, _che_cosa: StringName = &"") -> void:
		pass
	func sta_parlando() -> bool:
		return false
	func salta_battuta() -> void:
		pass
	func pensa(_testo: String = "Fammi pensare") -> void:
		pass
	func vai_stato(_nuovo: StringName, _perche: String = "") -> bool:
		return true
	func saluto_arrivo(_contesto: Dictionary) -> void:
		pass
	func rifai() -> void:
		pass
	func attivita() -> bool:
		return true


# --- preparazione: si salva tutto ciò che si tocca e alla fine si rimette com'era

func before_all() -> void:
	Avvio.parametro("tacca")  # li fa leggere adesso, poi si può cambiare la tacca
	_prima = {"scelte": Preferenze.scelte.duplicate(), "tocco": Preferenze.tocco, "densita": Preferenze.densita,
		"parametri": Avvio._letti.duplicate(), "pagina": Rete._pagina, "nonna": Gioco.nonna, "ora": Ambiente.ora,
		"fermo": Ambiente.fermo, "stagione": Ambiente.stagione, "tempo": Ambiente.tempo, "festa": Ambiente.festa,
		"giorno_n": Ambiente._giorno_n, "redazione": Ricettario.redazione, "memoria": {}}
	_dati()
	for chiave: String in _chiavi_memoria():
		_prima.memoria[chiave] = Memoria.leggi(chiave)
		Memoria.togli(chiave)
	Preferenze.scelte.movimento = "ridotto"  # niente animazioni: le misure sono subito quelle vere
	Preferenze.scelte.testo = "normale"
	Rete._pagina = "http://127.0.0.1:9/apps/nonna-ninetta/godot/"  # nessuna rete: foto disegnate, ricerca da qui
	Ambiente.fermo = true
	# senza schermo il motore dorme quasi 7 ms a ogni fotogramma: qui sono migliaia
	_prima.sonno = OS.low_processor_usage_mode_sleep_usec
	OS.low_processor_usage_mode_sleep_usec = 1
	var nonna := NonnaFinta.new()
	Gioco.nonna = nonna
	for m: Dictionary in MISURE:
		await _giro(m)
	OS.low_processor_usage_mode_sleep_usec = _prima.sonno
	Gioco.nonna = _prima.nonna
	nonna.free()
	_scrivi_elenco()


func after_all() -> void:
	Preferenze.scelte = _prima.scelte
	Preferenze.tocco = _prima.tocco
	Preferenze.densita = _prima.densita
	Avvio._letti = _prima.parametri
	Rete._pagina = _prima.pagina
	Ambiente._giorno_n = _prima.giorno_n
	Ambiente.imposta_ora(_prima.ora)
	Ambiente.fermo = _prima.fermo
	Ambiente.imposta(_prima.stagione, _prima.tempo, _prima.festa)
	Gioco.interfaccia = null
	Gioco.in_cucina = false
	Ricettario.usa({})
	Ricettario.rete = &"attesa"
	Ricettario.redazione = _prima.redazione
	Ricettario.mio = StatoPersonale.vuoto()
	Ricettario.filtri = Ricerca.filtri_vuoti()
	Ricettario.filtri_aperti = false
	Ricettario.da_registrare = {}
	Ricettario.aperta = ""
	Ricettario.passo_corrente = -1
	for chiave: String in _prima.memoria:
		if _prima.memoria[chiave] == null:
			Memoria.togli(chiave)
		else:
			Memoria.scrivi(chiave, _prima.memoria[chiave])


func _chiavi_memoria() -> Array:
	var l: Array = [Pannello.CHIAVE_STATO, Pannello.CHIAVE_LARGHEZZA, StatoPersonale.CHIAVE, InvitoVoce.CHIAVE]
	for r: Dictionary in Ricettario.ricette:
		l.append(CucinaSalvata.PREFISSO + str(r.slug))
	return l


## Le ricette dei dati di prova, unite come fa il server di prova, più una col titolo lunghissimo
func _dati() -> void:
	var dati: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(BASE))
	_base = dati.ricette.duplicate()
	var slug := {}
	for r: Dictionary in _base:
		slug[r.slug] = true
	var con_foto := {}
	for r: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(ALTRE)).ricette:
		if not slug.has(r.slug):
			dati.ricette.append(r)
		if con_foto.is_empty() and not (r.get("media", []) as Array).is_empty():
			con_foto = r
	var lunga: Dictionary = (_base[0] as Dictionary).duplicate(true)
	lunga.slug = LUNGA
	lunga.titolo = TITOLO_LUNGO
	lunga.titolo_dialetto = "Titulu luengu te prova, cu lli pasieddhri e le cicureddhre te fore"
	lunga.media = con_foto.get("media", [])
	lunga.immagine_id = con_foto.get("immagine_id")
	lunga.stagioni = ["primavera", "estate", "autunno", "inverno"]
	dati.ricette.append(lunga)
	_base.append(lunga)
	dati.account = false
	dati.redazione = true  # il tasto in più di chi cura le ricette
	Ricettario.usa(dati)
	Ricettario.rete = &"ok"


# --- la finestra

func _apri_a(m: Dictionary) -> void:
	var punti: Vector2i = m.punti
	_punti = Vector2(punti)
	_misura = "%dx%d%s" % [punti.x, punti.y, "@2" if m.densita > 1.0 else ""]
	var t: PackedStringArray = str(m.tacca).split(",")
	_sicuro = Rect2(float(t[2]), float(t[0]), punti.x - float(t[2]) - float(t[3]), punti.y - float(t[0]) - float(t[1]))
	Avvio._letti["tacca"] = m.tacca
	Preferenze.tocco = m.tocco
	Preferenze.densita = m.densita
	Memoria.togli(Pannello.CHIAVE_STATO)
	Memoria.togli(Pannello.CHIAVE_LARGHEZZA)
	Ricettario.mio = StatoPersonale.vuoto()
	Ricettario.filtri = Ricerca.filtri_vuoti()
	Ricettario.filtri_aperti = false
	_finestra = SubViewport.new()
	_finestra.size = Vector2i(_punti * float(m.densita))
	if m.densita > 1.0:
		_finestra.size_2d_override = punti
		_finestra.size_2d_override_stretch = true
	_finestra.gui_embed_subwindows = true
	_finestra.own_world_3d = true
	add_child(_finestra)
	_ui = (load("res://ui/interfaccia.tscn") as PackedScene).instantiate()
	_finestra.add_child(_ui)
	_mani = (load("res://cucina/cucina.tscn") as PackedScene).instantiate()
	_finestra.add_child(_mani)
	await wait_process_frames(3)
	# nel browser c'è anche «Torna a tornil»: senza, la barra sarebbe più corta di quella vera
	_ui.barra.casa.visible = true
	_ui.disponi()
	await wait_process_frames(3)


func _chiudi() -> void:
	_finestra.queue_free()
	await wait_process_frames(2)


# --- le regole

func _tutti(n: Node, l: Array[Control]) -> Array[Control]:
	for f in n.get_children(true):
		if f.is_queued_for_deletion():
			continue
		if f is Control:
			l.append(f)
		_tutti(f, l)
	return l


func _bersaglio(c: Control) -> bool:
	return (c is BaseButton or c is LineEdit or (c is Range and not c is ScrollBar) or c is Maniglia or c is Bordo) and c.mouse_filter != Control.MOUSE_FILTER_IGNORE


func _ha_testo(c: Control) -> bool:
	return (c is Label or c is Button) and str(c.get("text")) != ""


func _trasparente(c: Control) -> bool:
	var a := c.modulate.a * c.self_modulate.a
	var p := c.get_parent()
	while p is CanvasItem:
		a *= (p as CanvasItem).modulate.a
		p = p.get_parent()
	return a < 0.05


func _scorrimento_v(c: Control) -> ScrollContainer:
	var p := c.get_parent()
	while p:
		if p is ScrollContainer and p.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED:
			return p
		p = p.get_parent()
	return null


## La parte che si vede davvero: tagliata da schermo, scorrimenti e riquadri che ritagliano
func _ritaglio(c: Control) -> Rect2:
	var r := c.get_global_rect()
	var p := c.get_parent()
	while p:
		if p is Control and (p is ScrollContainer or p.clip_contents):
			r = r.intersection(p.get_global_rect())
		p = p.get_parent()
	return r.intersection(Rect2(Vector2.ZERO, _punti))


## Dove stanno le lettere (un'etichetta larga con poche parole al centro non occupa tutta la sua larghezza)
func _inchiostro(c: Control) -> Rect2:
	var r := c.get_global_rect()
	var l := c as Label
	if l == null or l.text == "":
		return r
	var p := TextParagraph.new()
	p.width = l.size.x if l.autowrap_mode != TextServer.AUTOWRAP_OFF else -1.0
	p.add_string(l.text, l.get_theme_font(&"font"), l.get_theme_font_size(&"font_size"))
	var largo := 0.0
	for i in p.get_line_count():
		largo = maxf(largo, p.get_line_width(i))
	largo = minf(largo, r.size.x)
	if l.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER:
		r.position.x += (r.size.x - largo) / 2.0
	elif l.horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT:
		r.position.x += r.size.x - largo
	r.size.x = largo
	return r


func _lunga_parola(testo: String, font: Font, corpo: int) -> float:
	var w := 0.0
	for p in testo.replace("\n", " ").split(" ", false):
		w = maxf(w, font.get_string_size(p, HORIZONTAL_ALIGNMENT_LEFT, -1, corpo).x)
	return w


## «» se il testo ci sta tutto, altrimenti che cosa non va
func _taglio(c: Control) -> String:
	var font: Font
	var corpo := 0
	var largo := c.size.x
	if c is Label or c is Button or c is LineEdit:
		font = c.get_theme_font(&"font")
		corpo = c.get_theme_font_size(&"font_size")
		var stile: StyleBox = c.get_theme_stylebox(&"normal")
		if stile:
			largo -= stile.get_margin(SIDE_LEFT) + stile.get_margin(SIDE_RIGHT)
	if c is Label and c.text != "":
		var l := c as Label
		if l.autowrap_mode == TextServer.AUTOWRAP_OFF:
			var serve := font.get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, corpo).x
			return "riga di %d punti in %d" % [serve, largo] if largo < serve - 1.0 else ""
		if _lunga_parola(l.text, font, corpo) > largo + 1.0:
			return "parola spezzata a metà"
		# contano sia il tetto di righe (coi puntini) sia l'altezza che l'etichetta ha davvero
		var vedono := l.get_visible_line_count()
		if l.max_lines_visible >= 0:
			vedono = mini(vedono, l.max_lines_visible)
		if vedono < l.get_line_count():
			return "%d righe, se ne vedono %d" % [l.get_line_count(), vedono]
	elif c is Button and c.text != "":
		var b := c as Button
		if b.icon and b.icon_alignment != HORIZONTAL_ALIGNMENT_CENTER and b.vertical_icon_alignment == VERTICAL_ALIGNMENT_CENTER:
			var icona := float(b.icon.get_width())
			var massima := b.get_theme_constant(&"icon_max_width")
			if massima > 0:
				icona = minf(icona, massima)
			largo -= icona + b.get_theme_constant(&"h_separation")
		if b.autowrap_mode == TextServer.AUTOWRAP_OFF:
			var serve := font.get_multiline_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, corpo).x
			return "scritta di %d punti in %d" % [serve, largo] if largo < serve - 1.0 else ""
		if _lunga_parola(b.text, font, corpo) > largo + 1.0:
			return "parola spezzata a metà"
	elif c is LineEdit and c.text == "" and c.placeholder_text != "":
		var serve := font.get_string_size(c.placeholder_text, HORIZONTAL_ALIGNMENT_LEFT, -1, corpo).x
		return "suggerimento di %d punti in %d" % [serve, largo] if largo < serve - 1.0 else ""
	return ""


## Di che parte è e che cos'è
func _chi(c: Control) -> Dictionary:
	var parte := "?"
	var n: Node = c
	while n:
		var s := n.get_script() as Script
		if s and (s.resource_path.get_file().get_basename() in PARTI_UI or s.resource_path.begins_with("res://ui/viste/")):
			parte = s.resource_path.get_file().get_basename()
			break
		n = n.get_parent()
	var tipo := c.get_class()
	var suo := c.get_script() as Script
	if suo:
		tipo = suo.resource_path.get_file().get_basename()
	if str(c.theme_type_variation) != "":
		tipo += "." + str(c.theme_type_variation)
	return {"nome": "%s/%s" % [parte, tipo]}


func _scritta(c: Control) -> String:
	var t := str(c.get("text")) if c.get("text") != null else ""
	if t == "" and c is LineEdit:
		t = c.placeholder_text
	if t == "":
		t = c.accessibility_name
	return t.replace("\n", " ").left(48)


func _rett(r: Rect2) -> String:
	return "%d,%d %dx%d" % [roundi(r.position.x), roundi(r.position.y), roundi(r.size.x), roundi(r.size.y)]


## Una riga per elemento (non una per ogni scritta o vista): le misure, e un esempio per ogni misura
func _segna(regola: String, chiave: String, esempio: String) -> void:
	if not _difetti.has(regola):
		_difetti[regola] = {}
	if not _difetti[regola].has(chiave):
		_difetti[regola][chiave] = {"misure": {}, "testi": {}}
	var d: Dictionary = _difetti[regola][chiave]
	if not d.misure.has(_misura):
		d.misure[_misura] = "%s [%s]" % [esempio, _dove]
	d.testi[esempio.get_slice("»", 0).trim_prefix("«")] = true


## Le cinque regole su tutto ciò che si vede adesso
func _controlla() -> void:
	_controlli += 1
	var schermo := Rect2(Vector2.ZERO, _punti).grow(0.5)
	var pannello: Control = _ui.pannello
	var sopra_tutto: Node = null  # un menu o una domanda col velo: sotto non si tocca niente
	for n in get_tree().get_nodes_in_group(&"sopra_tutto"):
		if _finestra.is_ancestor_of(n) and not n.is_queued_for_deletion():
			sopra_tutto = n
	var bersagli: Array = []
	for c in _tutti(_finestra, []):
		if not c.is_visible_in_tree() or c is ScrollBar or not c.get_global_rect().has_area() or _trasparente(c):
			continue
		var r := c.get_global_rect()
		var chi := _chi(c)
		var bersaglio := _bersaglio(c)
		var testo := _ha_testo(c)
		var carta: bool = c == _ui.fumetto._carta or c is InvitoVoce
		var vista := _ritaglio(c)
		# ciò che sta sotto il pannello: tutto coperto non conta (non si vede), coperto a metà è un difetto
		if pannello.visible and (_ui.barra.is_ancestor_of(c) or _ui._scena.is_ancestor_of(c)) and (bersaglio or testo or carta):
			var p := pannello.get_global_rect()
			if p.grow(0.5).encloses(vista):
				continue
			if p.grow(-0.5).intersects(vista):
				_segna("SOPRA", str(chi.nome) + " sotto il pannello", "«%s» %s coperto dal pannello %s" % [_scritta(c), _rett(r), _rett(p)])
		# FUORI: un asse che scorre può sporgere, l'altro no
		var libero_x := false
		var libero_y := false
		var antenato := c.get_parent()
		var sporge := false
		while antenato:
			if antenato is ScrollContainer:
				var a := (antenato as ScrollContainer).get_global_rect()
				if antenato.horizontal_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED:
					libero_x = true
				elif not libero_x and (r.position.x < a.position.x - 0.5 or r.end.x > a.end.x + 0.5):
					sporge = true
				if antenato.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED:
					libero_y = true
			elif antenato is Control and antenato.clip_contents:
				var a := (antenato as Control).get_global_rect()
				if (not libero_x and (r.position.x < a.position.x - 0.5 or r.end.x > a.end.x + 0.5)) or (not libero_y and (r.position.y < a.position.y - 0.5 or r.end.y > a.end.y + 0.5)):
					sporge = true
			antenato = antenato.get_parent()
		if (not libero_x and (r.position.x < schermo.position.x or r.end.x > schermo.end.x)) or (not libero_y and (r.position.y < schermo.position.y or r.end.y > schermo.end.y)):
			sporge = true
		# un contenitore senza disegno non si vede: contano i comandi, i testi, i riquadri e ciò che si disegna da sé
		if sporge and (bersaglio or testo or c is PanelContainer or (c.get_script() != null and not c is Container)):
			_segna("FUORI", str(chi.nome), "«%s» %s" % [_scritta(c), _rett(r)])
		var taglio := _taglio(c)
		if taglio != "":
			_segna("TAGLIATO", str(chi.nome), "«%s»: %s, %s" % [_scritta(c), taglio, _rett(r)])
		if bersaglio:
			if r.size.x < 43.5 or r.size.y < 43.5:
				_segna("PICCOLO", str(chi.nome), "«%s» %dx%d" % [_scritta(c), r.size.x, r.size.y])
		if c is Scorri and not c.orizzontale and c.size.y < 43.5:
			_segna("FUORI", "lista del pannello schiacciata sotto i 44 punti", "alta %d" % c.size.y)
		if sopra_tutto and c != sopra_tutto and not sopra_tutto.is_ancestor_of(c):
			continue
		if bersaglio and vista.size.x > 0.5 and vista.size.y > 0.5:
			bersagli.append([c, vista, chi])
		# TACCA
		if bersaglio or testo or carta:
			var segno := _inchiostro(c).intersection(vista)
			if segno.size.x > 0.5 and segno.size.y > 0.5 and not _sicuro.grow(0.5).encloses(segno):
				var resta := segno.intersection(_sicuro)
				var quanto := ""
				if bersaglio:
					quanto = ", nella parte libera restano %dx%d" % [resta.size.x, resta.size.y]
				_segna("TACCA", str(chi.nome), "«%s» %s esce dalla zona libera %s%s" % [_scritta(c), _rett(segno), _rett(_sicuro), quanto])
	# SOPRA: nella stessa lista contano le posizioni nella lista, altrimenti quelle che si vedono
	for i in bersagli.size():
		for j in range(i + 1, bersagli.size()):
			var a: Control = bersagli[i][0]
			var b: Control = bersagli[j][0]
			if a.is_ancestor_of(b) or b.is_ancestor_of(a):
				continue
			var stessa := _scorrimento_v(a) != null and _scorrimento_v(a) == _scorrimento_v(b)
			var ra: Rect2 = a.get_global_rect() if stessa else bersagli[i][1]
			var rb: Rect2 = b.get_global_rect() if stessa else bersagli[j][1]
			var comune := ra.intersection(rb)
			if comune.size.x > 0.5 and comune.size.y > 0.5:
				var x: Dictionary = bersagli[i][2]
				var y: Dictionary = bersagli[j][2]
				var chiave := "%s + %s" % [x.nome, y.nome]
				if a is Bordo or b is Bordo:
					chiave = "bordo trascinabile della colonna sopra i comandi del pannello"
				_segna("SOPRA", chiave, "«%s» %s e «%s» %s: in comune %dx%d" % [_scritta(a), _rett(ra), _scritta(b), _rett(rb), ceili(comune.size.x), ceili(comune.size.y)])


func _guarda(dove: String, attesa: int = 3) -> void:
	_dove = dove
	await wait_process_frames(attesa)
	_controlla()


## Controlla dall'inizio alla fine della lista del pannello, una schermata alla volta
func _scorsa(dove: String) -> void:
	await _guarda(dove, 4)
	var s: ScrollContainer = _ui.pannello.scorri
	if not s.is_visible_in_tree():
		return
	for i in 30:
		var prima := s.scroll_vertical
		s.scroll_vertical = prima + int(maxf(120.0, s.size.y))
		if s.scroll_vertical == prima:
			break
		await _guarda(dove + " scorsa", 2)
	s.scroll_vertical = 0
	await wait_process_frames(2)


func _apri_vista(vista: StringName, slug: String = "") -> void:
	_ui.apri(vista, slug)
	await wait_process_frames(4)


func _stato(quale: StringName) -> void:
	_ui.pannello.metti_stato(quale, true)
	await wait_process_frames(3)


# --- il giro di tutto a una misura

func _giro(m: Dictionary) -> void:
	await _apri_a(m)
	var colonna := Misure.largo(_punti)
	var stati: Array[StringName] = [&"ridotto"]
	if not colonna:
		stati.append(&"pieno")
	await _giro_viste(stati)
	await _giro_cucina(stati)
	await _giro_mondo(colonna)
	await _chiudi()


func _giro_viste(stati: Array[StringName]) -> void:
	var longhe := [LUNGA, "pignata-piselli-secchi", "ciceri-e-tria"]
	var recente := str(_base[1].slug)
	for stato in stati:
		var nome := " " + stato
		await _stato(stato)
		# la casa, con la cucina lasciata a metà
		CucinaSalvata.scrivi(LUNGA, {"cucina": true, "passo": 1})
		await _apri_vista(&"casa")
		_ui.nodo_vista().mostra("")
		await _scorsa("casa" + nome)
		CucinaSalvata.togli(LUNGA)
		await _apri_vista(&"archivio")
		await _scorsa("archivio" + nome)
		Ricettario.filtri_aperti = true
		_ui.nodo_vista().mostra("")
		await _scorsa("archivio" + nome + " filtri")
		Ricettario.filtri.q = "zzz introvabile"
		Ricettario.filtri.categoria = str(Ricettario.categorie[0].slug)
		Ricettario.filtri.stagione = "inverno"
		_ui.nodo_vista().mostra("")
		await _scorsa("archivio" + nome + " vuoto")
		Ricettario.filtri = Ricerca.filtri_vuoti()
		Ricettario.filtri_aperti = false
		for slug: String in _ricette_per(stato, longhe):
			await _apri_vista(&"casa")
			await _apri_vista(&"ricetta", slug)
			await _scorsa("ricetta" + nome + " " + slug)
		# porzioni cambiate e ingredienti spuntati
		await _apri_vista(&"casa")
		CucinaSalvata.scrivi(LUNGA, {"serv": 40, "got": {"0": true, "1": true}})
		await _apri_vista(&"ricetta", LUNGA)
		await _scorsa("ricetta" + nome + " porzioni e spunte")
		CucinaSalvata.togli(LUNGA)
		await _apri_vista(&"ricetta", "non-c-e")
		await _scorsa("ricetta" + nome + " mancante")
		await _apri_vista(&"casa")
		Ricettario.da_registrare = {"slug": LUNGA, "porzioni": 4}
		await _apri_vista(&"fine", LUNGA)
		await _scorsa("fine" + nome)
		# il quaderno vuoto e poi pieno
		Ricettario.mio = StatoPersonale.vuoto()
		await _apri_vista(&"quaderno")
		_ui.nodo_vista().mostra("")
		await _scorsa("quaderno" + nome + " vuoto")
		Ricettario.mio.preferite = [LUNGA, recente]
		Ricettario.mio.salvate = ["pignata-piselli-secchi"]
		for slug: String in [recente, "pignata-piselli-secchi", LUNGA]:
			Ricettario.mio.cronologia.push_front({"slug": slug, "titolo": str(Ricettario.ricetta(slug).titolo), "porzioni": 12, "quando": "2026-09-30 12:00:00"})
		for r: Dictionary in _base:
			for t: Dictionary in r.get("territori", []):
				StatoPersonale.scopri(Ricettario.mio, "territorio", str(t.slug))
			for f: Dictionary in r.get("festivita", []):
				StatoPersonale.scopri(Ricettario.mio, "festa", str(f.chiave))
		_ui.nodo_vista().mostra("")
		await _scorsa("quaderno" + nome)
		await _apri_vista(&"proponi")
		await _scorsa("proponi" + nome)
		_ui.nodo_vista()._campo.text = "ho dei ceci e delle fave, vorrei una minestra calda"
		await _ui.nodo_vista().proponi()
		await _scorsa("proponi" + nome + " risposta")
		await _apri_vista(&"mappa")
		await _scorsa("mappa" + nome)
		await _apri_vista(&"impostazioni")
		await _scorsa("impostazioni" + nome)
		await _apri_vista(&"inesistente")
		await _scorsa("mancante" + nome)
		await _apri_vista(&"casa")


func _ricette_per(stato: StringName, a_pieno: Array) -> Array:
	if stato == &"pieno":
		return a_pieno
	if _misura != STRETTA:
		return DIFFICILI
	var l: Array = _base.map(func(r: Dictionary) -> String: return str(r.slug))
	l.append("pignata-piselli-secchi")
	return l


## Tutti i passi delle ricette, col timer anche avviato
func _giro_cucina(stati: Array[StringName]) -> void:
	for stato in stati:
		await _stato(stato)
		for slug: String in _ricette_per(stato, [LUNGA, "frisa"]):
			CucinaSalvata.togli(slug)
			await _apri_vista(&"casa")
			_ui.disponi()  # come chi muove il foglio: un passo troppo largo non deve sporcare la ricetta dopo
			await _apri_vista(&"cucina", slug)
			var vista: Node = _ui.nodo_vista()
			var quanti: int = Ricettario.ricetta(slug).passi.size()
			for i in quanti:
				var dove := "cucina %s %s passo %d" % [stato, slug, i + 1]
				await _scorsa(dove)
				if vista._timer:
					vista._tasto_timer.pressed.emit()
					await _guarda(dove + " timer")
					vista._tasto_timer.pressed.emit()
					await _guarda(dove + " timer fermo")
					vista._azzera.pressed.emit()
				if i < quanti - 1:
					vista.avanti()
					await wait_process_frames(2)
			CucinaSalvata.togli(slug)
	await _apri_vista(&"casa")
	await _guarda("casa dopo la cucina")
	_ui.disponi()


## Barra, menu, domande, avvisi, invito, fumetto, ingresso, chat e la cucina delle mani
func _giro_mondo(colonna: bool) -> void:
	await _stato(&"ridotto")
	# la barra in tutte le fasi, col vento e il tempo dai nomi più lunghi
	Ambiente._giorno_n = 1
	Ambiente.imposta(&"primavera", &"nuvoloso", &"")
	for tappa: Array in Ambiente.TAPPE:
		Ambiente.imposta_ora(tappa[1])
		_ui.barra.aggiorna()
		await _guarda("barra " + tappa[0])
	await _stato(&"linea")
	await _guarda("foglio chiuso")
	await _stato(&"ridotto")
	_ui.barra.luoghi.pressed.emit()
	await wait_process_frames(3)
	await _guarda("menu-luoghi")
	for menu in get_tree().get_nodes_in_group(&"sopra_tutto"):
		menu.chiudi()
	await wait_process_frames(2)
	var domanda := Pezzi.conferma("Vuoi lasciare «%s» a metà e tornare al ricettario?" % TITOLO_LUNGO, "Lascia", func() -> void: pass, "Resta")
	await wait_process_frames(3)
	await _guarda("conferma")
	domanda.chiudi()
	await wait_process_frames(2)
	for testo: String in ["Non riesco a caricare una parte della masseria. Le ricette funzionano lo stesso.",
			"L'ho segnato qui: lo metto nel tuo quaderno appena torna il collegamento.", "Indirizzo copiato."]:
		Eventi.avviso.emit(testo)
		await _guarda("avviso")
	_ui.avvisi._carta.visible = false
	_ui._da_invitare = true
	_ui._mondo_visto = true
	_ui._invita()
	await wait_process_frames(3)
	await _guarda("invito")
	if is_instance_valid(_ui._invito):
		_ui._invito.queue_free()
	await wait_process_frames(2)
	await _giro_fumetto(colonna)
	await _giro_ingresso()
	await _giro_chat(colonna)
	await _giro_mani()


func _giro_fumetto(colonna: bool) -> void:
	var frase := "Questo non lo trovo nel mio ricettario, e non voglio inventare. Chiedi alla redazione di controllare."
	var pagine: Array = (load("res://nonna/parlato.gd") as GDScript).call(&"pagine", frase)
	var stati: Array[StringName] = [&"ridotto", &"linea"]
	if not colonna:
		stati.append(&"pieno")
	for stato in stati:
		await _stato(stato)
		Eventi.battuta.emit("Eccomi!", 1, 1)
		await _guarda("fumetto %s corto" % stato)
		Eventi.battuta.emit(str(pagine[0]), 1, pagine.size())
		await _guarda("fumetto %s lungo" % stato)
		_ui.fumetto.segna_ia(true)
		await _guarda("fumetto %s dell'IA" % stato)
		_ui.fumetto.segna_ia(false)
		Eventi.pensa.emit("Fammi pensare")
		await _guarda("fumetto %s pensa" % stato)
		_ui.fumetto.nascondi()
	await _stato(&"ridotto")


func _giro_ingresso() -> void:
	var velati: Array[CanvasItem] = []
	var ingresso := Ingresso.new(velati)
	_ui.add_child(ingresso)
	await wait_process_frames(3)
	ingresso.set_process(false)
	ingresso._scritte.modulate.a = 1.0
	await _guarda("ingresso", 1)
	ingresso.queue_free()
	await wait_process_frames(2)


func _giro_chat(colonna: bool) -> void:
	var chat: Control = _ui.pannello.chat
	if chat == null:
		return
	await _stato(&"ridotto" if colonna else &"pieno")
	if Misure.corto(_punti):
		_ui.pannello._chiedi.pressed.emit()
		await wait_process_frames(3)
	await _guarda("chat campo")
	chat._campo.text = "Con quali ricette posso usare le fave secche?"
	await chat.chiedi()
	chat._risposta({"ia": true, "testo": "Con le fave secche nel ricettario ci sono piatti di campagna: te ne segno due, leggi le loro schede.",
		"ricette": [LUNGA, "pignata-piselli-secchi"]})
	await wait_process_frames(5)
	await _guarda("chat risposta", 4)
	chat._mostra_storico(false)
	if _ui.pannello.chat_aperta_girato():
		_ui.pannello.chiudi_chat()
	_ui.fumetto.nascondi()
	await _stato(&"ridotto")


## «Lo faccio io»: la scritta, l'anello e il tasto di ogni gesto, anche a gesto finito
func _giro_mani() -> void:
	var slug := LUNGA
	CucinaSalvata.togli(slug)
	await _apri_vista(&"cucina", slug)
	for azione in AZIONI:
		_mani.comincia({"azione": azione, "testo": ""}, Callable())
		await wait_process_frames(4)
		await _guarda("mani " + azione)
		_mani._compiuto()
		await _guarda("mani " + azione + " finito", 2)
		_mani.lascia()
		await wait_process_frames(3)
	await _apri_vista(&"casa")
	CucinaSalvata.togli(slug)


# --- il verdetto

func _scrivi_elenco() -> void:
	var dove := OS.get_environment("SCHERMI_ESITI")
	if dove == "":
		dove = "user://schermi.txt"
	var f := FileAccess.open(dove, FileAccess.WRITE)
	if f == null:
		return
	f.store_line("Controlli fatti: %d" % _controlli)
	for regola: String in _difetti:
		f.store_line("\n== %s (%d)" % [regola, _difetti[regola].size()])
		for chiave: String in _difetti[regola]:
			var d: Dictionary = _difetti[regola][chiave]
			f.store_line("%s | %s" % [chiave, " ".join(d.misure.keys())])
			f.store_line("    scritte: %s" % " / ".join(d.testi.keys().slice(0, 8)))
			for m: String in d.misure:
				f.store_line("    %s: %s" % [m, d.misure[m]])
	gut.p("Elenco dei difetti: " + ProjectSettings.globalize_path(dove))


func _verdetto(regola: String) -> void:
	assert_gt(_controlli, MISURE.size() * 100, "il giro è stato fatto per intero")
	var trovati: Dictionary = _difetti.get(regola, {})
	for chiave: String in trovati:
		fail_test("%s %s | %s" % [regola, chiave, " ".join(trovati[chiave].misure.keys())])
	assert_eq(trovati.size(), 0, "%s: difetti diversi trovati" % regola)


func test_niente_fuori_dallo_schermo() -> void:
	_verdetto("FUORI")


func test_niente_comandi_sovrapposti() -> void:
	_verdetto("SOPRA")


func test_bersagli_da_44_punti() -> void:
	_verdetto("PICCOLO")


func test_nessun_testo_tagliato() -> void:
	_verdetto("TAGLIATO")


func test_margini_della_tacca() -> void:
	_verdetto("TACCA")
