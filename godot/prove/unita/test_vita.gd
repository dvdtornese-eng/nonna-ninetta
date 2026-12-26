extends GutTest
## Animali ed effetti senza schermo: cinque minuti di vita a passo fisso, di giorno e di notte, con la nonna che gira
## per l'aia. Nessuno esce dal recinto o entra in un muro, i piedi piantati non scivolano, la riserva non cresce.

const PASSO := 1.0 / 30.0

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
	nonna.position = Vector3(-50, 0, 0)
	animali = (load("res://animali/animali.tscn") as PackedScene).instantiate()
	add_child_autofree(animali)
	animali.set_process(false)


func test_la_griglia_conosce_muri_e_pozzo() -> void:
	assert_true(Recinto.ostacolo(0.0, 0.0), "il pozzo")
	assert_true(Recinto.ostacolo(10.0, 24.5), "il muretto verso il mare")
	assert_true(Recinto.ostacolo(10.0, 60.0), "il mare")
	assert_false(Recinto.ostacolo(6.0, 1.0), "l'aia")
	assert_false(Recinto.ostacolo(2.1, 31.4), "il prato dell'asino, al belvedere")


func test_cinque_minuti_nel_recinto() -> void:
	var fuori: Array[String] = []
	var mossi := {}
	var partenze := {}
	for b: Bestia in animali.bestie:
		partenze[b] = b.piano()
	var t := 0.0
	for i in int(300.0 / PASSO):
		t += PASSO
		# metà tempo di giorno, metà di notte; la nonna fa il giro dell'aia e della costa
		if i == int(200.0 / PASSO):
			Ambiente.imposta_ora(0.93)
		if i == int(260.0 / PASSO):
			Ambiente.imposta_ora(0.26)
		var c := Vector2(7.0, -0.5) if fmod(t, 80.0) < 55.0 else Vector2(17.0, 28.5)
		nonna.position = Vector3(c.x + cos(t * 0.35) * 3.0, 0.2, c.y + sin(t * 0.35) * 2.5)
		if i % 450 == 0:
			(animali.bestie[(i / 450) % animali.bestie.size()] as Bestia).reagisci()
		animali.passo(PASSO)
		if i % 3 == 0:
			for b: Bestia in animali.bestie:
				if b.recinto == null:
					continue
				var p := b.piano()
				if not b.recinto.libero(p) or not b.recinto.zona.grow(0.01).has_point(p) or Recinto.ostacolo(p.x, p.y):
					fuori.append("%s in %s a %.1f s" % [b.specie, p, t])
				if p.distance_to(partenze[b]) > 1.0:
					mossi[b] = true
	assert_eq(fuori.slice(0, 5), [], "qualcuno è uscito (%d volte)" % fuori.size())
	assert_gt(mossi.size(), 6, "gli animali devono muoversi davvero")


func test_piedi_che_non_scivolano() -> void:
	# l'asino vive nel suo fazzoletto di prato accanto al sedile: per il passo lungo gli serve un campo più largo
	(_bestia(&"asino")).recinto = Recinto.new(Rect2(12.0, 25.6, 10.0, 5.8), 0.85)
	for tipo: Array in [[&"asino", Vector2(14.0, 28.5), Vector2(20.0, 28.0)], [&"cane", Vector2(7.0, -4.0), Vector2(12.0, -3.5)]]:
		var b: Bestia
		for x: Bestia in animali.bestie:
			if x.specie == tipo[0]:
				b = x
		b.metti(tipo[1].x, tipo[1].y, PI * 0.5)
		var q: Quadrupede = b.corpo
		q.pianta()
		b.cambia(&"ferma", 100.0)
		b.vai(tipo[2])
		var peggio := 0.0
		for i in 200:
			b.aggiorna(PASSO)
			if i < 30 or not b.in_cammino():
				continue
			for g: Dictionary in q.gambe:
				if g.in_volo:
					continue
				var ossa: Array = g.ossa
				if ossa.size() < 3 or g.tre and ossa.size() < 4:
					continue
				var piede := q.posizione_osso(StringName(q.scheletro.get_bone_name(ossa[-1])))
				var voluto: Vector3 = g.pianta + Vector3(0, (g.fine as Vector3).y, 0)
				peggio = maxf(peggio, Vector2(piede.x - voluto.x, piede.z - voluto.z).length())
		assert_lt(peggio, 0.03, "%s: il piede piantato si sposta di %.3f m" % [tipo[0], peggio])


func test_tocco_fa_reagire_e_annuncia() -> void:
	var visti: Array[StringName] = []
	var f := func(nome: StringName, _p: Vector3) -> void: visti.append(nome)
	Eventi.gesto.connect(f)
	for b: Bestia in animali.bestie:
		b.reagisci()
	Eventi.gesto.disconnect(f)
	for nome: StringName in [&"asino", &"cane", &"gatto", &"gallina", &"gallo", &"pulcino"]:
		assert_has(visti, nome)


func test_tocco_sullo_schermo() -> void:
	var cam := Camera3D.new()
	add_child_autofree(cam)
	cam.current = true
	var asino: Bestia = animali.bestie[0]
	cam.look_at_from_position(asino.global_position + Vector3(3, 1.5, 3), asino.global_position + Vector3.UP * 0.5)
	var p := cam.unproject_position(asino.global_position + Vector3.UP * asino.altezza_corpo() * 0.7)
	assert_true(animali.tocca(p), "toccando l'asino sullo schermo")
	assert_false(animali.tocca(Vector2(-500, -500)), "fuori da tutto")


func test_riserva_delle_particelle_ferma() -> void:
	var tempo := Ambiente.tempo
	Ambiente.tempo = &"sereno"  # sotto la pioggia cadono gocce di continuo, qui si contano solo i colpi
	var fx: Node3D = (load("res://effetti/effetti.tscn") as PackedScene).instantiate()
	add_child_autofree(fx)
	var massimo: int = fx.particelle.massimo
	for i in 60:
		for nome: StringName in [&"farina", &"taglio", &"secchio_giu", &"secchio_su", &"versa_acqua", &"legna", &"mescola", &"vapore", &"zappa", &"semina", &"soffia", &"passo_ghiaia", &"gallina"]:
			Eventi.gesto.emit(nome, Vector3(1.0, 1.0, 1.0))
		fx.particelle._process(PASSO)
		fx._process(PASSO)
	assert_eq(fx.particelle.massimo, massimo)
	assert_between(fx.particelle.vive, 1, massimo)
	for i in 300:
		fx._process(PASSO)
		fx.particelle._process(PASSO)
	assert_eq(fx.particelle.vive, 0, "finiti i gesti non resta niente di acceso")
	Ambiente.tempo = tempo


func _bestia(specie: StringName) -> Bestia:
	for b: Bestia in animali.bestie:
		if b.specie == specie:
			return b
	return null


func _passi(secondi: float) -> void:
	for i in int(secondi / PASSO):
		animali.passo(PASSO)


func test_il_gatto_si_stira_e_passeggia_sul_muretto() -> void:
	var g := _bestia(&"gatto") as Gatto
	g.reagisci()
	assert_eq(g.stato, &"stira", "al tocco si stiracchia")
	_passi(Bestia.DURATA_TOCCO + 0.2)  # finita l'esibizione torna alle sue cose
	var da := g.piano()
	g.cambia(&"cammina", 30.0)
	var lontano := 0.0
	for i in int(14.0 / PASSO):
		g.aggiorna(PASSO)
		lontano = maxf(lontano, g.piano().distance_to(da))
		assert_between(g.position.y, 1.50, 1.53, "resta in cima al muretto")
		if g.stato != &"cammina":
			break
	assert_gt(lontano, 1.8, "cammina davvero")
	assert_ne(g.stato, &"cammina", "arriva e si ferma")


func test_l_asino_che_bruca_arriva_a_terra() -> void:
	var a := _bestia(&"asino") as Asino
	a.cambia(&"bruca", 100.0)
	for i in 150:
		a.aggiorna(PASSO)
	var testa := a.corpo.posizione_osso(&"testa")
	assert_lt(testa.y - Quote.altezza(testa.x, testa.z), 0.55, "la testa (il muso sta mezzo metro più giù) è in basso")


func test_la_nonna_non_si_attraversa() -> void:
	var cane := _bestia(&"cane")
	cane.metti(7.0, -1.0, 0.0)
	cane.cambia(&"gratta", 100.0)
	nonna.position = Vector3(7.1, 0.2, -1.0)
	for i in 60:
		cane.aggiorna(PASSO)
	assert_gt(cane.piano().distance_to(Vector2(7.1, -1.0)), 0.55, "si scosta")


func test_le_lanterne_si_accendono_la_sera_con_una_sola_luce() -> void:
	var l := preload("res://effetti/lanterne.gd").new()
	add_child_autofree(l)
	l.aggiorna(0.0)
	assert_false(l.luce.visible, "di giorno spenta")
	Ambiente.imposta_ora(0.9)
	l.aggiorna(0.0)
	assert_true(l.luce.visible, "di notte accesa")
	assert_false(l.luce.shadow_enabled)
	assert_eq(l.get_children().filter(func(c: Node) -> bool: return c is OmniLight3D).size(), 1, "oltre al sole una sola luce nostra")


func test_la_luce_del_pozzo_sta_dal_lato_di_chi_guarda() -> void:
	var lanterne := preload("res://effetti/lanterne.gd")
	var lei: Vector3 = lanterne.AL_POZZO
	assert_lt(lanterne.posto(Vector3(-9.0, 2.9, -1.0)).x, lei.x - 0.5, "all'apertura, da ponente")
	assert_gt(lanterne.posto(Vector3(9.0, 3.0, 0.7)).x, lei.x + 0.5, "poi, da levante")
	var sopra: Vector3 = lanterne.posto(lei + Vector3(0.0, 8.0, 0.0))
	assert_almost_eq(Vector2(sopra.x, sopra.z), Vector2(lei.x, lei.z), Vector2(0.01, 0.01), "a piombo resta sopra di lei")
