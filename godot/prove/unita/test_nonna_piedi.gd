extends GutTest
## I piedi: un passetto cominciato da ferma non deve restare a mezz'aria se intanto si mette a camminare (l'altro piede,
## bloccato, veniva trascinato fino a un salto di mezzo metro, visto nel gioco vero col passo «piedi» del regista).

const DT := 1.0 / 60.0

var _voce: Object
var _tempo: StringName


## Senza voce e col sereno, ma poi si rimette tutto com'era: le prove dopo (test_suono) la voce la vogliono
func before_all() -> void:
	_voce = Suoni.voce
	_tempo = Ambiente.tempo
	Suoni.voce = null
	Ambiente.tempo = &"sereno"


func after_all() -> void:
	Suoni.voce = _voce
	Ambiente.tempo = _tempo


func test_il_passetto_finisce_anche_se_si_mette_a_camminare() -> void:
	var nonna: Nonna = (load("res://nonna/nonna.tscn") as PackedScene).instantiate()
	add_child_autofree(nonna)
	nonna.set_process(false)
	nonna.salta(&"belvedere")
	for i in 30:
		nonna.passo_mondo(DT)
	var piedi: RefCounted = nonna._piedi
	var gamba: Dictionary = piedi._gambe[0]
	piedi._stacca(gamba)
	var fotogrammi := 0
	while gamba.passo >= 0.0 and fotogrammi < 120:
		# il corpo avanza di un metro al secondo e il piede, basso, va con lui
		nonna.global_position.x += DT
		piedi.applica(DT, nonna.global_position, false, 0.06, 1.0, Vector3.RIGHT)
		fotogrammi += 1
	assert_lt(fotogrammi, 90, "il passetto si posa entro un secondo e mezzo (fotogrammi)")
