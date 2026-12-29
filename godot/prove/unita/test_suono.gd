extends GutTest
## Il reparto suono senza casse: ogni frase fissa ha la sua voce, ogni gesto il suo suono, gli indici corrispondono
## ai file, le preferenze del gioco di prima si leggono, la musica si abbassa quando parla la nonna.

const INDICE := preload("res://audio/indice_voce.gd")
const Oggetti := preload("res://nonna/oggetti.gd")


func _stringhe(x: Variant, dentro: Array) -> Array:
	if x is String:
		dentro.append(x)
	elif x is Dictionary:
		for v: Variant in x.values():
			_stringhe(v, dentro)
	elif x is Array:
		for v: Variant in x:
			_stringhe(v, dentro)
	return dentro


func test_ogni_frase_fissa_ha_la_sua_voce() -> void:
	var dialoghi: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://dati/dialoghi.json"))
	var frasi := _stringhe(dialoghi, [])
	assert_gt(frasi.size(), 60)
	for f: String in frasi:
		assert_false(VoceNonna.cerca(f).is_empty(), "senza voce: " + f)


func test_frasi_composte() -> void:
	# il saluto è fatto di più frasi registrate a parte (nonna.js)
	var t := "Buongiorno! Il caffè è sul fuoco, siediti un momento. Con questo caldo si cucina presto la mattina."
	assert_eq(VoceNonna.cerca(t).size(), 2)
	assert_eq(VoceNonna.cerca("Rieccoci: eravamo al passo 3.").size(), 1)
	assert_eq(VoceNonna.cerca("«Uh, il fuoco!  Vado a dare un'occhiata alla pignata.»").size(), 1, "virgolette e spazi non contano")


func test_un_testo_cambiato_non_usa_la_voce_vecchia() -> void:
	assert_true(VoceNonna.cerca("Il forno a legna vuole tanta pazienza.").is_empty())
	assert_true(VoceNonna.cerca("Il caffè è sul fuoco, ma questa frase non l'ha mai detta.").is_empty())
	assert_true(VoceNonna.cerca("").is_empty())


func test_chiave_uguale_a_quella_di_python() -> void:
	# md5("Ciao, beddhu meu!")[:12], come in voci/testi.py
	assert_eq(VoceNonna.chiave("  «Ciao,  beddhu meu!» "), "Ciao, beddhu meu!".md5_text().left(12))
	assert_true(INDICE.FRASI.has(VoceNonna.chiave("Ciao, beddhu meu!")))


func test_indice_coerente_con_i_file() -> void:
	var file := {"": (load("res://audio/voci_fisse.mp3") as AudioStreamMP3).data}
	var fine := {}
	for k: String in INDICE.FRASI:
		var v: Array = INDICE.FRASI[k]
		if not file.has(v[0]):
			file[v[0]] = FileAccess.get_file_as_bytes("res://voci/ricette/%s.mp3" % v[0])
		var d: PackedByteArray = file[v[0]]
		assert_true(v[1] >= 0 and v[2] > 0 and v[1] + v[2] <= d.size(), k + ": fuori dal file")
		# ogni pezzo comincia con l'intestazione di un fotogramma MP3
		assert_true(d[v[1]] == 0xFF and d[v[1] + 1] & 0xE0 == 0xE0, k + ": non comincia con un fotogramma")
		assert_gt(v[4], v[3])
		assert_almost_eq(String(v[5]).length() * 0.05, float(v[4]) - float(v[3]), 0.2, k + ": bocca e durata")
		fine[v[0]] = maxi(int(fine.get(v[0], 0)), v[1] + v[2])
	for nome: String in file:
		assert_eq(int(fine.get(nome, -1)), (file[nome] as PackedByteArray).size(), "file e indice: " + nome)
		assert_true(INDICE.VERSIONI.has(nome))
	assert_eq(INDICE.VERSIONI.size(), file.size(), "ogni file in indice")


func test_la_fetta_si_decodifica_e_dura_quanto_detto() -> void:
	var v: Array = VoceNonna.cerca("Ciao, beddhu meu!")[0]
	var s := AudioStreamMP3.new()
	s.data = (load("res://audio/voci_fisse.mp3") as AudioStreamMP3).data.slice(v[1], v[1] + v[2])
	assert_almost_eq(s.get_length(), float(v[4]) - float(v[3]), 0.08)


func test_pesi() -> void:
	var fisse := (load("res://audio/voci_fisse.mp3") as AudioStreamMP3).data.size()
	assert_lt(fisse, 3_000_000)
	var tutto := fisse
	for f in DirAccess.get_files_at("res://voci/ricette"):
		tutto += FileAccess.get_file_as_bytes("res://voci/ricette/" + f).size()
	assert_lt(tutto, 40_000_000)  # a 48 kbit/s; le ricette si scaricano una alla volta


func test_ogni_gesto_e_ogni_nome_ha_il_suo_suono() -> void:
	var e: EffettiSonori = Suoni.effetti
	for nome: StringName in EffettiSonori.GESTI + EffettiSonori.ANIMALI + EffettiSonori.INTERFACCIA + EffettiSonori.CASA:
		assert_gt(e.quante(nome), 0, "senza suono: " + nome)
	for suolo: StringName in EffettiSonori.SUOLI:
		assert_gte(e.quante(StringName("passo_" + suolo)), 3, "passi: " + suolo)
	for nome: StringName in EffettiSonori.CONTINUI:
		assert_gt(e.quante(nome), 0, "senza ciclo: " + nome)
	for nome: StringName in AmbienteSonoro.CICLI:
		assert_true(ResourceLoader.exists("res://audio/effetti/amb_%s.ogg" % nome), "ciclo: " + nome)
	for nome: StringName in AmbienteSonoro.SPARSE:
		for n in range(1, AmbienteSonoro.SPARSE[nome][0] + 1):
			assert_true(ResourceLoader.exists("res://audio/effetti/%s_%d.ogg" % [nome, n]), "voce sparsa: %s %d" % [nome, n])


func test_ogni_momento_delle_clip_ha_il_suo_suono() -> void:
	var e: EffettiSonori = Suoni.effetti
	for clip: StringName in Oggetti.MOMENTI:
		for m: Array in Oggetti.MOMENTI[clip]:
			var nome: StringName = m[1]
			if EffettiSonori.VERSATE.has(nome):
				assert_has(EffettiSonori.CONTINUI, EffettiSonori.VERSATE[nome][0], "%s: %s" % [clip, nome])
			else:
				assert_gt(e.quante(EffettiSonori.ALTRI_NOMI.get(nome, nome)), 0, "%s: %s senza suono" % [clip, nome])


func test_il_secchio_suona_per_tutta_la_versata() -> void:
	var quando := {}
	for m: Array in Oggetti.MOMENTI[&"Pozzo"]:
		quando[m[1]] = m[0]
	var durata: float = quando[&"versa_fine"] - quando[&"versa_acqua"]
	assert_gt(EffettiSonori.VERSATE[&"versa_acqua"][2], durata, "non si chiude da solo prima della fine")
	var prima: Dictionary = Suoni.canali.duplicate(true)
	Suoni.canali.effetti = {"on": true, "vol": 0.6}
	Suoni.sbloccato = true
	Eventi.gesto.emit(&"versa_acqua", Vector3.ZERO)
	await wait_seconds(durata - 0.1)
	assert_gt(Suoni.effetti.quanto_continuo(&"secchiata"), 0.8, "a fine versata si sente ancora")
	Eventi.gesto.emit(&"versa_fine", Vector3.ZERO)
	await wait_seconds(0.6)
	assert_eq(Suoni.effetti.quanto_continuo(&"secchiata"), 0.0)
	Suoni.canali = prima


func test_la_porta_quando_entra_ed_esce() -> void:
	var e: EffettiSonori = Suoni.effetti
	var prima: Dictionary = Suoni.canali.duplicate(true)
	var era_dentro: bool = Suoni.dentro
	Suoni.canali.effetti = {"on": true, "vol": 0.6}
	Suoni.sbloccato = true
	for dentro: bool in [true, false]:
		e._quando.erase(&"porta")
		Eventi.dentro_fuori.emit(dentro)
		assert_has(e._quando, &"porta", "entra" if dentro else "esce")
	Eventi.dentro_fuori.emit(era_dentro)
	Suoni.canali = prima


func test_suolo_dei_passi() -> void:
	assert_eq(EffettiSonori.suolo(Vector3(0, -200, 0), true, &"estate", &"pioggia"), &"cotto")
	assert_eq(EffettiSonori.suolo(Vector3(2, 0, 2), false, &"estate", &"sereno"), &"pietra")
	assert_eq(EffettiSonori.suolo(Vector3(0, 0, 30), false, &"estate", &"sereno"), &"ghiaia")
	assert_eq(EffettiSonori.suolo(Vector3(10, 0, 10), false, &"autunno", &"sereno"), &"foglie")
	assert_eq(EffettiSonori.suolo(Vector3(10, 0, 10), false, &"estate", &"pioggia"), &"bagnato")


func test_preferenze_nel_formato_del_gioco_di_prima() -> void:
	var p: Dictionary = Suoni.get_script().unisci({"voce": {"on": true, "fornitore": "browser"}, "musica": {"modo": "file"}, "altro": 1})
	assert_true(p.voce.on)
	assert_eq(p.voce.velocita, 0.95)
	assert_eq(p.musica.modo, "auto", "la canzone caricata nel gioco di prima torna su «auto»")
	assert_false(p.musica.on)
	assert_true(p.effetti.on)
	assert_eq(Suoni.get_script().unisci("rotto").ambiente.vol, 0.5)


func test_ducking() -> void:
	var prima: Dictionary = Suoni.canali.duplicate(true)
	Suoni.canali.musica = {"on": true, "vol": 0.6, "modo": "auto"}
	Suoni.canali.effetti = {"on": true, "vol": 0.6}
	Suoni.attenuazione = 0.0
	assert_almost_eq(Suoni.livello("musica"), 0.6, 0.001)
	Suoni.attenuazione = 1.0
	assert_almost_eq(Suoni.livello("musica"), 0.6 * Suoni.SOTTO_VOCE.musica, 0.001)
	assert_almost_eq(Suoni.livello("effetti"), 0.6, 0.001, "gli effetti non si abbassano")
	Suoni.canali.musica.on = false
	assert_eq(Suoni.livello("musica"), 0.0)
	Suoni.canali = prima
	Suoni.attenuazione = 0.0


func test_musica_per_ora_e_stagione() -> void:
	for fase: StringName in [&"alba", &"giorno", &"tramonto", &"notte"]:
		for stagione: StringName in [&"primavera", &"estate", &"autunno", &"inverno"]:
			var lista := Musica.adatti(fase, stagione)
			assert_gt(lista.size(), 1, "un brano solo a %s, %s" % [fase, stagione])
			for k in lista:
				assert_true(Musica.BRANI[k].fasi.has(fase), "%s fuori orario a %s" % [k, fase])
				assert_false(Musica.BRANI[k].get("a_mano", false), k + " si sceglie solo a mano")


func test_ambiente_per_ora_tempo_e_casa() -> void:
	var giorno := AmbienteSonoro.livelli(&"giorno", &"estate", &"sereno", 0.5, false)
	assert_gt(giorno.cicale, 0.8)
	assert_eq(giorno.grilli, 0.0)
	assert_eq(giorno.fuoco, 0.0)
	var notte := AmbienteSonoro.livelli(&"notte", &"estate", &"sereno", 0.5, false)
	assert_eq(notte.cicale, 0.0)
	assert_gt(notte.grilli, 0.8)
	var casa := AmbienteSonoro.livelli(&"giorno", &"inverno", &"pioggia", 0.5, true)
	assert_eq(casa.fuoco, 1.0)
	assert_lt(casa.mare, giorno.mare * 0.3)
	assert_eq(casa.pioggia, 0.0, "in casa la pioggia è quella ovattata del tetto")
	assert_eq(casa.tetto, 1.0)
	var fuori := AmbienteSonoro.livelli(&"giorno", &"inverno", &"pioggia", 0.5, false)
	assert_eq(fuori.pioggia, 1.0)
	assert_eq(fuori.tetto, 0.0)


func test_voci_del_cielo_secondo_ora_stagione_e_tempo() -> void:
	var canta := func(nome: StringName, fase: StringName, stagione: StringName, tempo: StringName = &"sereno") -> bool:
		var giorno_k := 0.0 if fase == &"notte" else 1.0
		return AmbienteSonoro.puo_cantare(nome, fase, stagione, tempo, giorno_k)
	assert_true(canta.call(&"rondine", &"giorno", &"primavera"))
	assert_true(canta.call(&"rondine", &"giorno", &"estate"))
	assert_false(canta.call(&"rondine", &"giorno", &"inverno"))
	assert_false(canta.call(&"rondine", &"notte", &"estate"))
	assert_true(canta.call(&"civetta", &"notte", &"inverno"))
	assert_false(canta.call(&"civetta", &"giorno", &"estate"))
	assert_true(canta.call(&"gallo", &"alba", &"autunno"))
	assert_false(canta.call(&"gallo", &"giorno", &"autunno"))
	assert_false(canta.call(&"uccello", &"notte", &"estate"))
	for nome: StringName in AmbienteSonoro.SPARSE:
		for fase: StringName in [&"alba", &"giorno", &"notte"]:
			assert_false(canta.call(nome, fase, &"estate", &"pioggia"), "con la pioggia tace %s" % nome)


func test_voce_parla_con_bocca_e_si_zittisce() -> void:
	var prima: Dictionary = Suoni.canali.duplicate(true)
	Suoni.canali.voce.on = true
	Suoni.sbloccato = true
	Eventi.discorso.emit("Ciao, beddhu meu!")
	await wait_seconds(0.5)
	assert_true(Suoni.sta_parlando())
	assert_gt(Suoni.bocca(), 0.0)
	assert_lte(Suoni.bocca(), 1.0)
	assert_gt(Suoni.attenuazione, 0.5, "la musica si è abbassata")
	Suoni.scheda(true)
	assert_eq(Suoni.bocca(), 0.0)
	Suoni.scheda(false)
	Suoni.zitta()
	assert_false(Suoni.sta_parlando())
	assert_eq(Suoni.bocca(), 0.0)
	Suoni.canali = prima


# Ciò che non è registrato (le risposte della chat) resta scritto: niente voce del telefono al posto di quella di lei.
func test_una_frase_non_registrata_resta_muta() -> void:
	var prima: Dictionary = Suoni.canali.duplicate(true)
	Suoni.canali.voce.on = true
	Suoni.sbloccato = true
	Suoni.parla("Questa risposta non è mai stata registrata da nessuno.")
	await wait_process_frames(2)
	assert_false(Suoni.sta_parlando())
	assert_eq(Suoni.bocca(), 0.0)
	Suoni.canali = prima


func test_voce_di_una_ricetta() -> void:
	var slug := ""
	var chiave := ""
	for k: String in INDICE.FRASI:
		if INDICE.FRASI[k][0] != "":
			slug = INDICE.FRASI[k][0]
			chiave = k
			break
	assert_ne(slug, "")
	var prima: Dictionary = Suoni.canali.duplicate(true)
	Suoni.canali.voce.on = true
	var dati: PackedByteArray = await Suoni.voce._byte(slug)
	assert_gt(dati.size(), INDICE.FRASI[chiave][1] + INDICE.FRASI[chiave][2] - 1)
	Suoni.canali = prima


func test_suono_continuo_entra_sfuma_e_si_ferma() -> void:
	var prima: Dictionary = Suoni.canali.duplicate(true)
	Suoni.canali.effetti = {"on": true, "vol": 0.6}
	Suoni.sbloccato = true
	Suoni.continuo(&"mestolo", 0.8)
	await wait_seconds(0.4)
	assert_almost_eq(Suoni.effetti.quanto_continuo(&"mestolo"), 0.8, 0.01)
	Suoni.continuo(&"mestolo", 0.0)
	await wait_seconds(0.6)
	assert_eq(Suoni.effetti.quanto_continuo(&"mestolo"), 0.0)
	Eventi.gesto.emit(&"versa_vino", Vector3.ZERO)
	await wait_seconds(0.3)
	assert_gt(Suoni.effetti.quanto_continuo(&"versa"), 0.5)
	Eventi.gesto.emit(&"versa_fine", Vector3.ZERO)
	await wait_seconds(0.6)
	assert_eq(Suoni.effetti.quanto_continuo(&"versa"), 0.0)
	Suoni.continuo(&"nome_che_non_esiste", 1.0)
	Suoni.canali = prima


func test_andare_via_chiude_cio_che_versa() -> void:
	Suoni.sbloccato = true
	Suoni.canali.effetti = {"on": true, "vol": 0.6}
	Suoni.effetti.gesto(&"versa_vino", Vector3.ZERO)
	await wait_seconds(0.3)
	assert_gt(Suoni.effetti.quanto_continuo(&"versa"), 0.0)
	Eventi.nonna_partita.emit(&"tavola")
	await wait_seconds(0.6)
	assert_eq(Suoni.effetti.quanto_continuo(&"versa"), 0.0)


func test_l_ambiente_e_acceso_per_chi_gioca_la_prima_volta() -> void:
	assert_true(Suoni.get_script().unisci({}).ambiente.on)
	assert_false(Suoni.get_script().unisci({"ambiente": {"on": false}}).ambiente.on, "la scelta di chi gioca resta")
	assert_false(Suoni.get_script().unisci({}).musica.on)


func test_il_passo_sulla_ghiaia_si_sente() -> void:
	Suoni.sbloccato = true
	Suoni.canali.effetti = {"on": true, "vol": 0.6}
	Ambiente.stagione = &"estate"
	Ambiente.tempo = &"sereno"
	await wait_seconds(0.2)  # oltre la ribattuta di un passo di prima
	var belvedere := Vector3(0.0, 0.0, 30.0)
	Suoni.effetti.passo(belvedere, false)
	var suonati := Suoni.effetti.get_children().filter(func(p: Node) -> bool:
		return p is AudioStreamPlayer3D and p.stream != null and p.position == belvedere and p.stream.resource_path.contains("passo_ghiaia"))
	assert_eq(suonati.size(), 1)


## Ogni frase che la cucina fa dire alla nonna ha la sua voce registrata
func test_le_frasi_della_cucina_hanno_la_voce() -> void:
	var frasi: Array = []
	frasi.append_array(CucinaMani.FRASI)  # la costante è di sola lettura
	for f: String in DirAccess.get_files_at("res://cucina/gesti"):
		if not f.ends_with(".gd"):
			continue
		var pezzi := FileAccess.get_file_as_string("res://cucina/gesti/" + f).split('frase_fine = "')
		for i in range(1, pezzi.size()):
			frasi.append(pezzi[i].get_slice('"', 0))
	assert_gt(frasi.size(), 6)
	for frase: String in frasi:
		assert_true(INDICE.FRASI.has(VoceNonna.chiave(frase)), frase)


## Finito un brano, in «auto» la masseria respira prima del successivo, che non è lo stesso di prima
func test_respiro_fra_un_brano_e_l_altro() -> void:
	var prima: Dictionary = Suoni.canali.musica.duplicate()
	var musica := Suoni.musica
	Suoni.canali.musica = {"on": true, "vol": 0.6, "modo": "auto"}
	musica.respiro_s = 0.3
	musica._suona("alba")
	musica._finito()
	assert_eq(musica.traccia(), {}, "nel silenzio non si dice «ora suona»")
	musica.corrente = "serenata"  # come se l'ora cambiata non lo volesse più
	musica.fase_nuova()
	assert_eq(musica.corrente, "serenata", "il cambio d'ora non accorcia il respiro")
	musica.corrente = "alba"
	await wait_seconds(0.6)
	assert_ne(musica.corrente, "alba")
	musica.respiro_s = Musica.RESPIRO_S
	Suoni.canali.musica = prima
	musica.corrente = ""
	musica._motore.ferma(0.1)


## «No, in silenzio» è silenzio davvero: niente cicale né passi
func test_no_in_silenzio_fa_silenzio() -> void:
	var prima: Dictionary = Suoni.canali.duplicate(true)
	var risposta: Variant = Memoria.leggi(InvitoVoce.CHIAVE)
	var invito := InvitoVoce.new()
	add_child(invito)
	invito.rispondi(false)
	for canale: String in ["musica", "ambiente", "effetti", "voce"]:
		assert_eq(Suoni.livello(canale), 0.0, canale)
	for canale: String in ["ambiente", "effetti"]:
		Suoni.imposta(canale, "on", prima[canale].on)
	if risposta == null:
		Memoria.togli(InvitoVoce.CHIAVE)
	else:
		Memoria.scrivi(InvitoVoce.CHIAVE, risposta)
	await wait_frames(2)

