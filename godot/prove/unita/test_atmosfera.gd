extends GutTest
## Gli effetti d'atmosfera senza schermo: quando si vedono lucciole, petali e polvere, i lampi col loro tuono e i
## disegni risparmiati unendo pioggia e lanterne.

const Lampi := preload("res://effetti/lampi.gd")
const PASSO := 1.0 / 30.0

var _stagione: StringName
var _tempo: StringName
var _ora: float
var _movimento: String
var _qualita: String


func before_all() -> void:
	_stagione = Ambiente.stagione
	_tempo = Ambiente.tempo
	_ora = Ambiente.ora
	_movimento = Preferenze.scelte.movimento
	_qualita = Preferenze.scelte.qualita


func before_each() -> void:
	Preferenze.scelte.movimento = "auto"
	Preferenze.scelte.qualita = "piena"


func after_each() -> void:
	Suoni.ambiente._tuoni.clear()


func after_all() -> void:
	Ambiente.imposta(_stagione, _tempo, &"")
	Ambiente.imposta_ora(_ora)
	Preferenze.scelte.movimento = _movimento
	Preferenze.scelte.qualita = _qualita
	Preferenze.cambiate.emit()


func _effetti() -> Effetti:
	var fx := (load("res://effetti/effetti.tscn") as PackedScene).instantiate() as Effetti
	add_child_autofree(fx)
	fx.set_process(false)
	return fx


func _quando(fx: Effetti, stagione: StringName, tempo: StringName, ora: float) -> void:
	Ambiente.imposta_ora(ora)
	Ambiente.imposta(stagione, tempo, &"")
	fx._aggiorna()


func _lampi() -> Node:
	var l := Lampi.new()
	l.aria = Environment.new()
	add_child_autofree(l)
	l.set_process(false)
	return l


func _passi(l: Node, secondi: float) -> void:
	for i in ceili(secondi / PASSO):
		l._process(PASSO)


# ---------------------------------------------------------------- lucciole, petali, polvere

func test_lucciole_di_primavera_dalla_sera() -> void:
	var fx := _effetti()
	for caso: Array in [[&"primavera", &"sereno", 0.8, true], [&"primavera", &"sereno", 0.95, true],
			[&"primavera", &"sereno", 0.1, true], [&"primavera", &"sereno", 0.5, false], [&"primavera", &"sereno", 0.26, false],
			[&"primavera", &"pioggia", 0.9, false], [&"autunno", &"sereno", 0.9, false], [&"inverno", &"sereno", 0.9, false],
			# d'estate ci pensa animali/volanti.gd: qui si raddoppierebbero
			[&"estate", &"sereno", 0.9, false]]:
		_quando(fx, caso[0], caso[1], caso[2])
		assert_eq(fx._lucciole.visible, caso[3], "%s %s alle %.2f" % [caso[0], caso[1], caso[2]])


func test_petali_solo_in_primavera_senza_pioggia() -> void:
	var fx := _effetti()
	for caso: Array in [[&"primavera", &"sereno", true], [&"primavera", &"nuvoloso", true], [&"primavera", &"pioggia", false],
			[&"estate", &"sereno", false], [&"autunno", &"sereno", false], [&"inverno", &"sereno", false]]:
		_quando(fx, caso[0], caso[1], 0.5)
		assert_eq(fx._petali.visible, caso[2], "%s %s" % [caso[0], caso[1]])


func test_in_leggera_niente_disegni_nuovi_e_niente_polvere() -> void:
	Preferenze.scelte.qualita = "leggera"
	var fx := _effetti()
	for ora: float in [0.5, 0.9]:
		_quando(fx, &"primavera", &"sereno", ora)
		assert_false(fx._petali.visible)
		assert_false(fx._lucciole.visible)
		assert_false(fx._polvere.visible)
	Preferenze.scelte.qualita = "piena"
	Preferenze.cambiate.emit()
	_quando(fx, &"primavera", &"sereno", 0.5)
	assert_true(fx._polvere.visible, "in piena la polvere al sole resta")


func test_movimento_ridotto_fermo_tutto() -> void:
	Preferenze.scelte.movimento = "ridotto"
	var fx := _effetti()
	_quando(fx, &"primavera", &"sereno", 0.9)
	assert_false(fx._lucciole.visible)
	assert_false(fx._petali.visible)
	assert_true(fx._lampi.calmo)


func test_pioggia_e_lanterne_in_pochi_disegni() -> void:
	var fx := _effetti()
	_quando(fx, &"autunno", &"pioggia", 0.5)
	var pioggia := fx._fuori.get_children().filter(func(n: Node) -> bool:
		return n is MultiMeshInstance3D and ((n as MultiMeshInstance3D).material_override as ShaderMaterial).shader.resource_path.ends_with("pioggia.gdshader"))
	assert_eq(pioggia.size(), 1, "strisce, anelli e gocce dai cornicioni: un disegno")
	assert_gt(fx._pioggia.multimesh.instance_count, 1400, "ci sono tutte e tre")
	assert_eq(fx._lanterne.find_children("*", "GeometryInstance3D", true, false).size(), 2, "ferro, e vetro con fiamma")


# ---------------------------------------------------------------- lampi

func test_il_bagliore_e_breve_e_non_e_uno_strobo() -> void:
	var picchi := 0
	var prima := 0.0
	var saliva := false
	var massimo := 0.0
	for i in 600:
		var v: float = Lampi.curva(i * 0.001)
		if saliva and v < prima and prima > 0.3:
			picchi += 1
		saliva = v > prima
		prima = v
		massimo = maxf(massimo, v)
		assert_between(v, 0.0, 1.0)
	assert_gt(massimo, 0.9)
	assert_between(picchi, 1, 2, "uno, con al più un richiamo")
	assert_eq(Lampi.curva(Lampi.DURATA), 0.0)
	assert_lt(Lampi.DURATA, 1.0)


func test_il_lampo_illumina_poi_torna_com_era_e_il_tuono_segue() -> void:
	Ambiente.imposta(&"autunno", &"pioggia", &"")
	var l := _lampi()
	l.lampo(0.2)
	assert_gt(l.aria.adjustment_brightness, 1.2)
	assert_eq(Suoni.ambiente._tuoni.size(), 1, "il tuono è in arrivo")
	assert_gt(float(Suoni.ambiente._tuoni[0][0]), 0.3, "dopo il lampo")
	_passi(l, 1.0)
	assert_eq(l.aria.adjustment_brightness, 1.0)


func test_in_casa_solo_il_tuono() -> void:
	Ambiente.imposta(&"autunno", &"pioggia", &"")
	var l := _lampi()
	l.in_casa = true
	l.lampo(0.5)
	assert_eq(l.aria.adjustment_brightness, 1.0)
	assert_eq(Suoni.ambiente._tuoni.size(), 1)


func test_col_movimento_ridotto_niente_lampi() -> void:
	Ambiente.imposta(&"autunno", &"pioggia", &"")
	var l := _lampi()
	l.calmo = true
	l.lampo(0.0)
	_passi(l, 120.0)
	assert_eq(l.aria.adjustment_brightness, 1.0)
	assert_eq(Suoni.ambiente._tuoni.size(), 0)


func test_lampi_solo_con_la_pioggia_e_radi() -> void:
	Ambiente.imposta(&"estate", &"sereno", &"")
	var l := _lampi()
	_passi(l, 120.0)
	assert_eq(Suoni.ambiente._tuoni.size(), 0, "col sereno niente")
	Ambiente.imposta(&"estate", &"pioggia", &"")
	var quanti := 0
	var acceso := false
	for i in ceili(300.0 / PASSO):
		l._process(PASSO)
		var ora: bool = l.aria.adjustment_brightness > 1.0
		if ora and not acceso:
			quanti += 1
		acceso = ora
	# in cinque minuti: il primo presto, poi uno ogni 28-70 s
	assert_between(quanti, 4, 11)
	# smette di piovere a metà bagliore: l'immagine torna com'era
	l.lampo(0.0)
	Ambiente.imposta(&"estate", &"sereno", &"")
	_passi(l, PASSO)
	assert_eq(l.aria.adjustment_brightness, 1.0)
