extends GutTest
## Cielo, mare, terra ed effetti senza schermo: luce e cielo nei limiti a ogni ora, stagione e tempo, passaggi senza
## scatti, la pioggia che accende e spegne, i gesti che compaiono e poi si fermano, niente lavoro fuori vista né avanzi.
const PASSO := 1.0 / 30.0
const MINUTI := 1440  ## minuti in un giorno della masseria
const STAGIONI: Array[StringName] = [&"primavera", &"estate", &"autunno", &"inverno"]
const TEMPI: Array[StringName] = [&"sereno", &"nuvoloso", &"pioggia"]
const AIA := Vector3(6.0, 1.1, 1.0)  ## un punto all'aperto dove far succedere i gesti
const EFFETTI := "res://effetti/effetti.tscn"
var _prima: Dictionary

func before_all() -> void:
	_prima = {"ora": Ambiente.ora, "stagione": Ambiente.stagione, "tempo": Ambiente.tempo, "festa": Ambiente.festa,
		"fermo": Ambiente.fermo, "scelte": Preferenze.scelte.duplicate(), "nonna": Gioco.nonna}
	Ambiente.fermo = true
	Gioco.nonna = null

func after_all() -> void:
	Preferenze.scelte = _prima.scelte
	Gioco.nonna = _prima.nonna
	Ambiente.fermo = _prima.fermo
	Ambiente.imposta_ora(_prima.ora)
	Ambiente.imposta(_prima.stagione, _prima.tempo, _prima.festa)

func before_each() -> void:
	Preferenze.scelte = {"qualita": "piena", "movimento": "pieno"}
	Ambiente.imposta_ora(0.5)
	Ambiente.imposta(&"estate", &"sereno", &"")

func _scena(percorso: String, padre: Node = null) -> Node:
	var n := (load(percorso) as PackedScene).instantiate()
	if padre: padre.add_child(n)
	else: add_child_autofree(n)
	n.set_process(false)  # il tempo lo fa passare la prova
	if n is Effetti: n.particelle.set_process(false)
	return n

## Porta il cielo all'ora chiesta, per la strada del gioco
func _alle(cielo: CieloMasseria, ora: float) -> void:
	Ambiente.imposta_ora(ora)
	cielo._ora_vista = -1.0
	cielo._process(0.0)

## Tutto ciò che il cielo scrive: parametri dello shader, aria e luce
func _valori(cielo: CieloMasseria) -> Dictionary:
	var e: Environment = (cielo.get_node("Aria") as WorldEnvironment).environment
	var sole: DirectionalLight3D = cielo.get_node("Sole")
	var mat: ShaderMaterial = e.sky.sky_material
	var d := {"luce": sole.light_color, "energia": sole.light_energy if sole.visible else 0.0, "ombra": sole.shadow_opacity,
		"verso": -sole.basis.z}
	for n: String in ["zenit", "orizzonte", "orizzonte_sole", "antisole", "nube_luce", "nube_ombra", "sole_colore", "terra",
			"sole_vis", "notte", "copertura", "velatura", "squarcio", "pioggia"]:
		d[n] = mat.get_shader_parameter(n)
	for n: String in ["ambient_light_color", "ambient_light_energy", "ambient_light_sky_contribution", "tonemap_exposure",
			"fog_light_color", "fog_depth_begin", "fog_depth_end", "fog_sun_scatter", "adjustment_saturation", "glow_intensity"]:
		d[n] = e.get(n)
	return d

## [riempimento, luce totale dopo il diaframma]: quanta ne arriva a una superficie chiara, a spanne
func _chiarore(v: Dictionary) -> Vector2:
	var medio: float = ((v.zenit as Color).get_luminance() + (v.orizzonte as Color).get_luminance()) * 0.5
	var riempi: float = lerpf((v.ambient_light_color as Color).get_luminance(), medio, v.ambient_light_sky_contribution) * float(v.ambient_light_energy)
	return Vector2(riempi, (riempi + (v.luce as Color).get_luminance() * float(v.energia)) * float(v.tonemap_exposure))

func _finito(v: Variant) -> bool:
	if v is Color: return is_finite(v.r) and is_finite(v.g) and is_finite(v.b)
	return v.is_finite() if v is Vector3 else is_finite(v)

func _scarto(a: Variant, b: Variant) -> float:
	if a is Color: return maxf(absf(a.r - b.r), maxf(absf(a.g - b.g), absf(a.b - b.b)))
	return absf(a - b)

func test_cielo_e_luce_nei_limiti_e_senza_scatti_fra_un_minuto_e_l_altro() -> void:
	var cielo := _scena("res://mondo/cielo/cielo.tscn") as CieloMasseria
	var limiti := {"sole_vis": [0, 1], "notte": [0, 1], "copertura": [0, 1], "velatura": [0, 1], "squarcio": [0, 1], "energia": [0, 1.6],
		"ambient_light_energy": [0.5, 4.5], "tonemap_exposure": [0.95, 1.25], "ombra": [0.2, 0.9], "adjustment_saturation": [0.7, 1.2],
		"glow_intensity": [0.3, 0.8], "fog_sun_scatter": [0, 0.3], "ambient_light_sky_contribution": [0, 1]}
	# quanto può cambiare al più in un minuto di gioco (un terzo di secondo vero)
	var passi := {"ambient_light_energy": 0.12, "energia": 0.09, "sole_vis": 0.1, "fog_depth_begin": 0.5, "fog_depth_end": 5.0}
	var guai: Array[String] = []
	var scatti: Array[String] = []
	for s in STAGIONI:
		for t in TEMPI:
			Ambiente.imposta(s, t, &"")
			var prima := {}
			for i in MINUTI + 1:  # l'ultimo è di nuovo la mezzanotte: anche il giro del giorno non deve saltare
				_alle(cielo, float(i) / MINUTI)
				var v := _valori(cielo)
				var dove := "%s %s %s" % [s, t, Ambiente.ora_scritta()]
				for k: String in v:
					if not _finito(v[k]):
						guai.append("%s: %s non finito" % [dove, k])
					elif v[k] is Color and (minf(v[k].r, minf(v[k].g, v[k].b)) < 0.0 or maxf(v[k].r, maxf(v[k].g, v[k].b)) > 1.2):
						guai.append("%s: colore %s fuori misura %s" % [dove, k, v[k]])
					elif limiti.has(k) and (v[k] < limiti[k][0] - 0.0001 or v[k] > limiti[k][1] + 0.0001):
						guai.append("%s: %s = %.3f" % [dove, k, v[k]])
				var c := _chiarore(v)
				if c.x < 0.2 or c.y < 0.6 or (v.orizzonte as Color).get_luminance() < 0.1 or (v.zenit as Color).get_luminance() < 0.03:
					guai.append("%s: nero chiuso (riempimento %.2f, luce %.2f)" % [dove, c.x, c.y])
				if c.y > 2.6: guai.append("%s: bruciato (%.2f)" % [dove, c.y])
				if v.fog_depth_begin >= v.fog_depth_end: guai.append("%s: nebbia rovesciata" % dove)
				for k: String in prima:
					if k == "verso":  # sole e luna si danno il cambio solo a luce spenta
						var gradi := rad_to_deg((v.verso as Vector3).angle_to(prima.verso))
						if gradi > 1.0 and maxf(v.energia, prima.energia) > 0.02:
							scatti.append("%s: la luce salta di %.1f° da accesa" % [dove, gradi])
					elif _scarto(v[k], prima[k]) > passi.get(k, 0.05):
						scatti.append("%s: %s salta di %.3f" % [dove, k, _scarto(v[k], prima[k])])
				prima = v
			_alle(cielo, 0.0)
			var notte := _chiarore(_valori(cielo)).y
			_alle(cielo, 0.5)
			var giorno := _chiarore(_valori(cielo)).y
			if notte > giorno * 0.85:
				guai.append("%s %s: la notte fonda (%.2f) è chiara quasi come mezzogiorno (%.2f)" % [s, t, notte, giorno])
	assert_eq(guai.slice(0, 8), [], "valori fuori posto (%d)" % guai.size())
	assert_eq(scatti.slice(0, 8), [], "scatti (%d)" % scatti.size())

func test_il_mare_segue_il_cielo_col_maltempo_e_nascosto_non_scorre() -> void:
	var cielo := _scena("res://mondo/cielo/cielo.tscn") as CieloMasseria
	var fuori := Node3D.new()
	add_child_autofree(fuori)
	var mare := _scena("res://mondo/mare/mare.tscn", fuori) as Mare
	var mat := mare.material_override as ShaderMaterial
	var energie: Array[float] = []
	for t in TEMPI:
		Ambiente.imposta(&"estate", t, &"")
		_alle(cielo, 0.5)
		mare._process(PASSO)
		var v := _valori(cielo)
		energie.append(v.energia)
		assert_eq(v.pioggia, 1.0 if t == &"pioggia" else 0.0, "veli di pioggia nel cielo: %s" % t)
		for n: String in ["zenit", "orizzonte", "velatura"]:
			assert_eq(mat.get_shader_parameter(n), v[n], "%s del mare e del cielo col tempo %s" % [n, t])
		assert_true(_finito(mat.get_shader_parameter("luce_acqua")))
	assert_true(energie[0] > energie[1] and energie[1] > energie[2], "il sole cala col coperto: %s" % [energie])
	var a: Vector2 = mare._scorri
	fuori.visible = false
	mare._process(0.5)
	assert_eq(mare._scorri, a, "nascosto non lavora")
	fuori.visible = true
	mare._process(0.5)
	assert_ne(mare._scorri, a)
	var piena: int = mare.mesh.surface_get_array_len(0)
	Preferenze.scelte.qualita = "leggera"
	Preferenze.cambiate.emit()
	assert_lt(mare.mesh.surface_get_array_len(0), piena, "in leggera il mare ha meno punti")

func test_in_casa_il_cielo_si_ferma_e_fuori_riprende() -> void:
	var cielo := _scena("res://mondo/cielo/cielo.tscn") as CieloMasseria
	_alle(cielo, 0.5)
	var giorno := _valori(cielo)
	Eventi.dentro_fuori.emit(true)
	Ambiente.imposta_ora(0.0)
	cielo._process(1.0)
	var e: Environment = (cielo.get_node("Aria") as WorldEnvironment).environment
	assert_eq(_valori(cielo).zenit, giorno.zenit, "in casa il cielo non si ricalcola")
	assert_false((cielo.get_node("Sole") as Light3D).visible)
	assert_false(e.fog_enabled)
	assert_false((cielo.get_node("Feste") as Node3D).visible)
	Eventi.dentro_fuori.emit(false)
	cielo._process(0.0)
	assert_ne(_valori(cielo).zenit, giorno.zenit, "uscendo si aggiorna subito")
	assert_true(e.fog_enabled)

## I materiali della terra che hanno quel parametro
func _materiali(radice: Node, parametro: String) -> Array[ShaderMaterial]:
	var trovati: Array[ShaderMaterial] = []
	var ha := func(u: Dictionary) -> bool: return u.name == parametro
	for g: GeometryInstance3D in radice.find_children("*", "GeometryInstance3D", true, false):
		var tutti: Array = [g.material_override]
		var maglia: Mesh = g.mesh if g is MeshInstance3D else (g.multimesh.mesh if g is MultiMeshInstance3D else null)
		for i in maglia.get_surface_count() if maglia else 0:
			tutti.append(maglia.surface_get_material(i))
		for m: Variant in tutti:
			if m is ShaderMaterial and not trovati.has(m) and m.shader.get_shader_uniform_list().any(ha):
				trovati.append(m)
	return trovati

func _terra_per(terra: Node3D, secondi: float) -> float:
	for i in int(secondi / 0.25):
		terra._process(0.25)
	return terra._bagnato

func test_la_pioggia_bagna_la_terra_e_il_sereno_la_asciuga() -> void:
	var fuori := Node3D.new()
	add_child_autofree(fuori)
	var terra := _scena("res://mondo/terra/terra.tscn", fuori) as Node3D
	var mats := _materiali(terra, "bagnato")
	assert_gt(mats.size(), 5, "suolo, muri, intonaco, pozzo")
	var tutti := func(q: float) -> bool: return mats.all(func(m: ShaderMaterial) -> bool: return is_equal_approx(float(m.get_shader_parameter("bagnato")), q))
	assert_true(tutti.call(0.0), "col sereno è asciutto")
	Ambiente.imposta(&"estate", &"pioggia", &"")
	assert_between(_terra_per(terra, 1.0), 0.1, 0.5, "si bagna un po' alla volta")
	assert_eq(_terra_per(terra, 5.0), 1.0)
	assert_true(tutti.call(1.0), "bagnato dappertutto")
	Ambiente.imposta(&"estate", &"sereno", &"")
	assert_between(_terra_per(terra, 5.0), 0.5, 0.95, "asciuga piano")
	fuori.visible = false
	var fermo: float = terra._bagnato
	assert_eq(_terra_per(terra, 5.0), fermo, "nascosta non lavora")
	fuori.visible = true
	assert_eq(_terra_per(terra, 30.0), 0.0)
	assert_true(tutti.call(0.0), "asciutto dappertutto")

func test_finestre_col_buio_e_stagioni_senza_avanzi() -> void:
	var terra := _scena("res://mondo/terra/terra.tscn") as Node3D
	var finestre: MultiMeshInstance3D = terra.get_node("Finestre")
	var mats := _materiali(terra, "lampade")
	assert_gt(mats.size(), 1, "intonaco e vetri")
	for ora: float in [0.5, 0.95, 0.5]:
		Ambiente.imposta_ora(ora)
		terra._process(PASSO)
		assert_eq(finestre.visible, ora > 0.9, "finestre alle %s" % Ambiente.ora_scritta())
		for m in mats:
			assert_almost_eq(float(m.get_shader_parameter("lampade")), Ambiente.lampade_k, 0.01)
	# ogni stagione riscrive tutto: arrivandoci da due parti diverse il suolo è uguale
	var suolo: ShaderMaterial = _materiali(terra, "erba_secca")[0]
	var viste := {}
	for s: StringName in STAGIONI + [&"estate", &"primavera", &"inverno", &"autunno"]:
		Ambiente.imposta(s, &"sereno", &"")
		var v: Array = []
		for n: String in ["erba_secca", "erba_fresca", "foglie_cadute", "terra_umida", "fiori", "polvere"]:
			v.append(float(suolo.get_shader_parameter(n)))
			assert_between(v[-1], 0.0, 1.0, "%s d'%s" % [n, s])
		assert_eq(viste.get_or_add(s, v), v, "%s lascia avanzi" % s)

func _passi(fx: Effetti, secondi: float) -> void:
	for i in ceili(secondi / PASSO):
		fx._process(PASSO)
		fx.particelle._process(PASSO)

func test_la_pioggia_accende_le_gocce_e_il_sereno_le_spegne() -> void:
	var fx := _scena(EFFETTI) as Effetti
	var goccia := Famiglie.di(&"goccia")
	for t: StringName in [&"sereno", &"pioggia", &"sereno"]:
		Ambiente.imposta(&"estate", t, &"")
		var piove := t == &"pioggia"
		for m: MultiMeshInstance3D in [fx._pioggia, fx._schizzi, fx._gocce]:
			assert_eq(m.is_visible_in_tree(), piove, "gocce col tempo %s" % t)
		assert_eq(fx._polvere.visible, not piove, "polvere al sole solo senza pioggia")
		fx.particelle.svuota()
		Eventi.passo_nonna.emit(AIA, false)
		_passi(fx, PASSO)
		assert_gt(fx.particelle.vive, 0, "il passo alza qualcosa")
		assert_eq(fx.particelle._tipo.slice(0, fx.particelle.vive).has(goccia), piove, "schizzi sotto i piedi solo se piove")
		_passi(fx, 3.0)
		assert_eq(fx.particelle.vive, 0, "da sé non nasce più niente")

func test_ogni_gesto_compare_sul_posto_e_poi_si_ferma_senza_nodi_in_piu() -> void:
	var fx := _scena(EFFETTI) as Effetti
	var nodi := fx.find_children("*", "Node", true, false).size()
	for nome: StringName in [&"farina", &"taglio", &"legna", &"mescola", &"vapore", &"zappa", &"semina", &"soffia",
			&"passo_ghiaia", &"gallina", &"gallo", &"pulcino", &"asino", &"cane"]:
		fx.particelle.svuota()
		Eventi.gesto.emit(nome, AIA)
		_passi(fx, 0.3)
		assert_gt(fx.particelle.vive, 0, "%s non si vede" % nome)
		for p: Vector3 in fx.particelle._pos.slice(0, fx.particelle.vive):
			if not p.is_finite() or p.distance_to(AIA) > 3.0:
				fail_test("%s: un pezzo è finito in %s" % [nome, p])
				break
		_passi(fx, 4.0)
		assert_eq(fx.particelle.vive, 0, "%s non finisce" % nome)
		assert_false(fx._getti.any(func(g: Effetti.Getto) -> bool: return g.resta > 0.0), "%s lascia un getto acceso" % nome)
	assert_eq(fx.find_children("*", "Node", true, false).size(), nodi)

func test_in_casa_gli_effetti_di_fuori_non_lavorano() -> void:
	Ambiente.imposta(&"estate", &"pioggia", &"")
	var fx := _scena(EFFETTI) as Effetti
	Eventi.dentro_fuori.emit(true)
	Ambiente.imposta_ora(0.95)
	_passi(fx, 0.5)
	for m: MultiMeshInstance3D in [fx._pioggia, fx._schizzi, fx._gocce, fx._camini]:
		assert_false(m.is_visible_in_tree(), "in casa niente pioggia né camini")
	assert_false(fx._lanterne.luce.visible, "la lanterna di fuori non si aggiorna")
	Eventi.dentro_fuori.emit(false)
	_passi(fx, 0.1)
	assert_true(fx._pioggia.is_visible_in_tree())
	assert_true(fx._lanterne.luce.visible)

func _ascolti() -> Array:
	return [Eventi.gesto, Eventi.passo_nonna, Eventi.dentro_fuori, Eventi.ambiente_cambiato, Eventi.nonna_partita,
		Preferenze.cambiate].map(func(s: Signal) -> int: return s.get_connections().size())

func test_tolte_le_scene_non_restano_orfani_ne_ascoltatori() -> void:
	await get_tree().process_frame
	var orfani := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	var ascolti := _ascolti()
	var radice := Node3D.new()
	add_child(radice)
	for p: String in ["mondo/cielo/cielo", "mondo/mare/mare", "mondo/terra/terra", "effetti/effetti"]:
		_scena("res://%s.tscn" % p, radice)
	Eventi.gesto.emit(&"farina", AIA)
	Eventi.dentro_fuori.emit(true)
	Eventi.dentro_fuori.emit(false)
	radice.free()
	await get_tree().process_frame
	assert_eq(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), orfani, "nodi orfani")
	assert_eq(_ascolti(), ascolti, "qualcuno ascolta ancora")
