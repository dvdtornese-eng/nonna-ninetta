extends PanelContainer
## La carta di una ricetta in lista. Stretta (due colonne nel telefono): foto sopra, nome e dati sotto.
## Larga (una colonna o pannello ampio): foto a sinistra e testo a destra. Sopra c'è un tasto trasparente.

const LARGA := 300.0  ## da questa larghezza la foto passa a sinistra
const NOMI_DIFF := {1: "Facile", 2: "Media", 3: "Impegnativa"}
const NOMI_CLASSE := {"tradizionale": "Tradizionale", "variante": "Variante", "moderna": "Moderna"}

var _foto: FotoRete
var _nome: Label
var _dati: Label
var _illu: PanelContainer
var _tasto: Button
var _corpo: Corpo


## Riempie la carta con la scheda `r` del ricettario; `apri` parte al tocco
func riempi(r: Dictionary, apri: Callable) -> void:
	theme_type_variation = &"Carta"
	mouse_filter = Control.MOUSE_FILTER_PASS
	_corpo = Corpo.new()
	add_child(_corpo)
	_foto = FotoRete.new()
	var m := foto_di(r)
	_foto.imposta(Rete.gioco("ricettario.php?azione=media&id=%d&m=1" % int(m.id)) if not m.is_empty() else "", r)
	_nome = Pezzi.testo(str(r.get("titolo", "")), &"Forte")
	_nome.max_lines_visible = 5 if Grandezza.fattore() == 1.0 else 8  # il nome resta intero: la riga si fa più alta
	_nome.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var minuti := int(r.get("tempo_preparazione") if r.get("tempo_preparazione") else 0) + int(r.get("tempo_cottura") if r.get("tempo_cottura") else 0)
	var parti := [Pezzi.durata(minuti), NOMI_DIFF.get(int(r.get("difficolta") if r.get("difficolta") else 1), ""), NOMI_CLASSE.get(str(r.get("classificazione", "")), "")]
	_dati = Pezzi.testo(" · ".join(parti.filter(func(s: String) -> bool: return s != "")), &"Piccolo")
	_corpo.add_child(_foto)
	_corpo.add_child(_nome)
	_corpo.add_child(_dati)
	if str(m.get("licenza", "")).to_lower().begins_with("illustrazione"):
		_illu = Pezzi.etichetta("Illustrazione")
		_corpo.add_child(_illu)
	_corpo.carta = self
	_tasto = Pezzi.bottone("", apri, &"SopraCarta")
	_tasto.accessibility_name = "%s. %s" % [_nome.text, _dati.text]
	add_child(_tasto)


## La foto di una ricetta: una foto vera vince su un'illustrazione (come fotoDi in gioco.js)
static func foto_di(r: Dictionary) -> Dictionary:
	var foto: Array = r.get("media", []).filter(func(m: Dictionary) -> bool: return m.get("tipo") == "foto")
	var vere := foto.filter(func(m: Dictionary) -> bool: return not str(m.get("licenza", "")).to_lower().begins_with("illustrazione"))
	var scelte: Array = vere if not vere.is_empty() else foto
	for m: Dictionary in scelte:
		if r.get("immagine_id") != null and int(m.id) == int(r.immagine_id):
			return m
	return scelte[0] if not scelte.is_empty() else {}


func tasto() -> Button:
	return _tasto


## Dispone foto e testi; l'altezza dipende dalla larghezza, perciò è un Container suo
class Corpo extends Container:
	var carta: PanelContainer
	var _alta := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size.x = 120

	func _notification(che: int) -> void:
		if che == NOTIFICATION_SORT_CHILDREN or che == NOTIFICATION_RESIZED:
			_disponi()

	func _alto_testo(l: Label, w: float) -> float:
		l.size.x = w
		var righe := l.get_line_count() if l.max_lines_visible < 0 else mini(l.get_line_count(), l.max_lines_visible)
		var h := 0.0
		for i in righe:
			h += l.get_line_height(i)
		return ceilf(h + maxi(0, righe - 1) * l.get_theme_constant(&"line_spacing"))

	func _disponi() -> void:
		var foto: Control = get_child(0)
		var nome: Label = get_child(1)
		var dati: Label = get_child(2)
		var illu: Control = get_child(3) if get_child_count() > 3 else null
		var w := size.x
		if w < 1.0:
			return
		var alta: float
		var larga := w >= LARGA
		var lato_foto := 116.0 if larga else 0.0
		var x := lato_foto + 12.0 if larga else 10.0
		var tw := w - x - 10.0
		var hn := _alto_testo(nome, tw)
		var hd := _alto_testo(dati, tw)
		var hf := 0.0
		if larga:
			alta = maxf(92.0, hn + hd + 4.0 + 20.0)
			foto.set(&"raggio_alto", 15.0)
			foto.set(&"raggio_basso", 0.0)
			fit_child_in_rect(foto, Rect2(0, 0, lato_foto, alta))
			var y := floorf((alta - hn - hd - 4.0) / 2.0)
			fit_child_in_rect(nome, Rect2(x, y, tw, hn))
			fit_child_in_rect(dati, Rect2(x, y + hn + 4.0, tw, hd))
		else:
			hf = floorf(w * 0.66)
			foto.set(&"raggio_basso", 0.0)
			fit_child_in_rect(foto, Rect2(0, 0, w, hf))
			fit_child_in_rect(nome, Rect2(x, hf + 8.0, tw, hn))
			fit_child_in_rect(dati, Rect2(x, hf + 8.0 + hn + 4.0, tw, hd))
			alta = hf + 8.0 + hn + 4.0 + hd + 12.0
		if illu:
			var m := illu.get_combined_minimum_size()
			fit_child_in_rect(illu, Rect2(6, (alta if larga else hf) - m.y - 6, m.x, m.y))
		foto.queue_redraw()
		if not is_equal_approx(alta, _alta):
			_alta = alta
			update_minimum_size()

	func _get_minimum_size() -> Vector2:
		return Vector2(0, _alta if _alta > 0.0 else 150.0)
