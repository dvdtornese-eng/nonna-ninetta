extends GutTest
## Cane e gatti a riposo stanno per terra come bestie vere: pancia appoggiata (non a mezz'aria), zampe dietro col
## garretto indietro e il piede avanti, testa bassa quando dormono. Si misura sulla maglia vestita (pelle compresa).

const TRONCO := ["anca", "schiena", "petto", "Back", "Torso", "Torso3"]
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


func _b(specie: StringName) -> Bestia:
	return animali.bestie.filter(func(b: Bestia) -> bool: return b.specie == specie)[0]


func _metti(b: Bestia, stato: StringName) -> Quadrupede:
	var c: Quadrupede = b.get("corpo")
	if b is Cane:
		(b as Cane)._pausa_incontro = 1000.0
	b.cambia(stato, 100.0)
	for i in int(5.0 / PASSO):
		b.anima(PASSO)
	return c


## Il punto più basso (m sopra i piedi del nodo) della pelle del tronco, e quello della testa
func _bassi(b: Bestia, c: Quadrupede) -> Array[float]:
	var sk := c.scheletro
	var tronco := INF
	var testa := INF
	var a_nodo := b.global_transform.affine_inverse() * sk.global_transform
	for m: MeshInstance3D in c.find_children("*", "MeshInstance3D", true, false):
		var pelle := m.skin
		var ossa: PackedInt32Array = []
		var pose: Array[Transform3D] = []
		for i in pelle.get_bind_count():
			var nome := pelle.get_bind_name(i)
			var k := sk.find_bone(nome) if nome != &"" else pelle.get_bind_bone(i)
			ossa.append(k)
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
				var y := (a_nodo * q).y
				var osso := sk.get_bone_name(ossa[ib[i * per + meglio]])
				if osso in TRONCO:
					tronco = minf(tronco, y)
				elif osso == "testa":
					testa = minf(testa, y)
	return [tronco, testa]


## Di quanto il piede dietro sta davanti al garretto (m, nel senso del muso): negativo = zampa girata al contrario
func _piede_avanti(b: Bestia, c: Quadrupede) -> float:
	var peggio := INF
	for i in c.gambe.size():
		var g := c.gambe[i]
		if g.davanti:
			continue
		var ossa: Array[int] = g.ossa
		var garretto := b.to_local(c.scheletro.to_global(c.scheletro.get_bone_global_pose(ossa[2]).origin))
		peggio = minf(peggio, b.to_local(c.punta_zampa(i)).z - garretto.z)
	return peggio


func _controlla(specie: StringName, stato: StringName) -> Array[float]:
	var b := _b(specie)
	var c := _metti(b, stato)
	var m := _bassi(b, c)
	var avanti := _piede_avanti(b, c)
	gut.p("%s %s: pancia a %.1f cm, testa a %.1f cm, piede dietro %.1f cm avanti al garretto" % [specie, stato,
		m[0] * 100.0, m[1] * 100.0, avanti * 100.0])
	assert_lt(m[0], 0.02, "%s %s: non sta a mezz'aria" % [specie, stato])
	assert_gt(m[0], -0.07, "%s %s: non affonda nel pavimento" % [specie, stato])
	assert_gt(avanti, 0.02, "%s %s: il piede dietro è davanti al garretto" % [specie, stato])
	return m


func test_il_gatto_sveglio_e_a_terra() -> void:
	_controlla(&"gatto", &"sveglio")


func test_il_gatto_che_dorme_appoggia_la_testa() -> void:
	var m := _controlla(&"gatto", &"dorme")
	assert_lt(m[1], 0.06, "la testa è giù, sulle zampe")


func test_il_gatto_seduto_a_lavarsi() -> void:
	_controlla(&"gatto", &"lava")


func test_il_cane_di_guardia_e_seduto_per_terra() -> void:
	_controlla(&"cane", &"guardia")


func test_il_cane_che_dorme_e_steso() -> void:
	var m := _controlla(&"cane", &"dorme")
	assert_lt(m[1], 0.14, "il muso è giù, sulle zampe")


func test_il_gatto_di_casa_ha_l_ombra_di_contatto() -> void:
	var gatto: Gatto = animali.bestie.filter(func(b: Bestia) -> bool: return b is Gatto and not b.nel_mondo)[0]
	var ombre := animali.find_children("*", "MeshInstance3D", true, false).filter(
		func(n: Node) -> bool: return n is OmbraContatto and (n as OmbraContatto).chi == gatto)
	assert_eq(ombre.size(), 1, "una sola ombra sotto il gatto di casa")
	if ombre.is_empty():
		return
	var o: OmbraContatto = ombre[0]
	animali._dentro_fuori(true)
	o._process(0.0)
	var scarto := Vector2(o.global_position.x - gatto.global_position.x, o.global_position.z - gatto.global_position.z).length()
	gut.p("ombra del gatto di casa: a %.1f cm da lui, %.1f cm sopra le sue zampe" % [scarto * 100.0,
		(o.global_position.y - gatto.global_position.y) * 100.0])
	assert_true(o.visible, "in casa si vede")
	assert_lt(scarto, 0.01, "sta sotto di lui")
	assert_almost_eq(o.global_position.y - gatto.global_position.y, 0.008, 0.005, "appoggiata al pavimento")
	animali._dentro_fuori(false)
	o._process(0.0)
	assert_false(o.visible, "fuori non si disegna")
