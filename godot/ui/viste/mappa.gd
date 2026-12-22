extends Vista
## I luoghi delle ricette: lo schema del Salento e, sotto, le ricette di ogni luogo.

var _sezioni: Dictionary = {}


## Un luogo per ogni territorio che ha le coordinate: [{chiave, nome, lat, lon, quante, ricette}]
static func luoghi_di(ricette: Array) -> Array:
	var tutti := {}
	for r: Dictionary in ricette:
		for t: Dictionary in r.get("territori", []):
			if t.get("lat") == null or t.get("lon") == null:
				continue
			var chiave := str(t.slug)
			if not tutti.has(chiave):
				var nome := _primo(t, ["comune", "localita", "provincia"])
				tutti[chiave] = {"chiave": chiave, "nome": nome, "lat": float(t.lat), "lon": float(t.lon), "ricette": []}
			if not r in tutti[chiave].ricette:
				tutti[chiave].ricette.append(r)
	var l := tutti.values()
	for p: Dictionary in l:
		p.quante = p.ricette.size()
	l.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a.nome) < str(b.nome))
	return l


static func _primo(t: Dictionary, chiavi: Array) -> String:
	for k: String in chiavi:
		if t.get(k) is String and t[k] != "":
			return t[k]
	return ""


func mostra(_argomento: String) -> void:
	svuota()
	_sezioni.clear()
	titolo = "I luoghi delle ricette"
	var luoghi := luoghi_di(Ricettario.ricette)
	var carta := CartaSalento.new()
	add_child(carta)
	carta.metti(luoghi)
	carta.scelto.connect(_vai_a)
	add_child(Pezzi.testo("Schema disegnato a mano, non una carta geografica: costa e punti sono approssimati.", &"Muto"))
	if luoghi.is_empty():
		add_child(Pezzi.testo("Non ci sono ancora luoghi da mostrare.", &"Mano"))
	for p: Dictionary in luoghi:
		var testa := Pezzi.sezione(str(p.nome))
		add_child(testa)
		_sezioni[p.chiave] = testa
		var carte: Array[Control] = []
		for r: Dictionary in p.ricette:
			var slug: String = r.slug
			carte.append(Pezzi.scheda_ricetta(r, func() -> void: Gioco.interfaccia.apri(&"ricetta", slug)))
		add_child(Pezzi.griglia(carte))


## Tocco su un segnaposto: la pagina scende alle sue ricette
func _vai_a(chiave: String) -> void:
	var s: Control = _sezioni.get(chiave)
	var p := get_parent()
	while p and not p is ScrollContainer:
		p = p.get_parent()
	if s == null or p == null:
		return
	var scorri := p as ScrollContainer
	var y := int(scorri.scroll_vertical + s.global_position.y - scorri.global_position.y - 4.0)
	if Preferenze.calmo():
		scorri.scroll_vertical = y
	else:
		create_tween().tween_property(scorri, ^"scroll_vertical", y, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var griglia := s.get_parent().get_child(s.get_index() + 1) as Control
	var primo := griglia.find_next_valid_focus()
	if primo:
		primo.grab_focus(true)
