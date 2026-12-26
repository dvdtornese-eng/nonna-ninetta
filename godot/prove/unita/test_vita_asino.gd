extends GutTest
## L'asino sta di casa al belvedere, accanto al sedile di pietra che guarda il mare e la barchetta (collaudo sul Mac:
## «si era perso per strada»). Non copre il sedile né il posto e le strade della nonna, e non va sul ciglio.

const PASSO := 1.0 / 30.0
const SEDILE := Vector2(3.0, 32.9)
const Strade := preload("res://nonna/luoghi.gd")
const Arredi := preload("res://mondo/terra/arredi.gd")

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
	seed(5)


## distanze minime (m) del corpo dal sedile, dal posto di lei al belvedere e dalle strade di lì
func _misura(a: Bestia, m: Dictionary) -> void:
	var e := Ingombro.estremi(a)
	var r := Ingombro.raggio(a)
	m.sedile = maxf(m.sedile, a.piano().distance_to(SEDILE))
	m.ciglio = maxf(m.ciglio, maxf(e[0].y, e[1].y))
	for i in 9:
		var p := e[0].lerp(e[1], i / 8.0)
		for q: Rect2 in Arredi.impronte():
			if q.position.distance_to(SEDILE) < 1.5:
				m.panca = minf(m.panca, p.distance_to(p.clamp(q.position, q.end)) - r)
	var posto := Vector2(5.0, 31.5)
	m.lei = minf(m.lei, Geometry2D.get_closest_point_to_segment(posto, e[0], e[1]).distance_to(posto) - r)
	var costa: Vector2 = Strade.SNODI_FUORI[&"costa"]
	for fine: Vector2 in [posto, Vector2(2.75, 28.0)]:
		var v := Geometry2D.get_closest_points_between_segments(costa, fine, e[0], e[1])
		m.strada = minf(m.strada, v[0].distance_to(v[1]) - r)


func test_resta_accanto_al_sedile() -> void:
	var a: Bestia = animali.bestie.filter(func(b: Bestia) -> bool: return b.specie == &"asino")[0]
	var m := {"sedile": 0.0, "ciglio": 0.0, "panca": INF, "lei": INF, "strada": INF}
	var partenza := a.piano()
	var passi := 0.0
	var fermo := 0.0
	for i in int(400.0 / PASSO):
		var t := i * PASSO
		if i == int(250.0 / PASSO):
			Ambiente.imposta_ora(0.93)
		if i == int(320.0 / PASSO):
			Ambiente.imposta_ora(0.45)
		# lei va e viene dal belvedere, e ogni tanto lo tocca chi gioca
		nonna.position = Vector3(5.0, 0.0, 31.5) if fmod(t, 90.0) < 45.0 else Vector3(-50, 0, 0)
		if i % int(40.0 / PASSO) == 100:
			a.reagisci()
		var prima := a.piano()
		animali.passo(PASSO)
		passi += a.piano().distance_to(prima)
		if i % 4 == 0:
			_misura(a, m)
	gut.p("asino: da %s, mai oltre %.2f m dal sedile; liberi %.2f m al sedile, %.2f al posto di lei, %.2f alle strade; %.1f m camminati" % [
		partenza, m.sedile, m.panca, m.lei, m.strada, passi])
	assert_lt(m.sedile, 2.3, "vive accanto al sedile")
	assert_gt(m.panca, 0.0, "non copre il sedile né ci entra")
	assert_gt(m.lei, 1.0, "lascia il posto alla nonna")
	assert_gt(m.strada, 0.6, "e la sua strada")
	assert_lt(m.ciglio, 33.6, "lontano dal ciglio")
	assert_gt(passi, 1.0, "fa i suoi passi, non è una statua")


## Girando la visuale al belvedere gli si arriva addosso, con lui fra chi guarda e la nonna: il suo muso riempiva mezzo
## schermo. Allora si rimette a brucare e la testa scende sotto la visuale
func test_col_muso_davanti_a_chi_guarda_si_rimette_a_brucare() -> void:
	var a := animali.bestie.filter(func(b: Bestia) -> bool: return b.specie == &"asino")[0] as Asino
	nonna.position = Vector3(5.0, 0.0, 31.5)
	var cam := Camera3D.new()
	add_child_autofree(cam)
	cam.current = true
	var testa := func() -> float: return a.corpo.posizione_osso(&"testa").y - a.position.y
	a.cambia(&"guarda", 100.0)
	cam.position = Vector3(7.8, 0.9, 30.7)  # la visuale di sempre
	_passa(a, 3.0)
	assert_gt(testa.call(), 1.1, "da lontano sta a testa alta")
	cam.position = Vector3(2.0, 1.0, 31.6)  # girando, addosso a lui
	_passa(a, 3.0)
	assert_lt(testa.call(), 0.8, "con la visuale addosso bruca")
	cam.position = Vector3(7.8, 0.9, 30.7)
	_passa(a, 3.0)
	assert_gt(testa.call(), 1.1, "e poi rialza la testa")


func _passa(a: Bestia, quanto: float) -> void:
	for i in int(quanto / PASSO):
		a.aggiorna(PASSO)
