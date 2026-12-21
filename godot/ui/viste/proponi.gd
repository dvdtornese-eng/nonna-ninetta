extends Vista
## «Nonna, cosa preparo?»: propone solo ricette del ricettario (dal server, senza rete da qui).

var _campo: LineEdit
var _risultati: VBoxContainer
var _tasto: Button


func mostra(_argomento: String) -> void:
	titolo = "Cosa preparo?"
	Ricettario.assicura()
	svuota()
	add_child(Pezzi.titolo("Nonna, cosa preparo?"))
	add_child(Pezzi.testo("Dimmi cosa hai in casa o che voglia hai: ti propongo solo ricette del ricettario.", &"Muto"))
	_campo = Pezzi.campo("Es. ho dei ceci, un dolce")
	_campo.accessibility_name = "Cosa vorresti cucinare"
	_campo.max_length = 300
	_campo.text_submitted.connect(func(_t: String) -> void: proponi())
	add_child(_campo)
	_tasto = Pezzi.bottone("Proponi", proponi, &"Pieno")
	_tasto.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	add_child(_tasto)
	_risultati = VBoxContainer.new()
	_risultati.add_theme_constant_override(&"separation", 10)
	add_child(_risultati)


func proponi() -> void:
	var q := _campo.text.strip_edges()
	if q == "" or _tasto.disabled:
		return
	_tasto.disabled = true
	_pulisci()
	_risultati.add_child(Pezzi.testo("Ci penso…", &"Muto"))
	var d := await Ricettario.proponi(q)
	if not is_inside_tree():
		return
	_tasto.disabled = false
	_pulisci()
	var ricette: Array = (d.ricette as Array).map(func(s: String) -> Dictionary: return Ricettario.ricetta(s)).filter(func(r: Dictionary) -> bool: return not r.is_empty())
	if ricette.is_empty():
		_risultati.add_child(Pezzi.testo("Il ricettario adesso non è disponibile.", &"Muto"))
		return
	var titoli := PackedStringArray(ricette.map(func(r: Dictionary) -> String: return str(r.titolo)))
	var frase := "Con quello che mi dici, io farei %s." % " oppure ".join(titoli) if d.trovate else "Nel ricettario non trovo niente che corrisponda proprio. Intanto guarda queste."
	_risultati.add_child(Pezzi.testo(frase, &"Mano"))
	var e := ElencoRicette.new()
	_risultati.add_child(e)
	e.imposta(ricette)
	ViaRicette.nonna_dice(frase, {"stato": &"Interazione", "perche": "proponi"})


func _pulisci() -> void:
	for f in _risultati.get_children():
		_risultati.remove_child(f)
		f.queue_free()
