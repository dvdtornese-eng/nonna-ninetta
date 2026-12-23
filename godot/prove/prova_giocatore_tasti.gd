extends "res://prove/prova_giocatore_base.gd"
## Giocatore finto, parte 2 di 4: i controlli. Un tasto deve far vedere qualcosa, da ogni posto si deve tornare
## alla masseria, nessun tasto intero sullo schermo deve essere coperto.

const ATTESA_EFFETTO := 45  ## fotogrammi entro cui un tasto deve far vedere qualcosa


# --- il tasto e la sua prova

## Tocca il primo comando che somiglia a un indizio (testo, nome o regola), scorrendo se serve
func _indizio(indizi: Array) -> bool:
	var tutti := dita.comandi()
	for i: Variant in indizi:
		var trovati := tutti.filter(func(c: Control) -> bool:
			if i is Callable:
				return bool((i as Callable).call(c))
			return Dita.nome(c) == i or (c is Button and (c as Button).text == i))
		while not trovati.is_empty():
			var c: Control = trovati.pop_at(rng.randi() % trovati.size())
			if not is_instance_valid(c):
				continue
			if dita.punto(c) == Vector2.INF and not await dita.porta_in_vista(c):
				continue
			await _premi(c)
			return true
	return false


## Tocca un comando e controlla che si veda un effetto; se non si vede niente, riprova una volta
func _premi(c: Control) -> void:
	var p := dita.punto(c)
	if p == Vector2.INF:
		return
	var chi := Dita.nome(c).get_slice(". ", 0)
	var dove := _dove()
	var acceso := c is BaseButton and (c as BaseButton).toggle_mode and (c as BaseButton).button_pressed
	var scheda := c.theme_type_variation == &"Scheda"
	azioni += 1
	premuti[chi] = int(premuti.get(chi, 0)) + 1
	_annota("tocco «%s» (%s)" % [chi, dove])
	await _calma()
	var prima := _impronta()
	p = dita.punto(c) if is_instance_valid(c) else Vector2.INF
	if p == Vector2.INF:
		return
	var scusa := _scusa(c)  # a schermo fermo: una lista in corsa sposta le sezioni
	var nel_fumetto: bool = Gioco.interfaccia.fumetto.is_ancestor_of(c)
	await dita.tocca(p)
	var effetto := await _effetto(prima, nel_fumetto)
	if scheda and acceso and is_instance_valid(c) and not (c as BaseButton).button_pressed:
		_nota("scheda-" + chi, "ritoccando la scheda «%s» già aperta si spegne la sua evidenza" % chi)
		await _foto("scheda-spenta")
		return
	if effetto or not is_instance_valid(c) or c is LineEdit or c is Slider:
		return
	if scusa == "" and acceso and is_instance_valid(c) and (c as BaseButton).button_pressed:
		scusa = "scelta già accesa"
	if scusa == "" and chi.begins_with("Suoni e voce") and _vista() == &"impostazioni":
		scusa = "sei già nelle impostazioni (non scorre fino ai suoni: segnalato a cucina e interfaccia)"
	if scusa != "":
		tollerati[chi] = scusa
		return
	if not is_instance_valid(c) or dita.punto(c) == Vector2.INF:
		return
	await dita.liste_ferme()  # il primo tocco può aver solo fermato una lista in corsa
	await _calma()
	prima = _impronta()
	await dita.tocca(dita.punto(c))
	if not await _effetto(prima, nel_fumetto):
		_guasto("tasto-%s-%s" % [chi, _vista()], "tasto che non fa niente", "«%s» in %s non fa vedere niente" % [chi, dove])
		await _foto("tasto-%d" % guasti.size())


## I casi in cui è giusto che non succeda niente, decisi prima di toccare
func _scusa(c: Control) -> String:
	var chi := Dita.nome(c)
	var ui := Gioco.interfaccia
	if chi.begins_with("Schermo intero"):
		return "senza un vero schermo non si vede"
	if chi == "Leggimi il passo" and not OS.has_feature("web"):
		return "senza registrazione qui la voce tace (sul web parla il browser)"
	if c.theme_type_variation == &"Link" and _vista() == &"ricetta" and str(Ricettario.ricetta(ui.slug()).get("titolo", "")) == chi:
		_nota("link-gia-li", "il collegamento «%s» nella conversazione porta alla ricetta già aperta e non fa niente" % chi)
		return "si è già su quella ricetta"
	if chi == "Suoni e voce" and _vista() == &"impostazioni" and ui.pannello.stato != &"linea":
		return "le impostazioni sono già aperte"
	if chi in ["Chiedi", "Proponi"]:
		for f: Node in c.get_parent().get_children():
			if f is LineEdit and (f as LineEdit).text.strip_edges() == "":
				return "campo vuoto"
	if c.theme_type_variation in [&"Voce", &"Luogo"] and Gioco.nonna and Luoghi.nome(Gioco.nonna.luogo) == chi:
		return "la nonna è già lì"
	if c.theme_type_variation == &"Link" and chi in ["Ingredienti", "Procedimento", "Storia", "Fonti"] and _vista() == &"ricetta":
		var sezioni: Dictionary = ui.nodo_vista().get("_sezioni")
		var s: ScrollContainer = ui.pannello.scorri
		var titolo: Control = sezioni.get(chi.to_lower())
		if titolo:
			var meta: float = s.scroll_vertical + titolo.global_position.y - s.global_position.y
			var fondo: float = s.get_v_scroll_bar().max_value - s.get_v_scroll_bar().page
			if absf(clampf(meta, 0.0, maxf(0.0, fondo)) - s.scroll_vertical) < 30.0:
				return "la sezione è già in vista"
	return ""


## Aspetta che lo schermo stia fermo, per non scambiare un movimento di prima per l'effetto del tocco
func _calma() -> void:
	var prima: Array = []
	var uguali := 0
	for i in 40:
		var ora := _impronta()
		uguali = uguali + 1 if ora == prima else 0
		prima = ora
		if uguali >= 3:
			return
		await dita.aspetta(1)


## `nel_fumetto`: il tasto toccato sta nel fumetto della nonna, quindi conta anche che il fumetto se ne vada. Per gli
## altri no: il fumetto si chiude da sé, e farebbe passare per vivo un tasto morto. Lo stesso per l'invito alla voce,
## che compare da sé al primo tocco: conta solo che se ne vada.
func _effetto(prima: Array, nel_fumetto: bool) -> bool:
	for i in ATTESA_EFFETTO:
		var ora := _impronta()
		var comparso: bool = (ora[1] and (not prima[1] or ora[2] != prima[2])) or (ora[3] and not prima[3])
		if ora[0] != prima[0] or comparso or ora[4] < prima[4] or (nel_fumetto and ora != prima):
			return true
		await dita.aspetta(1)
	return false


## Tutto ciò che un tocco può cambiare e che chi gioca nota: [stato, fumetto visibile, sua frase, voce che parla,
## inviti alla voce aperti].
## Fuori ciò che cambia da sé (ora, lettere del fumetto, gesti della nonna, camera che la segue).
func _impronta() -> Array:
	var ui := Gioco.interfaccia
	var v: Array = [_vista(), ui.slug(), ui.pannello.stato, ui.pannello.visible, roundi(ui.pannello.larghezza), ui.pannello.chat_aperta_girato(),
		conti.avviso, conti.vista_cambiata, conti.passo_ricetta, conti.nonna_toccata, conti.nonna_partita, conti.discorso, conti.pensa, conti.ambiente_cambiato,
		get_tree().get_node_count_in_group(&"sopra_tutto")]
	_scrivi_comandi(ui, v)
	var n := Gioco.nonna
	if n:
		v.append_array([n.luogo, n.in_cammino, n.dentro])
	var cam := Gioco.camera
	if cam:
		v.append_array([snappedf(cam.zoom, 0.01), snappedf(cam.imbardata, 0.01), snappedf(cam.alzo, 0.01), cam.sulle_mani()])
	var m := _mani()
	if m:
		v.append_array([m.gesto != null, snappedf(m.gesto.fatto, 0.01) if m.gesto else 0.0])
	v.append_array([Ambiente.get("_meta"), JSON.stringify(Suoni.canali), JSON.stringify(Preferenze.scelte),
		JSON.stringify(Ricettario.mio), JSON.stringify(Ricettario.filtri), Ricettario.filtri_aperti, _memoria(), _aperti()])
	return [str(v), ui.fumetto.is_visible_in_tree(), ui.fumetto.testo_intero(), Suoni.sta_parlando(), get_tree().get_node_count_in_group(&"invito_voce")]


## Le scritte, i tasti e lo scorrimento dell'interfaccia (senza posizioni: il fumetto segue la testa della nonna)
func _scrivi_comandi(n: Node, v: Array) -> void:
	if n is Avvisi or n == Gioco.interfaccia.fumetto or n.is_in_group(&"invito_voce"):
		return
	if n is Control:
		var c := n as Control
		if not c.visible or c.modulate.a < 0.05:
			return
		if c is Label:
			v.append(_orari.sub((c as Label).text, "#", true))
		elif c is BaseButton:
			var b := c as BaseButton
			v.append_array([_orari.sub((b as Button).text, "#", true) if b is Button else "", b.button_pressed, b.disabled,
				(b as Button).icon.resource_path if b is Button and (b as Button).icon else ""])
		elif c is LineEdit:
			v.append_array([(c as LineEdit).text, c.has_focus()])
		elif c is Slider:
			v.append((c as Slider).value)
		elif c is ScrollContainer:
			v.append_array([(c as ScrollContainer).scroll_horizontal, (c as ScrollContainer).scroll_vertical])
	for f in n.get_children():
		_scrivi_comandi(f, v)


## La memoria del dispositivo (preferite, cucina a metà, scelte): i file di user://
func _memoria() -> int:
	var tutto := ""
	for f in DirAccess.get_files_at("user://"):
		if f.ends_with(".json"):
			tutto += f + FileAccess.get_file_as_string("user://" + f)
	return tutto.hash()


## Gli indirizzi aperti fuori dal gioco: li annota il finto xdg-open di strumenti/giocatore.sh
func _aperti() -> int:
	var f := OS.get_environment("GIOCATORE_APERTI")
	return FileAccess.get_file_as_string(f).length() if f != "" and FileAccess.file_exists(f) else 0


# --- ciò che sta davanti, campi di testo

## Il titolo d'ingresso, una conferma, l'invito alla voce: ciò che sta davanti e va tolto
func _sovrapposti() -> bool:
	for n: Node in get_tree().get_nodes_in_group(&"sopra_tutto"):
		if n is Ingresso:
			await dita.tocca(dita.schermo().get_center())
			await dita.aspetta(20)
			return true
		if n is Conferma:
			var scelte := n.find_children("*", "Button", true, false)
			await _premi(scelte[rng.randi() % scelte.size()])
			return true
	if await _indizio(["Chiudi la guida"]):
		return true
	var inviti := get_tree().get_nodes_in_group(&"invito_voce")
	if not inviti.is_empty() and (inviti[0] as Control).is_visible_in_tree():
		return await _indizio(["Sì" if seme % 2 == 1 else "No, in silenzio"])
	return false


func _campo(segnaposto: String) -> LineEdit:
	for c in dita.comandi():
		if c is LineEdit and (c as LineEdit).placeholder_text.begins_with(segnaposto):
			return c
	return null


## Tocca un campo e scrive una parola
func _scrivi_in(segnaposto: String, testo: String) -> bool:
	var c := _campo(segnaposto)
	if not c or (dita.punto(c) == Vector2.INF and not await dita.porta_in_vista(c)):
		_nota("campo-" + segnaposto, "il campo «%s» non si trova o non si raggiunge" % segnaposto)
		return false
	_annota("scrivo «%s» in «%s»" % [testo, segnaposto])
	await dita.tocca(dita.punto(c))
	await dita.aspetta(10)
	if not is_instance_valid(c) or not c.has_focus():
		_guasto("fuoco-" + segnaposto, "tasto che non fa niente", "toccando il campo «%s» non si può scrivere" % segnaposto)
		return false
	c.clear()
	await dita.scrivi(testo)
	await dita.aspetta(10)
	return true


func _scritta(radice: Node, testo: String) -> bool:
	return radice != null and radice.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text == testo)


# --- la strada di casa e i tasti coperti

## A foglio pieno la masseria è coperta: la strada a schermo è la maniglia in cima al pannello
func _e_abbassa(c: Control) -> bool:
	return c is Maniglia and c.accessibility_name.begins_with("Pannello a tutto schermo")


## La Casa con la masseria in vista e niente davanti
func _a_casa() -> bool:
	var m := _mani()
	return get_tree().get_nodes_in_group(&"sopra_tutto").is_empty() and not (m and m.gesto) \
		and not get_viewport().disable_3d and _vista() == &"casa"


## Da dove si è, si torna a casa con i soli comandi a schermo. Se non ci si riesce, è un vicolo cieco.
func _verifica_ritorno() -> void:
	if not Gioco.interfaccia or _finito:
		return
	var da := _dove()
	var prima := obiettivo
	obiettivo = "tornare alla masseria"
	if not await _torna_a_casa():
		_guasto("cieco-" + da, "vicolo cieco", "da %s non si torna alla Casa con la masseria in vista" % da)
		await _foto("vicolo-%d" % guasti.size())
	obiettivo = prima


func _torna_a_casa() -> bool:
	for i in 14:
		if _a_casa():
			return true
		_segno()
		if await _sovrapposti():
			continue
		var menu: Array = get_tree().get_nodes_in_group(&"sopra_tutto").filter(func(n: Node) -> bool: return n is MenuLuoghi)
		if not menu.is_empty():
			await _tocca_fuori(menu[0])
			continue
		var m := _mani()
		var strade: Array = ["Fai tu, nonna", "Torna alla ricetta"] if m and m.gesto else []
		if _vista() != &"casa":
			strade.append_array([func(c: Control) -> bool: return c.theme_type_variation == &"Scheda" and Dita.nome(c) == "Casa", "Indietro", "Apri ricette", "Esci", _e_abbassa])
		else:
			strade.append_array([_e_abbassa, "Solo nonna", "Apri ricette"])
		if not await _indizio(strade):
			await dita.aspetta(20)
		await dita.aspetta(10)
	# ultima prova: un tocco su ciascun tasto a schermo
	for c in dita.toccabili():
		if is_instance_valid(c) and c is BaseButton and not _a_casa():
			await _premi(c)
	return _a_casa()


func _tocca_fuori(velo: Control) -> void:
	var s := dita.schermo().size
	for p: Vector2 in [Vector2(20, s.y - 20), Vector2(s.x - 20, s.y - 20), Vector2(20, s.y / 2.0)]:
		if dita.sotto(p) == velo:
			await dita.tocca(p)
			await dita.aspetta(5)
			return


## La prima volta su uno schermo nuovo: ci sono tasti coperti da qualcos'altro?
func _guarda_schermo() -> void:
	var m := _mani()
	if not Gioco.interfaccia or not get_tree().get_nodes_in_group(&"sopra_tutto").is_empty() or not get_tree().get_nodes_in_group(&"invito_voce").is_empty() or (m and m.gesto):
		return
	var firma := "%s|%s|%s" % [_vista(), Gioco.interfaccia.pannello.stato, Gioco.nonna.dentro if Gioco.nonna else false]
	if _schermi.has(firma):
		return
	_schermi[firma] = true
	await dita.aspetta(12)
	await dita.liste_ferme()
	await _foto("schermo-" + firma.replace("|", "-"))
	var coperti := _coperti()
	if coperti.is_empty():
		return
	await dita.aspetta(150)  # un fumetto o un avviso se ne vanno da soli
	for c: Control in _coperti():
		if c in coperti:
			var s := dita.sotto(Dita.visibile(c).get_center())
			var foglio: Pannello = Gioco.interfaccia.pannello
			if foglio.coperto().has_point(Dita.visibile(c).get_center()) and not foglio.is_ancestor_of(c):
				continue  # sta dietro il foglio: non si vede, è voluto
			_nota("coperto-%s-%s" % [Dita.nome(c), firma], "«%s» è coperto da %s (schermo %s)" % [Dita.nome(c), s.get_class() + " " + str(s.theme_type_variation) if s else "?", firma])
			await _foto("coperto-%d" % note.size())


## Tasti interi sullo schermo che il dito non può raggiungere
func _coperti() -> Array:
	return dita.comandi().filter(func(c: Control) -> bool:
		if not c is BaseButton or c.theme_type_variation == &"SopraCarta":
			return false
		var r := Dita.visibile(c)
		return r.get_area() > c.size.x * c.size.y * 0.75 and dita.punto(c) == Vector2.INF)
