extends GutTest
## Nel fumetto stretto, se lo spazio cambia mentre si aspetta il boccone dopo e le
## pagine diventano meno, `_boccone` chiede una pagina che non c'è più (errore «Out of bounds» in ui/fumetto.gd).
## Trovato dal giocatore finto a 390x844 toccando i filtri del ricettario.

const FRASE := "Ecco la cucina, figlio mio: qui si impasta piano, con la pazienza che ci vuole. Siediti e guarda. " \
	+ "Poi il fuoco si accende con i tralci della vigna, e la pignata si mette accanto, mai sopra la fiamma."

var _movimento: String


func before_all() -> void:
	_movimento = str(Preferenze.scelte.movimento)
	Preferenze.scelte.movimento = "ridotto"


func after_all() -> void:
	Preferenze.scelte.movimento = _movimento
	Memoria.togli(Pannello.CHIAVE_STATO)


func test_meno_pagine_mentre_aspetta_il_boccone_dopo() -> void:
	var finestra := SubViewport.new()
	finestra.size = Vector2i(320, 568)
	add_child_autofree(finestra)
	var ui: Control = (load("res://ui/interfaccia.tscn") as PackedScene).instantiate()
	finestra.add_child(ui)
	await wait_process_frames(6)
	Eventi.battuta.emit(FRASE, 1, 1)
	await wait_process_frames(2)
	var f: Fumetto = ui.fumetto
	f._stretto = true
	f.ingombri.clear()
	f.limiti(Rect2(54, 58, 258, 150))  # poco posto, qualunque siano foglio e barra
	f._misura()
	var prima := f._pezzi.size()
	assert_gt(prima, 2, "serve una frase di almeno tre bocconi")
	f.avanti()
	assert_gt(f._sosta, 0.0, "aspetta il boccone dopo")
	finestra.size = Vector2i(1200, 800)
	f._limiti = Rect2(0, 0, 1200, 800)
	f.ingombri.clear()
	f._misura()
	assert_lt(f._pezzi.size(), prima, "con più spazio i bocconi diminuiscono")
	f._sosta = minf(f._sosta, 0.05)
	await wait_seconds(0.3)
	assert_lt(f._pezzo, f._pezzi.size(), "il boccone mostrato esiste")
