extends GutTest
## La qualità automatica con fotogrammi finti: scende solo se serve, un gradino per volta, mai su.

const Auto := preload("res://nucleo/qualita_auto.gd")


func _fai(a: Node, dt: float, secondi: float) -> void:
	for i in int(secondi / dt):
		a.campione(dt)


func test_veloce_non_tocca_nulla() -> void:
	var a: Node = autofree(Auto.new())
	_fai(a, 1.0 / 60.0, 60.0)
	assert_eq(a.gradino, 0)


func test_lento_scende_un_gradino_per_volta() -> void:
	var a: Node = autofree(Auto.new())
	_fai(a, 1.0 / 15.0, Auto.ASSESTA + Auto.FINESTRA + 1.0)
	assert_eq(a.gradino, 0, "una finestra lenta sola non basta")
	_fai(a, 1.0 / 15.0, Auto.FINESTRA)
	assert_eq(a.gradino, 1)
	_fai(a, 1.0 / 15.0, 120.0)
	assert_eq(a.gradino, Auto.ULTIMO, "si ferma all'ultimo gradino")


func test_non_risale_mai() -> void:
	var a: Node = autofree(Auto.new())
	_fai(a, 1.0 / 15.0, 14.0)
	var sceso: int = a.gradino
	assert_gt(sceso, 0)
	_fai(a, 1.0 / 60.0, 60.0)
	assert_eq(a.gradino, sceso)


func test_intoppi_e_pause_non_contano() -> void:
	var a: Node = autofree(Auto.new())
	for i in 600:
		a.campione(1.0 / 60.0)
		if i % 40 == 0:
			a.campione(0.4)  # intoppo di caricamento: la mediana non si muove
			a.campione(30.0)  # scheda nascosta
	assert_eq(a.gradino, 0)


func test_scheda_debolissima() -> void:
	var a: Node = autofree(Auto.new())
	_fai(a, 0.5, 200.0)
	assert_eq(a.gradino, Auto.ULTIMO)


## Fra 26 e 45 fotogrammi: si prova con meno definizione, e la si tiene solo se il gioco va davvero più svelto
func test_non_scorre_e_la_prova_serve() -> void:
	var a: Node = autofree(Auto.new())
	_fai(a, 1.0 / 35.0, Auto.ASSESTA + Auto.FINESTRA * 2.0 + 1.0)
	assert_eq(a.gradino, 1, "ha provato")
	_fai(a, 1.0 / 55.0, 60.0)
	assert_eq(a.gradino, 1, "serviva: resta così")


func test_fermo_a_trenta_torna_alla_definizione_di_prima() -> void:
	var a: Node = autofree(Auto.new())
	_fai(a, 1.0 / 30.0, Auto.ASSESTA + Auto.FINESTRA * 2.0 + 1.0)
	assert_eq(a.gradino, 1, "ha provato")
	_fai(a, 1.0 / 30.0, 120.0)
	assert_eq(a.gradino, 0, "risparmio energetico: non serviva, torna su e non riprova")
