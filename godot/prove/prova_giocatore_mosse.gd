extends "res://prove/prova_giocatore_tasti.gd"
## Giocatore finto, parte 3 di 4: ciò che fa sul mondo e a caso, e i gesti delle mani in cucina.

const ANIMALI := [&"asino", &"cane", &"gatto", &"gallina", &"gallo", &"pulcino"]


# --- mosse a caso

## Qualche mossa a caso senza uno scopo
func _curiosa(quante: int) -> void:
	obiettivo = "a zonzo"
	for i in quante:
		_segno()
		if not await _sovrapposti():
			await _mossa_a_caso()
		await _guarda_schermo()


func _mossa_a_caso() -> void:
	var r := rng.randf()
	var m := _mani()
	if m and m.gesto:
		if r < 0.6:
			await _fai_gesto(m)
		else:
			await _indizio(["Fai tu, nonna", "Torna alla ricetta"])
		return
	if r < 0.55:
		await _tasto_a_caso()
	elif r < 0.62:
		await _tocca_nonna()
	elif r < 0.68:
		await _tocca_animale()
	elif r < 0.76:
		await _trascina_mondo()
	elif r < 0.88:
		await _scorri_a_caso()
	elif r < 0.93:
		await _trascina_pannello()
	elif r < 0.97:
		if not await _indizio(["Indietro"]):
			await _tasto_a_caso()
	else:
		var p := _punto_mondo()
		if p != Vector2.INF:
			_annota("due dita sul mondo")
			await dita.pizzica(p, 40.0, rng.randf_range(20.0, 80.0))
	await dita.aspetta(rng.randi_range(2, 12))


func _tasto_a_caso() -> void:
	var scelti := dita.toccabili().filter(func(c: Control) -> bool: return c is BaseButton)
	if scelti.is_empty():
		await _trascina_mondo()
		return
	var urna: Array = []
	for c: Control in scelti:
		var peso := 1 if premuti.has(Dita.nome(c).get_slice(". ", 0)) else 5  # prima ciò che non si è ancora provato
		for i in peso:
			urna.append(c)
	await _premi(urna[rng.randi() % urna.size()])


## Un punto dello schermo dove non c'è interfaccia: si vede la masseria
func _punto_mondo() -> Vector2:
	var s := dita.schermo().size
	for i in 15:
		var p := Vector2(rng.randf_range(10, s.x - 10), rng.randf_range(60, s.y - 10))
		if dita.sotto(p) == null:
			return p
	return Vector2.INF


func _trascina_mondo() -> void:
	var p := _punto_mondo()
	if p == Vector2.INF:
		return
	var s := dita.schermo().size
	var a := (p + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(50, 220)).clamp(Vector2(4, 4), s - Vector2(4, 4))
	_annota("trascino la vista sul mondo")
	await dita.trascina(p, a)


func _scorri_a_caso() -> void:
	var liste := get_tree().root.find_children("*", "ScrollContainer", true, false).filter(
		func(s: ScrollContainer) -> bool: return Dita.visibile(s).size.y > 60.0 and Dita.visibile(s).size.x > 100.0)
	if liste.is_empty():
		return
	var s: ScrollContainer = liste[rng.randi() % liste.size()]
	var area := Dita.visibile(s)
	var di_lato := s.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED
	var d := Vector2(area.size.x * 0.5, 0) if di_lato else Vector2(0, area.size.y * rng.randf_range(0.3, 0.7))
	if rng.randf() < 0.35:
		d = -d
	_annota("scorro una lista")
	await dita.trascina(area.get_center() + d / 2.0, area.get_center() - d / 2.0, rng.randi_range(5, 10), rng.randi_range(0, 3))
	await dita.liste_ferme()


func _trascina_pannello() -> void:
	for c in dita.toccabili():
		if c.get_script() == Dita.Maniglia_:
			var p := dita.punto(c)
			var a := Vector2(p.x, clampf(p.y + rng.randf_range(-450, 450), 20, dita.schermo().size.y - 10))
			_annota("trascino la maniglia del pannello")
			await dita.trascina(p, a, 8, rng.randi_range(0, 3))
			return
		if c.get_script() == Dita.Bordo_:
			var p := dita.punto(c)
			_annota("trascino il bordo del pannello")
			await dita.trascina(p, p + Vector2(rng.randf_range(-250, 250), 0))
			return


# --- la nonna e gli animali

func _tocca_nonna() -> bool:
	var cam := Gioco.camera
	if not cam or not Gioco.nonna or not Gioco.nonna.is_visible_in_tree() or cam.sulle_mani() or get_viewport().disable_3d:
		return false
	var q := Gioco.nonna.global_position + Vector3(0, 0.95, 0)
	if cam.is_position_behind(q):
		return false
	var p := cam.unproject_position(q)
	if not dita.schermo().grow(-8).has_point(p) or dita.sotto(p) != null:
		return false
	var prima: int = conti.nonna_toccata
	azioni += 1
	_annota("tocco la nonna")
	await dita.tocca(p)
	await dita.aspetta(8)
	if conti.nonna_toccata == prima:
		_nota("nonna-muta", "un tocco sulla nonna in vista non fa niente")
		await _foto("nonna-muta")
	return true


func _tocca_animale() -> bool:
	var a := get_tree().get_first_node_in_group(&"animali")
	var cam := get_viewport().get_camera_3d()
	if not a or not cam or get_viewport().disable_3d or (Gioco.camera and Gioco.camera.sulle_mani()):
		return false
	var in_vista: Array[Vector2] = []
	for b: Node3D in a.get("bestie"):
		var q := b.global_position + Vector3.UP * float(b.call(&"altezza_corpo")) * 0.7
		if not b.is_visible_in_tree() or cam.is_position_behind(q):
			continue
		var p := cam.unproject_position(q)
		if dita.schermo().grow(-8).has_point(p) and dita.sotto(p) == null and not Gioco.camera.tocca_nonna(p):
			in_vista.append(p)
	if in_vista.is_empty():
		return false
	var prima: int = conti.animale
	azioni += 1
	_annota("tocco un animale")
	var dove_tocco := in_vista[rng.randi() % in_vista.size()]
	var rimaste: int = (Gioco.camera.get("_tocchi") as Dictionary).size()  # dita che la vista crede ancora giù
	await dita.tocca(dove_tocco)
	await dita.aspetta(8)
	if conti.animale == prima:
		_nota("animale-muto", "un tocco su un animale in vista, in %s, non fa niente (dita rimaste giù: %d)" % [dove_tocco.round(), rimaste])
		await _foto("animale-muto")
	return true


## Per l'obiettivo dell'animale: toccarne uno, o girare la vista per trovarlo
func _cerca_animale() -> bool:
	if await _tocca_animale():
		return true
	if rng.randf() < 0.6 and _punto_mondo() != Vector2.INF and Gioco.interfaccia.pannello.stato == &"linea":
		await _trascina_mondo()
		return true
	return false


# --- i gesti con le mani

## Il dito fa il movimento che l'ombra mostra, finché il gesto è compiuto
func _fai_gesto(m: CucinaMani) -> void:
	var g := m.gesto
	var azione := str(g.passo.get("azione", "?"))
	var inizio := dita.fotogramma
	await dita.aspetta(25)  # la camera arriva sulle mani
	if not is_instance_valid(g) or m.gesto != g:
		return
	_annota("gesto «%s»" % azione)
	await _foto("gesto-" + azione)
	if not g.tieni_fermo:
		var t := 0.0
		var p := _sul_gesto(g, t)
		dita.giu(p)
		await dita.aspetta(1)
		var i := 0
		while is_instance_valid(g) and m.gesto == g and g.fatto < 1.0 and i < 900:
			t += 1.0 / 30.0
			var q := _sul_gesto(g, t)
			dita.muovi(p, q)
			p = q
			await dita.aspetta(1)
			i += 1
			if i % 90 == 0:  # il pollice si alza e ricomincia
				dita.su(p)
				await dita.aspetta(3)
				dita.giu(p)
		dita.su(p)
		await dita.aspetta(2)
	if is_instance_valid(g) and m.gesto == g and g.fatto < 1.0:
		var fermo: bool = g.tieni_fermo
		var p := _sul_gesto(g, 0.0)
		dita.giu(p)
		var i := 0
		while is_instance_valid(g) and m.gesto == g and g.fatto < 1.0 and i < 900:
			await dita.aspetta(1)
			i += 1
		dita.su(p)
		if is_instance_valid(g) and g.fatto >= 1.0 and not fermo:
			_nota("gesto-fermo-" + azione, "il gesto «%s» col movimento mostrato non si completa, solo tenendo fermo il dito" % azione)
	_segno()
	if is_instance_valid(g) and m.gesto == g:
		if g.fatto < 1.0:
			_guasto("gesto-" + azione, "obiettivo", "il gesto «%s» non si completa (arriva al %d%%)" % [azione, int(g.fatto * 100.0)])
			await _indizio(["Fai tu, nonna"])
		else:
			gesti[azione] = dita.fotogramma - inizio
			await dita.aspetta(5)
			if rng.randf() < 0.5:
				await _indizio(["Torna alla ricetta"])
			var i := 0
			while m.gesto and i < 150:
				await dita.aspetta(1)
				i += 1
			if m.gesto:
				_guasto("gesto-resta", "vicolo cieco", "a gesto «%s» compiuto non si torna alla ricetta" % azione)
	elif is_instance_valid(g):
		gesti[azione] = dita.fotogramma - inizio


func _sul_gesto(g: GestoMani, t: float) -> Vector2:
	var p := get_viewport().get_camera_3d().unproject_position(g.to_global(g.guida(t)))
	return p.clamp(Vector2(4, 4), dita.schermo().size - Vector2(4, 4))
