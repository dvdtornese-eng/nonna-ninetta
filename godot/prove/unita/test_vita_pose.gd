extends GutTest
## Le pose che si vedevano rozze nelle sequenze: l'asino che bruca col collo arrotolato e le ginocchia piegate, la coda
## del gatto seduto che passava sotto terra e pareva staccata. Si misura sulla maglia vestita.

const PASSO := 1.0 / 30.0

var animali: Node3D
var _ora_prima: float


func before_all() -> void:
	_ora_prima = Ambiente.ora
	Ambiente.fermo = true
	Ambiente.imposta_ora(0.45)
	animali = (load("res://animali/animali.tscn") as PackedScene).instantiate()
	add_child(animali)
	animali.set_process(false)


func after_all() -> void:
	animali.free()
	Ambiente.fermo = false
	Ambiente.imposta_ora(_ora_prima)


## I vertici della pelle come li mostra lo schermo, nello spazio della bestia, divisi per l'osso che li porta di più
func _pelle(b: Bestia) -> Dictionary:
	var c: Quadrupede = b.get("corpo")
	var sk := c.scheletro
	var a_nodo := b.global_transform.affine_inverse() * sk.global_transform
	var per_osso := {}
	for m: MeshInstance3D in c.find_children("*", "MeshInstance3D", true, false):
		var pelle := m.skin
		var nomi: PackedStringArray = []
		var pose: Array[Transform3D] = []
		for i in pelle.get_bind_count():
			var nome := pelle.get_bind_name(i)
			var k := sk.find_bone(nome) if nome != &"" else pelle.get_bind_bone(i)
			nomi.append(sk.get_bone_name(k))
			pose.append(sk.get_bone_global_pose(k) * pelle.get_bind_pose(i))
		for s in m.mesh.get_surface_count():
			var a := m.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var ib: PackedInt32Array = a[Mesh.ARRAY_BONES]
			var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
			var per := ib.size() / v.size()
			for i in v.size():
				var q := Vector3.ZERO
				var meglio := 0
				for j in per:
					var p := i * per + j
					if w[p] > 0.0:
						q += (pose[ib[p]] * v[i]) * w[p]
					if w[p] > w[i * per + meglio]:
						meglio = j
				var osso := nomi[ib[i * per + meglio]]
				if not per_osso.has(osso):
					per_osso[osso] = PackedVector3Array()
				per_osso[osso].append(a_nodo * q)
	return per_osso


func _prima(specie: StringName) -> Bestia:
	return animali.bestie.filter(func(b: Bestia) -> bool: return b.specie == specie and b.nel_mondo)[0]


## su un pavimento piatto: il terreno storto del belvedere sporcherebbe la misura
func _spiana(b: Bestia) -> void:
	b.nel_mondo = false
	b.position.y = 0.0
	var c: Quadrupede = b.get("corpo")
	c.quota = func(_x: float, _z: float) -> float: return 0.0
	b.riposa_piedi()


func _assesta(b: Bestia, stato: StringName, secondi: float) -> void:
	_spiana(b)
	b.fermati()
	b.velocita = 0.0
	b.cambia(stato, 100.0)
	for i in int(secondi / PASSO):
		b.anima(PASSO)


## di quanto il ginocchio davanti è piegato (rad fra coscia e stinco)
func _ginocchio(c: Quadrupede, lato: String) -> float:
	var su := c.posizione_osso(StringName("ant_su_" + lato))
	var gin := c.posizione_osso(StringName("ant_giu_" + lato))
	var pie := c.posizione_osso(StringName("ant_pie_" + lato))
	return (gin - su).angle_to(pie - gin)


func test_l_asino_bruca_col_collo_teso_davanti_alle_zampe() -> void:
	var a := _prima(&"asino")
	_assesta(a, &"bruca", 5.0)
	var c: Quadrupede = a.get("corpo")
	var muso := Vector3(0, INF, 0)
	for v: Vector3 in _pelle(a).testa:
		if v.y < muso.y:
			muso = v
	var zoccolo := a.to_local(c.posizione_osso(&"ant_pie_L"))
	var collo := a.to_local(c.posizione_osso(&"collo2")) - a.to_local(c.posizione_osso(&"collo1"))
	var poi := a.to_local(c.posizione_osso(&"testa")) - a.to_local(c.posizione_osso(&"collo2"))
	gut.p("muso a %.2f m da terra, %.2f m davanti agli zoccoli; collo piegato %.0f°; ginocchia %.0f° e %.0f°" % [
		muso.y, muso.z - zoccolo.z, rad_to_deg(collo.angle_to(poi)), rad_to_deg(_ginocchio(c, "L")), rad_to_deg(_ginocchio(c, "R"))])
	assert_between(muso.y, -0.05, 0.1, "il muso è sull'erba")
	assert_gt(muso.z - zoccolo.z, 0.15, "davanti agli zoccoli, non sotto la pancia")
	assert_lt(rad_to_deg(collo.angle_to(poi)), 40.0, "il collo è una linea, non un ricciolo")
	assert_lt(rad_to_deg(_ginocchio(c, "L")), 24.0, "le gambe davanti restano quasi dritte")


## di quanto il punto più basso della coda sta sopra il pavimento (m)
func _coda(b: Bestia) -> float:
	var pelle := _pelle(b)
	var basso := INF
	for osso: String in (b.get("corpo") as Quadrupede)._cfg.coda:
		for v: Vector3 in pelle.get(osso, []):
			basso = minf(basso, v.y)
	return basso


func test_la_coda_non_passa_sotto_terra() -> void:
	var casi := {&"gatto": [&"dorme", &"sveglio", &"stira", &"lava"], &"cane": [&"guardia", &"gratta", &"dorme", &"annusa"]}
	for specie: StringName in casi:
		var b := _prima(specie)
		_spiana(b)
		for stato: StringName in casi[specie]:
			# dalla posa di prima a questa, guardando anche il passaggio
			var peggio := INF
			b.fermati()
			b.cambia(stato, 100.0)
			for i in int(4.0 / PASSO):
				b.anima(PASSO)
				if i % 5 == 0:
					peggio = minf(peggio, _coda(b))
			gut.p("%s %s: coda a %.3f m da terra" % [specie, stato, peggio])
			assert_gt(peggio, -0.008, "%s %s: la coda resta sopra il pavimento" % [specie, stato])


## Sul prato in pendenza del belvedere: stava e camminava accovacciato (ginocchia a 43-49° di media)
func test_l_asino_sul_pendio_non_si_accovaccia() -> void:
	var nuovi := (load("res://animali/animali.tscn") as PackedScene).instantiate() as Node3D
	add_child_autofree(nuovi)
	nuovi.set_process(false)
	seed(11)
	var a: Asino = nuovi.bestie.filter(func(b: Bestia) -> bool: return b.specie == &"asino")[0]
	var c := a.corpo
	var somma := {false: 0.0, true: 0.0}
	var quante := {false: 0, true: 0}
	for k in int(120.0 / PASSO):
		nuovi.passo(PASSO)
		var va := a.velocita > 0.02
		for l in 2:  # le gambe davanti sono la prima e la terza della ricetta
			if c.andatura.piedi[l * 2].in_volo or a.vezzi.nome == &"zampa":
				continue
			somma[va] += rad_to_deg(_ginocchio(c, "L" if l == 0 else "R"))
			quante[va] += 1
	var fermo: float = somma[false] / maxi(quante[false], 1)
	var cammina: float = somma[true] / maxi(quante[true], 1)
	gut.p("asino sul pendio: ginocchio appoggiato %.0f° da fermo, %.0f° camminando" % [fermo, cammina])
	assert_gt(int(quante[true]), 100, "ha camminato")
	assert_lt(fermo, 15.0, "da fermo le gambe davanti sono dritte")
	assert_lt(cammina, 22.0, "e camminando quelle che reggono anche")
