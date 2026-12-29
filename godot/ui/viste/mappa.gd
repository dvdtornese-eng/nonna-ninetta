extends Vista
## La mappa, in due fogli: «La masseria» (la pianta fuori e dentro casa, con la nonna dov'è adesso e un tasto per ogni
## posto) e «Il Salento» (lo schema con i luoghi che le schede delle ricette indicano, e le loro ricette).
## L'indirizzo `mappa/salento` apre il secondo foglio.

const Pianta := preload("res://ui/viste/mappa_pianta.gd")
const FOGLI := [[&"masseria", "La masseria"], [&"salento", "Il Salento"]]

static var _ultimo: StringName = &"masseria"  ## il foglio lasciato aperto

var foglio: StringName = &"masseria"
var _stato: Label
var _piante: Array[Pianta] = []
var _visto: Array = []  ## l'ultima cosa disegnata della nonna, per non ridisegnare da fermi
var _sezioni: Dictionary = {}


## Un luogo per ogni territorio che ha le coordinate: [{chiave, nome, lat, lon, quante, ricette, legami}]
static func luoghi_di(ricette: Array) -> Array:
	var tutti := {}
	for r: Dictionary in ricette:
		for t: Dictionary in r.get("territori", []):
			if t.get("lat") == null or t.get("lon") == null:
				continue
			var chiave := str(t.slug)
			if not tutti.has(chiave):
				var nome := _primo(t, ["comune", "localita", "provincia"])
				tutti[chiave] = {"chiave": chiave, "nome": nome, "lat": float(t.lat), "lon": float(t.lon), "ricette": [], "legami": []}
			if not r in tutti[chiave].ricette:
				tutti[chiave].ricette.append(r)
				var legame := legame_di(str(r.titolo), t)
				if legame != "":
					tutti[chiave].legami.append(legame)
	var l := tutti.values()
	for p: Dictionary in l:
		p.quante = p.ricette.size()
	l.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a.nome) < str(b.nome))
	return l


## Che cosa la scheda dice del legame col luogo, quando è più di «ci si mangia»: l'origine, o una nota
static func legame_di(titolo_ricetta: String, t: Dictionary) -> String:
	var legame := _primo(t, ["legame"])
	var nota := _primo(t, ["nota"])
	if nota == "" and not legame.begins_with("origine"):
		return ""
	var testo := "%s: %s." % [titolo_ricetta, legame] if legame != "" else "%s." % titolo_ricetta
	return testo + (" " + nota if nota != "" else "")


static func _primo(t: Dictionary, chiavi: Array) -> String:
	for k: String in chiavi:
		if t.get(k) is String and t[k] != "":
			return t[k]
	return ""


func _ready() -> void:
	Eventi.mondo_pronto.connect(_ridisegna)


func _ridisegna() -> void:
	mostra(String(foglio))


func mostra(argomento: String) -> void:
	svuota()
	_sezioni.clear()
	_piante.clear()
	_visto = []
	_stato = null
	titolo = "La mappa"
	foglio = StringName(argomento) if argomento in ["masseria", "salento"] else _ultimo
	# il foglio del Salento c'è solo se qualche scheda dice un luogo (mentre il ricettario arriva, chi l'ha chiesto aspetta)
	var c_e := not luoghi_di(Ricettario.ricette).is_empty()
	if not c_e and not (Ricettario.ricette.is_empty() and Ricettario.rete == &"attesa"):
		foglio = &"masseria"
	_ultimo = foglio
	if c_e:
		_linguette()
	if foglio == &"salento":
		_salento()
	else:
		_masseria()


func _linguette() -> void:
	var riga := Pezzi.riga()
	var gruppo := ButtonGroup.new()
	for f: Array in FOGLI:
		var quale: StringName = f[0]
		var chip := Pezzi.chip(f[1], foglio == quale, func(si: bool) -> void:
			if si and foglio != quale:
				var con_tastiera := gruppo.get_pressed_button().has_focus(true)
				mostra(String(quale))
				_fuoco_su(FOGLI.find(f), con_tastiera), &"casa" if quale == &"masseria" else &"luoghi")
		chip.button_group = gruppo
		riga.add_child(chip)
	add_child(riga)


## Con la tastiera il fuoco resta sulla linguetta scelta, anche se la pagina si è rifatta
func _fuoco_su(quale: int, con_tastiera: bool) -> void:
	var chip := get_child(0).get_child(quale) as Control
	if chip.is_inside_tree():
		chip.grab_focus(not con_tastiera)  # l'anello si mostra solo a chi usa la tastiera


func _masseria() -> void:
	var luoghi := Luoghi.disponibili()
	if luoghi.is_empty():
		add_child(Pezzi.testo("La masseria non è ancora arrivata: appena la nonna è in casa, da qui la mandi dove vuoi.", &"Mano"))
	else:
		_stato = Pezzi.testo("", &"Forte")
		add_child(_stato)
	for di_dentro: bool in [false, true]:
		if di_dentro:
			add_child(Pezzi.sezione("In casa"))
		var p := Pianta.new(di_dentro)
		add_child(p)
		p.metti(luoghi, _vai)
		_piante.append(p)
	add_child(Pezzi.testo("Tocca un posto e la nonna ci va. La pianta segue la masseria del gioco, col nord in alto; in casa la profondità è un poco allargata.", &"Muto"))
	aggiorna()


func _vai(chiave: StringName) -> void:
	Luoghi.vai(chiave)
	_visto = []
	aggiorna()


func _process(_delta: float) -> void:
	if foglio == &"masseria" and is_visible_in_tree():
		aggiorna()


## Mette il segno dove la nonna è adesso e lo dice a parole; non fa niente se non è cambiato nulla
func aggiorna() -> void:
	var nonna := Gioco.nonna
	if nonna == null or not nonna.is_inside_tree() or _stato == null:
		return
	var p := nonna.global_position
	var ora := [nonna.luogo, nonna.in_cammino, nonna.dentro, roundi(p.x * 5.0), roundi(p.z * 5.0)]
	if ora == _visto:
		return
	_visto = ora
	_stato.text = Luoghi.frase(nonna.luogo, nonna.in_cammino)
	for pianta in _piante:
		pianta.aggiorna(Vector2(p.x, p.z) if pianta.dentro == nonna.dentro else Vector2.INF, nonna.luogo)


func _salento() -> void:
	var luoghi := luoghi_di(Ricettario.ricette)
	var carta := CartaSalento.new()
	add_child(carta)
	carta.metti(luoghi)
	carta.scelto.connect(_vai_a)
	add_child(Pezzi.testo("Schema disegnato a mano, non una carta geografica: costa e punti sono approssimati. Ogni punto è una zona indicata nelle schede.", &"Muto"))
	if luoghi.is_empty():
		add_child(Pezzi.testo("Sto aprendo il quaderno delle ricette…", &"Mano"))
	for p: Dictionary in luoghi:
		var testa := Pezzi.sezione(str(p.nome))
		add_child(testa)
		_sezioni[p.chiave] = testa
		var carte: Array[Control] = []
		for r: Dictionary in p.ricette:
			var slug: String = r.slug
			carte.append(Pezzi.scheda_ricetta(r, func() -> void: Gioco.interfaccia.apri(&"ricetta", slug)))
		add_child(Pezzi.griglia(carte))
		Moto.cascata(carte)
		for legame: String in p.legami:
			add_child(Pezzi.testo(legame, &"Muto"))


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
