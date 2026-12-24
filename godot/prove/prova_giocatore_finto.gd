extends "res://prove/prova_giocatore_mosse.gd"
## Giocatore finto, parte 4 di 4: il giro. Gioca da sé con due pollici, vedendo solo ciò che è a schermo. Attraversa le
## viste, cucina una ricetta fino in tavola (gesti compresi), entra ed esce di casa, tocca la nonna e gli animali, poi va
## a zonzo. Fallisce su: errore di script, vicolo cieco (non si torna alla Casa con la masseria in vista), tasto che non
## fa niente, obiettivo non raggiunto entro N fotogrammi. Si lancia con strumenti/giocatore.sh.
## Uscita: 0 tutto bene · 1 guasto · 2 non verificato (si è rotto il giocatore, o non ha potuto provare).

const DATI := ["res://prove/dati/ricettario.json", "res://prove/dati/ricette-interfaccia.json"]
## che cosa cucina ogni seme: con 1, 2 e 3 passa la maggior parte dei gesti delle mani, con 4-7 altri
const RICETTE := ["Ciceri e tria", "Sagne 'ncannulate", "Caviale dei poveri", "Fave e cicorie", "Pittule", "Pasticciotto leccese", "Frisa salentina"]


## Il ricettario senza rete e senza server: risponde subito dai dati di prova, sempre uguale
class ReteFinta extends RicettarioRete:
	var dati: Dictionary

	func _init() -> void:
		var base: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATI[0]))
		var altre: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATI[1]))
		var presi := {}
		for r: Dictionary in base.ricette:
			presi[r.slug] = true
		base.ricette.append_array((altre.ricette as Array).filter(func(r: Dictionary) -> bool: return not presi.has(r.slug)))
		base["account"] = false
		base["redazione"] = false
		dati = base

	func richiesta(url: String, _corpo: Variant = null, _intestazioni: PackedStringArray = [], _attesa: float = 20.0) -> Dictionary:
		await (Engine.get_main_loop() as SceneTree).process_frame
		if url.contains("azione=tutte"):
			return {"rete": true, "codice": 200, "dati": dati.duplicate(true)}
		if url.ends_with("sessione.php"):
			return {"rete": true, "codice": 200, "dati": {"ok": true, "utente": null}}
		return {"rete": false, "codice": 0, "dati": null}


# --- avvio

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	OS.add_logger(registro)
	seme = int(Avvio.parametro("seme", "1"))
	limite = int(Avvio.parametro("limite", str(limite)))
	esplora = int(Avvio.parametro("esplora", str(esplora)))
	verboso = Avvio.parametro("verboso") == "1"
	cartella_foto = Avvio.parametro("foto")
	var lati := Avvio.parametro("misura", "390x844").split("x")
	var misura := Vector2i(int(lati[0]), int(lati[1]))
	if DisplayServer.get_name() == "headless":
		get_window().size = misura
	else:
		RenderingServer.render_loop_enabled = false  # con uno schermo si disegna solo per le foto
	Preferenze.tocco = true
	Preferenze.telefono = mini(misura.x, misura.y) < 700
	rng.seed = seme
	var rete := ReteFinta.new()
	add_child(rete)
	Ricettario.http = rete
	_ascolta()
	dita = Dita.new()
	add_child(dita)
	print("GIOCATORE seme=%d misura=%dx%d" % [seme, misura.x, misura.y])
	add_child((load("res://gioco.tscn") as PackedScene).instantiate())
	await _gioca()
	_chiudi("")


func _ascolta() -> void:
	for s: Dictionary in Eventi.get_signal_list():
		var nome: String = s.name
		conti[nome] = 0
		var quanti := (s.args as Array).size()
		Eventi.connect(nome, _conta.bind(nome).unbind(quanti) if quanti > 0 else _conta.bind(nome))
	conti["animale"] = 0
	Eventi.gesto.connect(func(nome: StringName, _p: Vector3) -> void:
		if nome in ANIMALI:
			conti.animale += 1)
	Eventi.vista_cambiata.connect(func(v: StringName, _s: String) -> void: viste[v] = true)


func _conta(nome: String) -> void:
	conti[nome] += 1


## Se il giocatore si pianta (un suo errore ferma la sequenza) si chiude lo stesso, da «non verificato»
func _process(_delta: float) -> void:
	if dita and not _finito and (dita.fotogramma - _ultimo_segno > SILENZIO_MASSIMO or dita.fotogramma > limite + 2000):
		_chiudi("il giocatore si è fermato durante «%s»" % obiettivo)


# --- il giro

func _gioca() -> void:
	if not await _raggiungi("la masseria si vede", func() -> bool: return conti.mondo_pronto > 0, [], 1500, true):
		return
	await _raggiungi("titolo d'ingresso superato", func() -> bool: return get_tree().get_nodes_in_group(&"sopra_tutto").is_empty(), [], 400)
	await _raggiungi("tutta la masseria arrivata", func() -> bool: return conti.tutto_pronto > 0, [], 1500, true)
	seed(seme)  # il gioco ha rimescolato il caso per conto suo: da qui è di nuovo fisso
	var tappe: Array[Callable] = [_tappa_ricettario, _tappa_impostazioni, _tappa_quaderno, _tappa_mappa, _tappa_proponi, _tappa_chat, _tappa_casa, _tappa_nonna, _tappa_animale, _tappa_cucina]
	for i in range(tappe.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t := tappe[i]
		tappe[i] = tappe[j]
		tappe[j] = t
	for t in tappe:
		if dita.fotogramma > limite:
			break
		await t.call()
		await _verifica_ritorno()
	obiettivo = "a zonzo"
	for i in esplora:
		if dita.fotogramma > limite:
			_guasto("limite", "obiettivo", "giro non finito entro %d fotogrammi" % limite)
			break
		_segno()
		if not await _sovrapposti():
			await _mossa_a_caso()
		await _guarda_schermo()
		if i % 25 == 24:
			await _verifica_ritorno()
	await _verifica_ritorno()


func _tappa_ricettario() -> void:
	if await _raggiungi("il ricettario", func() -> bool: return _vista() == &"archivio", ["Ricette", "Le ricette", _e_apri_ricette], 900):
		await _curiosa(5)


func _tappa_impostazioni() -> void:
	if await _raggiungi("le impostazioni", func() -> bool: return _vista() == &"impostazioni", ["Impostazioni", "Suoni e voce", _e_apri_ricette], 900):
		await _curiosa(6)


func _tappa_quaderno() -> void:
	if await _raggiungi("il quaderno", func() -> bool: return _vista() == &"quaderno", ["Quaderno", _e_apri_ricette], 900):
		await _curiosa(2)


func _tappa_mappa() -> void:
	if await _raggiungi("i luoghi delle ricette", func() -> bool: return _vista() == &"mappa", ["La mappa", "Casa", _e_apri_ricette], 900):
		await _curiosa(3)


func _tappa_proponi() -> void:
	if not await _raggiungi("«cosa preparo?»", func() -> bool: return _vista() == &"proponi", ["Nonna, cosa preparo?", "Casa", _e_apri_ricette], 900):
		return
	if await _scrivi_in("Es. ho dei ceci", "ceci"):
		await _raggiungi("una proposta della nonna", func() -> bool: return _vista() == &"proponi" and not Gioco.interfaccia.nodo_vista().find_children("*", "ElencoRicette", true, false).is_empty(), ["Proponi"], 300)


func _tappa_chat() -> void:
	if not await _raggiungi("la domanda alla nonna", func() -> bool: return _campo("Chiedi alla nonna") != null, ["Chiedi alla nonna", "Casa", _e_apri_ricette], 900):
		return
	if await _scrivi_in("Chiedi alla nonna", "fave"):
		await _raggiungi("una risposta della nonna", func() -> bool: return _scritta(Gioco.interfaccia.pannello.chat, "Dal ricettario"), ["Chiedi"], 300)


## In casa e poi di nuovo fuori, col menu «Dove va la nonna»
func _tappa_casa() -> void:
	var stanze := ["Cantina", "Dispensa", "Sala", "Forno", "Focolare"]
	var fuori := ["Pozzo", "Orto", "Belvedere"]
	var stanza: String = stanze[(seme - 1) % stanze.size()]
	var posto: String = fuori[(seme - 1) % fuori.size()]
	var dentro := func() -> bool: return Gioco.nonna.dentro and not Gioco.nonna.in_cammino
	var uscita := func() -> bool: return not Gioco.nonna.dentro and not Gioco.nonna.in_cammino
	if await _raggiungi("in casa (%s)" % stanza, dentro, [_e_posto(stanza), _menu_se_ferma, _e_abbassa, "Casa", _e_apri_ricette], 3000, false, _aspetta_lei):
		await _foto("in-casa")
		await _curiosa(3)
		await _verifica_ritorno()
		await _raggiungi("di nuovo fuori (%s)" % posto, uscita, [_e_posto(posto), _menu_se_ferma, _e_abbassa, "Casa", _e_apri_ricette], 3000, false, _aspetta_lei)


## La voce di un luogo, nel menu o tra i tasti della Casa
func _e_posto(posto: String) -> Callable:
	return func(c: Control) -> bool: return c.theme_type_variation in [&"Voce", &"Luogo"] and Dita.nome(c) == posto


## Mentre la nonna cammina si aspetta: cambiarle meta a ogni passo la terrebbe per strada per sempre
func _aspetta_lei() -> bool:
	if not Gioco.nonna.in_cammino:
		return false
	await dita.aspetta(10)
	return true


func _tappa_nonna() -> void:
	var prima: int = conti.nonna_toccata
	await _raggiungi("la nonna toccata", func() -> bool: return conti.nonna_toccata > prima, ["Solo nonna", _e_abbassa], 900, false, _tocca_nonna)


func _tappa_animale() -> void:
	var prima: int = conti.animale
	# facoltativo: dipende da dove sta la nonna se ce n'è uno in vista
	await _raggiungi("un animale toccato", func() -> bool: return conti.animale > prima, ["Solo nonna", _e_abbassa], 900, false, _cerca_animale, true)


func _e_apri_ricette(c: Control) -> bool:
	return Dita.nome(c) == "Apri ricette"  # col pannello chiuso è la strada per tutto il resto


## Il tasto «Dove va la nonna», ma solo quando lei è ferma: per strada si aspetta che arrivi
func _menu_se_ferma(c: Control) -> bool:
	return Dita.nome(c) == "Dove va la nonna" and not Gioco.nonna.in_cammino


# --- la cucina guidata

func _tappa_cucina() -> void:
	var titolo: String = RICETTE[(seme - 1) % RICETTE.size()]
	var carta := func(c: Control) -> bool: return Dita.nome(c).begins_with(titolo + ".")
	var sua := func() -> bool: return _vista() == &"ricetta" and str(Ricettario.ricetta(Gioco.interfaccia.slug()).get("titolo", "")) == titolo
	if not await _raggiungi("il ricettario per cercare «%s»" % titolo, func() -> bool: return _vista() == &"archivio", ["Ricette", "Le ricette", _e_apri_ricette], 900):
		return
	await _togli_filtri()
	await _scrivi_in("Nome o ingrediente", titolo.get_slice(" ", 0).to_lower())
	if not await _raggiungi("la scheda di «%s»" % titolo, sua, [carta, "Indietro", "Ricette", _e_apri_ricette], 1500):
		return
	# Indietro deve riportare dove si era
	await _indizio(["Indietro"])
	if _vista() != &"archivio":
		_nota("indietro", "«Indietro» dalla scheda non riporta al ricettario ma a «%s»" % _vista())
	if not await _raggiungi("di nuovo la scheda", sua, [carta, "Ricette", _e_apri_ricette], 900):
		return
	if not await _raggiungi("la cucina guidata", func() -> bool: return _vista() == &"cucina", ["Cuciniamola insieme", carta, "Ricette", _e_apri_ricette], 900):
		return
	# esci a metà e riprendi dalla Casa
	await _raggiungi("il secondo passo", func() -> bool: return _vista() == &"cucina" and Ricettario.passo_corrente == 1, [_avanti_cucina, "Cuciniamola insieme", "Riprendi", carta, "Ricette", _e_apri_ricette], 900)
	await _raggiungi("uscito dalla cucina", func() -> bool: return _vista() == &"ricetta", ["Esci", _e_freccia_in_cima, carta, "Ricette", _e_apri_ricette], 600)
	if not await _raggiungi("la cucina ripresa dalla Casa al passo 2", func() -> bool: return _vista() == &"cucina" and Ricettario.passo_corrente == 1, ["Riprendi", "Casa", _e_apri_ricette], 900):
		return
	if not await _cucina_fino_in_tavola(titolo):
		return
	await _foto("in-tavola")
	await _verifica_ritorno()
	await _raggiungi("«%s» segnata nel quaderno" % titolo, func() -> bool: return _vista() == &"quaderno" and Gioco.interfaccia.nodo_vista().find_children("*", "Button", true, false).any(func(b: Button) -> bool: return b.text == titolo), ["Il quaderno", "Quaderno", _e_apri_ricette], 900)


## Sul telefono la riga «Esci» non c'è: si esce con la freccia in cima (quella in basso torna solo di un passo)
func _e_freccia_in_cima(c: Control) -> bool:
	return c == Gioco.interfaccia.pannello.testata.tasto


func _cucina_fino_in_tavola(titolo: String) -> bool:
	obiettivo = "cucinare «%s» fino in tavola" % titolo
	obiettivi += 1
	var fine := dita.fotogramma + 12000
	var visti := {}
	var lasciato := false
	while _vista() != &"fine":
		if dita.fotogramma > fine or dita.fotogramma > limite:
			_guasto(obiettivo, "obiettivo", "«%s» non raggiunto (fermo al passo %d)" % [obiettivo, Ricettario.passo_corrente + 1])
			return false
		_segno()
		if await _sovrapposti():
			continue
		var m := _mani()
		if m and m.gesto:
			if not lasciato:  # una volta si lascia fare alla nonna: deve riportare al passo
				lasciato = true
				await dita.aspetta(20)
				await _indizio(["Fai tu, nonna"])
				await dita.aspetta(20)
				if m.gesto:
					_guasto("fai-tu", "vicolo cieco", "«Fai tu, nonna» non lascia il gesto")
				else:
					await _indizio(["Lo faccio io"])
			else:
				await _fai_gesto(m)
			continue
		if _vista() != &"cucina":
			await _indizio(["Riprendi", "Cuciniamola insieme", "Casa", _e_apri_ricette])
			continue
		var passo := Ricettario.passo_corrente
		if not visti.has(passo):
			visti[passo] = true
			await _guarda_schermo()
			if rng.randf() < 0.5:
				await _indizio(["Avvia"])
			if rng.randf() < 0.3:
				await _indizio([func(c: Control) -> bool: return Dita.nome(c).begins_with("Fammi vedere") or Dita.nome(c) == "Leggimi il passo"])
			await _indizio(["Lo faccio io"])
			await dita.aspetta(5)
			continue
		var quanti := (Ricettario.ricetta(Gioco.interfaccia.slug()).get("passi", []) as Array).size()
		if rng.randf() < 0.25 and passo < quanti - 1:
			await _sfoglia()
		elif not await _indizio([_avanti_cucina]):
			await _mossa_a_caso()
		await dita.aspetta(8)
	riusciti += 1
	_annota("✓ " + obiettivo)
	return true


func _avanti_cucina(c: Control) -> bool:
	return c is Button and c.theme_type_variation == &"Pieno" and (c as Button).text in ["Avanti", "Servi in tavola"]


## Le mosse a caso possono aver lasciato dei filtri: si tolgono coi tasti, se no la ricetta non si trova
func _togli_filtri() -> void:
	var tutte := func(c: Control) -> bool: return c is Button and (c as Button).text.begins_with("Tutte") and Ricettario.filtri.categoria != ""
	var apri := func(c: Control) -> bool: return Dita.nome(c).begins_with("Filtri") and not Ricettario.filtri_aperti
	var chiudi := func(c: Control) -> bool: return Dita.nome(c).begins_with("Filtri") and Ricettario.filtri_aperti
	for i in 8:
		if Ricettario.filtri != Ricerca.filtri_vuoti():
			await _indizio(["Togli i filtri", tutte, apri])
		elif Ricettario.filtri_aperti:  # aperti, spingono i risultati fuori dallo schermo
			await _indizio([chiudi])
		else:
			return
		await dita.aspetta(8)


## Scorre il passo col dito verso sinistra, come una pagina
func _sfoglia() -> void:
	var area := Dita.visibile(Gioco.interfaccia.pannello.scorri)
	if area.size.x < 200.0 or area.size.y < 60.0:
		return
	var prima := Ricettario.passo_corrente
	var y := area.position.y + area.size.y * 0.3
	_annota("sfoglio il passo col dito")
	await dita.trascina(Vector2(area.end.x - 30.0, y), Vector2(area.position.x + 40.0, y), 6, 0)
	await dita.aspetta(8)
	if _vista() == &"cucina" and Ricettario.passo_corrente == prima:
		_nota("sfoglia", "scorrere il passo col dito verso sinistra non va avanti (passo %d)" % (prima + 1))


# --- obiettivi e verdetto

## Gioca finché `fatto` è vero: di solito tocca ciò che negli `indizi` somiglia alla meta, ogni tanto fa altro.
## `mossa` è un'azione sul mondo (tocco sulla nonna…) da provare prima.
func _raggiungi(nome: String, fatto: Callable, indizi: Array, tetto: int, solo_attesa: bool = false, mossa: Callable = Callable(), facoltativo: bool = false) -> bool:
	obiettivo = nome
	obiettivi += 1
	var fine := dita.fotogramma + tetto
	while not fatto.call():
		if dita.fotogramma > limite:
			_guasto("limite", "obiettivo", "giro non finito entro %d fotogrammi (fermo su «%s»)" % [limite, nome])
			return false
		if dita.fotogramma > fine:
			if facoltativo:
				_nota(nome, "«%s» non riuscito entro %d fotogrammi (facoltativo)" % [nome, tetto])
				obiettivi -= 1
			else:
				var lei := "nonna: %s%s%s" % [Gioco.nonna.luogo, ", in cammino" if Gioco.nonna.in_cammino else "", ", dentro" if Gioco.nonna.dentro else ""] if Gioco.nonna else ""
				_guasto(nome, "obiettivo", "«%s» non raggiunto entro %d fotogrammi (si è in %s; %s)" % [nome, tetto, _dove(), lei])
				await _foto("mancato-%d" % obiettivi)
			return false
		_segno()
		if solo_attesa:
			await dita.aspetta(5)
			continue
		if await _sovrapposti():
			continue
		if mossa.is_valid() and await mossa.call():
			pass
		elif not await _indizio(indizi):
			if rng.randf() < 0.3:
				await _mossa_a_caso()
			else:
				await dita.aspetta(20)  # si aspetta: la nonna cammina, una pagina si apre
		await dita.aspetta(3)
		await _guarda_schermo()
	riusciti += 1
	_annota("✓ " + nome)
	return true


func _chiudi(piantato: String) -> void:
	if _finito:
		return
	_finito = true
	for e in registro.errori:
		_guasto("script-" + e.get_slice("\n", 0), "SCRIPT ERROR", e)
	for e: String in registro.altri:
		print("GIOCATORE ERRORE DEL MOTORE (%d volte) %s" % [registro.altri[e], e])
	var non_verificato := piantato
	if not registro.miei.is_empty():
		non_verificato = "errore nel giocatore: " + registro.miei[0]
	print("GIOCATORE viste: ", ", ".join(viste.keys().map(func(v: Variant) -> String: return str(v))))
	print("GIOCATORE gesti (fotogrammi): ", gesti)
	print("GIOCATORE tasti diversi toccati: %d; tocchi: %d; senza effetto ma giusti: %s" % [premuti.size(), azioni, tollerati])
	var esito := 1 if not guasti.is_empty() else 0
	if esito == 0 and non_verificato != "":
		esito = 2
	if non_verificato != "":
		print("GIOCATORE NON VERIFICATO ", non_verificato)
	print("GIOCATORE ESITO %s seme=%d obiettivi=%d/%d guasti=%d note=%d fotogrammi=%d" % [["ok", "guasto", "non_verificato"][esito], seme, riusciti, obiettivi, guasti.size(), note.size(), dita.fotogramma])
	OS.remove_logger(registro)
	get_tree().quit(esito)
