extends Node
## Gli occhi e i pollici del giocatore finto (prove/prova_giocatore_finto.gd): che cosa si vede a schermo e si può toccare,
## e i gesti veri (InputEventScreenTouch e ScreenDrag passati a Input, come da un telefono). Non sa niente degli obiettivi.

const Maniglia_ := preload("res://ui/maniglia.gd")
const Bordo_ := preload("res://ui/bordo.gd")
const ALFA_MINIMA := 0.4  ## sotto questa trasparenza un comando non si considera visto
const PASSO_MS := 33  ## col dito giù un fotogramma dura almeno tanto (vero): slancio e tocco si misurano sull'orologio

var fotogramma := 0


func _process(_delta: float) -> void:
	fotogramma += 1


func aspetta(n: int = 1) -> void:
	for i in n:
		await get_tree().process_frame


# --- occhi

func schermo() -> Rect2:
	return get_viewport().get_visible_rect()


static func alfa(c: CanvasItem) -> float:
	var a := c.self_modulate.a
	var n: Node = c
	while n is CanvasItem:
		a *= (n as CanvasItem).modulate.a
		n = n.get_parent()
	return a


static func riquadro(c: Control) -> Rect2:
	return c.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, c.size)


## Il pezzo del comando che sta davvero sullo schermo (ritagliato dagli antenati che ritagliano)
static func visibile(c: Control) -> Rect2:
	if not c.is_visible_in_tree() or alfa(c) < ALFA_MINIMA:
		return Rect2()
	var r := riquadro(c).intersection(c.get_viewport_rect())
	var n := c.get_parent()
	while n is Control and r.has_area():
		var p := n as Control
		if p.clip_contents or p is ScrollContainer:
			r = r.intersection(riquadro(p))
		n = n.get_parent()
	return r


## Chi riceverebbe il dito in `p`, deciso dal motore. Mai col dito giù: il puntatore finto lo trascinerebbe.
func sotto(p: Vector2) -> Control:
	_puntatore(p)
	var c := get_viewport().gui_get_hovered_control()
	_puntatore(Vector2(-100, -100))  # via subito: sennò spuntano i suggerimenti, che sul telefono non ci sono
	return c


func _puntatore(p: Vector2) -> void:
	var m := InputEventMouseMotion.new()
	m.position = p
	m.global_position = p
	get_viewport().push_input(m, true)


## Un punto dove il comando si può toccare davvero, o Vector2.INF se è fuori schermo o coperto
func punto(c: Control) -> Vector2:
	var r := visibile(c)
	if r.size.x < 6.0 or r.size.y < 6.0:
		return Vector2.INF
	for k: Vector2 in [Vector2(0.5, 0.5), Vector2(0.25, 0.5), Vector2(0.75, 0.5), Vector2(0.5, 0.25), Vector2(0.5, 0.75), Vector2(0.12, 0.2), Vector2(0.88, 0.8)]:
		var p := r.position + r.size * k
		var s := sotto(p)
		if s == c or (s != null and c.is_ancestor_of(s)):
			return p
	return Vector2.INF


## I comandi che ci sono nella scena (anche scorsi fuori vista): tasti accesi, campi, cursori, maniglia e bordo
func comandi() -> Array[Control]:
	var out: Array[Control] = []
	for n: Node in get_tree().root.find_children("*", "Control", true, false):
		var c := n as Control
		var tasto := c is BaseButton and not (c as BaseButton).disabled
		if (tasto or c is LineEdit or c is Slider or c.get_script() == Maniglia_ or c.get_script() == Bordo_) and c.is_visible_in_tree() and alfa(c) >= ALFA_MINIMA:
			out.append(c)
	return out


## Quelli che il dito può toccare adesso
func toccabili() -> Array[Control]:
	return comandi().filter(func(c: Control) -> bool: return punto(c) != Vector2.INF)


## Il nome che legge chi gioca (o il lettore di schermo)
static func nome(c: Control) -> String:
	return _nome(c).replace("\n", " ")


static func _nome(c: Control) -> String:
	if c.get_script() == Maniglia_:
		return "maniglia del pannello"
	if c.get_script() == Bordo_:
		return "bordo del pannello"
	if c is LineEdit:
		return "campo «%s»" % (c as LineEdit).placeholder_text
	if c.accessibility_name != "":
		return c.accessibility_name
	if c is Button and (c as Button).text != "":
		return (c as Button).text
	return c.tooltip_text if c.tooltip_text != "" else str(c.theme_type_variation if c.theme_type_variation != &"" else c.get_class())


# --- pollici

func _finestra(p: Vector2) -> Vector2:
	return get_tree().root.get_final_transform() * p


func giu(p: Vector2, dito: int = 0) -> void:
	_tocco(p, dito, true)


func su(p: Vector2, dito: int = 0) -> void:
	_tocco(p, dito, false)


func _tocco(p: Vector2, dito: int, premuto: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = dito
	e.position = _finestra(p)
	e.pressed = premuto
	Input.parse_input_event(e)


func muovi(da: Vector2, a: Vector2, dito: int = 0) -> void:
	var e := InputEventScreenDrag.new()
	e.index = dito
	e.position = _finestra(a)
	e.relative = _finestra(a) - _finestra(da)
	e.screen_relative = e.relative
	Input.parse_input_event(e)


## Un fotogramma col dito giù
func passo() -> void:
	var t0 := Time.get_ticks_msec()
	await get_tree().process_frame
	var resta := PASSO_MS - int(Time.get_ticks_msec() - t0)
	if resta > 0:
		OS.delay_msec(resta)


## Tocco secco: giù e su nello stesso fotogramma, così un fotogramma lento non lo fa diventare una pressione lunga
func tocca(p: Vector2) -> void:
	giu(p)
	su(p)
	await aspetta(2)


func trascina(da: Vector2, a: Vector2, fotogrammi: int = 10, fermo: int = 3) -> void:
	giu(da)
	await passo()
	var prima := da
	for i in fotogrammi:
		var qui := da.lerp(a, (i + 1.0) / fotogrammi)
		muovi(prima, qui)
		prima = qui
		await passo()
	for i in fermo:  # il dito si ferma prima di alzarsi: la lista non scappa
		muovi(a, a)
		await passo()
	su(a)
	await aspetta(2)


func pizzica(centro: Vector2, da: float, a: float) -> void:
	var p := [centro - Vector2(da, 0), centro + Vector2(da, 0)]
	for i in 2:
		giu(p[i], i)
	await passo()
	for k in 8:
		var r := lerpf(da, a, (k + 1) / 8.0)
		for i in 2:
			var qui := centro + Vector2(r if i == 1 else -r, 0)
			muovi(p[i], qui, i)
			p[i] = qui
		await passo()
	for i in 2:
		su(p[i], i)
	await aspetta(2)


func scrivi(testo: String) -> void:
	for c in testo:
		for premuto: bool in [true, false]:
			var k := InputEventKey.new()
			k.unicode = c.unicode_at(0)
			k.pressed = premuto
			Input.parse_input_event(k)
		await aspetta(1)


## Aspetta che le liste abbiano finito di scorrere
func liste_ferme(massimo: int = 90) -> void:
	var prima := ""
	var uguali := 0
	for i in massimo:
		var ora := ""
		for s: Node in get_tree().root.find_children("*", "ScrollContainer", true, false):
			if (s as Control).is_visible_in_tree():
				ora += "%d,%d;" % [(s as ScrollContainer).scroll_horizontal, (s as ScrollContainer).scroll_vertical]
		uguali = uguali + 1 if ora == prima else 0
		prima = ora
		if uguali >= 4:
			return
		await aspetta(1)


## Scorre le liste col dito finché il comando si può toccare; false se non ci si arriva
func porta_in_vista(c: Control) -> bool:
	for giro in 14:
		if not is_instance_valid(c) or not c.is_visible_in_tree():
			return false
		if punto(c) != Vector2.INF:
			return true
		var mosso := false
		var liste: Array[ScrollContainer] = []
		var n := c.get_parent()
		while n:
			if n is ScrollContainer:
				liste.push_front(n)  # prima quella di fuori
			n = n.get_parent()
		for s in liste:
			var area := visibile(s)
			if area.size.x < 30.0 or area.size.y < 30.0:
				continue
			var di_lato := s.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED
			var d := riquadro(c).get_center() - area.get_center()
			d = Vector2(clampf(d.x, -area.size.x * 0.6, area.size.x * 0.6), 0) if di_lato else Vector2(0, clampf(d.y, -area.size.y * 0.6, area.size.y * 0.6))
			if d.length() < 12.0:
				continue
			if d.length() < 30.0:
				d = d.normalized() * 30.0  # meno di così sarebbe un tocco, non uno scorrimento
			await trascina(area.get_center() + d / 2.0, area.get_center() - d / 2.0)
			await liste_ferme()
			mosso = true
			break
		if not mosso:
			return false
	return false
