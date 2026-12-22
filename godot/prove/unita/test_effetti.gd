extends GutTest
## Gli effetti dei gesti senza schermo: che cosa nasce, quanto dura, che cosa lo ferma.

const PASSO := 1.0 / 30.0
## un punto della stanza (sotto terra di 200 m), dove i gesti di casa succedono
const IN_CASA := Vector3(0.0, -199.1, 0.4)

var fx: Effetti
var _movimento: String


func before_all() -> void:
	_movimento = Preferenze.scelte.movimento


func after_all() -> void:
	Preferenze.scelte.movimento = _movimento


func before_each() -> void:
	Preferenze.scelte.movimento = "auto"
	fx = (load("res://effetti/effetti.tscn") as PackedScene).instantiate()
	add_child_autofree(fx)
	fx.set_process(false)
	fx.particelle.set_process(false)


func _passi(secondi: float) -> void:
	for i in ceili(secondi / PASSO):
		fx._process(PASSO)
		fx.particelle._process(PASSO)


func _getto_acceso(tipo: StringName) -> bool:
	return fx._getti.any(func(g: Effetti.Getto) -> bool: return g.tipo == tipo and g.resta > 0.0)


func test_i_gesti_di_casa_fanno_qualcosa_e_poi_spariscono() -> void:
	for nome: StringName in [&"impasta", &"forno_apre", &"forno_chiude", &"olive", &"versa_vino"]:
		fx.particelle.svuota()
		fx.gesto(nome, IN_CASA)
		_passi(PASSO)
		assert_gt(fx.particelle.vive, 0, "%s non fa nascere niente" % nome)
	_passi(10.0)
	assert_eq(fx.particelle.vive, 0, "finiti i gesti non resta niente di acceso")


func test_bicchiere_e_piatto_non_fanno_niente() -> void:
	for nome: StringName in [&"bicchiere", &"piatto", &"cesto", &"posa", &"barattolo", &"tonfo"]:
		fx.gesto(nome, IN_CASA)
	_passi(PASSO)
	assert_eq(fx.particelle.vive, 0)


func test_il_forno_fuma_solo_a_sportello_aperto() -> void:
	_passi(1.0)
	assert_eq(fx.particelle.vive, 0, "a forno chiuso niente fumo")
	fx.gesto(&"forno_apre", IN_CASA)
	_passi(4.0)
	assert_true(_getto_acceso(&"fumo_forno"))
	assert_gt(fx.particelle.vive, 0, "aperto, continua a fumare")
	fx.gesto(&"forno_chiude", IN_CASA)
	assert_false(_getto_acceso(&"fumo_forno"))
	_passi(4.0)
	assert_eq(fx.particelle.vive, 0, "chiuso, il fumo si disperde")


func test_il_forno_lasciato_a_meta_smette_da_solo() -> void:
	fx.gesto(&"forno_apre", IN_CASA)
	_passi(12.0)
	assert_false(_getto_acceso(&"fumo_forno"))
	assert_eq(fx.particelle.vive, 0)


func test_il_vino_si_ferma_a_fine_versata() -> void:
	fx.gesto(&"versa_vino", IN_CASA)
	_passi(3.0)
	assert_true(_getto_acceso(&"filo_vino"), "a 3 s versa ancora")
	fx.gesto(&"versa_fine", IN_CASA)
	assert_false(_getto_acceso(&"filo_vino"))
	assert_false(_getto_acceso(&"goccia_vino"))


func test_la_fine_dell_acqua_al_pozzo_non_schizza_vino() -> void:
	fx.gesto(&"versa_fine", Vector3(0.0, 1.0, 0.0))
	_passi(PASSO)
	assert_eq(fx.particelle.vive, 0)


func test_movimento_ridotto_niente_effetti() -> void:
	Preferenze.scelte.movimento = "ridotto"
	Preferenze.cambiate.emit()
	for nome: StringName in [&"impasta", &"forno_apre", &"olive", &"versa_vino"]:
		fx.gesto(nome, IN_CASA)
	_passi(1.0)
	assert_eq(fx.particelle.vive, 0)
