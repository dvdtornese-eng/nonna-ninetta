extends GutTest
## Il gioco che muore con «Message queue out of memory»: due misure che si rincorrono nello stesso fotogramma (la
## barretta compare, il contenuto si stringe e si accorcia, la barretta sparisce, si riallarga…). Si contano i
## riordini di ogni contenitore per fotogramma, alle altezze in cui la lista è alta quasi quanto lo spazio che ha.

const DATI := "res://prove/dati/ricettario.json"
const TROPPI := 40  ## riordini di uno stesso contenitore in un fotogramma: a posto sono al più una decina
const PASSO_ATTORNO := 30  ## punti di altezza provati sopra e sotto il caso in cui tutto ci sta appena

var _finestra: SubViewport
var _ui: Control
var _base: Dictionary
var _prima: Array = []  ## ricette, categorie, rete e movimento di prima
var _conti: Dictionary = {}
var _peggio := 0
var _giro := ""


func before_all() -> void:
	_prima = [Ricettario.ricette, Ricettario.categorie, Ricettario.rete, Preferenze.scelte.movimento]
	Preferenze.scelte.movimento = "ridotto"
	_base = JSON.parse_string(FileAccess.get_file_as_string(DATI))
	get_tree().node_added.connect(_segui)


func after_all() -> void:
	get_tree().node_added.disconnect(_segui)
	Ricettario.ricette = _prima[0]
	Ricettario.categorie = _prima[1]
	Ricettario.rete = _prima[2]
	Preferenze.scelte.movimento = _prima[3]
	for k: String in [Pannello.CHIAVE_STATO, Pannello.CHIAVE_LARGHEZZA]:
		Memoria.togli(k)


func _segui(n: Node) -> void:
	if n is Container and not n.pre_sort_children.is_connected(_conta):
		n.pre_sort_children.connect(_conta.bind(n))
	elif n is ElencoRicette and not n.resized.is_connected(_conta):
		n.resized.connect(_conta.bind(n))


## Oltre il limite si stacca l'interfaccia: il giro si ferma e la prova fallisce invece di far morire il motore
func _conta(n: Node) -> void:
	var k := n.get_instance_id()
	_conti[k] = int(_conti.get(k, 0)) + 1
	_peggio = maxi(_peggio, _conti[k])
	if _conti[k] == TROPPI and _giro == "":
		_giro = "%s %s %s" % [n.get_class(), (n.get_script() as Script).resource_path.get_file() if n.get_script() else "", (n as Control).size]
		_finestra.call_deferred(&"remove_child", _ui)


## Falso se un contenitore non ha smesso di riordinarsi
func _fermi(fotogrammi: int = 3) -> bool:
	for i in fotogrammi:
		_conti.clear()
		await get_tree().process_frame
		if _giro != "":
			return false
	return true


func _ricette(quante: int) -> void:
	var l := []
	for i in quante:
		var r: Dictionary = _base.ricette[i % _base.ricette.size()].duplicate(true)
		r.slug = "%s-%d" % [r.slug, i]
		r.stagioni = [String(Ricettario.stagione)]  # così le vede anche la Casa
		l.append(r)
	Ricettario.ricette = l
	Ricettario.categorie = _base.categorie
	Ricettario.rete = &"ok"


func _apri(misura: Vector2i, vista: StringName) -> void:
	Memoria.togli(Pannello.CHIAVE_STATO)
	Memoria.togli(Pannello.CHIAVE_LARGHEZZA)
	_giro = ""
	_peggio = 0
	_finestra = SubViewport.new()
	_finestra.size = misura
	add_child(_finestra)
	_ui = (load("res://ui/interfaccia.tscn") as PackedScene).instantiate()
	_finestra.add_child(_ui)
	await wait_process_frames(4)
	_ui.apri(vista)
	await _fermi(6)


func _chiudi() -> void:
	if not _ui.is_inside_tree():
		_ui.free()
	_finestra.free()
	await wait_process_frames(1)


## Telefono a foglio pieno: si cerca l'altezza in cui il contenuto ci sta appena e si prova punto per punto attorno
func _attorno_al_bordo(vista: StringName, quante: int) -> void:
	_ricette(quante)
	await _apri(Vector2i(390, 1400), vista)
	_ui.pannello.metti_stato(&"pieno", true)
	await _fermi(6)
	var scorri: Scorri = _ui.pannello.scorri
	var serve := (scorri.get_child(0) as Control).get_combined_minimum_size().y
	var bordo := 1400 + int(serve - scorri.size.y)
	assert_between(bordo, 500, 2000, "%s con %d ricette: il contenuto si misura" % [vista, quante])
	var dove := ""
	for h in range(bordo - PASSO_ATTORNO, bordo + PASSO_ATTORNO):
		_finestra.size = Vector2i(390, h)
		if not await _fermi():
			dove = "altezza %d: %s" % [h, _giro]
			break
	assert_eq(dove, "", "%s con %d ricette: i riordini si fermano" % [vista, quante])
	await _chiudi()


func test_archivio_con_poche_ricette() -> void:
	for n in [3, 6]:
		await _attorno_al_bordo(&"archivio", n)


func test_casa_con_poche_ricette_di_stagione() -> void:
	for n in [2, 3]:
		await _attorno_al_bordo(&"casa", n)


func test_mappa() -> void:
	await _attorno_al_bordo(&"mappa", 2)


func test_la_barretta_non_cambia_la_larghezza() -> void:
	var larghe: Array[float] = []
	for n in [1, 150]:
		_ricette(n)
		await _apri(Vector2i(390, 844), &"archivio")
		_ui.pannello.metti_stato(&"pieno", true)  # con una ricetta sola ci sta tutto: niente barretta
		await _fermi(6)
		larghe.append((_ui.pannello.scorri.get_child(0) as Control).size.x)
		assert_eq(_ui.pannello.scorri.get_v_scroll_bar().visible, n == 150, "%d ricette: la barretta quando serve" % n)
		await _chiudi()
	assert_eq(larghe[0], larghe[1], "stessa larghezza con e senza barretta")


func test_ricettario_pieno_a_piu_misure() -> void:
	_ricette(150)
	var peggio := 0
	for testo: String in ["normale", "molto"]:
		var prima: Variant = Preferenze.scelte.get("testo", "normale")
		Preferenze.scelte.testo = testo
		await _apri(Vector2i(390, 844), &"archivio")
		for w: int in [320, 359, 360, 390, 430, 599, 600, 844, 1280]:
			for stato: StringName in [&"pieno", &"linea", &"ridotto"]:
				_finestra.size = Vector2i(w, 844 if w < 600 or w > 844 else 390)
				_ui.pannello.metti_stato(stato, true)
				assert_true(await _fermi(4), "%s %d %s: %s" % [testo, w, stato, _giro])
				_ui.pannello.scorri.scroll_vertical = w * 7
				assert_true(await _fermi(), "scorrendo, %s %d %s: %s" % [testo, w, stato, _giro])
				if _giro != "":
					break
			if _giro != "":
				break
		peggio = maxi(peggio, _peggio)
		await _chiudi()
		Preferenze.scelte.testo = prima
	assert_lt(peggio, TROPPI / 2, "al più qualche riordino per fotogramma")


func test_le_righe_si_riaccorciano_quando_le_carte_si_stringono() -> void:
	_ricette(14)
	await _apri(Vector2i(1280, 800), &"archivio")
	for w: int in [680, 340, 520]:
		_ui.pannello.imposta_larghezza(w)
		await _fermi(8)
		var elenco: ElencoRicette = _ui.pannello.contenuto.find_children("*", "Control", true, false).filter(
			func(n: Node) -> bool: return n is ElencoRicette)[0]
		var alta := 0.0
		for c: Control in elenco.get_children():
			alta = maxf(alta, c.get_combined_minimum_size().y)
		assert_almost_eq((elenco.get_child(0) as Control).size.y, alta, 1.0, "colonna %d: righe alte quanto la carta più alta" % w)
	await _chiudi()


## La carta buttata via prima del giro dopo non deve chiedere la foto (la richiesta fuori scena è un errore)
func test_foto_di_una_carta_gia_tolta() -> void:
	var f := FotoRete.new()
	autofree(f)
	f.imposta("http://127.0.0.1:1/foto", {})
	f.call(&"_scarica")
	assert_eq(f.get_child_count(), 0)
