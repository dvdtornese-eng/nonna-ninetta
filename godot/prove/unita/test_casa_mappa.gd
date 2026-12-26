extends GutTest
## Casa, Mappa e Impostazioni: ogni tasto della mappa porta lì la nonna, il segno sta dov'è lei, la pianta va
## d'accordo col mondo, ogni impostazione ha effetto e resta salvata.

const Postazioni := preload("res://nonna/luoghi.gd")
const Mappa := preload("res://ui/viste/mappa.gd")
const Casa := preload("res://ui/viste/casa.gd")
const Impostazioni := preload("res://ui/viste/impostazioni.gd")
const Dati := preload("res://ui/viste/mappa_dati.gd")
const RICETTE := "res://prove/dati/ricettario.json"
const LARGHEZZE := [284, 354, 376, 460, 640]  ## il contenuto del pannello da 320 punti in su

var _scelte: Dictionary
var _canali: Dictionary
var _ricette: Array
var _nonna: Nonna
var _finestra: SubViewport


func before_all() -> void:
	_scelte = Preferenze.scelte.duplicate(true)
	_canali = Suoni.canali.duplicate(true)
	_ricette = JSON.parse_string(FileAccess.get_file_as_string(RICETTE)).ricette


func after_all() -> void:
	Preferenze.scelte = _scelte
	Memoria.scrivi(Preferenze.CHIAVE, _scelte)
	Suoni.canali = _canali
	Memoria.scrivi(Suoni.CHIAVE, _canali)
	Ricettario.ricette = []
	Ricettario.rete = &"attesa"


func before_each() -> void:
	Preferenze.scelte = {"qualita": "auto", "movimento": "ridotto"}  # la nonna arriva subito
	Ricettario.ricette = _ricette
	Ricettario.rete = &"ok"
	_nonna = null


func after_each() -> void:
	if _nonna:
		_nonna.free()
		_nonna = null


func _metti_nonna() -> void:
	_nonna = (load("res://nonna/nonna.tscn") as PackedScene).instantiate()
	add_child(_nonna)
	_nonna.set_process(false)
	_nonna.giro(false)


## Una vista dentro un riquadro largo come il contenuto del pannello
func _vista(nome: String, largo: int, argomento: String = "") -> Vista:
	_finestra = SubViewport.new()
	_finestra.size = Vector2i(largo, 1400)
	add_child_autofree(_finestra)
	var corpo := Control.new()
	corpo.theme = load("res://ui/tema.tres")
	corpo.size = Vector2(largo, 1400)
	_finestra.add_child(corpo)
	var v: Vista = (load("res://ui/viste/%s.tscn" % nome) as PackedScene).instantiate()
	corpo.add_child(v)
	v.size.x = largo
	v.mostra(argomento)
	await wait_process_frames(4)
	return v


func _bottone(dentro: Node, testo: String) -> Button:
	for b: Button in dentro.find_children("*", "Button", true, false):
		if b.text == testo and not b.is_queued_for_deletion():
			return b
	return null


func _scritte(dentro: Node) -> String:
	var tutte: Array[String] = []
	for l: Label in dentro.find_children("*", "Label", true, false):
		tutte.append(l.text)
	return "\n".join(tutte)


# --- la mappa

func test_luoghi_nell_ordine_di_prima_e_senza_tagliere() -> void:
	_metti_nonna()
	assert_eq(Luoghi.disponibili(), Luoghi.ORDINE)
	assert_eq(Luoghi.tasto_di(&"tagliere"), &"tavola")


func test_la_frase_dice_dove_sta() -> void:
	assert_eq(Luoghi.frase(&"pozzo", false), "La nonna è al pozzo.")
	assert_eq(Luoghi.frase(&"orto", true), "La nonna va nell'orto.")
	for k: StringName in Postazioni.stazioni():
		assert_true(Luoghi.DOVE.has(k), "si sa dire dove è: %s" % k)


func test_un_tasto_per_ogni_posto_senza_sovrapporsi() -> void:
	_metti_nonna()
	for largo: int in LARGHEZZE:
		var v := await _vista("mappa", largo, "masseria")
		var visti: Array[StringName] = []
		for pianta: Control in v._piante:
			var presi: Array[Rect2] = []
			var area := Rect2(Vector2.ZERO, pianta.size).grow(0.5)
			var tasti: Dictionary = pianta.tasti()
			for chiave: StringName in tasti:
				var b: Button = tasti[chiave]
				var r := Rect2(b.position, b.size)
				visti.append(chiave)
				assert_true(area.encloses(r), "%s dentro la pianta a %d: %s in %s" % [chiave, largo, r, area])
				assert_true(r.size.x >= 43.5 and r.size.y >= 43.5, "%s si tocca: %s" % [chiave, r.size])
				for altro: Rect2 in presi:
					assert_false(r.intersects(altro), "%s non copre un altro tasto a %d" % [chiave, largo])
				presi.append(r)
				var m: Vector3 = Postazioni.nodi()[chiave].p
				assert_true(area.has_point(pianta.punto(m.x, m.z)), "il punto di %s si vede a %d" % [chiave, largo])
		assert_eq(visti.size(), Luoghi.ORDINE.size(), "un tasto per luogo a %d" % largo)


func test_toccare_un_posto_porta_li_la_nonna_e_il_segno() -> void:
	_metti_nonna()
	var v := await _vista("mappa", 354, "masseria")
	var fuori: Control = v._piante[0]
	var in_casa: Control = v._piante[1]
	assert_string_contains(v._stato.text, "al pozzo")
	for chiave: StringName in Luoghi.ORDINE:
		var dentro: bool = Postazioni.stazioni()[chiave].dentro
		var pianta: Control = in_casa if dentro else fuori
		var b: Button = pianta.tasti()[chiave]
		b.pressed.emit()
		assert_eq(_nonna.luogo, chiave, "va %s" % chiave)
		v.aggiorna()
		assert_true(b.button_pressed, "si accende %s" % chiave)
		assert_eq(v._stato.text, Luoghi.frase(chiave, false))
		var p: Vector3 = _nonna.global_position
		assert_eq(pianta._nonna, Vector2(p.x, p.z), "il segno sta dov'è la nonna")
		assert_eq((fuori if dentro else in_casa)._nonna, Vector2.INF, "nell'altra pianta non c'è")


func test_senza_la_nonna_la_mappa_lo_dice() -> void:
	var v := await _vista("mappa", 354, "masseria")
	assert_string_contains(_scritte(v), "non è ancora arrivata")
	assert_eq((v._piante[0].tasti() as Dictionary).size(), 0)


## La pianta è ricavata dai modelli: nessun posto all'aperto finisce dentro un edificio o un muretto
func test_la_pianta_va_d_accordo_col_mondo() -> void:
	assert_gt(Dati.EDIFICI.size(), 0)
	assert_gt(Dati.MURI.size(), 0)
	var forme: Array = Dati.EDIFICI + Dati.MURI
	for chiave: StringName in Postazioni.stazioni():
		if Postazioni.stazioni()[chiave].dentro:
			continue
		var p: Vector3 = Postazioni.nodi()[chiave].p
		for piatta: Array in forme:
			var poligono := PackedVector2Array()
			for i in range(0, piatta.size(), 2):
				poligono.append(Vector2(piatta[i], piatta[i + 1]))
			assert_false(Geometry2D.is_point_in_polygon(Vector2(p.x, p.z), poligono), "%s non è dentro un muro" % chiave)


func test_il_salento_dice_i_legami_delle_schede() -> void:
	var l := Mappa.luoghi_di(_ricette)
	var galatina: Dictionary = l.filter(func(p: Dictionary) -> bool: return p.chiave == "galatina")[0]
	assert_string_contains(str(galatina.legami), "origine attribuita")
	assert_eq(Mappa.legame_di("Frisa", {"legame": "diffusione", "nota": ""}), "", "«ci si mangia» non dice niente")
	assert_eq(Mappa.legame_di("Ciceri", {"legame": "origine", "nota": ""}), "Ciceri: origine.")


func test_il_foglio_del_salento_e_i_suoi_tasti() -> void:
	for largo: int in LARGHEZZE:
		var v := await _vista("mappa", largo, "salento")
		var carta: Control = v.find_children("*", "CartaSalento", true, false)[0]
		var presi: Array[Rect2] = []
		for b: Button in carta.get_children():
			var r := Rect2(b.position, b.size)
			assert_true(Rect2(Vector2.ZERO, carta.size).grow(0.5).encloses(r), "%s nella carta a %d" % [b.text, largo])
			for altro: Rect2 in presi:
				assert_false(r.intersects(altro), "%s libero a %d" % [b.text, largo])
			presi.append(r)
		assert_eq(presi.size(), Mappa.luoghi_di(_ricette).size())
		assert_string_contains(_scritte(v), "Pasticciotto")
	# si torna alla masseria dalla linguetta, e la mappa si riapre sull'ultimo foglio
	var v := await _vista("mappa", 354, "salento")
	_bottone(v, "La masseria").button_pressed = true
	assert_eq(v.foglio, &"masseria")
	v.mostra("")
	assert_eq(v.foglio, &"masseria")


# --- la casa

func test_la_casa_usa_la_stagione_della_data_e_porta_alla_mappa() -> void:
	var prima := Ambiente.stagione
	Ambiente.stagione = &"estate"  # un ricettario salvato mesi fa può dirlo
	var v := await _vista("casa", 354)
	var attesa: String = Calendario.NOMI_STAGIONE[String(Casa.stagione_di(Ambiente.data))].to_lower()
	Ambiente.stagione = prima
	assert_string_contains(_scritte(v), attesa)
	assert_not_null(_bottone(v, "La mappa"))


# --- le impostazioni

func test_le_scelte_restano_e_contano() -> void:
	var v := await _vista("impostazioni", 354)
	_bottone(v, "Molto grande").button_pressed = true
	await wait_process_frames(3)
	assert_eq(Memoria.leggi(Preferenze.CHIAVE).testo, "molto")
	assert_almost_eq(Grandezza.fattore(), 1.35, 0.001)
	assert_true(_bottone(v, "Molto grande").button_pressed, "la pagina rifatta la tiene accesa")
	_bottone(v, "Leggera").button_pressed = true
	assert_eq(Memoria.leggi(Preferenze.CHIAVE).qualita, "leggera")
	assert_eq(Preferenze.qualita(), &"leggera")
	_bottone(v, "Piena").button_pressed = true
	assert_eq(Preferenze.qualita(), &"piena")
	_bottone(v, "Pieno").button_pressed = true
	assert_false(Preferenze.calmo())
	_bottone(v, "Ridotto").button_pressed = true
	assert_true(Preferenze.calmo())
	assert_eq(Memoria.leggi(Preferenze.CHIAVE).movimento, "ridotto")


func test_la_grafica_dice_che_cosa_cambia_al_prossimo_avvio() -> void:
	assert_eq(Impostazioni.nota_grafica(&"piena", &"piena"), "Adesso è piena: ombre e modelli ricchi.")
	var n := Impostazioni.nota_grafica(&"leggera", &"piena")
	assert_string_contains(n, "Hai scelto la leggera")
	assert_string_contains(n, "prossimo avvio")


func test_ogni_canale_si_accende_si_regola_e_resta() -> void:
	Suoni.canali = Suoni.unisci({})
	var v := await _vista("impostazioni", 354)
	for c: Array in Impostazioni.CANALI:
		var chiave: String = c[0]
		var interruttore: BaseButton = null
		var cursore: HSlider = null
		for n: Control in v.find_children("*", "Control", true, false):
			if n.accessibility_name == "%s: acceso o spento" % c[1]:
				interruttore = n
			elif n.accessibility_name == "Volume " + str(c[1]).to_lower():
				cursore = n
		var prima: bool = Suoni.canali[chiave].on
		interruttore.button_pressed = not prima
		cursore.value = 0.25
		assert_eq(Memoria.leggi(Suoni.CHIAVE)[chiave].on, not prima, "%s resta" % chiave)
		assert_almost_eq(float(Memoria.leggi(Suoni.CHIAVE)[chiave].vol), 0.25, 0.001)


func test_scegliere_un_brano_accende_la_musica() -> void:
	Suoni.canali = Suoni.unisci({})
	var v := await _vista("impostazioni", 354)
	# anche il brano già scelto: a musica spenta vuol dire «suona»
	_bottone(v, "Segue l'ora").pressed.emit()
	assert_true(Suoni.canali.musica.on)
	await wait_process_frames(3)
	_bottone(v, "Bossa Town").pressed.emit()
	assert_eq(Memoria.leggi(Suoni.CHIAVE).musica.modo, "bossa")
	assert_true(Memoria.leggi(Suoni.CHIAVE).musica.on)
	await wait_process_frames(3)
	var accesa := false
	for n: Control in v.find_children("*", "Control", true, false):
		if n.accessibility_name == "Musica: acceso o spento" and not n.is_queued_for_deletion():
			accesa = (n as BaseButton).button_pressed
	assert_true(accesa, "anche l'interruttore lo mostra")
	Suoni.imposta("musica", "on", false)


func test_di_stagione_si_vedono_tutte_nel_ricettario() -> void:
	var prima := Ricettario.ricette
	var molte: Array = []
	for i in 9:  # più di quante ne mostra la Casa
		var r: Dictionary = _ricette[0].duplicate(true)
		r.slug = "stagione-%d" % i
		r.stagioni = [String(Casa.stagione_di(Ambiente.data))]
		molte.append(r)
	Ricettario.ricette = molte
	var falsa := FintaInterfaccia.new()
	var vera := Gioco.interfaccia
	Gioco.interfaccia = falsa
	var v := await _vista("casa", 354)
	var tasto := _bottone(v, "Vedi tutte le 9 di stagione")
	assert_not_null(tasto)
	tasto.pressed.emit()
	assert_eq(falsa.aperta, &"archivio")
	assert_eq(Ricettario.filtri.stagione, String(Casa.stagione_di(Ambiente.data)))
	assert_eq(Ricerca.filtra(molte, Ricettario.filtri).size(), 9)
	Gioco.interfaccia = vera
	falsa.free()
	Ricettario.filtri = Ricerca.filtri_vuoti()
	Ricettario.filtri_aperti = false
	Ricettario.ricette = prima


class FintaInterfaccia:
	extends Control
	var aperta := &""

	func apri(nome: StringName, _slug: String = "") -> void:
		aperta = nome


func test_dopo_il_si_la_nonna_si_presenta_nel_fumetto() -> void:
	_metti_nonna()
	var invito := InvitoVoce.new()
	add_child_autofree(invito)
	var c_era: Array = []  # c'era ancora l'invito quando ha parlato? (il fumetto allora tace)
	var ascolta := func(testo: String, _i: int, _n: int) -> void: c_era.append([testo, get_tree().has_group(&"invito_voce")])
	Eventi.battuta.connect(ascolta)
	var ricordo: Variant = Memoria.leggi(InvitoVoce.CHIAVE)
	invito.rispondi(true)
	await wait_process_frames(3)
	Eventi.battuta.disconnect(ascolta)
	Memoria.scrivi(InvitoVoce.CHIAVE, ricordo) if ricordo != null else Memoria.togli(InvitoVoce.CHIAVE)
	assert_eq(c_era.slice(0, 1), [["Eccomi, ora mi senti?", false]])


func test_il_nome_lungo_sta_intero_nella_carta() -> void:
	var r: Dictionary = _ricette[0].duplicate(true)
	r.titolo = "Gnocchi di patate alla maniera salentina"
	var carta := Pezzi.scheda_ricetta(r, func() -> void: pass)
	var tavola := Control.new()
	tavola.theme = load("res://ui/tema.tres")
	add_child_autofree(tavola)
	tavola.add_child(carta)
	carta.size = Vector2(140, 400)
	await wait_process_frames(4)
	for l: Label in carta.find_children("*", "Label", true, false):
		if l.text == r.titolo:
			assert_lte(l.get_line_count(), l.max_lines_visible, "nessuna riga tagliata")
			return
	fail_test("il nome non c'è")


func test_nella_scritta_disegno_la_i_non_apre_un_buco() -> void:
	assert_lt(DisegnoTratti.avanzo("I"), DisegnoTratti.avanzo("E") * 0.5)


## Giro 17: coi luoghi veri «Sannicola · 1» copriva «Salento · 72»
func test_nella_carta_i_tasti_non_si_coprono_coi_luoghi_veri() -> void:
	var luoghi: Array = []
	for l: Array in [["Arnesano", 40.34, 18.09, 1], ["Casarano", 40.01, 18.16, 1], ["Galatina", 40.17, 18.17, 3],
			["Gallipoli", 40.06, 17.99, 6], ["Lecce", 40.35, 18.17, 9], ["Parabita", 40.05, 18.13, 1],
			["Porto Cesareo", 40.26, 17.90, 1], ["Salento", 40.35, 18.17, 72], ["Sannicola", 40.09, 18.07, 1], ["Taranto", 40.46, 17.25, 1]]:
		luoghi.append({"chiave": str(l[0]).to_lower(), "nome": l[0], "lat": l[1], "lon": l[2], "quante": l[3]})
	for largo: int in [288, 322, 354, 600]:
		var finestra := SubViewport.new()
		finestra.size = Vector2i(800, 600)
		add_child_autofree(finestra)
		var carta := CartaSalento.new()
		carta.theme = load("res://ui/tema.tres")
		finestra.add_child(carta)
		carta.size = Vector2(largo, 0)
		await wait_process_frames(2)
		carta.metti(luoghi)
		carta.size = Vector2(largo, carta.custom_minimum_size.y)
		await wait_process_frames(2)
		var presi: Array[Rect2] = []
		for b: Button in carta.get_children():
			var r := Rect2(b.position, b.size)
			assert_true(Rect2(Vector2.ZERO, carta.size).grow(0.5).encloses(r), "%s nella carta a %d" % [b.text, largo])
			for altro: Rect2 in presi:
				assert_false(r.intersects(altro), "%s libero a %d (%s su %s, carta %s)" % [b.text, largo, r, altro, carta.size])
			presi.append(r)
