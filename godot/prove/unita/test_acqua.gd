extends GutTest
## L'acqua del pozzo e le foglie secche senza schermo: un pozzo finto con gli stessi nomi del modello.

const PASSO := 1.0 / 30.0

var fx: Effetti
var acqua: AcquaPozzo
var foglie: FoglieSecche
var pozzo: Node3D
var getto: Node3D
var secchio: Node3D
var pieno: Node3D
var _scelte: Dictionary
var _stagione: StringName
var _tempo: StringName


func before_all() -> void:
	_scelte = Preferenze.scelte.duplicate()
	_stagione = Ambiente.stagione
	_tempo = Ambiente.tempo


func after_all() -> void:
	Preferenze.scelte = _scelte
	Ambiente.stagione = _stagione
	Ambiente.tempo = _tempo


func before_each() -> void:
	Preferenze.scelte = {"qualita": "piena", "movimento": "pieno"}
	fx = (load("res://effetti/effetti.tscn") as PackedScene).instantiate()
	add_child_autofree(fx)
	acqua = fx.get_node("AcquaPozzo")
	foglie = fx.get_node("FoglieSecche")
	pozzo = Node3D.new()
	add_child_autofree(pozzo)
	secchio = _figlio(pozzo, "og_secchio", Node3D.new(), Vector3(-0.1, 1.1, 0.7))
	pieno = _figlio(secchio, "og_secchio_acqua", Node3D.new(), Vector3.ZERO)
	getto = _figlio(pozzo, "og_getto", MeshInstance3D.new(), Vector3(-0.2, 0.96, 0.64))
	getto.scale = Vector3.ONE * 0.001
	var conca := _figlio(pozzo, "og_conca", Node3D.new(), Vector3(-0.47, 0.0, 0.09))
	_figlio(conca, "og_conca_acqua", Node3D.new(), Vector3(0.0, 0.13, 0.0)).scale = Vector3(0.17, 1.0, 0.17)
	assert_true(acqua.collega(pozzo))


func _figlio(padre: Node, nome: String, n: Node3D, dove: Vector3) -> Node3D:
	n.name = nome
	n.position = dove
	padre.add_child(n)
	return n


func _passa(secondi: float) -> void:
	for i in int(secondi / PASSO):
		if acqua.is_processing():
			acqua._process(PASSO)
		fx.particelle._process(PASSO)


func _maglia() -> MeshInstance3D:
	return acqua.get_child(0) as MeshInstance3D


func test_a_riposo_non_fa_niente() -> void:
	assert_false(acqua.is_processing())
	assert_false(_maglia().visible)
	assert_false(getto.visible, "il filo del modello lo sostituisce il nastro")


func test_versa_bagna_e_asciuga() -> void:
	Eventi.gesto.emit(&"versa_acqua", getto.global_position)
	getto.scale = Vector3.ONE * 1.5789
	_passa(1.5)
	assert_true(_maglia().visible)
	assert_gt(acqua.bagnato, 0.5)
	assert_gt(fx.particelle.vive, 0, "spruzzi nella conca")
	getto.scale = Vector3.ONE * 0.001
	Eventi.gesto.emit(&"versa_fine", getto.global_position)
	_passa(8.0)
	assert_true(_maglia().visible, "la chiazza è ancora lì")
	_passa(18.0)
	assert_eq(acqua.bagnato, 0.0, "asciutta in circa venti secondi")
	assert_false(_maglia().visible)
	assert_false(acqua.is_processing(), "finito tutto non resta niente di acceso")


func test_il_secchio_pieno_gocciola_salendo() -> void:
	Eventi.gesto.emit(&"secchio_su", secchio.global_position)
	for i in 30:
		secchio.position.y += 0.01
		acqua._process(PASSO)
	assert_gt(fx.particelle.vive, 0)
	pieno.scale = Vector3.ONE * 0.03
	_passa(1.0)
	assert_false(acqua.is_processing(), "secchio vuoto: si ferma")


func test_se_se_ne_va_il_getto_si_chiude() -> void:
	Eventi.gesto.emit(&"versa_acqua", getto.global_position)
	getto.scale = Vector3.ONE * 1.5789
	_passa(1.0)
	Eventi.nonna_partita.emit(&"orto")
	_passa(24.0)
	assert_false(acqua.is_processing())


func test_in_casa_non_si_disegna() -> void:
	Eventi.gesto.emit(&"versa_acqua", getto.global_position)
	getto.scale = Vector3.ONE * 1.5789
	_passa(0.5)
	Eventi.dentro_fuori.emit(true)
	assert_false(_maglia().visible)
	assert_false(foglie.visible)
	_passa(24.0)
	assert_false(acqua.is_processing())
	Eventi.dentro_fuori.emit(false)
	assert_true(foglie.visible)


func test_movimento_ridotto() -> void:
	Preferenze.scelte.movimento = "ridotto"
	Preferenze.cambiate.emit()
	Eventi.gesto.emit(&"versa_acqua", getto.global_position)
	assert_false(acqua.is_processing())
	assert_false(_maglia().visible)
	assert_true(getto.visible, "resta il filo fermo del modello")


func test_foglie_secondo_stagione_e_pioggia() -> void:
	var viste: Array[int] = []
	for s: StringName in [&"autunno", &"inverno", &"estate", &"primavera"]:
		Ambiente.stagione = s
		foglie.aggiorna()
		viste.append(foglie.multimesh.visible_instance_count)
	assert_eq(viste[0], foglie.multimesh.instance_count)
	assert_true(viste[0] > viste[1] and viste[1] > viste[2] and viste[2] > viste[3], str(viste))
	var mat := foglie.material_override as StandardMaterial3D
	Ambiente.tempo = &"sereno"
	foglie.aggiorna()
	var asciutte := mat.albedo_color.v
	Ambiente.tempo = &"pioggia"
	foglie.aggiorna()
	assert_lt(mat.albedo_color.v, asciutte)


func test_leggera_ne_ha_la_meta() -> void:
	var piene := foglie.multimesh.instance_count
	Preferenze.scelte.qualita = "leggera"
	var poche := FoglieSecche.new()
	add_child_autofree(poche)
	assert_eq(poche.multimesh.instance_count, piene / 2)
