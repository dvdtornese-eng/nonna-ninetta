extends GutTest
## Le attese della nonna («troppa roba in idle», 24/12): quanto sta senza far niente, che cosa fa intanto, il riposo che
## finisce, la camminata che non si ferma a metà passo e la bocca che si muove anche senza voce.

const Penetrazioni := preload("res://nonna/penetrazioni.gd")
const Pause := preload("res://nonna/pause.gd")
const DT := 1.0 / 30.0

var _tempo_di_prima: StringName
var casa: Node3D
var nonna: Nonna
var pen: Node


func before_each() -> void:
	seed(7)
	Gioco.in_cucina = false
	_tempo_di_prima = Ambiente.tempo
	Ambiente.imposta(Ambiente.stagione, &"sereno", Ambiente.festa)  # con la pioggia riposa al fuoco: test_nonna_pioggia
	nonna = (load("res://nonna/nonna.tscn") as PackedScene).instantiate()
	add_child(nonna)
	nonna.set_process(false)
	nonna.giro(false)
	nonna._pronta = true
	nonna.pause.semina(11)


func after_each() -> void:
	nonna.free()
	Ambiente.imposta(Ambiente.stagione, _tempo_di_prima, Ambiente.festa)


## la fa vivere «secondi»; rende la fila delle clip (senza ripetizioni), il più lungo Idle di seguito e quanta parte
## del tempo è stata una piccola cosa
func _vivi(secondi: float, sveglia: bool = true) -> Dictionary:
	var fila: Array[StringName] = []
	var idle := 0.0
	var idle_max := 0.0
	var pause := 0
	var passi := int(secondi / DT)
	for i in passi:
		if sveglia:
			nonna._fermo = 0.0
		nonna.passo_mondo(DT)
		var c := nonna.clip_corrente()
		if fila.is_empty() or fila[-1] != c:
			fila.append(c)
		idle = idle + DT if c == &"Idle" else 0.0
		idle_max = maxf(idle_max, idle)
		if String(c).begins_with("Pausa"):
			pause += 1
	return {"fila": fila, "idle_max": idle_max, "quota": float(pause) / passi}


func _diverse(fila: Array[StringName]) -> Array[StringName]:
	var out: Array[StringName] = []
	for c: StringName in fila:
		if String(c).begins_with("Pausa") and not out.has(c):
			out.append(c)
	return out


func test_aspettando_il_forno_non_sta_impalata() -> void:
	nonna.salta(&"forno", &"wait")
	var v := _vivi(120.0)
	gut.p("    forno in attesa, 2 min: piccole cose %d%% del tempo, Idle di seguito al più %.1f s, %s" % [roundi(v.quota * 100.0), v.idle_max, _diverse(v.fila)])
	assert_gt(float(v.quota), 0.4, "almeno il 40 % dell'attesa fa qualcosa (prima 0)")
	assert_lt(float(v.idle_max), 4.6, "mai più di 4 secondi e mezzo di solo respiro (prima tutta l'attesa)")
	assert_eq(_diverse(v.fila).size(), 4, "le quattro cose di chi sta ai fuochi")
	assert_true(_diverse(v.fila).has(&"PausaAnnusa"), "ai fuochi annusa")
	var sole := (v.fila as Array).filter(func(c: StringName) -> bool: return c != &"Idle")
	for i in range(1, sole.size()):
		assert_ne(sole[i], sole[i - 1], "mai due volte di fila la stessa")


func test_guardando_le_mani_solo_cose_piccole() -> void:
	nonna.salta(&"tavola", &"knead")
	nonna.guarda_mani(nonna.position + Vector3(0, 0.95, -0.45))
	var v := _vivi(90.0)
	var fatte := _diverse(v.fila)
	gut.p("    guardando le mani: %d%%, %s" % [roundi(v.quota * 100.0), fatte])
	assert_gt(fatte.size(), 1, "non resta immobile accanto a chi cucina")
	for c: StringName in fatte:
		assert_true(Pause.GUARDANDO.has(c), "%s distrae" % c)


func test_il_riposo_finisce_e_al_belvedere_non_gira_in_tondo() -> void:
	nonna.giro(true)
	nonna.salta(&"belvedere", &"wait")
	nonna._fermo = Nonna.RIPOSO_DOPO
	var riposo := 0.0
	var fila: Array[StringName] = []
	for i in int(200.0 / DT):
		nonna.passo_mondo(DT)
		if nonna.stato == &"Riposo":
			riposo += DT
			if not nonna.in_cammino and (fila.is_empty() or fila[-1] != nonna.clip_corrente()):
				fila.append(nonna.clip_corrente())
		elif riposo > 0.0:
			break
	gut.p("    riposo: %.0f s, %s" % [riposo, fila])
	assert_between(riposo, Nonna.RIPOSO_DURA - 1.0, Nonna.RIPOSO_DURA + 40.0, "riposa il suo minuto e poco più")
	assert_eq(nonna.stato, &"AttivitaQuotidiana", "poi torna alle sue cose")
	assert_true(nonna.giro_acceso(), "e riprende il giro")
	assert_gt(_diverse(fila).size(), 2, "fra un giro e l'altro del belvedere fa altro")


func test_toccata_o_mandata_via_durante_una_piccola_cosa_risponde() -> void:
	nonna.salta(&"forno", &"wait")
	while not String(nonna.clip_corrente()).begins_with("Pausa"):
		nonna.passo_mondo(DT)
	for i in 30:
		nonna.passo_mondo(DT)
	nonna.vai_a(&"tavola", &"knead")
	var t := 0.0
	while not nonna.in_cammino and t < 2.0:
		nonna.passo_mondo(DT)
		t += DT
	assert_lte(t, 0.35, "a mani vuote parte subito")


func test_col_movimento_ridotto_niente() -> void:
	var prima: String = Preferenze.scelte.movimento
	Preferenze.scelte.movimento = "ridotto"
	nonna.salta(&"forno", &"wait")
	assert_eq(_diverse(_vivi(30.0).fila).size(), 0, "ferma come chiesto")
	Preferenze.scelte.movimento = prima


func test_le_piccole_cose_tengono_i_piedi_e_le_mani_non_saltano() -> void:
	var sk: Skeleton3D = nonna.scheletro()
	nonna.salta(&"forno", &"wait")
	for i in 30:
		nonna.passo_mondo(DT)
	var piedi: Array[Vector3] = []
	var mani: Array[Vector3] = []
	var scivolo := 0.0
	var salto := 0.0
	for i in int(60.0 / DT):
		nonna.passo_mondo(DT)
		var ora: Array[Vector3] = []
		for o: String in ["LeftToeBase", "RightToeBase", "LeftHand", "RightHand"]:
			ora.append((sk.global_transform * sk.get_bone_global_pose(sk.find_bone("mixamorig_" + o))).origin)
		if piedi.is_empty():
			piedi = ora.slice(0, 2)
		for k in 2:
			scivolo = maxf(scivolo, ora[k].distance_to(piedi[k]))
		for k in mani.size():
			salto = maxf(salto, ora[k + 2].distance_to(mani[k]))
		mani = ora.slice(2)
	gut.p("    piedi %.1f cm, mano più svelta %.2f m/s" % [scivolo * 100.0, salto / DT])
	assert_lte(scivolo, 0.03, "i piedi non si muovono")
	assert_lte(salto, 0.06, "le mani non saltano")


## dove aspetta, le piccole cose non entrano nei mobili (il busto che si sporge, i gomiti in fuori)
func test_le_piccole_cose_non_entrano_nei_mobili() -> void:
	casa = (load("res://casa/casa.tscn") as PackedScene).instantiate()
	add_child(casa)
	pen = Penetrazioni.new()
	await wait_seconds(0.5)
	for luogo: StringName in [&"forno", &"tagliere", &"tavola", &"sala"]:
		nonna.salta(luogo, &"wait")
		for i in 15:
			nonna.passo_mondo(DT)
		var fissi: Array = pen._intorno(nonna, casa)
		for clip: StringName in Pause.TUTTE + [&"PausaAnnusa"]:
			var colpi := {}
			var n := 0
			var t := 0.0
			while t <= nonna._anim.durata(clip):
				nonna.forza_clip(clip, t)
				var parti: Dictionary = pen._segmenti(nonna)
				for parte: String in parti:
					for s: Array in parti[parte]:
						for o: Array in fissi:
							if (o[1] as AABB).intersects_segment(s[0], s[1]) and _buca(o[2], s[0], s[1]):
								colpi[parte + " dentro " + String(o[0])] = true
				n += 1
				t += 0.4
			assert_eq(colpi.size(), 0, "%s, %s: %s" % [luogo, clip, colpi.keys()])
		nonna.forza_clip(&"")
	pen.free()
	casa.free()


func _buca(t: PackedVector3Array, da: Vector3, a: Vector3) -> bool:
	for k in range(0, t.size(), 3):
		if Geometry3D.segment_intersects_triangle(da, a, t[k], t[k + 1], t[k + 2]) != null:
			return true
	return false


## negli ultimi centimetri la camminata andava al rallentatore e restava a metà passo, un piede per aria
func test_arrivando_non_si_ferma_a_meta_passo() -> void:
	for tratto: Array in [[&"pozzo", &"orto", &"pick"], [&"tavola", &"forno", &"oven"], [&"belvedere", &"uliveto", &"pick"]]:
		nonna.salta(tratto[0])
		for i in 15:
			nonna.passo_mondo(DT)
		nonna.vai_a(tratto[1], tratto[2])
		var lenta := 0.0
		for i in int(90.0 / DT):
			nonna.passo_mondo(DT)
			if nonna.in_cammino and nonna.clip_corrente() == &"Walking" and i > 150 and nonna.velocita() < 0.45:
				lenta += DT
			if not nonna.in_cammino and nonna.luogo == tratto[1] and nonna._cammino.voluto.is_empty() and i > 150:
				break
		gut.p("    %s → %s: camminata al rallentatore %.2f s" % [tratto[0], tratto[1], lenta])
		assert_lte(lenta, 0.12, "%s → %s" % [tratto[0], tratto[1]])


func test_senza_voce_la_bocca_segue_il_testo() -> void:
	nonna.salta(&"pozzo", &"water")
	nonna.di("Il caffè è sul fuoco, siediti un momento.")
	var aperta := 0.0
	var chiusure := 0
	var prima := 0.0
	for i in int(1.0 / DT):
		nonna.passo_mondo(DT)
		aperta = maxf(aperta, nonna.viso.bocca)
		if prima >= 0.3 and nonna.viso.bocca < 0.3:
			chiusure += 1
		prima = nonna.viso.bocca
	assert_gt(aperta, 0.4, "si apre")
	assert_between(chiusure, 2, 7, "a sillabe, non spalancata e ferma")
	for i in int(8.0 / DT):
		nonna.passo_mondo(DT)
	assert_lt(nonna.viso.bocca, 0.05, "finito il testo si chiude")


## la festa per la ricetta finita: se stava aspettando si fermava dopo mezzo secondo, appena cominciava a parlare
func test_la_festa_non_si_tronca_se_stava_aspettando() -> void:
	nonna.salta(&"forno", &"wait")
	_vivi(6.0)
	nonna.festeggia()
	assert_true(nonna._saluto.attivo(), "festeggia")
	var durata := 0.0
	while nonna._saluto.attivo() and durata < 20.0:
		nonna.passo_mondo(DT)
		durata += DT
	assert_gt(durata, 2.5, "batte le mani fino in fondo (prima 0,5 s)")
