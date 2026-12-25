extends Vista
## La ricetta è in tavola: il piatto in 3D con la sua festa, la nonna lo dice, il quaderno la segna (una volta sola).

const PiattoFinale := preload("res://cucina/piatto_finale.gd")
const Portata := preload("res://cucina/portata.gd")

const FOTO_IN_TAVOLA := 0.23  ## sul telefono: col titolo sopra deve stare tutta fra la testata e i tasti fermi

var _slug := ""
var _piede: Control  ## «Il quaderno» e «Un'altra ricetta», fermi in fondo: col piatto grande sotto la piega non si vedevano


func _exit_tree() -> void:
	ViaRicette.togli(_piede)


func mostra(argomento: String) -> void:
	_slug = argomento if argomento != "" else str(Ricettario.da_registrare.get("slug", ""))
	Ricettario.assicura()
	if not Ricettario.caricato.is_connected(_disegna):
		Ricettario.caricato.connect(_disegna)
	_disegna()


func _disegna() -> void:
	ViaRicette.togli(_piede)
	_piede = null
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
	# prima il piatto, col saluto scritto sopra: col foglio a metà si vede tutto senza scorrere
	var grande: Control = null if Portata.ha_il_suo_piatto(r) else ParteRicetta.foto_grande(r, FOTO_IN_TAVOLA)
	if grande:
		var saluto := Pezzi.titolo("In tavola: %s!" % str(r.get("titolo", "")))
		saluto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(saluto)
		add_child(grande)
	else:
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
	var riga := Pezzi.riga([
		Pezzi.bottone("Condividi", func() -> void: ViaRicette.condividi(r), &"Velato", &"condividi"),
		Pezzi.bottone("Torna alla scheda", func() -> void: _lascia(&"ricetta", _slug), &"Link"),
	])
	riga.alignment = FlowContainer.ALIGNMENT_CENTER
	add_child(riga)
	var altra := Pezzi.bottone("Un'altra ricetta", func() -> void: _lascia(&"archivio"), &"Pieno", &"libro")
	altra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var vai_quaderno := func() -> void: _lascia(&"quaderno")
	# sugli schermi stretti e col testo ingrandito il quaderno è la sola icona, sennò i due tasti andavano su due righe e
	# coprivano il piatto
	var quaderno := Pezzi.bottone_icona(&"quaderno", "Il quaderno", vai_quaderno, &"Velato") if get_viewport_rect().size.x < 360.0 or Grandezza.fattore() > 1.0 \
		else Pezzi.bottone("Il quaderno", vai_quaderno, &"Velato", &"quaderno")
	_piede = Pezzi.riga([quaderno, altra])
	ViaRicette.fissa(self, _piede)
	# la fotografia vera, se c'è, col suo credito: sotto, per confrontare
	var foto := ParteRicetta.foto_grande(r)
	if foto and not grande:  # se è già il piatto in cima, non due volte
		add_child(foto)
	if appena:
		_registra()


func _registra() -> void:
	var porzioni := int(Ricettario.da_registrare.porzioni)
	Ricettario.da_registrare = {}
	Ricettario.timer.togli(_slug)
	CucinaSalvata.togli(_slug)
	Ricettario.registra_preparata(_slug, porzioni)
	# Prima festeggia, poi parte col piatto: da ferma si volta verso chi gioca e batte le mani; se invece sente
	# prima «ricetta finita» si incammina e festeggia di spalle. Col movimento ridotto compare già arrivata, e il
	# salto cancellerebbe il saluto: lì festeggia dopo
	var calmo := Preferenze.calmo()
	if not calmo:
		_fai_festeggiare()
	Eventi.ricetta_finita.emit(_slug)  # la festa si sente e la frase la dice la nonna: ascoltano loro
	if calmo:
		_fai_festeggiare()
	Ponte.annuncia("In tavola: %s!" % Ricettario.ricetta(_slug).titolo)


func _fai_festeggiare() -> void:
	if not Gioco.nonna or not Gioco.nonna.has_method(&"festeggia"):
		return
	# se è ancora per strada (o al buio della porta) il saluto si perde o lo fa di spalle: la scena sta già
	# cambiando, quindi compare arrivata dove andava e si volta da lì
	if Gioco.nonna.get(&"in_cammino"):
		Gioco.nonna.call(&"salta", Gioco.nonna.get(&"luogo"))
	Gioco.nonna.call(&"festeggia")


func _lascia(vista: StringName, slug: String = "") -> void:
	if Gioco.nonna:
		Gioco.nonna.vai_stato(&"AttivitaQuotidiana", "fine ricetta")
	ViaRicette.apri(vista, slug)
