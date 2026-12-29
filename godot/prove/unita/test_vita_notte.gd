extends GutTest
## Di notte galline, gallo e pulcini stanno al riparo a dormire (i pulcini sotto la chioccia): non passeggiano,
## nemmeno se la nonna si ferma lì vicino a guardarli.

const PASSO := 1.0 / 30.0
const DUE_DI_NOTTE := 2.0 / 24.0

var animali: Node3D
var nonna: Nonna
var _ora_prima: float


func before_all() -> void:
	_ora_prima = Ambiente.ora
	Ambiente.fermo = true


func after_all() -> void:
	Ambiente.fermo = false
	Ambiente.imposta_ora(_ora_prima)


func _apri(ora: float) -> void:
	Ambiente.imposta_ora(ora)
	nonna = (load("res://nonna/nonna.tscn") as PackedScene).instantiate()
	add_child_autofree(nonna)
	nonna.position = Vector3(-50, 0, 0)
	animali = (load("res://animali/animali.tscn") as PackedScene).instantiate()
	add_child_autofree(animali)
	animali.set_process(false)


func _pennuti() -> Array:
	return animali.bestie.filter(func(b: Bestia) -> bool: return b is Pennuto)


func _passa(secondi: float) -> void:
	for i in int(secondi / PASSO):
		animali.passo(PASSO)


## Quota dei passi in cui qualcuno è sveglio o cammina, per «secondi» di vita
func _svegli(secondi: float) -> Dictionary:
	var n := int(secondi / PASSO)
	var in_piedi := 0
	var cammina := 0
	var strada := 0.0
	var prima := {}
	for b: Bestia in _pennuti():
		prima[b] = b.piano()
	for i in n:
		animali.passo(PASSO)
		for b: Bestia in _pennuti():
			in_piedi += int(b.stato != &"dorme")
			cammina += int(b.velocita > 0.03)
			strada += b.piano().distance_to(prima[b])
			prima[b] = b.piano()
	var tutti := float(n * _pennuti().size())
	return {"svegli": in_piedi / tutti, "in_cammino": cammina / tutti, "strada": strada / _pennuti().size()}


func _controlla(m: Dictionary, quando: String) -> void:
	gut.p("%s: svegli %.3f, in cammino %.3f, strada a testa %.2f m" % [quando, m.svegli, m.in_cammino, m.strada])
	assert_lt(float(m.svegli), 0.01, "%s: dormono tutti" % quando)
	assert_lt(float(m.in_cammino), 0.01, "%s: nessuno passeggia" % quando)
	assert_lt(float(m.strada), 0.15, "%s: non si spostano" % quando)


func _al_riparo() -> void:
	for b: Pennuto in _pennuti():
		var meta: Vector2 = b.riparo if b.chioccia == null else b.chioccia.piano()
		assert_lt(b.piano().distance_to(meta), 0.6, "%s al riparo (o sotto la chioccia)" % b.specie)


func test_chi_apre_di_notte_li_trova_a_dormire() -> void:
	_apri(DUE_DI_NOTTE)
	_passa(2.0)
	_controlla(_svegli(90.0), "aperto alle 2")
	_al_riparo()


## Più sere di fila: dove si trovano al calare del buio cambia ogni volta, e i due difetti che li tenevano in piedi
## (pulcini che si spingevano, pulcino inchiodato a uno spigolo) venivano fuori una volta sì e una no
func test_la_sera_vanno_al_riparo_e_ci_restano() -> void:
	for sera in 6:
		_apri(0.45)
		seed(100 + sera)
		_passa(40.0)
		Ambiente.imposta_ora(DUE_DI_NOTTE)
		_passa(60.0)  # il tempo di arrivarci, anche dal fondo dell'aia
		_controlla(_svegli(30.0), "sera %d" % sera)
		_al_riparo()
		animali.free()
		nonna.free()


## Il passo corto rasente uno spigolo finiva nella casella piena e la strada veniva buttata, per sempre
func test_il_pulcino_allo_spigolo_non_resta_inchiodato() -> void:
	_apri(0.45)
	var p: Pennuto = _pennuti().filter(func(b: Pennuto) -> bool: return b.chioccia != null)[0]
	p.metti(9.504093, -0.249427)
	var meta := Vector2(10.07959, -2.624741)
	p.vai(meta, 0.14)
	for i in int(30.0 / PASSO):
		p._muovi(PASSO)
	assert_lt(p.piano().distance_to(meta), 0.1, "arriva")


## I posti sotto la chioccia sono più vicini di quanto sono larghi i pulcini: dormendo non si spingono
func test_i_fratelli_ammucchiati_non_si_spingono() -> void:
	_apri(DUE_DI_NOTTE)
	var chiocciati := _pennuti().filter(func(b: Pennuto) -> bool: return b.chioccia != null)
	var prima := chiocciati.map(func(b: Pennuto) -> Vector2: return b.piano())
	for i in 90:
		Ingombro.separa(animali.bestie, PASSO)
	for i in chiocciati.size():
		assert_lt((chiocciati[i] as Pennuto).piano().distance_to(prima[i]), 0.01, "pulcino %d" % i)


## Visto in foto: il pulcino addormentato dentro la chioccia pareva una macchia gialla sulla gallina
func test_i_pulcini_dormono_accanto_alla_chioccia_non_dentro() -> void:
	_apri(DUE_DI_NOTTE)
	_passa(3.0)
	for b: Pennuto in _pennuti():
		if b.chioccia:
			assert_gt(b.piano().distance_to(b.chioccia.piano()), 0.145, "pulcino accanto, non dentro")


func test_la_nonna_ferma_li_vicino_non_li_sveglia() -> void:
	_apri(DUE_DI_NOTTE)
	_passa(2.0)
	var r: Vector2 = animali.RIPARO
	nonna.position = Vector3(r.x - 3.0, 0.1, r.y + 2.0)
	_controlla(_svegli(30.0), "la nonna ferma accanto")


## Il difetto visto al collaudo: la sera scende mentre lei è in casa (fuori gli animali sono fermi), e uscendo li si
## trovava in giro che andavano al riparo in piena notte
func test_uscendo_di_casa_a_notte_fonda_sono_gia_a_dormire() -> void:
	_apri(0.45)
	_passa(20.0)
	Eventi.dentro_fuori.emit(true)
	Ambiente.imposta_ora(DUE_DI_NOTTE)
	_passa(10.0)
	Eventi.dentro_fuori.emit(false)
	_controlla(_svegli(30.0), "uscendo di casa")
	_al_riparo()


func test_di_notte_la_nonna_non_li_richiama() -> void:
	_apri(0.45)
	_passa(20.0)
	Ambiente.imposta_ora(DUE_DI_NOTTE)
	# lei è ferma a tre metri dal riparo, e butta pure il becchime, mentre stanno ancora rientrando
	var r: Vector2 = animali.RIPARO
	nonna.position = Vector3(r.x - 3.0, 0.1, r.y + 2.0)
	var accorsi := 0
	for i in int(40.0 / PASSO):
		if i == int(3.0 / PASSO):
			Eventi.gesto.emit(&"semina", nonna.position)
		animali.passo(PASSO)
		for b: Bestia in _pennuti():
			accorsi += int(b.stato == &"accorre")
	assert_eq(accorsi, 0, "di notte non accorre nessuno")


## Quanto sta alto un osso sopra i piedi
func _alto(b: Pennuto, osso: String) -> float:
	var sk: Skeleton3D = b.find_children("*", "Skeleton3D", true, false)[0]
	return (sk.global_transform * sk.get_bone_global_pose(sk.find_bone(osso))).origin.y - b.global_position.y


## La testa, e il bacino di chi ha le zampe lunghe
func _misure(b: Pennuto) -> Vector2:
	var bacino: String = {&"gallina": "radice", &"gallo": "Hip", &"pulcino": "corpo"}[b.specie]
	return Vector2(_alto(b, "testa"), _alto(b, bacino))


## Accovacciati a testa alta (e il gallo ritto sulle zampe) parevano svegli: chi dorme è seduto per terra con la
## testa incassata fra le spalle
func test_chi_dorme_e_seduto_con_la_testa_incassata() -> void:
	_apri(DUE_DI_NOTTE)
	_passa(3.0)
	var giu := {}
	for b: Pennuto in _pennuti():
		giu[b] = _misure(b)
	Ambiente.imposta_ora(0.45)
	for b: Pennuto in _pennuti():
		b.cambia(&"ferma", 100.0)
		for i in int(3.0 / PASSO):
			b.anima(PASSO)
		var su := _misure(b)
		var testa: float = giu[b].x / su.x
		var bacino: float = giu[b].y / su.y
		gut.p("%s: testa al %d%%, bacino al %d%%" % [b.specie, roundi(testa * 100), roundi(bacino * 100)])
		assert_lt(testa, 0.68, "%s: testa incassata" % b.specie)
		if b.specie != &"pulcino":
			assert_lt(bacino, 0.55, "%s: seduto, non ritto sulle zampe" % b.specie)
