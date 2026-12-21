extends Vista
## La scheda di una ricetta: in alto ciò che serve per decidere e il tasto per cucinare, sotto un indice che porta a
## Ingredienti, Procedimento, Storia, Fonti. Porzioni, spunte, preferita e salvata cambiano sul posto.

const PORZIONI_MASSIME := 40

var _slug := ""
var _ricetta: Dictionary = {}
var _porzioni := 4
var _presi: Dictionary = {}  ## indice dell'ingrediente (stringa) → spuntato
var _quantita: Array[Label] = []
var _conta: Label
var _preferita: Button
var _salvata: Button
var _sezioni: Dictionary = {}  ## nome → il titolo della sezione
var _vista_segnata := false


func mostra(argomento: String) -> void:
	_slug = argomento
	Ricettario.aperta = argomento
	Ricettario.assicura()
	if not Ricettario.caricato.is_connected(_disegna):
		Ricettario.caricato.connect(_disegna)
		Ricettario.mio_cambiato.connect(_aggiorna_segni)
	_disegna()


func _disegna() -> void:
	_ricetta = Ricettario.ricetta(_slug)
	svuota()
	_quantita.clear()
	_sezioni.clear()
	if _ricetta.is_empty():
		titolo = "Ricetta"
		add_child(_indietro())
		var rete := ViaRicette.box_rete()
		if rete:
			add_child(rete)
		add_child(Pezzi.testo("Apro il ricettario…" if Ricettario.rete == &"attesa" else "Questa ricetta nel ricettario non c'è.", &"Muto"))
		return
	titolo = str(_ricetta.titolo)
	var salvata := CucinaSalvata.leggi(_slug)
	_presi = salvata.get("got", {})
	_porzioni = int(float(salvata.get("serv", _ricetta.get("porzioni") if _ricetta.get("porzioni") else 4)))
	_testa()
	_indice()
	_sezione_ingredienti()
	_sezione("procedimento", "Procedimento", ParteRicetta.procedimento(_ricetta))
	var storia := ParteRicetta.storia(_ricetta)
	if storia:
		_sezione("storia", "Storia", storia)
	var fonti := ParteRicetta.fonti(_ricetta)
	var immagini := ParteRicetta.immagini(_ricetta)
	if immagini:
		fonti.add_child(immagini)
	_sezione("fonti", "Fonti", fonti)
	_scrivi_quantita()
	_entra()


func _indietro() -> Button:
	var b := Pezzi.bottone("Ricettario", func() -> void: ViaRicette.apri(&"archivio"), &"Link", &"indietro")
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return b


func _testa() -> void:
	add_child(_indietro())
	var rete := ViaRicette.box_rete()
	if rete:
		add_child(rete)
	var foto := ParteRicetta.foto_grande(_ricetta)
	if foto:
		add_child(foto)
	var nome := VBoxContainer.new()
	nome.add_theme_constant_override(&"separation", 4)
	nome.add_child(Pezzi.titolo(str(_ricetta.titolo)))
	if _ricetta.get("titolo_dialetto"):
		nome.add_child(Pezzi.testo(str(_ricetta.titolo_dialetto), &"Mano"))
	var dati := Pezzi.riga()
	var classe := str(_ricetta.get("classificazione", ""))
	dati.add_child(Pezzi.etichetta(str(Formati.NOMI_CLASSE.get(classe, classe))))
	nome.add_child(dati)
	var righe: Array[String] = []
	var t := Formati.tempo(Formati.minuti(_ricetta))
	if t != "":
		righe.append(t + (" + " + Formati.tempo(Formati.attesa(_ricetta)) + " di attesa" if Formati.attesa(_ricetta) > 0 else ""))
	righe.append(str(Formati.NOMI_DIFF.get(int(_ricetta.get("difficolta") if _ricetta.get("difficolta") else 1), "")))
	var stagioni: Array = (_ricetta.get("stagioni", []) as Array).map(func(s: String) -> String: return str(Calendario.NOMI_STAGIONE.get(s, s)))
	if not stagioni.is_empty():
		righe.append(", ".join(stagioni))
	for x: String in _ricetta.get("temperature", []):
		righe.append(x)
	nome.add_child(Pezzi.testo(" · ".join(righe), &"Muto"))
	add_child(nome)
	add_child(Pezzi.testo(str(_ricetta.get("descrizione", ""))))
	_azioni()


func _azioni() -> void:
	if not (_ricetta.get("passi", []) as Array).is_empty():
		var cucina := Pezzi.bottone("Cuciniamola insieme", _cuciniamola, &"Pieno", &"pentola")
		Pezzi.largo(cucina)
		add_child(cucina)
	_preferita = Pezzi.chip("Preferita", false, func(si: bool) -> void: Ricettario.segna(_slug, "preferita", si), &"cuore")
	_salvata = Pezzi.chip("Salva", false, func(si: bool) -> void: Ricettario.segna(_slug, "salvata", si), &"segnalibro")
	_salvata.accessibility_name = "Salva per dopo"
	var condividi := Pezzi.bottone("Condividi", func() -> void: ViaRicette.condividi(_ricetta), &"Velato", &"condividi")
	add_child(Pezzi.riga([_preferita, _salvata, condividi]))
	_aggiorna_segni()


func _aggiorna_segni() -> void:
	if is_instance_valid(_preferita):
		_preferita.set_pressed_no_signal(Ricettario.mio.preferite.has(_slug))
		_salvata.set_pressed_no_signal(Ricettario.mio.salvate.has(_slug))


func _indice() -> void:
	var voci: Array[Control] = []
	for coppia: Array in [["ingredienti", "Ingredienti"], ["procedimento", "Procedimento"], ["storia", "Storia"], ["fonti", "Fonti"]]:
		var chiave: String = coppia[0]
		if chiave == "storia" and ParteRicetta.storia(_ricetta) == null:
			continue
		voci.append(Pezzi.bottone(coppia[1], func() -> void: vai_a_sezione(chiave), &"Link"))
	add_child(Pezzi.riga(voci))


func vai_a_sezione(nome: String) -> void:
	var s := ViaRicette.scorrimento(self)
	if not s or not _sezioni.has(nome):
		return
	var y := int(s.scroll_vertical + (_sezioni[nome] as Control).global_position.y - s.global_position.y)
	if Preferenze.calmo():
		s.scroll_vertical = y
	else:
		create_tween().tween_property(s, ^"scroll_vertical", y, 0.22).set_trans(Tween.TRANS_SINE)


func _sezione(chiave: String, nome: String, corpo: Control) -> void:
	var t := Pezzi.sezione(nome)
	_sezioni[chiave] = t
	add_child(t)
	add_child(corpo)


func _sezione_ingredienti() -> void:
	var c := VBoxContainer.new()
	c.add_theme_constant_override(&"separation", 8)
	var porzioni := HBoxContainer.new()
	porzioni.add_theme_constant_override(&"separation", 8)
	var meno := Pezzi.bottone("−", func() -> void: _cambia_porzioni(-1))
	meno.accessibility_name = "Meno porzioni"
	_conta = Pezzi.testo("", &"Numero")
	_conta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var piu := Pezzi.bottone("+", func() -> void: _cambia_porzioni(1))
	piu.accessibility_name = "Più porzioni"
	porzioni.add_child(meno)
	porzioni.add_child(_conta)
	porzioni.add_child(piu)
	c.add_child(porzioni)
	c.add_child(Pezzi.testo("Tocca un ingrediente quando ce l'hai.", &"Muto"))
	var ingredienti: Array = _ricetta.get("ingredienti", [])
	for k in ingredienti.size():
		c.add_child(_riga_ingrediente(k, ingredienti[k]))
	var serve: Array = (_ricetta.get("utensili", []) as Array) + (_ricetta.get("tecniche", []) as Array)
	if not serve.is_empty():
		c.add_child(Pezzi.testo("Serve anche", &"Forte"))
		c.add_child(Pezzi.testo(", ".join(PackedStringArray(serve))))
	_sezione("ingredienti", "Ingredienti", c)


func _riga_ingrediente(k: int, i: Dictionary) -> Control:
	var chiave := str(k)
	var nome := str(i.nome) + (" (facoltativo)" if i.get("facoltativo", false) else "")
	if i.get("nota"):
		nome += "\n" + str(i.nota)
	var riga := HBoxContainer.new()
	riga.add_theme_constant_override(&"separation", 10)
	var spunta := Pezzi.chip(nome, bool(_presi.get(chiave, false)), func(si: bool) -> void:
		_presi[chiave] = si
		_ricorda())
	Pezzi.largo(spunta)
	spunta.alignment = HORIZONTAL_ALIGNMENT_LEFT
	riga.add_child(spunta)
	var q := Pezzi.testo("", &"Forte")
	q.size_flags_horizontal = Control.SIZE_SHRINK_END
	q.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	q.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	q.custom_minimum_size.x = 84
	_quantita.append(q)
	riga.add_child(q)
	return riga


func _cambia_porzioni(di: int) -> void:
	_porzioni = clampi(_porzioni + di, 1, PORZIONI_MASSIME)
	_scrivi_quantita()
	_ricorda()


func _scrivi_quantita() -> void:
	var f := float(_porzioni) / maxf(1.0, float(_ricetta.get("porzioni") if _ricetta.get("porzioni") else 1))
	_conta.text = "%d %s" % [_porzioni, _ricetta.get("unita_porzioni") if _ricetta.get("unita_porzioni") else "persone"]
	var ingredienti: Array = _ricetta.get("ingredienti", [])
	for k in ingredienti.size():
		var u: Variant = ingredienti[k].get("unita")
		_quantita[k].text = Formati.quantita(ingredienti[k].get("quantita"), "" if u == null else str(u), f)


func _ricorda() -> void:
	CucinaSalvata.scrivi(_slug, {"serv": _porzioni, "got": _presi})


## La prima volta che si apre: quaderno (vista, territori, feste) e la nonna va alla tavola
func _entra() -> void:
	if _vista_segnata:
		return
	_vista_segnata = true
	if Ricettario.account:
		Ricettario.segna(_slug, "vista", true)
	for t: Dictionary in _ricetta.get("territori", []):
		Ricettario.scopri("territorio", str(t.slug))
	for x: Dictionary in _ricetta.get("festivita", []):
		Ricettario.scopri("festa", str(x.chiave))
	if Gioco.nonna:
		Gioco.nonna.vai_a(&"tavola", &"sprinkle")
	var frase := str(_ricetta.get("frase_inizio", "")) if _ricetta.get("frase_inizio") else "Questa è %s." % _ricetta.titolo
	ViaRicette.nonna_dice(frase, {"stato": &"Spiegazione", "perche": "apre la scheda"})


func _cuciniamola() -> void:
	CucinaSalvata.scrivi(_slug, {"cucina": true, "passo": 0, "serv": _porzioni, "got": _presi})
	if Gioco.nonna:
		Gioco.nonna.vai_stato(&"Cucina", "inizia a cucinare")
	ViaRicette.nonna_dice(ViaRicette.frase("inizio"), {"stato": &"Spiegazione", "perche": "inizio cucina"})
	ViaRicette.apri(&"cucina", _slug)
