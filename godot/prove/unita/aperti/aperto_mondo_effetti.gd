extends GutTest
## Difetti aperti di cielo, terra ed effetti: queste prove sono rosse finché il gioco non si corregge.
## Si lanciano con: -s addons/gut/gut_cmdln.gd -gdir=res://prove/unita/aperti -gprefix=aperto_ -gexit

var _ora: float


func before_all() -> void:
	_ora = Ambiente.ora


func after_all() -> void:
	Ambiente.imposta_ora(_ora)


## ARCHITETTURA §4: in `_process` si sta fermi quando non si è in vista. `mondo/cielo/luci_festa.gd` in casa continua
## a regolare lanterna e lucine a ogni fotogramma (non si vede e costa poco, ma è lavoro inutile).
func test_le_lucine_in_casa_non_lavorano() -> void:
	Ambiente.imposta_ora(0.5)
	var cielo := (load("res://mondo/cielo/cielo.tscn") as PackedScene).instantiate()
	add_child_autofree(cielo)
	cielo.set_process(false)
	var feste := cielo.get_node("Feste") as LuciFesta
	feste.set_process(false)
	feste._process(0.1)
	var lanterna := feste.get_node("Lanterna") as OmniLight3D
	var di_giorno := lanterna.light_energy
	Eventi.dentro_fuori.emit(true)
	Ambiente.imposta_ora(0.95)
	feste._process(0.1)
	assert_false(feste.is_visible_in_tree(), "in casa le feste sono nascoste")
	assert_eq(lanterna.light_energy, di_giorno, "nascoste, non devono ricalcolare la lanterna")
	Eventi.dentro_fuori.emit(false)
