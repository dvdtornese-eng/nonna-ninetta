extends GutTest
## La nonna sotto la pioggia: fazzoletto in testa, lascia i lavori di fuori e va in casa, non ci torna col giro; se ce
## la mandano ci va coperta e poi rientra. Col sereno fa la vita di sempre.

const Luoghi := preload("res://nonna/luoghi.gd")
const Pioggia := preload("res://nonna/pioggia.gd")
const DT := 1.0 / 30.0

var nonna: Nonna
var _tempo_di_prima: StringName


func before_each() -> void:
	Gioco.in_cucina = false
	_tempo_di_prima = Ambiente.tempo


func after_each() -> void:
	if is_instance_valid(nonna):
		nonna.free()
	Ambiente.imposta(Ambiente.stagione, _tempo_di_prima, Ambiente.festa)


func _nasce(tempo: StringName) -> void:
	Ambiente.imposta(Ambiente.stagione, tempo, &"")
	nonna = (load("res://nonna/nonna.tscn") as PackedScene).instantiate()
	add_child(nonna)
	nonna.set_process(false)
	nonna._pronta = true
	nonna.passo_mondo(DT)


## va avanti finché «fatto» è vero, al massimo per «secondi»; rende i secondi passati
func _finche(fatto: Callable, secondi: float) -> float:
	var t := 0.0
	while t < secondi and not fatto.call():
		nonna.passo_mondo(DT)
		t += DT
	return t


func _fazzoletto() -> MeshInstance3D:
	return nonna._giro.pioggia.fazzoletto.maglia


func test_col_sereno_niente_fazzoletto_e_posti_di_fuori() -> void:
	_nasce(&"sereno")
	assert_null(_fazzoletto(), "col sereno non lo tira nemmeno fuori")
	var fuori := 0
	for i in 60:
		if Pioggia.scoperto(nonna._giro._prossimo_luogo()):
			fuori += 1
	assert_gt(fuori, 0, "col sereno il giro va anche fuori")


func test_sotto_la_pioggia_si_copre_e_va_dentro() -> void:
	_nasce(&"pioggia")
	assert_false(nonna.dentro)
	assert_true(_fazzoletto().visible, "fuori sotto l'acqua ha il fazzoletto")
	assert_eq(_fazzoletto().skin, nonna._scheletro.find_child("Mesh_0", true, false).skin, "segue la testa come la pelle")
	assert_eq(_fazzoletto().get_node(_fazzoletto().skeleton), nonna._scheletro)
	var t := _finche(func() -> bool: return nonna.dentro, 60.0)
	assert_lt(t, 45.0, "al coperto entro 45 s (è entrata dopo %.0f)" % t)
	assert_false(Pioggia.scoperto(nonna.luogo))
	nonna.passo_mondo(DT)
	assert_false(_fazzoletto().visible, "in casa se lo toglie")


func test_il_giro_non_fa_i_lavori_di_fuori() -> void:
	_nasce(&"pioggia")
	for partenza: StringName in [&"pozzo", &"focolare", &"sala"]:
		nonna.salta(partenza)
		for i in 60:
			var k: StringName = nonna._giro._prossimo_luogo()
			assert_false(Pioggia.scoperto(k), "da %s non sceglie %s" % [partenza, k])


func test_mandata_fuori_va_coperta_e_poi_rientra() -> void:
	_nasce(&"pioggia")
	nonna.salta(&"focolare")
	nonna.passo_mondo(DT)
	nonna.vai_a(&"orto")
	_finche(func() -> bool: return not nonna.dentro, 60.0)
	assert_false(nonna.dentro, "se la si manda, esce")
	nonna.passo_mondo(DT)
	assert_true(_fazzoletto().visible, "e si copre")
	assert_eq(nonna.luogo, &"orto")
	var t := _finche(func() -> bool: return nonna.dentro, 90.0)
	assert_lt(t, 80.0, "finito, rientra (dopo %.0f s)" % t)


func test_a_riposo_sta_al_fuoco_e_dice_parole_adatte() -> void:
	_nasce(&"pioggia")
	assert_eq(nonna._giro.pioggia.dove_riposa(), &"focolare")
	var frasi: Array = nonna._giro.pioggia.frasi(&"tocco", ["di sempre"])
	assert_false(frasi.has("di sempre"), "toccata sotto l'acqua parla della pioggia")
	Ambiente.imposta(Ambiente.stagione, &"sereno", &"")
	assert_eq(nonna._giro.pioggia.dove_riposa(), &"belvedere")
	assert_eq(nonna._giro.pioggia.frasi(&"tocco", ["di sempre"]), ["di sempre"])


## i capelli e la crocchia stanno sotto la stoffa, dove la stoffa c'è
func test_il_fazzoletto_copre_i_capelli() -> void:
	_nasce(&"pioggia")
	var f := _fazzoletto()
	var dati := f.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = dati[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = dati[Mesh.ARRAY_INDEX]
	var centro: Vector3 = nonna._giro.pioggia.fazzoletto.CENTRO
	var asse: Vector3 = nonna._giro.pioggia.fazzoletto.VISO
	var corpo: MeshInstance3D = nonna._scheletro.find_child("Mesh_0", true, false)
	var testa: PackedVector3Array = corpo.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var provati := 0
	var fuori := 0
	for i in range(0, testa.size(), 5):
		var d := testa[i] - centro
		# dietro e in cima, lontano dal bordo: sotto le orecchie e sul viso la stoffa non c'è
		if testa[i].y < 1.56 or d.length() > 0.19 or d.normalized().angle_to(asse) < deg_to_rad(95.0):
			continue
		provati += 1
		var dir := d.normalized()
		var lontano := 0.0
		for k in range(0, idx.size(), 3):
			var p: Variant = Geometry3D.ray_intersects_triangle(centro, dir, v[idx[k]], v[idx[k + 1]], v[idx[k + 2]])
			if p != null:
				lontano = maxf(lontano, centro.distance_to(p))
		if lontano < d.length():
			fuori += 1
	assert_gt(provati, 100)
	assert_lt(float(fuori) / provati, 0.03, "%d punti su %d bucano la stoffa" % [fuori, provati])


## con la pioggia il riposo non lo fa al belvedere: rientra, si siede al fuoco e dopo il suo minuto riprende
func test_il_riposo_di_pioggia_va_al_fuoco_e_finisce() -> void:
	var voce: Object = Suoni.voce
	Suoni.voce = null
	seed(7)
	_nasce(&"pioggia")
	nonna.pause.semina(11)
	nonna.salta(&"belvedere", &"wait")
	nonna._fermo = Nonna.RIPOSO_DOPO
	var strada := _finche(func() -> bool: return nonna._seduta.k >= 1.0, 150.0)
	assert_eq(nonna.stato, &"Riposo")
	assert_eq(nonna.luogo, &"focolare", "rientra e va al fuoco")
	assert_eq(nonna._seduta.k, 1.0, "seduta dopo %.0f s" % strada)
	var seduta := _finche(func() -> bool: return nonna.stato != &"Riposo", Nonna.RIPOSO_DURA + 40.0)
	assert_between(seduta, Nonna.RIPOSO_DURA - 10.0, Nonna.RIPOSO_DURA + 20.0, "riposa il suo minuto e poco più")
	assert_eq(nonna.stato, &"AttivitaQuotidiana", "poi torna alle sue cose")
	Suoni.voce = voce


## quando piove si siede sullo sgabello accanto al fuoco, e si rialza per tornare ai suoi lavori
func test_al_fuoco_si_siede() -> void:
	_nasce(&"pioggia")
	nonna.salta(&"focolare", &"stir")
	nonna.vai_stato(&"Riposo", "prova")
	_finche(func() -> bool: return nonna._seduta.k >= 1.0, 30.0)
	assert_eq(nonna._seduta.k, 1.0, "seduta")
	assert_lt(Vector2(nonna.position.x, nonna.position.z).distance_to(nonna.SGABELLO), 0.12, "allo sgabello")
	assert_eq(nonna.gesti.qui(), &"", "niente lavoro al fuoco da seduta")
	nonna.vai_a(&"tavola", &"knead")
	_finche(func() -> bool: return nonna.luogo == &"tavola" and not nonna._cammino.occupata(), 30.0)
	assert_eq(nonna.luogo, &"tavola", "si rialza e va")
	assert_eq(nonna._seduta.k, 0.0)
