extends "res://prove/appoggio_suoni.gd"
## Difetti aperti dell'audio (collaudo del 22/12). Chi corregge sposta la funzione in ../test_copertura_suoni.gd.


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
