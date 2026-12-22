extends Vista
## La ricetta è in tavola: il piatto in 3D con la sua festa, la nonna lo dice, il quaderno la segna (una volta sola).

const PiattoFinale := preload("res://cucina/piatto_finale.gd")

var _slug := ""


func mostra(argomento: String) -> void:
	_slug = argomento if argomento != "" else str(Ricettario.da_registrare.get("slug", ""))
	Ricettario.assicura()
	if not Ricettario.caricato.is_connected(_disegna):
		Ricettario.caricato.connect(_disegna)
	_disegna()


func _disegna() -> void:
	svuota()
	var r := Ricettario.ricetta(_slug)
	if r.is_empty():
		titolo = "In tavola"
		add_child(Pezzi.testo("Apro il ricettario…" if Ricettario.rete == &"attesa" else "Non c'è nessuna ricetta appena finita.", &"Muto"))
		add_child(Pezzi.bottone("Vai al ricettario", func() -> void: ViaRicette.apri(&"archivio")))
		return
	titolo = "In tavola"
	var frase := str(r.get("frase_fine", "")) if r.get("frase_fine") else ViaRicette.frase("fine")
	var appena := str(Ricettario.da_registrare.get("slug", "")) == _slug
	# prima il saluto: col foglio a metà si deve leggere senza scorrere
	var saluto := Pezzi.titolo("%s è in tavola!" % r.titolo)
	saluto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(saluto)
	add_child(PiattoFinale.new(r, appena))
	add_child(Pezzi.fregio())
	var box := Pezzi.riquadro(&"Festa")
	var parole := Pezzi.testo(frase, &"Mano")
	parole.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Pezzi.colonna(box).add_child(parole)
	add_child(box)
	if appena:
		var segnata := Pezzi.testo("L'ho segnata nel tuo quaderno%s." % ("" if Ricettario.account else " (su questo dispositivo)"), &"Muto")
		segnata.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(segnata)
	var altra := Pezzi.bottone("Un'altra ricetta", func() -> void: _lascia(&"archivio"), &"Pieno", &"libro")
	Pezzi.largo(altra)
	add_child(altra)
	var riga := Pezzi.riga([
		Pezzi.bottone("Il quaderno", func() -> void: _lascia(&"quaderno"), &"Velato", &"quaderno"),
		Pezzi.bottone("Condividi", func() -> void: ViaRicette.condividi(r), &"Velato", &"condividi"),
		Pezzi.bottone("Torna alla scheda", func() -> void: _lascia(&"ricetta", _slug), &"Link"),
	])
	riga.alignment = FlowContainer.ALIGNMENT_CENTER
	add_child(riga)
	# la fotografia vera, se c'è, col suo credito: sotto, per confrontare
	var foto := ParteRicetta.foto_grande(r)
	if foto:
		add_child(foto)
	if appena:
		_registra()


func _registra() -> void:
	var porzioni := int(Ricettario.da_registrare.porzioni)
	Ricettario.da_registrare = {}
	Ricettario.timer.togli(_slug)
	CucinaSalvata.togli(_slug)
	Ricettario.registra_preparata(_slug, porzioni)
	Eventi.ricetta_finita.emit(_slug)  # la festa si sente e la frase la dice la nonna: ascoltano loro
	if Gioco.nonna and Gioco.nonna.has_method(&"festeggia"):
		Gioco.nonna.call(&"festeggia")
	Ponte.annuncia("%s è in tavola!" % Ricettario.ricetta(_slug).titolo)


func _lascia(vista: StringName, slug: String = "") -> void:
	if Gioco.nonna:
		Gioco.nonna.vai_stato(&"AttivitaQuotidiana", "fine ricetta")
	ViaRicette.apri(vista, slug)
