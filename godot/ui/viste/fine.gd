extends Vista
## La ricetta è in tavola: la nonna lo dice, il quaderno la segna (una volta sola).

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
	add_child(Pezzi.titolo("%s è pronta!" % r.titolo))
	add_child(Pezzi.testo(frase, &"Mano"))
	var appena := str(Ricettario.da_registrare.get("slug", "")) == _slug
	if appena:
		add_child(Pezzi.testo("L'ho segnata nel tuo quaderno%s." % ("" if Ricettario.account else " (su questo dispositivo)"), &"Muto"))
	var altra := Pezzi.bottone("Un'altra ricetta", func() -> void: _lascia(&"archivio"), &"Pieno")
	Pezzi.largo(altra)
	add_child(altra)
	add_child(Pezzi.riga([
		Pezzi.bottone("Torna alla scheda", func() -> void: _lascia(&"ricetta", _slug)),
		Pezzi.bottone("Condividi", func() -> void: ViaRicette.condividi(r), &"Velato", &"condividi"),
		Pezzi.bottone("Il quaderno", func() -> void: _lascia(&"quaderno"), &"Velato", &"libro"),
	]))
	if appena:
		_registra(frase)


func _registra(frase: String) -> void:
	var porzioni := int(Ricettario.da_registrare.porzioni)
	Ricettario.da_registrare = {}
	CucinaSalvata.togli(_slug)
	Ricettario.registra_preparata(_slug, porzioni)
	Eventi.ricetta_finita.emit(_slug)
	Suoni.effetto(&"festa")
	ViaRicette.nonna_dice(frase, {"stato": &"Spiegazione", "perche": "ricetta finita"})
	Ponte.annuncia("%s è pronta!" % Ricettario.ricetta(_slug).titolo)


func _lascia(vista: StringName, slug: String = "") -> void:
	if Gioco.nonna:
		Gioco.nonna.vai_stato(&"AttivitaQuotidiana", "fine ricetta")
	ViaRicette.apri(vista, slug)
