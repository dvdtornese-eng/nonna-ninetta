extends GutTest
## Al riposo la nonna va al sedile del belvedere e si siede: il bacino sul sedile, i piedi a terra, e prima di
## ripartire si rialza.

const Nonna := preload("res://nonna/nonna.gd")
const DT := 1.0 / 30.0

var nonna: Nonna
var _voce: Variant


func before_all() -> void:
	_voce = Suoni.voce
	Suoni.voce = null


func after_all() -> void:
	Suoni.voce = _voce


func before_each() -> void:
	seed(7)
	Ambiente.tempo = &"sereno"
	nonna = (load("res://nonna/nonna.tscn") as PackedScene).instantiate()
	add_child_autofree(nonna)
	nonna.set_process(false)


func _osso(nome: String) -> Vector3:
	var sk: Skeleton3D = nonna.scheletro()
	return sk.global_transform * sk.get_bone_global_pose(sk.find_bone("mixamorig_" + nome)).origin


func _passa(secondi: float) -> void:
	for i in int(secondi / DT):
		nonna.passo_mondo(DT)


func test_si_siede_sul_sedile_e_si_rialza() -> void:
	nonna.salta(&"belvedere", &"wait")
	_passa(0.5)
	var ritta := _osso("Hips").y - nonna.global_position.y
	nonna._fermo = Nonna.RIPOSO_DOPO
	_passa(14.0)
	assert_eq(nonna.luogo, &"belvedere", "per tutti è al belvedere")
	var anche := _osso("Hips")
	assert_almost_eq(ritta - (anche.y - nonna.global_position.y), 0.30, 0.06, "il bacino scende al sedile")
	assert_between(anche.z, 32.72, 33.05, "sta sopra la lastra, davanti allo schienale")
	for lato: String in ["Left", "Right"]:
		var piede := _osso(lato + "Foot")
		assert_between(piede.y - nonna.global_position.y, 0.05, 0.16, "piede %s a terra" % lato)
		assert_gt(piede.z, 33.05, "piede %s davanti al sedile" % lato)
	assert_lt(nonna.camera_seduta(Vector3.RIGHT).x, -2.0, "da seduta la si guarda dall'altro capo del sedile")
	nonna.attivita()
	nonna.vai_a(&"pozzo", &"water")
	var da := nonna.global_position
	_passa(0.6)
	assert_lt(nonna.global_position.distance_to(da), 0.05, "prima si alza")
	var sedile := Rect2(2.075, 32.675, 1.85, 0.45).grow(0.05)
	var dentro := 0
	var piu_lontano := 0.0
	for i in int(8.0 / DT):
		nonna.passo_mondo(DT)
		if sedile.has_point(Vector2(nonna.global_position.x, nonna.global_position.z)):
			dentro += 1
		piu_lontano = maxf(piu_lontano, nonna.global_position.distance_to(da))
	assert_eq(nonna.camera_seduta(Vector3.RIGHT), Vector3.RIGHT, "in piedi, la vista di sempre")
	assert_eq(dentro, 0, "tornando sulla strada non attraversa il sedile")
	assert_gt(piu_lontano, 3.0, "poi va per la sua strada")
	assert_almost_eq(_osso("Hips").y - nonna.global_position.y, ritta, 0.08, "di nuovo ritta")
