extends GutTest
## I numeri della tavolozza del cielo che contano: in nessuna ora, stagione e tempo la calce brucia o la terra va al nero,
## il cielo non diventa un buco, la luce non fa scatti. Sono conti, senza schermo: le foto restano il giudice.

const STAGIONI: Array[StringName] = [&"primavera", &"estate", &"autunno", &"inverno"]
const TEMPI: Array[StringName] = [&"sereno", &"nuvoloso", &"pioggia"]
const CALCE := 0.85  ## quanta luce rimanda un muro a calce (albedo, lineare)
const TERRA := 0.2  ## la terra rossa in ombra
## Calce in pieno sole prima del tonemap: AgX la tiene sotto il bianco finché non si supera di molto questo valore
const TETTO_CALCE := 1.9
const FONDO_TERRA := 0.025  ## sotto, a schermo è nero (di notte si aggiunge ancora un po' di cielo)
const FONDO_CIELO := 0.11  ## luminanza (sRGB) minima di zenit e orizzonte

var _prima := {}


func before_all() -> void:
	_prima = {"stagione": Ambiente.stagione, "tempo": Ambiente.tempo, "festa": Ambiente.festa, "ora": Ambiente.ora, "fermo": Ambiente.fermo}
	Ambiente.fermo = true


func after_all() -> void:
	Ambiente.stagione = _prima.stagione
	Ambiente.tempo = _prima.tempo
	Ambiente.festa = _prima.festa
	Ambiente.fermo = _prima.fermo
	Ambiente.imposta_ora(_prima.ora)


## La tavolozza di un certo momento
func _in(stagione: StringName, tempo: StringName, ora: float) -> Dictionary:
	Ambiente.stagione = stagione
	Ambiente.tempo = tempo
	Ambiente.imposta_ora(ora)
	return TavolozzaCielo.calcola()


func _lineare(c: Color, energia: float) -> float:
	return c.srgb_to_linear().get_luminance() * energia


func test_calce_mai_bruciata_e_terra_mai_nera() -> void:
	var piu_chiaro := 0.0
	var piu_scuro := INF
	var dove_chiaro := ""
	var dove_scuro := ""
	for s in STAGIONI:
		for t in TEMPI:
			for i in 96:
				var d := _in(s, t, i / 96.0)
				var ambiente := _lineare(d.amb_colore, d.amb_energia)
				var calce := CALCE * (ambiente + _lineare(d.luce, d.luce_energia)) * float(d.esposizione)
				var ombra := TERRA * ambiente * float(d.esposizione)
				if calce > piu_chiaro:
					piu_chiaro = calce
					dove_chiaro = "%s %s ora %.3f" % [s, t, i / 96.0]
				if ombra < piu_scuro:
					piu_scuro = ombra
					dove_scuro = "%s %s ora %.3f" % [s, t, i / 96.0]
	gut.p("calce più chiara %.2f (%s), terra in ombra più scura %.3f (%s)" % [piu_chiaro, dove_chiaro, piu_scuro, dove_scuro])
	assert_lt(piu_chiaro, TETTO_CALCE, "calce bruciata: " + dove_chiaro)
	assert_gt(piu_scuro, FONDO_TERRA, "terra nera: " + dove_scuro)


func test_cielo_mai_nero_e_notte_piu_scura_del_giorno() -> void:
	for s in STAGIONI:
		for t in TEMPI:
			for i in 48:
				var d := _in(s, t, i / 48.0)
				var basso := minf((d.zenit as Color).get_luminance(), (d.orizzonte as Color).get_luminance())
				assert_gt(basso, FONDO_CIELO, "%s %s ora %.3f" % [s, t, i / 48.0])
			var notte := _in(s, t, 0.95)
			var giorno := _in(s, t, 0.5)
			assert_lt((notte.zenit as Color).get_luminance(), (giorno.zenit as Color).get_luminance() * 0.6, "%s %s: la notte si vede" % [s, t])
			assert_lt(_lineare(notte.luce, notte.luce_energia), _lineare(giorno.luce, giorno.luce_energia), "%s %s: la luna è meno del sole" % [s, t])


## Passi di mezzo secondo di gioco (un giorno dura 480 s): colori ed energie non saltano, e la direzione della luce
## cambia di colpo solo quando la luce è spenta (il passaggio fra sole e luna)
func test_nessuno_scatto_durante_il_giorno() -> void:
	for s: StringName in [&"inverno", &"estate"]:
		for t in TEMPI:
			var prima := _in(s, t, 0.0).duplicate()
			var peggio := {"colore": 0.0, "energia": 0.0, "esposizione": 0.0}
			for i in range(1, 961):
				var d := _in(s, t, fposmod(i / 960.0, 1.0))
				for nome: String in ["zenit", "orizzonte", "orizzonte_sole", "nube_luce", "amb_colore"]:
					var a: Color = prima[nome]
					var b: Color = d[nome]
					peggio.colore = maxf(peggio.colore, maxf(absf(a.r - b.r), maxf(absf(a.g - b.g), absf(a.b - b.b))))
				peggio.energia = maxf(peggio.energia, maxf(absf(prima.amb_energia - d.amb_energia), absf(prima.luce_energia - d.luce_energia)))
				peggio.esposizione = maxf(peggio.esposizione, absf(prima.esposizione - d.esposizione))
				if (prima.luce_dir as Vector3).angle_to(d.luce_dir) > 0.3:
					assert_lt(minf(prima.luce_energia, d.luce_energia), 0.08, "%s %s ora %.3f: la luce si sposta da accesa" % [s, t, i / 960.0])
				prima = d.duplicate()
			assert_lt(peggio.colore, 0.06, "%s %s: colore a scatti" % [s, t])
			assert_lt(peggio.energia, 0.14, "%s %s: energia a scatti" % [s, t])
			assert_lt(peggio.esposizione, 0.02, "%s %s: esposizione a scatti" % [s, t])


func test_stagioni_e_tempo_si_vedono() -> void:
	var inverno: float = _in(&"inverno", &"sereno", 0.5).sole_dir.y
	var estate: float = _in(&"estate", &"sereno", 0.5).sole_dir.y
	assert_lt(inverno, estate - 0.08, "d'inverno il sole passa più basso")
	var sereno := _in(&"inverno", &"sereno", 0.5).duplicate()
	var nuvolo := _in(&"inverno", &"nuvoloso", 0.5).duplicate()
	var piove := _in(&"inverno", &"pioggia", 0.5).duplicate()
	assert_gt(nuvolo.copertura, sereno.copertura + 0.2, "nuvoloso: molte più nuvole")
	assert_eq(sereno.coltre, 0.0)
	assert_eq(piove.coltre, 1.0, "con la pioggia il cielo è chiuso")
	assert_lt(piove.luce_energia, sereno.luce_energia * 0.65, "con la pioggia il sole è smorzato")
	assert_lt(piove.ombra_opacita, sereno.ombra_opacita - 0.3, "e le ombre sono leggere")
	assert_lt(piove.nebbia_fine, sereno.nebbia_fine * 0.7, "e il lontano si vela")


func test_nebbiolina_solo_la_mattina_d_inverno_e_d_autunno() -> void:
	_in(&"inverno", &"sereno", 0.27)
	assert_gt(TavolozzaCielo.foschia_mattina(), 0.5)
	_in(&"estate", &"sereno", 0.27)
	assert_eq(TavolozzaCielo.foschia_mattina(), 0.0)
	_in(&"inverno", &"pioggia", 0.27)
	assert_eq(TavolozzaCielo.foschia_mattina(), 0.0)
	_in(&"inverno", &"sereno", 0.73)
	assert_eq(TavolozzaCielo.foschia_mattina(), 0.0)
