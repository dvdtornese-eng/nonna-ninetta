extends GutTest
## Le regole senza schermo del nucleo: quote del terreno, calendario, ore, memoria.


func test_quote_fuori_dal_plastico() -> void:
	assert_almost_eq(Quote.altezza(500.0, 0.0), Quote.TERRA_Y, 0.001)
	assert_almost_eq(Quote.altezza(500.0, 80.0), Quote.MARE_Y, 0.001)


func test_quote_continue() -> void:
	for i in 200:
		var x := lerpf(-30.0, 38.0, i / 200.0)
		assert_lt(absf(Quote.altezza(x, 0.0) - Quote.altezza(x + 0.05, 0.0)), 0.25, "salto a x=%.2f" % x)


func test_stagioni_e_feste() -> void:
	assert_eq(Calendario.stagione({"month": 12}), &"inverno")
	assert_eq(Calendario.stagione({"month": 8}), &"estate")
	assert_eq(Calendario.festa_mondo({"month": 12, "day": 21}, {}), &"natale")
	assert_eq(Calendario.festa_mondo({"month": 7, "day": 1}, {}), &"")


func test_natale_e_un_giorno_solo() -> void:
	var ricette := [{"slug": "a", "titolo": "A", "festivita": [{"chiave": "natale", "nome": "Natale", "data": null}]}]
	for caso: Array in [[12, 23, ""], [12, 24, "Oggi è la vigilia di Natale"], [12, 25, "Oggi è Natale"], [12, 26, "Sono le feste di Natale"],
			[1, 6, "Sono le feste di Natale"], [1, 7, ""]]:
		assert_eq(Calendario.festa({"month": caso[0], "day": caso[1]}, ricette).get("oggi", ""), caso[2], "%d/%d" % [caso[1], caso[0]])


func test_tempo_fermo_nel_giorno() -> void:
	var d := {"year": 2026, "month": 12, "day": 21}
	assert_eq(Calendario.tempo(d), Calendario.tempo(d))


func test_fasi() -> void:
	for coppia: Array in [[0.25, &"alba"], [0.5, &"giorno"], [0.73, &"tramonto"], [0.95, &"notte"], [0.1, &"notte"]]:
		Ambiente.imposta_ora(coppia[0])
		assert_eq(Ambiente.fase, coppia[1])


func test_memoria() -> void:
	Memoria.scrivi("prova-unita", {"a": 1})
	assert_eq(int(Memoria.leggi("prova-unita", {}).a), 1)
	Memoria.togli("prova-unita")
	assert_eq(Memoria.leggi("prova-unita", "niente"), "niente")
