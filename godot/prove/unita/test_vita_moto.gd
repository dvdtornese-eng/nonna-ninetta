extends GutTest
## Il moto degli animali, misurato senza schermo: zampe che non scivolano, corpi che non si attraversano, chi è
## toccato che resta fermo a farsi guardare, e le reazioni alla nonna.

const PASSO := 1.0 / 30.0
const SCIVOLO := 0.03  ## m: il massimo che un piede appoggiato può muoversi (ARCHITETTURA §4)

var animali: Node3D
var nonna: Nonna
var _ora_prima: float


func before_all() -> void:
	_ora_prima = Ambiente.ora
	Ambiente.fermo = true


func after_all() -> void:
	Ambiente.fermo = false
	Ambiente.imposta_ora(_ora_prima)


func before_each() -> void:
	Ambiente.imposta_ora(0.45)
	nonna = (load("res://nonna/nonna.tscn") as PackedScene).instantiate()
	add_child_autofree(nonna)
	nonna.set_process(false)
	nonna.position = Vector3(-50, 0, 0)
	animali = (load("res://animali/animali.tscn") as PackedScene).instantiate()
	add_child_autofree(animali)
	animali.set_process(false)
	seed(5)  # dopo: la scena all'avvio rimescola il caso


func _b(specie: StringName) -> Bestia:
	for b: Bestia in animali.bestie:
		if b.specie == specie:
			return b
	return null


func _passi(secondi: float) -> void:
	for i in int(secondi / PASSO):
		animali.passo(PASSO)


## Quanto si sposta al massimo un piede appoggiato da dov'è atterrato (m)
func _scivolo_quadrupede(b: Bestia, secondi: float, evento := Callable()) -> float:
	var q: Quadrupede = b.corpo
	var atterrato: Array[Vector3] = []
	atterrato.resize(q.gambe.size())
	atterrato.fill(Vector3.INF)
	var peggio := 0.0
	for k in int(secondi / PASSO):
		if evento.is_valid():
			evento.call(k * PASSO)
		b.aggiorna(PASSO)
		for i in q.gambe.size():
			# sdraiato, seduto, stiracchiandosi (allunga le zampe davanti) o con la zampa alzata il piede si muove apposta
			var apposta: float = q._adesso.sdraiato + q._adesso.seduto + q._adesso.gratta + q._adesso.inchino + (q._adesso.zampa + q._adesso.lecca if i == 0 else 0.0)
			if q.gambe[i].in_volo or apposta > 0.02:
				atterrato[i] = Vector3.INF
				continue
			var p := q.punta_zampa(i)
			if atterrato[i] == Vector3.INF:
				atterrato[i] = p
			peggio = maxf(peggio, Vector2(p.x - atterrato[i].x, p.z - atterrato[i].z).length())
	return peggio


## l'asino vive nel suo fazzoletto di prato accanto al sedile: per misurare il passo lungo serve un campo più largo
func _campo_largo() -> void:
	_b(&"asino").recinto = Recinto.new(Rect2(12.0, 25.6, 10.0, 5.8), 0.85)


func test_le_zampe_non_scivolano_camminando_girando_e_fermandosi() -> void:
	# più giorni e scelti (le bestie nascono secondo il giorno): così l'esito non cambia con la data
	var oggi: Variant = Ambiente.data.get("day", 1)
	for giorno: int in [3, 7, 12]:
		animali.free()
		nonna.free()
		Ambiente.data["day"] = giorno
		before_each()
		_zampe(giorno)
	Ambiente.data["day"] = oggi


func _zampe(giorno: int) -> void:
	_campo_largo()
	for tipo: Array in [[&"asino", Vector2(14.0, 28.5), Vector2(20.0, 28.0)], [&"cane", Vector2(7.0, -4.0), Vector2(12.0, -3.5)]]:
		var b := _b(tipo[0])
		b.metti(tipo[1].x, tipo[1].y, PI * 0.5)
		b.cambia(&"ferma", 100.0)
		for i in 60:
			b.aggiorna(PASSO)
		b.vai(tipo[2])
		assert_lt(_scivolo_quadrupede(b, 12.0), SCIVOLO, "%s il %d: dritto" % [tipo[0], giorno])
		b.cambia(&"ferma", 100.0)
		b.vai(tipo[1] + Vector2(0, 0.6))
		assert_lt(_scivolo_quadrupede(b, 12.0), SCIVOLO, "%s il %d: tornando indietro, con la curva stretta" % [tipo[0], giorno])
		b.cambia(&"ferma", 0.1)
		assert_lt(_scivolo_quadrupede(b, 90.0), SCIVOLO, "%s il %d: vita libera" % [tipo[0], giorno])


func test_il_gatto_non_scivola_sul_muretto() -> void:
	var g := _b(&"gatto")
	g.cambia(&"cammina", 30.0)
	assert_lt(_scivolo_quadrupede(g, 14.0), SCIVOLO)


func test_galline_e_gallo_non_scivolano() -> void:
	for specie: StringName in [&"gallina", &"gallo"]:
		var b := _b(specie) as Pennuto
		for v: float in [0.1, 0.35, 0.7, 1.1]:
			b.metti(4.0, 1.0, PI * 0.5)
			b.cambia(&"ferma", 100.0)
			for i in 30:
				b.aggiorna(PASSO)
			b.vel_voluta = v
			b.vai(Vector2(10.0, 1.3))
			var atterrato: Array[Vector3] = [Vector3.INF, Vector3.INF]
			var peggio := 0.0
			var passi := 0
			for k in 150:
				b.aggiorna(PASSO)
				for i in 2:
					if b.zampette.andatura.piedi[i].in_volo:
						passi += 1 if atterrato[i] != Vector3.INF else 0
						atterrato[i] = Vector3.INF
						continue
					var w := b.zampette.caviglia(i)
					if atterrato[i] == Vector3.INF:
						atterrato[i] = w
					peggio = maxf(peggio, Vector2(w.x - atterrato[i].x, w.z - atterrato[i].z).length())
			assert_lt(peggio, SCIVOLO, "%s a %.2f m/s" % [specie, v])
			assert_gt(passi, 5, "%s a %.2f m/s: le zampe si alzano davvero" % [specie, v])


func _nel_muro(b: Bestia) -> bool:
	var e := Ingombro.estremi(b)
	for k in 7:
		var p := e[0].lerp(e[1], k / 6.0)
		if Recinto.ostacolo(p.x, p.y):
			return true
	return false


## Il 30/12 il cane finiva la sua camminata col muso nel muro e ci restava
func test_il_cane_col_muso_nel_muro_si_volta() -> void:
	var c := _b(&"cane") as Cane
	nonna.position = Vector3(40.0, 0.2, 40.0)
	c.calmo = true
	var contro := false
	for i in 24:
		if not contro:
			c.metti(9.39, -0.17, i * PI / 12.0)
			contro = _nel_muro(c)
	assert_true(contro, "in quel posto c'è un verso contro il muro")
	c.corpo.pianta()
	c.cambia(&"ferma", 0.05)
	for k in int(3.0 / PASSO):
		c.aggiorna(PASSO)
	assert_false(_nel_muro(c), "si è voltato: muso e coda fuori dai muri")
	c.calmo = false


func test_nessuno_attraversa_gli_altri_la_nonna_o_i_muri() -> void:
	var tra := 0
	var lei := 0
	var muro := 0
	var campioni := 0
	var t := 0.0
	for i in int(300.0 / PASSO):
		t += PASSO
		if i == int(220.0 / PASSO):
			Ambiente.imposta_ora(0.93)
		var c := Vector2(7.0, -0.5) if fmod(t, 80.0) < 55.0 else Vector2(17.0, 28.5)
		nonna.position = Vector3(c.x + cos(t * 0.35) * 3.0, 0.2, c.y + sin(t * 0.35) * 2.5)
		animali.passo(PASSO)
		if i % 6:
			continue
		campioni += 1
		var qui := Vector2(nonna.position.x, nonna.position.z)
		for x in animali.bestie.size():
			var a: Bestia = animali.bestie[x]
			if a.recinto == null:
				continue
			var e := Ingombro.estremi(a)
			for k in 7:
				var p := e[0].lerp(e[1], k / 6.0)
				if Recinto.ostacolo(p.x, p.y):
					muro += 1
					break
			if Geometry2D.get_closest_point_to_segment(qui, e[0], e[1]).distance_to(qui) < Ingombro.raggio(a) + 0.17:
				lei += 1
			for y in range(x + 1, animali.bestie.size()):
				var o: Bestia = animali.bestie[y]
				if o.recinto and not Ingombro._covati(a, o) and not Ingombro._covati(o, a) and Ingombro.dentro(a, o).length() > 0.05:
					tra += 1
	gut.p("campioni %d: fra bestie %d, nella nonna %d, nei muri %d" % [campioni, tra, lei, muro])
	assert_lt(tra, 30, "compenetrazioni oltre 5 cm fra bestie (erano circa 2000)")
	assert_lt(lei, 10, "dentro la nonna")
	assert_lt(muro, 10, "testa o coda nei muri (erano centinaia)")


func test_chi_e_toccato_resta_fermo_e_fa_la_sua_scena() -> void:
	var cam := Camera3D.new()
	add_child_autofree(cam)
	cam.current = true
	_passi(2.0)
	for specie: StringName in [&"asino", &"cane", &"gatto", &"gallina", &"gallo", &"pulcino"]:
		var b := _b(specie)
		cam.position = b.global_position + Vector3(2.0, 1.2, 1.5)
		b.reagisci()
		var da := b.piano()
		var lontano := 0.0
		var posa: Array = []
		for i in int((Bestia.DURATA_TOCCO - 0.2) / PASSO):
			animali.passo(PASSO)
			lontano = maxf(lontano, b.piano().distance_to(da))
			if specie in [&"asino", &"cane", &"gatto"] and i % 10 == 0:
				var v: Dictionary = b.corpo.voglio
				posa.append([v.seduto, v.zampa, v.testa_inclina, v.testa, v.scrolla, v.occhi, v.inarca])
		assert_lt(lontano, 0.12, "%s: toccato resta dov'è" % specie)
		if not posa.is_empty():
			var diverse := {}
			for p: Array in posa:
				diverse[str(p)] = true
			assert_gt(diverse.size(), 3, "%s: fa più di una cosa" % specie)
		_passi(0.5)
		assert_eq(b.fermo_per, 0.0, "%s: poi torna alle sue cose" % specie)


func test_il_tocco_dice_chi_e_alla_camera() -> void:
	var cam := Camera3D.new()
	add_child_autofree(cam)
	cam.current = true
	var asino := _b(&"asino")
	cam.look_at_from_position(asino.global_position + Vector3(3, 1.5, 3), asino.global_position + Vector3.UP * 0.5)
	assert_true(animali.tocca(cam.unproject_position(asino.global_position + Vector3.UP * asino.altezza_corpo() * 0.7)))
	assert_eq(animali.toccato, asino)
	_passi(Bestia.DURATA_TOCCO + 0.3)
	assert_null(animali.toccato)


func test_il_cane_segue_la_nonna() -> void:
	var cane := _b(&"cane")
	cane.metti(5.0, -3.0, 0.0)
	cane.cambia(&"guardia", 100.0)
	_passi(1.0)
	for i in int(7.0 / PASSO):
		nonna.position = Vector3(6.0 + i * PASSO * 0.9, 0.2, -2.0)
		animali.passo(PASSO)
	assert_lt(cane.piano().distance_to(Vector2(nonna.position.x, nonna.position.z)), 2.6, "le va dietro")


func test_le_galline_accorrono_quando_si_ferma() -> void:
	nonna.position = Vector3(7.0, 0.2, 0.5)
	var vicine := func() -> int:
		var n := 0
		for b: Bestia in animali.bestie:
			if b.specie == &"gallina" and b.piano().distance_to(Vector2(7.0, 0.5)) < 1.6:
				n += 1
		return n
	_passi(9.0)
	assert_gte(int(vicine.call()), 2, "attorno a lei a becchettare")


func test_il_gatto_si_struscia() -> void:
	var g := _b(&"gatto") as Gatto
	g.cambia(&"sveglio", 100.0)
	nonna.position = Vector3(-5.0, 0.2, 5.4)
	var si := false
	for i in int(20.0 / PASSO):
		animali.passo(PASSO)
		si = si or g.stato == &"struscia"
	assert_true(si, "le va vicino e si struscia")
	assert_lt(absf(g.position.x + 5.0), 0.3, "sul muretto, all'altezza di lei")
	assert_between(g.position.y, 1.50, 1.53, "senza cadere")


func test_l_asino_le_va_incontro() -> void:
	var a := _b(&"asino")
	a.metti(1.8, 31.6, 1.6)
	var lei := Vector2(4.6, 31.3)
	nonna.position = Vector3(lei.x, -0.6, lei.y)
	var da := a.piano().distance_to(lei)
	_passi(12.0)
	assert_lt(a.piano().distance_to(lei), da - 0.3, "le fa un passo incontro")
	assert_gt(a.piano().distance_to(lei), 1.2, "senza venirle addosso")
