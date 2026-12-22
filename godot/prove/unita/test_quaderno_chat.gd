extends GutTest
## La nonna senza IA sulle domande di chi cucina (dati veri di prove/dati/), il quaderno, la proposta e la chat.

const DATI := "res://prove/dati/ricettario.json"

var ricette: Array


func before_all() -> void:
	ricette = JSON.parse_string(FileAccess.get_file_as_string(DATI)).ricette


func _r(slug: String) -> Dictionary:
	return ricette.filter(func(r: Dictionary) -> bool: return r.slug == slug)[0]


## La risposta a una domanda; `aperta` è lo slug sullo schermo, `passo` quello che si sta cucinando
func _chiedi(domanda: String, aperta: String = "", passo: int = -1) -> Dictionary:
	return Risposte.rispondi(domanda, ricette, _r(aperta) if aperta != "" else {}, passo)


func _dice(domanda: String, attesi: Array, aperta: String = "", passo: int = -1) -> void:
	var testo := str(_chiedi(domanda, aperta, passo).testo)
	for a: String in attesi:
		assert_string_contains(testo.to_lower(), a.to_lower(), "«%s» → %s" % [domanda, testo])


func test_ingredienti_e_dosi() -> void:
	_dice("Quali ingredienti servono per la frisa?", ["frise 2", "pomodorini 300 g", "3 cucchiai", "facoltativo"])
	_dice("quanta farina ci vuole per i pasticciotti?", ["farina 300 g", "10 pezzi"])
	_dice("quanto zucchero nel pasticciotto?", ["100 g (frolla)", "100 g (crema)"])
	_dice("quanto olio ci vuole per friggere le pittule", ["2 l"])
	_dice("quanti pomodorini per 6 persone?", ["pomodorini 900 g", "6 persone"], "frisa")
	_dice("dosi per quattro persone", ["frise 4", "pomodorini 600 g"], "frisa")
	_dice("quanta farina per 6 persone", ["conta in pezzi", "500 g"], "pittule")
	_dice("che dose di uova per 20 pezzi", ["ogni 10 pezzi"], "pasticciotto")
	_dice("ci va l'aglio?", ["sì", "aglio 1 spicchio"], "ciceri-e-tria")
	_dice("ci va il burro?", ["non è fra gli ingredienti"], "frisa")
	_dice("per quante persone è?", ["per 2 persone"], "frisa")
	_dice("che olio si usa per friggere?", ["olio di semi per friggere 2 l"], "pittule")
	_dice("a che serve il bicarbonato?", ["non spiega", "a bagno"], "zuppa-ceci-salentina")
	assert_false(str(_chiedi("quanto sale ci metto?", "frisa").testo).contains(".."))


func test_tempi_forno_e_lavorazioni() -> void:
	_dice("quanto ci vuole per ciceri e tria", ["Ciceri e tria", "di cottura"])
	_dice("quanto devono stare in ammollo le fave?", ["dodici ore"], "fave-e-cicorie")
	_dice("quanto cuociono i ceci?", ["circa due ore"], "ciceri-e-tria")
	_dice("quanto deve lievitare?", ["raddoppia"], "pittule")
	_dice("quanto deve lievitare?", ["non parla di lievitazione"], "frisa")
	_dice("a che temperatura il forno?", ["220"], "pasticciotto")
	_dice("serve il forno?", ["il forno non c'è"], "frisa")
	_dice("che pentola mi serve?", ["pentola capiente"], "ciceri-e-tria")


func test_passi_mentre_si_cucina() -> void:
	_dice("che faccio adesso?", ["passo 2 di 5", "scolare"], "frisa", 1)
	_dice("e poi?", ["passo 3 di 5"], "frisa", 1)
	_dice("e dopo cosa faccio?", ["ultimo passo"], "frisa", 4)
	_dice("come si comincia?", ["passo 1 di 5"], "frisa")
	_dice("passo 4", ["passo 4 di 5"], "frisa")
	_dice("che ore sono?", ["non voglio inventare"], "frisa", 1)


func test_non_inventa_mai() -> void:
	_dice("come si fa il risotto allo zafferano di Milano", ["non c'è"])
	_dice("come si fa la lasagna?", ["non c'è"], "frisa")
	_dice("ricetta del tiramisù", ["non c'è"], "frisa")
	_dice("zuppa di pesce", ["Nel ricettario trovo"])
	assert_eq(_chiedi("si mangia calda o fredda?", "frisa").ricette, ["frisa"])
	_dice("si mangia calda o fredda?", ["non dice come va servita"], "frisa")
	_dice("contiene glutine?", ["non sono scritti", "farina"], "pittule")
	_dice("quante calorie ha?", ["non ci sono"], "frisa")
	_dice("che vino ci abbino?", ["non dice niente"], "frisa")
	_dice("posso congelarla?", ["non dice niente"], "frisa")
	_dice("posso usare il lievito secco al posto di quello fresco?", ["non dice niente"], "pittule")
	_dice("posso sostituire il burro?", ["strutto"], "pasticciotto")
	_dice("posso fare senza olive?", ["facoltativo"], "frisa")
	_dice("quando è nata la marmellata di fichi", ["non voglio inventare"])
	_dice("è di stagione il coniglio?", ["non lega"], "coniglio-alla-genovese")


func test_scheda_storia_fonti_consigli() -> void:
	_dice("qual è la storia del pasticciotto", ["Galatina"])
	_dice("come si mangiano le pittule?", ["servile calde"])
	_dice("mi insegni a impastare?", ["impasta a mano"], "pittule")
	_dice("un consiglio?", ["trenta secondi"], "frisa")
	_dice("quante fonti hai?", ["fonti", "in fondo alla scheda"], "frisa")
	_dice("come si chiama in dialetto?", ["frisedda"], "frisa")
	_dice("ci sono varianti?", ["Pettole di Santa Cecilia"], "pittule")
	_dice("parlami delle pittule", ["Pittule."])
	_dice("come si fa la frisa?", ["si fa in 5 passi", "Cuciniamola insieme"])
	_dice("la frisa si può mangiare cruda?", ["non ci sono avvertenze"])
	_dice("è difficile?", ["difficoltà facile", "5 passi"], "frisa")
	_dice("a che temperatura cuoce l'agnello con patate al forno", ["220"])


func test_cosa_cucino() -> void:
	var e := _chiedi("che dolce mi consigli?", "frisa")
	assert_eq(e.ricette, ["pasticciotto"], str(e.testo))
	e = _chiedi("ho dei ceci")
	assert_true((e.ricette as Array).has("ciceri-e-tria"), str(e.testo))
	e = _chiedi("cosa cucino di veloce?")
	assert_eq(e.ricette, ["frisa"], str(e.testo))
	e = _chiedi("cosa preparo per natale")
	assert_true((e.ricette as Array).has("pittule"), str(e.testo))
	_dice("ho dei ricci di mare", ["non trovo niente"])
	_dice("qualcosa di veloce con la carne", ["non ho niente così"])
	e = _chiedi("cosa mangio in estate?")
	for slug: String in e.ricette:
		assert_true((_r(slug).stagioni as Array).has("estate"), slug)


func test_chiacchiere_senza_fatti() -> void:
	assert_eq(str(_chiedi("Ciao nonna, come stai?").testo), Risposte.SALUTO)
	_dice("ciao, quanto ci vuole per la frisa?", ["Frisa salentina"])
	assert_eq(str(_chiedi("grazie mille").testo), Risposte.PREGO)
	assert_eq(str(_chiedi("sei una persona vera?").testo), Risposte.CHI_SONO)
	assert_eq(str(_chiedi("cosa sai fare?").testo), Risposte.AIUTO)
	assert_eq(str(_chiedi("???").testo), Risposte.NON_VERIFICATO)


## Ogni domanda comune su ogni ricetta ha una risposta non vuota e senza segni di campi mancanti
func test_tutte_le_ricette_reggono_le_domande_comuni() -> void:
	const DOMANDE := ["ingredienti", "quanto ci vuole", "serve il forno", "un consiglio", "storia", "fonti", "quante persone", "è difficile", "come si fa", "allergeni", "di dove è", "quando si fa", "che attrezzi servono", "quanto deve riposare", "quanto cuoce", "posso congelare"]
	for r: Dictionary in ricette:
		for d: String in DOMANDE:
			var testo := str(Risposte.rispondi(d, ricette, r, -1).testo)
			assert_true(testo.length() > 5 and not testo.contains("<null>") and not testo.contains(": ."), "%s / %s → %s" % [r.slug, d, testo])
