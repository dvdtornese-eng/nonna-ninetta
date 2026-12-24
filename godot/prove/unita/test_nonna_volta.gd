extends GutTest
## Di spalle mentre cucina un passo di ricetta (al forno si vedeva solo la schiena, collaudo giro 11): dopo un po' di
## lavoro si volta verso chi guarda, poi torna al forno. Senza scatti, e mai se è già di faccia.

const Veduta := preload("res://camera/veduta.gd")
const DT := 1.0 / 30.0

var nonna: Nonna
var camera: CameraNonna
var _tempo_prima: StringName


func before_all() -> void:
	_tempo_prima = Ambiente.tempo
	Ambiente.imposta(Ambiente.stagione, &"sereno", Ambiente.festa)


func after_all() -> void:
	Ambiente.imposta(Ambiente.stagione, _tempo_prima, Ambiente.festa)


func before_each() -> void:
	seed(11)
	nonna = (load("res://nonna/nonna.tscn") as PackedScene).instantiate()
	add_child(nonna)
	nonna.set_process(false)
	nonna.giro(false)
	camera = (load("res://camera/camera.tscn") as PackedScene).instantiate()
	add_child(camera)
	camera.set_process(false)
	nonna.salta(&"forno", &"oven")
	Eventi.passo_ricetta.emit("prova", 0, {"luogo": "forno", "azione": "oven"})


func after_each() -> void:
	camera.free()
	nonna.free()


## quanto il corpo è girato rispetto a chi guarda (0 = di fronte), in gradi
func _di_spalle() -> float:
	var v := camera.global_position - nonna.global_position
	return rad_to_deg(absf(angle_difference(nonna.direzione(), atan2(v.x, v.z))))


## fa passare «secondi»; rende l'angolo più piccolo visto e il giro più grande fra un fotogramma e l'altro
func _passano(secondi: float) -> Vector2:
	var meno := 180.0
	var scatto := 0.0
	var prima := nonna.direzione()
	for i in int(secondi / DT):
		nonna.passo_mondo(DT)
		meno = minf(meno, _di_spalle())
		scatto = maxf(scatto, rad_to_deg(absf(angle_difference(prima, nonna.direzione()))))
		prima = nonna.direzione()
	return Vector2(meno, scatto)


func test_al_forno_si_volta_e_torna() -> void:
	camera.global_position = nonna.global_position + Veduta.POSTO[&"forno"]
	var al_forno := nonna.direzione()
	assert_gt(_di_spalle(), 95.0, "da qui si vede la schiena")
	# al forno le mani tornano libere solo dopo una decina di secondi, a portello richiuso
	var visto := _passano(16.0)
	assert_lt(visto.x, 50.0, "si è voltata verso chi guarda")
	assert_lt(visto.y, 12.0, "senza scatti")
	_passano(8.0)
	assert_almost_eq(angle_difference(nonna.direzione(), al_forno), 0.0, 0.05, "poi torna al forno")
	assert_eq(nonna.luogo, &"forno")


func test_di_faccia_non_si_volta() -> void:
	var al_forno := nonna.direzione()
	camera.global_position = nonna.global_position + Vector3(sin(al_forno), 1.0, cos(al_forno)) * 2.0
	for i in int(20.0 / DT):
		nonna.passo_mondo(DT)
		assert_almost_eq(angle_difference(nonna.direzione(), al_forno), 0.0, 0.3)
		if is_failing():
			return


func test_al_passo_dopo_smette_e_va() -> void:
	camera.global_position = nonna.global_position + Veduta.POSTO[&"forno"]
	for i in int(20.0 / DT):
		nonna.passo_mondo(DT)
		if _di_spalle() < 50.0:
			break
	assert_lt(_di_spalle(), 50.0, "è voltata")
	Eventi.passo_ricetta.emit("prova", 1, {"luogo": "tavola", "azione": "knead"})
	# finché la si vede (dopo, il passaggio può farlo al buio) gira piano
	var scatto := 0.0
	var prima := nonna.direzione()
	for i in int(0.3 / DT):
		nonna.passo_mondo(DT)
		scatto = maxf(scatto, rad_to_deg(absf(angle_difference(prima, nonna.direzione()))))
		prima = nonna.direzione()
	assert_lt(scatto, 12.0, "senza scatti")
	_passano(6.0)
	assert_eq(nonna.luogo, &"tavola", "è andata al passo dopo")
	assert_false(nonna.in_cammino, "ed è arrivata")
