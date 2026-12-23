extends GutTest
## Il paesaggio sonoro senza casse: chi si sente quando, le campane del paese, le onde che frangono, il tuono.
## Non giudica come suona: timbro e volumi vanno ascoltati.

var _prima: Dictionary


func before_each() -> void:
	_prima = {"canali": Suoni.canali.duplicate(true), "sbloccato": Suoni.sbloccato, "dentro": Suoni.dentro,
		"ora": Ambiente.ora, "fermo": Ambiente.fermo, "stagione": Ambiente.stagione, "tempo": Ambiente.tempo}
	Suoni.canali.ambiente = {"on": true, "vol": 0.5}
	Suoni.sbloccato = true
	Suoni.dentro = false
	Ambiente.fermo = true
	Ambiente.stagione = &"estate"
	Ambiente.tempo = &"sereno"
	Ambiente.imposta_ora(0.4)
	_silenzio()


## il server audio libera i suoni fermati un poco dopo: senza aspettare, uscendo risultano ancora in uso
func after_all() -> void:
	await wait_seconds(0.3)


func after_each() -> void:
	_silenzio()
	Suoni.canali = _prima.canali
	Suoni.sbloccato = _prima.sbloccato
	Suoni.dentro = _prima.dentro
	Ambiente.fermo = _prima.fermo
	Ambiente.stagione = _prima.stagione
	Ambiente.tempo = _prima.tempo
	Ambiente.imposta_ora(_prima.ora)


func _silenzio() -> void:
	var a := Suoni.ambiente
	a._tuoni.clear()
	a._rintocchi.clear()
	a._attesa_onda = 60.0
	for nome: StringName in AmbienteSonoro.SPARSE:
		a._attese[nome] = 600.0
	for p: Node in a._nel_mondo + a._in_cielo:
		p.stop()
		p.stream = null


## I file che stanno suonando adesso fra i suoni singoli (senza cartella né estensione)
func _suonano() -> Array:
	var a := Suoni.ambiente
	return (a._nel_mondo + a._in_cielo).filter(func(p: Node) -> bool: return p.playing and p.stream != null).map(
		func(p: Node) -> String: return p.stream.resource_path.get_file().get_basename())


func test_ogni_suono_nuovo_ha_i_suoi_file_leggeri() -> void:
	var nomi := {"campana": 1, "onda": 3, "tuono": 2, "tuono_casa": 1, "gregge": 2, "raganella": 3, "cane_lontano": 2}
	for nome: String in nomi:
		for n in range(1, nomi[nome] + 1):
			var percorso := "res://audio/effetti/%s_%d.ogg" % [nome, n]
			assert_true(ResourceLoader.exists(percorso), percorso)
			assert_lt(FileAccess.get_file_as_bytes(percorso).size(), 40_000, "poche decine di KB: " + percorso)
			var s := load(percorso) as AudioStreamOggVorbis
			assert_between(s.get_length(), 0.8, 3.5, percorso)


func test_gregge_raganelle_e_cane_hanno_la_loro_ora() -> void:
	var canta := func(nome: StringName, fase: StringName, stagione: StringName = &"estate", tempo: StringName = &"sereno") -> bool:
		return AmbienteSonoro.puo_cantare(nome, fase, stagione, tempo, 0.0 if fase == &"notte" else 1.0)
	assert_true(canta.call(&"gregge", &"giorno"))
	assert_false(canta.call(&"gregge", &"notte"))
	assert_true(canta.call(&"raganella", &"notte", &"primavera"))
	assert_true(canta.call(&"raganella", &"notte", &"estate"))
	assert_false(canta.call(&"raganella", &"notte", &"inverno"))
	assert_false(canta.call(&"raganella", &"notte", &"autunno"))
	assert_false(canta.call(&"raganella", &"giorno"))
	assert_true(canta.call(&"cane_lontano", &"tramonto"))
	assert_false(canta.call(&"cane_lontano", &"giorno"))
	for nome: StringName in [&"gregge", &"raganella", &"cane_lontano"]:
		for fase: StringName in [&"giorno", &"tramonto", &"notte"]:
			assert_false(canta.call(nome, fase, &"estate", &"pioggia"), "con la pioggia tace %s" % nome)


func test_le_voci_lontane_partono_dal_loro_posto() -> void:
	Suoni.ambiente._attese[&"gregge"] = 0.0
	await wait_seconds(0.5)
	var p: AudioStreamPlayer3D = Suoni.ambiente._nel_mondo.back()
	assert_string_starts_with(_suonano()[0], "gregge_")
	assert_eq(p.max_distance, 0.0, "si sente anche oltre i 70 m")
	_silenzio()
	Ambiente.imposta_ora(0.95)
	Suoni.ambiente._attese[&"raganella"] = 0.0
	await wait_seconds(0.5)
	assert_eq(_suonano().size(), 1)
	assert_string_starts_with(_suonano()[0], "raganella_")
	p = Suoni.ambiente._nel_mondo.back()
	assert_lt(p.position.length(), 4.0, "al pozzo")
	assert_eq(p.max_distance, 70.0)


func test_le_campane_scoccano_solo_quando_l_ora_ci_passa() -> void:
	assert_eq(AmbienteSonoro.campane(0.4998, 0.5002)[1], 6, "mezzogiorno")
	assert_eq(AmbienteSonoro.campane(0.2915, 0.2919)[1], 3, "mattina")
	assert_eq(AmbienteSonoro.campane(0.7398, 0.7402)[1], 3, "tramonto")
	assert_eq(AmbienteSonoro.campane(0.5002, 0.5006), [], "non due volte")
	assert_eq(AmbienteSonoro.campane(0.5, 0.5), [], "ora ferma")
	assert_eq(AmbienteSonoro.campane(0.42, 0.735), [], "salto d'orologio")
	assert_eq(AmbienteSonoro.campane(0.48, 0.516), [], "il tempo che corre col pulsante")
	assert_eq(AmbienteSonoro.campane(0.999, 0.001), [], "mezzanotte: niente")


func test_a_mezzogiorno_suonano_i_rintocchi() -> void:
	Ambiente.imposta_ora(0.4998)
	await wait_seconds(0.5)
	assert_eq(_suonano(), [], "prima di mezzogiorno")
	Ambiente.imposta_ora(0.5002)
	await wait_seconds(0.5)
	assert_has(_suonano(), "campana_1")
	assert_eq(Suoni.ambiente._rintocchi.size(), 5, "ne restano cinque")


func test_le_onde_frangono_fuori_e_non_in_casa() -> void:
	Suoni.ambiente._attesa_onda = 0.0
	await wait_seconds(0.5)
	assert_eq(_suonano().filter(func(n: String) -> bool: return n.begins_with("onda_")).size(), 1)
	assert_gt(Suoni.ambiente._attesa_onda, 1.0, "la prossima fra un po'")
	_silenzio()
	Suoni.dentro = true
	Suoni.ambiente._attesa_onda = 0.0
	await wait_seconds(0.5)
	assert_eq(_suonano(), [])


func test_il_tuono_arriva_dopo_il_lampo() -> void:
	Suoni.ambiente.tuono(0.5)
	await wait_seconds(0.2)
	assert_eq(_suonano(), [], "il suono è più lento della luce")
	await wait_seconds(0.6)
	assert_eq(_suonano(), ["tuono_1"], "vicino: lo schiocco")
	await wait_seconds(2.0)
	assert_has(_suonano(), "tuono_2", "poi la coda")
	_silenzio()
	Suoni.ambiente.tuono(1.6, 0.6)
	await wait_seconds(1.9)
	assert_eq(_suonano(), ["tuono_2"], "lontano: solo il brontolio")


func test_il_tuono_in_casa_e_ovattato_e_ad_ambiente_spento_tace() -> void:
	Suoni.dentro = true
	Suoni.ambiente.tuono(0.1)
	await wait_seconds(0.4)
	assert_eq(_suonano(), ["tuono_casa_1"])
	_silenzio()
	Suoni.canali.ambiente.on = false
	Suoni.ambiente.tuono(0.1)
	Suoni.ambiente.tuono(0.0, 0.0)
	await wait_seconds(0.4)
	assert_eq(_suonano(), [])
	assert_eq(Suoni.ambiente._tuoni.size(), 0, "non restano in attesa")
