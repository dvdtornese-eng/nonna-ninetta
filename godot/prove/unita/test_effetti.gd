extends GutTest
## Gli effetti dei gesti senza schermo: che cosa nasce, quanto dura, che cosa lo ferma.

const PASSO := 1.0 / 30.0
## un punto della stanza (sotto terra di 200 m), dove i gesti di casa succedono
const IN_CASA := Vector3(0.0, -199.1, 0.4)

var fx: Effetti
var _movimento: String
var _tempo: StringName


func before_all() -> void:
	_tempo = Ambiente.tempo
	_movimento = Preferenze.scelte.movimento


func after_all() -> void:
	Ambiente.tempo = _tempo
	Preferenze.scelte.movimento = _movimento


func before_each() -> void:
	Ambiente.tempo = &"sereno"  # la prova non dipende dal tempo che fa oggi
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


func test_un_getto_tace_se_la_clip_torna_indietro() -> void:
	var aperto := [true]
	fx._getto(&"filo_vino", IN_CASA, Vector3.DOWN, 0.0, 40.0, 3.0, IN_CASA.y - 0.06, func() -> bool: return aperto[0])
	_passi(0.3)
	assert_gt(fx.particelle.vive, 0)
	aperto[0] = false
	_passi(1.0)
	assert_eq(fx.particelle.vive, 0, "richiuso, non nasce più niente")


func test_sotto_la_pioggia_le_gocce_battono_su_di_lei() -> void:
	fx._addosso(0.5, Vector3(2.0, 0.0, 2.0))
	fx.particelle._process(PASSO)
	assert_gt(fx.particelle.vive, 0)



func test_i_pezzetti_del_taglio_hanno_il_colore_del_cibo() -> void:
	Eventi.passo_ricetta.emit("prova", 0, {"azione": "cut", "testo": "Taglia le carote a rondelle.", "ricetta": "prova"})
	assert_eq(fx._tagliato.size(), 2)
	assert_true(fx._tagliato[0].r > fx._tagliato[0].g and fx._tagliato[0].g > fx._tagliato[0].b, "arancio, non verde")
	Eventi.passo_ricetta.emit("prova", 1, {"azione": "stir", "testo": "Mescola piano.", "ricetta": "prova"})
	assert_eq(fx._tagliato.size(), 0, "fuori dal taglio tornano le verdure a caso")
