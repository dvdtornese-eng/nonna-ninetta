extends GutTest
## Le regole del web che si possono provare senza browser: indirizzi del gioco e scelta dei pacchi.


func after_each() -> void:
	Rete._pagina = ""


func test_indirizzi_dietro_il_sito() -> void:
	Rete._pagina = "https://esempio.it/apps/nonna-ninetta/godot/"
	assert_eq(Rete.vicino("fuori-comune.pck"), "https://esempio.it/apps/nonna-ninetta/godot/fuori-comune.pck")
	assert_eq(Rete.gioco("ricettario.php"), "https://esempio.it/apps/nonna-ninetta/ricettario.php")
	assert_eq(Rete.sito("/dashboard"), "https://esempio.it/dashboard")
	assert_false(Rete.pubblico())


func test_indirizzi_dal_link_pubblico() -> void:
	Rete._pagina = "https://esempio.it/p/abc/godot/"
	assert_eq(Rete.gioco("ricettario.php"), "https://esempio.it/p/abc/ricettario.php")
	assert_true(Rete.pubblico())


func test_pacchi_comune_e_qualita() -> void:
	var pacchi: Node = autofree(load("res://nucleo/pacchi.gd").new())
	pacchi._elenco = {"fuori": {"comune": [{"nome": "a.pck"}], "piena": [{"nome": "b.pck"}], "leggera": [{"nome": "c.pck"}]}}
	var scelta: String = Preferenze.scelte.qualita
	Preferenze.scelte.qualita = "leggera"
	assert_eq(pacchi.mancanti(&"fuori").map(func(f: Dictionary) -> String: return f.nome), ["a.pck", "c.pck"])
	for nome: String in ["a.pck", "c.pck"]:
		pacchi._aperti[nome] = true
	assert_true(pacchi.pronto(&"fuori"))
	Preferenze.scelte.qualita = "piena"
	assert_eq(pacchi.mancanti(&"fuori").map(func(f: Dictionary) -> String: return f.nome), ["b.pck"], "cambiata qualità manca l'altra metà")
	assert_true(pacchi.pronto(&"mai-sentito"), "ciò che non è in elenco è già dentro")
	Preferenze.scelte.qualita = scelta
