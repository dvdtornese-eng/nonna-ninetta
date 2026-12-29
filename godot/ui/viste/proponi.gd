extends Vista
## «Nonna, cosa preparo?»: propone solo ricette del ricettario. Domanda e proposte restano quando si torna indietro
## da una ricetta (sul telefono riscriverle è una fatica).

## Le richieste già pronte: sul telefono si tocca, non si scrive. Sono parole che si capiscono anche senza rete
const IDEE: Array[String] = ["Qualcosa di veloce", "Un dolce", "Di stagione", "Per una festa", "Con i ceci"]

static var _ultima := {}  ## {q, frase, slug: []} dell'ultima proposta

var _campo: LineEdit
var _risultati: VBoxContainer
var _tasto: Button
var _rete: Control
var _idee: Control


func mostra(_argomento: String) -> void:
	titolo = "Nonna, cosa preparo?"
	Ricettario.assicura()
	svuota()
	_rete = VBoxContainer.new()
	add_child(_rete)
	add_child(Pezzi.testo("Dimmi cosa hai in casa o che voglia hai: ti propongo solo ricette del ricettario.", &"Muto"))
	_campo = Pezzi.campo("Es. ho dei ceci, un dolce")
	_campo.accessibility_name = "Cosa vorresti cucinare"
	_campo.max_length = 300
	_campo.text = str(_ultima.get("q", ""))
	_campo.text_submitted.connect(func(_t: String) -> void: proponi())
	add_child(_campo)
	_tasto = Pezzi.bottone("Proponi", proponi, &"Pieno")
	_tasto.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	add_child(_tasto)
	_fai_idee()
	_risultati = VBoxContainer.new()
	_risultati.add_theme_constant_override(&"separation", 10)
	add_child(_risultati)
	if not Ricettario.caricato.is_connected(_arrivato):
		Ricettario.caricato.connect(_arrivato)
	_arrivato()


func _fai_idee() -> void:
	_idee = VBoxContainer.new()
	_idee.add_child(Pezzi.testo("Oppure tocca un'idea:", &"Muto"))
	var riga := Pezzi.riga()
	for idea in IDEE:
		# un'idea che non troverebbe niente («per una festa» senza ricette di festa) non si propone
		if not Ricettario.ricette.is_empty() and not Ricerca.proponi(Ricettario.ricette, idea).trovate:
			continue
		riga.add_child(Pezzi.bottone(idea, func() -> void:
			_campo.text = idea
			proponi(), &"Chip"))
	_idee.add_child(riga)
	_idee.visible = _ultima.is_empty()  # tornando da una ricetta ci sono già le proposte
	add_child(_idee)


## Il ricettario è arrivato (o no): l'avviso di rete e, se c'erano, le proposte di prima
func _arrivato() -> void:
	for f in _rete.get_children():
		_rete.remove_child(f)
		f.queue_free()
	var box := ViaRicette.box_rete()
	if box:
		_rete.add_child(box)
	if not _ultima.is_empty() and _risultati.get_child_count() == 0:
		_disegna()


func proponi() -> void:
	var q := _campo.text.strip_edges()
	if _tasto.disabled:
		return
	if q == "":
		_campo.grab_focus()
		_campo.edit()
		return
	_campo.release_focus()  # sul telefono chiude la tastiera: sotto ci sono le proposte
	_tasto.disabled = true
	_idee.visible = false
	_pulisci()
	_risultati.add_child(Pezzi.testo("Ci penso…", &"Muto"))
	var d := await Ricettario.proponi(q)
	if not is_inside_tree():
		return
	_tasto.disabled = false
	var titoli := PackedStringArray()
	for slug: String in d.ricette:
		if not Ricettario.ricetta(slug).is_empty():
			titoli.append(str(Ricettario.ricetta(slug).titolo))
	if titoli.is_empty():
		_ultima = {}
		_idee.visible = true
		_pulisci()
		_risultati.add_child(Pezzi.testo("Il ricettario adesso non è disponibile: riprova tra poco.", &"Muto"))
		return
	var frase := "Con quello che mi dici, io farei %s." % " oppure ".join(titoli) if d.trovate else "Nel ricettario non trovo niente che corrisponda proprio. Intanto guarda queste."
	_ultima = {"q": q, "frase": frase, "slug": d.ricette}
	_disegna()
	ViaRicette.nonna_dice(frase, {"stato": &"Interazione", "perche": "proponi"})


func _disegna() -> void:
	var ricette: Array = (_ultima.slug as Array).map(func(s: String) -> Dictionary: return Ricettario.ricetta(s)).filter(func(r: Dictionary) -> bool: return not r.is_empty())
	_pulisci()
	if ricette.is_empty():
		return
	_risultati.add_child(Pezzi.testo(str(_ultima.frase), &"Mano"))
	var e := ElencoRicette.new()
	_risultati.add_child(e)
	e.imposta(ricette)


func _pulisci() -> void:
	for f in _risultati.get_children():
		_risultati.remove_child(f)
		f.queue_free()
