extends GutTest
## Le chiamate di disegno dell'interfaccia: icone e riquadri stanno in un'immagine sola, e il tema non ha
## riquadri a poligoni (uno per chiamata) né riquadri trasparenti che si disegnano lo stesso.


func test_icone_nella_stessa_immagine() -> void:
	var a := Pezzi.icona(&"casa") as AtlasTexture
	var b := Pezzi.icona(&"luogo-forno") as AtlasTexture
	assert_not_null(a, "l'icona viene dall'atlante")
	assert_eq(a.atlas, b.atlas, "stessa immagine, stessa chiamata")
	assert_eq(Pezzi.icona(&"casa"), a, "una volta sola per icona")
	assert_false(a.region.intersects(b.region), "ognuna al suo posto")
	assert_null(Pezzi.icona(&"non-c-e"))


func test_tema_senza_poligoni() -> void:
	var t := load("res://ui/tema.tres") as Theme
	var poligoni: Array[String] = []
	for tipo in t.get_stylebox_type_list():
		for nome in t.get_stylebox_list(tipo):
			if nome != "focus" and t.get_stylebox(nome, tipo) is StyleBoxFlat:
				poligoni.append("%s/%s" % [tipo, nome])
	assert_eq(poligoni, [] as Array[String], "l'anello del fuoco è l'unico riquadro di StyleBoxFlat")
	assert_true(t.get_stylebox(&"normal", &"Scheda") is StyleBoxEmpty, "un fondo trasparente non si disegna")
	assert_true(t.get_stylebox(&"normal", &"Pieno") is StileAtlante)


func test_l_atlante_non_si_riempie() -> void:
	# il caso peggiore: tutte le icone e tutti i riquadri del tema, alla densità più alta che si serve
	var densita := Preferenze.densita
	Preferenze.densita = 3.0
	Atlante.azzera()
	var t := load("res://ui/tema.tres") as Theme
	var ci := RenderingServer.canvas_item_create()
	for tipo in t.get_stylebox_type_list():
		for nome in t.get_stylebox_list(tipo):
			var s := t.get_stylebox(nome, tipo)
			if s is StileAtlante:
				for misura: Vector2 in [Vector2(300, 100), Vector2(44, 44), Vector2(4, 40)]:
					s.draw(ci, Rect2(Vector2.ZERO, misura))
	Atlante.punta(ci, Vector2.ZERO, Color.WHITE, Color.BLACK)
	Atlante.sfuma(ci, Rect2(0, 0, 10, 10), Color.WHITE)
	for file in DirAccess.get_files_at("res://ui/icone"):
		if file.ends_with(".svg.import"):
			var nome := StringName(file.trim_suffix(".svg.import"))
			assert_true(Pezzi.icona(nome) is AtlasTexture, "senza posto: %s" % nome)
	RenderingServer.free_rid(ci)
	Preferenze.densita = densita
	Atlante.azzera()
