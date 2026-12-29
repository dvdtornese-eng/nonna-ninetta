extends "res://prove/appoggio_suoni.gd"
## Copertura dei suoni, senza casse: ogni gesto, stagione e frase ha il suo suono; niente clic né salti nei cicli.

## i testi parlati delle ricette che sono nel gioco (dopo un cambio di testi si rifà con le voci)
const TESTI_RICETTE := "res://prove/dati/testi-ricette.json"


func test_ogni_gesto_annunciato_ha_un_suono() -> void:
	var chiesti := _chiesti()
	assert_gt(chiesti.size(), 30, "la ricerca dei nomi nel codice non trova più niente")
	var muti := chiesti.filter(func(n: StringName) -> bool: return Suoni.effetti.quante(n) == 0)
	assert_eq(muti, [], "chiesti dal codice ma senza file")


func test_ogni_momento_cade_dentro_la_sua_clip() -> void:
	var modello: Node = (load("res://modelli/nonna-ninetta.glb") as PackedScene).instantiate()
	var ap: AnimationPlayer = modello.find_child("AnimationPlayer", true, false)
	var momenti: Dictionary = _costante("res://nonna/oggetti.gd", "MOMENTI")
	for clip: StringName in momenti:
		assert_true(ap.has_animation(clip), "clip che non c'è: " + clip)
		if ap.has_animation(clip):
			for m: Array in momenti[clip]:
				assert_lte(float(m[0]), ap.get_animation(clip).length, "%s: «%s» dopo la fine" % [clip, m[1]])
	modello.free()


func test_timer_e_ricetta_finita_suonano() -> void:
	for segnale: Signal in [Eventi.timer_finito, Eventi.ricetta_finita]:
		Suoni.effetti._quando.clear()
		var prima: int = Suoni.effetti._turno
		segnale.emit("frisa")
		assert_ne(Suoni.effetti._turno, prima, segnale.get_name())


func test_in_casa_gesti_e_voce_hanno_le_riflessioni() -> void:
	var copie := func() -> int:
		return Suoni.get_children().filter(func(n: Node) -> bool: return n is AudioStreamPlayer3D).size()
	await wait_seconds(0.5)  # le copie di prima, se ce ne sono, finiscono
	var prima: int = copie.call()
	Suoni.dentro = true
	Eventi.gesto.emit(&"taglio", Vector3(0, Quote.INTERNI_Y, 0))
	# le copie nascono da timer di scena: si aspettano loro, non un tempo fisso (un fotogramma lungo le faceva mancare)
	var attese: int = prima + Suoni.RIFLESSI.size()
	await wait_until(func() -> bool: return int(copie.call()) == attese, 2.0)
	assert_eq(int(copie.call()), attese, "riflessioni del gesto")
	Suoni.canali.voce.on = true
	Eventi.discorso.emit("Ciao, beddhu meu!")
	await wait_seconds(0.3)
	assert_true(Suoni.voce._eco[0].playing, "riflessione della voce")


func test_ambiente_per_ogni_fase_stagione_tempo_e_luogo() -> void:
	var sentiti: Array[StringName] = []
	for fase: StringName in [&"alba", &"giorno", &"tramonto", &"notte"]:
		for stagione: StringName in [&"primavera", &"estate", &"autunno", &"inverno"]:
			for tempo: StringName in [&"sereno", &"nuvoloso", &"pioggia"]:
				for in_casa: bool in [false, true]:
					var l := AmbienteSonoro.livelli(fase, stagione, tempo, 0.5, in_casa)
					var dove := "%s %s %s casa=%s" % [fase, stagione, tempo, in_casa]
					assert_eq(l.size(), AmbienteSonoro.CICLI.size(), dove)
					assert_true(l.values().all(func(v: float) -> bool: return v >= 0.0 and v <= 1.0), dove)
					assert_eq(float(l[&"fuoco"]) > 0.0, in_casa, "fuoco: " + dove)
					assert_eq(float(l[&"pioggia"]) > 0.0, tempo == &"pioggia" and not in_casa, "pioggia: " + dove)
					assert_eq(float(l[&"tetto"]) > 0.0, tempo == &"pioggia" and in_casa, "pioggia sul tetto: " + dove)
					for n: StringName in l:
						if l[n] > 0.0 and not sentiti.has(n):
							sentiti.append(n)
	assert_eq(sentiti.size(), AmbienteSonoro.CICLI.size(), "un ciclo non si sente in nessuna condizione")


func test_ogni_brano_ha_il_file_e_in_auto_prima_o_poi_suona() -> void:
	var cartella := ProjectSettings.globalize_path("res://").path_join("../apps/nonna-ninetta/musica").simplify_path()
	var scelti: Array[String] = []
	for fase: StringName in [&"alba", &"giorno", &"tramonto", &"notte"]:
		for stagione: StringName in [&"primavera", &"estate", &"autunno", &"inverno"]:
			for k: String in Musica.adatti(fase, stagione) + Musica.adatti(fase, stagione, &"natale"):
				if not scelti.has(k):
					scelti.append(k)
	for k: String in Musica.BRANI:
		assert_true(FileAccess.file_exists(cartella.path_join(Musica.BRANI[k].file)), "manca " + Musica.BRANI[k].file)
		assert_true(scelti.has(k) or Musica.BRANI[k].get("a_mano", false), "mai scelto in automatico: " + k)


func test_saluti_passi_ripresi_e_feste_hanno_la_voce() -> void:
	var dialoghi: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://dati/dialoghi.json"))
	var seconde: Array = dialoghi.tempo.values() + dialoghi.stagioni.values()
	for fascia: String in dialoghi.saluti:
		for saluto: String in dialoghi.saluti[fascia]:
			for seconda: String in seconde:
				assert_false(VoceNonna.cerca(saluto + " " + seconda).is_empty(), saluto + " " + seconda)
	var ricette := _ricette(TESTI_RICETTE)
	ricette.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a.titolo).naturalnocasecmp_to(b.titolo) < 0)
	var passi := 0
	for r: Dictionary in ricette:
		passi = maxi(passi, (r.passi as Array).size())
	for n in passi:
		assert_false(VoceNonna.cerca("Rieccoci: eravamo al passo %d." % (n + 1)).is_empty(), "passo %d" % (n + 1))
	# il saluto di festa: la frase del calendario («Oggi è Natale», «Sono le feste di Natale»…) da sola, o con le ricette
	# come la compone nonna.gd, così non resta indietro
	var giorno := Time.get_unix_time_from_datetime_string("2027-01-01")
	var feste := 0
	for i in 365:
		var festa := Calendario.festa(Time.get_datetime_dict_from_unix_time(giorno + i * 86400), ricette)
		if festa.is_empty():
			continue
		feste += 1
		var titoli: Array = (festa.ricette as Array).map(func(r: Dictionary) -> String: return r.titolo)
		for frase: String in [Nonna.frase_festa(festa.oggi, []), Nonna.frase_festa(festa.oggi, titoli)]:
			assert_false(VoceNonna.cerca(frase).is_empty(), frase)
	assert_gt(feste, 10, "nessuna festa nell'anno di prova")


func test_ogni_testo_delle_ricette_ha_la_voce() -> void:
	var elenco := _ricette(TESTI_RICETTE)
	var intero := OS.get_environment("NN_RICETTE")
	if intero != "":
		elenco = _ricette(intero)
	assert_gt(elenco.size(), 0)
	var senza: Array[String] = []
	var quante := 0
	for r: Dictionary in elenco:
		var testi: Array = [r.get("frase_inizio"), r.get("frase_fine")]
		for p: Dictionary in r.get("passi", []):
			testi.append_array([p.get("testo"), p.get("nota")])
		if not r.get("frase_inizio"):
			testi.append("Questa è %s." % r.titolo)
		for t: Variant in testi:
			if t is String and VoceNonna.normalizza(t) != "" and VoceNonna.cerca(t, str(r.slug)).is_empty():
				quante += 1
				if not senza.has(str(r.slug)):
					senza.append(str(r.slug))
	assert_eq(quante, 0, "%d testi senza voce in %d ricette, p. es. %s" % [quante, senza.size(), senza.slice(0, 5)])


func test_ogni_ricetta_dei_semi_ha_il_suo_file_di_voce() -> void:
	var cartella := ProjectSettings.globalize_path("res://").path_join("../apps/nonna-ninetta/lib").simplify_path()
	var file := PackedStringArray()
	for f: String in DirAccess.get_files_at(cartella):
		if f.begins_with("semi") and f.ends_with(".php"):
			file.append(cartella.path_join(f))
	var slugs := _trovati("'slug'\\s*=>\\s*'([a-z0-9-]+)'\\s*,\\s*'titolo'\\s*=>", file)
	assert_gte(slugs.size(), 150, "i semi delle ricette non si leggono più")
	# le ricette fuori dal gioco (lib/ricette-nascoste.php) non hanno più la voce nel pacco
	var nascoste := _trovati("'([a-z0-9-]+)'", PackedStringArray([cartella.path_join("ricette-nascoste.php")]))
	assert_gt(nascoste.size(), 0, "l'elenco delle ricette nascoste non si legge più")
	slugs = slugs.filter(func(s: String) -> bool: return not nascoste.has(s))
	var senza := slugs.filter(func(s: String) -> bool:
		return not INDICE.VERSIONI.has(s) or not FileAccess.file_exists("res://voci/ricette/%s.mp3" % s))
	assert_eq(senza.size(), 0, "%d ricette su %d senza voce, p. es. %s" % [senza.size(), slugs.size(), senza.slice(0, 6)])


func test_le_versioni_delle_voci_sono_quelle_dei_file() -> void:
	# il gioco chiede voci/ricette/x.mp3?v=versione: se resta vecchia, i byte dell'indice non tornano
	for nome: String in INDICE.VERSIONI:
		var percorso := "res://audio/voci_fisse.mp3" if nome == "" else "res://voci/ricette/%s.mp3" % nome
		assert_eq(FileAccess.get_md5(percorso).left(8), INDICE.VERSIONI[nome], percorso)


# ---------- i file, campione per campione ----------


func test_effetti_senza_clic_e_con_picco_nei_limiti() -> void:
	var guai: Array[String] = []
	for f: String in DirAccess.get_files_at(EFFETTI):
		if not f.ends_with(".ogg") or _e_ciclo(f):
			continue
		var s := (load(EFFETTI + f) as AudioStreamOggVorbis).duplicate() as AudioStreamOggVorbis
		s.loop = false
		var x := _campioni(s, int(s.get_length() * AudioServer.get_mix_rate()))
		var picco := linear_to_db(_massimo(x, 0, x.size()))
		if picco > -1.0 or picco < -20.0:
			guai.append("%s: picco %.1f dB" % [f, picco])
		if _massimo(x, 0, BORDO) > CLIC or _massimo(x, x.size() - BORDO, x.size()) > CLIC:
			guai.append("%s: comincia o finisce di colpo" % f)
		if s.get_length() > 3.5:
			guai.append("%s: dura %.1f s" % [f, s.get_length()])
	assert_eq(guai, [] as Array[String])


func test_cicli_senza_salto_alla_giunta() -> void:
	var guai: Array[String] = []
	var visti := 0
	for f: String in DirAccess.get_files_at(EFFETTI):
		if not f.ends_with(".ogg") or not _e_ciclo(f):
			continue
		visti += 1
		var s := (load(EFFETTI + f) as AudioStreamOggVorbis).duplicate() as AudioStreamOggVorbis
		s.loop = true
		var giro := int(s.get_length() * AudioServer.get_mix_rate())
		var x := _campioni(s, giro + 500)
		var salti := PackedFloat32Array()
		for i in range(1, x.size()):
			salti.append(absf(x[i].x - x[i - 1].x))
		var attorno := 0.0
		for i in range(giro - 100, giro + 100):
			attorno = maxf(attorno, salti[i])
		salti.sort()
		var tipico := salti[int(salti.size() * 0.999)]
		if attorno > maxf(tipico * 1.5, 0.02):
			guai.append("%s: salto %.3f alla giunta (tipico %.3f)" % [f, attorno, tipico])
	assert_eq(visti, AmbienteSonoro.CICLI.size() + EffettiSonori.CONTINUI.size(), "manca un ciclo")
	assert_eq(guai, [] as Array[String])


func test_le_frasi_fisse_non_fanno_clic() -> void:
	var dati := (load("res://audio/voci_fisse.mp3") as AudioStreamMP3).data
	var guai: Array[String] = []
	for k: String in INDICE.FRASI:
		var v: Array = INDICE.FRASI[k]
		if v[0] != "":
			continue
		var s := AudioStreamMP3.new()
		s.data = dati.slice(v[1], v[1] + v[2])
		var x := _campioni(s, int(s.get_length() * AudioServer.get_mix_rate()))
		if _massimo(x, 0, BORDO) > CLIC or _massimo(x, x.size() - BORDO, x.size()) > CLIC:
			guai.append(k)
	assert_eq(guai, [] as Array[String], "frasi che cominciano o finiscono di colpo")


## Le prove (e il giocatore finto) fissano il seme del caso comune: suoni ed effetti, che dipendono dall'orologio
## vero e dal carico della macchina, devono pescare da un generatore loro, sennò spostano le scelte degli animali.
func test_audio_ed_effetti_non_pescano_dal_caso_del_gioco() -> void:
	var comune := RegEx.create_from_string(
		"(?<![.\\w])(randf|randi|randfn|randf_range|randi_range|randomize|seed)\\(|\\.(pick_random|shuffle)\\(")
	var colpevoli: Array[String] = []
	for cartella: String in ["res://audio", "res://effetti"]:
		for file in DirAccess.get_files_at(cartella):
			if file.ends_with(".gd"):
				for trovato in comune.search_all(FileAccess.get_file_as_string(cartella.path_join(file))):
					colpevoli.append("%s: %s" % [file, trovato.get_string()])
	assert_eq(colpevoli, [] as Array[String])
	# e per davvero: un suono pescato dal sacchetto e una particella non muovono il caso comune
	seed(5)
	var atteso := randf()
	seed(5)
	Suoni.effetti._sacco.erase(&"prova_del_caso")
	Suoni.effetti._variante(&"prova_del_caso", 4)
	Suoni.effetti._tono(&"passo_pietra")
	assert_eq(randf(), atteso, "i suoni hanno spostato il caso del gioco")


## Chi gioca non deve sentire niente di interno: né nelle frasi fisse né nelle risposte senza rete
func test_la_nonna_non_dice_niente_di_interno() -> void:
	var interno := RegEx.create_from_string("(?i)redazion|\\bfont[ei]\\b|da verificare|bozza")
	var dette: Array = [Risposte.NON_VERIFICATO, Risposte.AIUTO, Risposte.CHI_SONO, Nonna.frase_festa("Oggi è Natale", ["Pittule"])]
	var da_vedere: Array = [JSON.parse_string(FileAccess.get_file_as_string("res://dati/dialoghi.json"))]
	while not da_vedere.is_empty():
		var x: Variant = da_vedere.pop_back()
		if x is Dictionary:
			da_vedere.append_array((x as Dictionary).values())
		elif x is Array:
			da_vedere.append_array(x)
		else:
			dette.append(str(x))
	assert_gt(dette.size(), 60, "non si leggono più i dialoghi")
	assert_eq(dette.filter(func(t: String) -> bool: return interno.search(t) != null), [])


func test_nessun_file_audio_resta_inutilizzato() -> void:
	var usati := _chiesti()
	for s: StringName in EffettiSonori.SUOLI:
		usati.append(StringName("passo_" + s))
	for s: StringName in AmbienteSonoro.CICLI:
		usati.append(StringName("amb_" + s))
	usati.append_array(AmbienteSonoro.SPARSE.keys())
	var mai: Array[String] = []
	var numero := RegEx.create_from_string("(_\\d+)?\\.ogg$")
	for f: String in DirAccess.get_files_at(EFFETTI):
		if f.ends_with(".ogg"):
			var nome := numero.sub(f, "")
			if not usati.has(StringName(nome)) and not mai.has(nome):
				mai.append(nome)
	assert_eq(mai, [] as Array[String], "file che nessuno suona mai")


# ---------- che cosa suona davvero ----------


func test_ogni_terreno_fa_il_suo_passo() -> void:
	# [posizione, in casa, stagione, tempo]: il belvedere è il posto della ghiaia
	var casi := {
		&"cotto": [Vector3(0, Quote.INTERNI_Y, 0), true, &"estate", &"sereno"],
		&"bagnato": [Vector3(10, 0, 10), false, &"estate", &"pioggia"],
		&"pietra": [Vector3(2, 0, 2), false, &"estate", &"sereno"],
		&"ghiaia": [Vector3(5, 0, 31.5), false, &"estate", &"sereno"],
		&"foglie": [Vector3(10, 0, 10), false, &"autunno", &"sereno"],
		&"erba": [Vector3(-15, 0, 10), false, &"estate", &"sereno"],
		&"terra": [Vector3(10, 0, 10), false, &"estate", &"sereno"],
	}
	assert_eq(casi.size(), EffettiSonori.SUOLI.size())
	for s: StringName in casi:
		var c: Array = casi[s]
		Ambiente.stagione = c[2]
		Ambiente.tempo = c[3]
		assert_eq(EffettiSonori.suolo(c[0], c[1], c[2], c[3]), s)
		Suoni.effetti._quando.clear()
		var prima: int = Suoni.effetti._turno3
		Suoni.effetti.passo(c[0], c[1])
		assert_ne(Suoni.effetti._turno3, prima, "il passo su «%s» non suona" % s)


# Il ponte col browser non si può eseguire qui: si guarda il sorgente per l'errore che ha zittito la musica sul web.
# `.call(&"get", …)` arriva al metodo JavaScript solo se chi lo riceve è tipizzato JavaScriptObject; su un valore
# senza tipo (a[0].qualcosa) il browser cerca un metodo «call», non lo trova, e la richiamata si interrompe.
func test_le_chiamate_javascript_per_nome_hanno_un_ricevente_tipizzato() -> void:
	var guai := _trovati("(\\w+\\[\\d+\\](?:\\.\\w+)*\\.call\\(&\"\\w+\")", PackedStringArray(["res://audio/musica_web.gd"]))
	assert_eq(guai, [] as Array[String], "nel browser falliscono: mettere il valore in una var: JavaScriptObject")


# ---------- la voce ----------


func test_ogni_frase_fissa_del_codice_ha_la_voce() -> void:
	var frasi := _frasi_del_codice()
	assert_gt(frasi.size(), 8, "la ricerca delle frasi nel codice non trova più niente")
	var senza := frasi.filter(func(f: String) -> bool: return VoceNonna.cerca(f).is_empty())
	assert_eq(senza, [], "%d frasi senza voce registrata (vanno in voci/testi.py e rigenerate)" % senza.size())
