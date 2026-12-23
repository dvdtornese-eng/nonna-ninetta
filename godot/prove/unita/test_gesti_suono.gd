extends "res://prove/appoggio_suoni.gd"
## I suoni dei gesti: quelli che prima non si sentivano mai suonano quando succede il gesto, le varianti non si
## ripetono a macchina e la tabella dei livelli parla di file che esistono.

var e: EffettiSonori


func before_each() -> void:
	super()
	e = Suoni.effetti
	_ferma_friggere()
	e._letto = ["", -1]


func after_each() -> void:
	_ferma_friggere()
	super()


func _ferma_friggere() -> void:
	if Suoni.effetti._continui.has(&"friggere"):
		var c: Dictionary = Suoni.effetti._continui[&"friggere"]
		c.ora = 0.0
		c.meta = 0.0
		c.p.stop()


func test_la_legna_e_la_semina_suonano_al_momento_della_clip() -> void:
	for clip: StringName in [&"Legna", &"Semina"]:
		var momenti: Array = _costante("res://nonna/oggetti.gd", "MOMENTI")[clip]
		for m: Array in momenti:
			e._quando.clear()
			var prima: int = e._turno3
			Eventi.gesto.emit(m[1], Vector3.ZERO)
			assert_ne(e._turno3, prima, "%s: «%s» non suona" % [clip, m[1]])


func test_lo_sfrigolio_quando_qualcosa_cala_nell_olio() -> void:
	Suoni.continuo(&"friggere", 0.35)
	assert_has(e._quando, &"sfrigolio", "l'olio attacca a friggere")
	e._quando.clear()
	Suoni.continuo(&"friggere", 0.35)
	assert_does_not_have(e._quando, &"sfrigolio", "stessa intensità, nessun nuovo pezzo")
	Suoni.continuo(&"friggere", 0.5)
	assert_has(e._quando, &"sfrigolio", "un pezzo in più")
	await wait_seconds(0.4)
	e._quando.clear()
	# finito il gesto si torna al passo: il ciclo cala, non riparte lo sfrigolio
	Suoni.continuo(&"friggere", 0.0)
	Suoni.continuo(&"friggere", 0.35)
	assert_does_not_have(e._quando, &"sfrigolio")


func test_la_pagina_si_gira_passando_di_passo() -> void:
	Eventi.passo_ricetta.emit("frisa", 0, {})
	assert_does_not_have(e._quando, &"pagina", "il primo passo si apre col cambio di schermata")
	Eventi.passo_ricetta.emit("frisa", 1, {})
	assert_has(e._quando, &"pagina")
	e._quando.clear()
	Eventi.passo_ricetta.emit("frisa", 1, {})
	assert_does_not_have(e._quando, &"pagina", "lo stesso passo ridetto (la nonna che arriva)")
	Eventi.vista_cambiata.emit(&"ricetta", "frisa")
	Eventi.passo_ricetta.emit("frisa", 0, {})
	assert_does_not_have(e._quando, &"pagina", "uscendo dalla cucina si ricomincia")


func test_le_varianti_escono_tutte_e_mai_due_volte_di_fila() -> void:
	for nome: StringName in [&"passo_cotto", &"coltello", &"tocco", &"bicchiere"]:
		var quante := e.quante(nome)
		e._sacco.erase(nome)
		var uscite: Array[int] = []
		for i in quante * 20:
			uscite.append(e._variante(nome, quante))
		for giro in 20:
			var questo := uscite.slice(giro * quante, (giro + 1) * quante)
			questo.sort()
			assert_eq(Array(questo), range(quante), "%s, giro %d" % [nome, giro])
		for i in range(1, uscite.size()):
			assert_ne(uscite[i], uscite[i - 1], "%s ripetuto" % nome)


func test_ripetuto_fitto_esce_piu_piano_ma_i_passi_no() -> void:
	for caso: Array in [[&"coltello", EffettiSonori.FITTO_DB], [&"passo_cotto", 0.0]]:
		var nome: StringName = caso[0]
		e._quando[nome] = Time.get_ticks_msec() - EffettiSonori.RIBATTUTA_MS - 20
		assert_not_null(e._prendi(nome))
		assert_almost_eq(e._db, EffettiSonori.livello(nome) + float(caso[1]), 0.001, nome)


func test_i_passi_hanno_quattro_varianti_per_terreno() -> void:
	for s: StringName in EffettiSonori.SUOLI:
		assert_gte(e.quante(StringName("passo_" + s)), 4, s)


func test_ogni_voce_della_tabella_dei_livelli_ha_il_suo_file() -> void:
	for chiave: StringName in EffettiSonori.LIVELLO_DB:
		var file := "%s%s.ogg" % [EFFETTI, chiave]
		assert_true(e.quante(chiave) > 0 or ResourceLoader.exists(file), "livello per un suono che non c'è: " + chiave)
	assert_eq(EffettiSonori.livello(&"gatto", 3), EffettiSonori.LIVELLO_DB[&"gatto_3"], "le fusa hanno il loro")
	assert_eq(EffettiSonori.livello(&"gatto", 1), EffettiSonori.LIVELLO_DB[&"gatto"])


func test_il_ciclo_suona_col_livello_della_tabella() -> void:
	Suoni.continuo(&"mestolo", 1.0)
	await wait_seconds(0.4)
	var p: Node = e._continui[&"mestolo"].p
	assert_almost_eq(float(p.get("volume_db")), EffettiSonori.livello(&"mestolo"), 0.05)
	Suoni.continuo(&"mestolo", 0.0)
	await wait_seconds(0.5)
