extends RefCounted
## I muri fra la nonna e la camera, senza motore fisico: un raggio contro i triangoli di edifici e muretti (fuori) o
## della casa (dentro). Il conto lo fa il motore, una volta a fotogramma.

const MODELLI := ["res://modelli/masseria-edifici.glb", "res://modelli/muri.glb"]
const CASA := "res://modelli/interni.glb"  ## di questo conta solo il guscio («casa»: muri e volte)
const MARGINE := 0.3  ## m fra la camera e il muro
const VICINO := 1.2  ## m: più vicino di così alla nonna la camera non viene

var _maglie: Array = []  ## [TriangleMesh, Transform3D inversa]
var _fatte := false
var _maglie_casa: Array = []
var _casa_fatta := false


func prepara() -> void:
	if _fatte:
		return
	_fatte = true
	for via: String in MODELLI:
		_aggiungi(_maglie, via, "*", Vector3.ZERO)


## dentro casa: il guscio si legge la prima volta che serve (il pacco degli interni può arrivare dopo)
func libera_dentro(bersaglio: Vector3, voluta: Vector3) -> Vector3:
	if not _casa_fatta and ResourceLoader.exists(CASA):
		_casa_fatta = true
		_aggiungi(_maglie_casa, CASA, "casa", Vector3(0, Quote.INTERNI_Y, 0))
	return libera(bersaglio, voluta, _maglie_casa)


func _aggiungi(maglie: Array, via: String, nome: String, sposta: Vector3) -> void:
	if not ResourceLoader.exists(via):
		return
	var radice: Node = (load(via) as PackedScene).instantiate()
	for n: MeshInstance3D in radice.find_children(nome, "MeshInstance3D", true, false):
		var x := Transform3D.IDENTITY
		var p: Node = n
		while p != radice:
			x = (p as Node3D).transform * x
			p = p.get_parent()
		x.origin += sposta
		var t := n.mesh.generate_triangle_mesh()
		if t:
			maglie.append([t, x, x.affine_inverse()])
	radice.free()


## la camera voluta, tirata verso il bersaglio se in mezzo c'è un muro
func guarda_oltre(piedi: Vector3, voluta: Vector3) -> Vector3:
	return libera(piedi + Vector3(0, 1.3, 0), voluta)


## di quanto va alzata la camera «da qui» perché un muretto non le copra le gambe né riempia il primo piano
func alzata(piedi: Vector3, da_qui: Vector3) -> float:
	var caviglie := piedi + Vector3(0, 0.2, 0)
	for i in 7:
		var c := da_qui + Vector3(0, i * 0.3, 0)
		# sotto e davanti alla camera serve aria: un muro a un palmo copre mezzo schermo
		var davanti := c.lerp(caviglie, 0.25)
		if not _colpisce(caviglie, c) and not _colpisce(c, c + Vector3(0, -1.0, 0)) and not _colpisce(davanti, davanti + Vector3(0, -0.6, 0)):
			return i * 0.3
	return 1.8


func _colpisce(da: Vector3, a: Vector3) -> bool:
	for m: Array in _maglie:
		var inv: Transform3D = m[2]
		if not (m[0] as TriangleMesh).intersect_segment(inv * da, inv * a).is_empty():
			return true
	return false


func libera(bersaglio: Vector3, voluta: Vector3, maglie: Array = _maglie) -> Vector3:
	var fine := voluta
	var dir := voluta - bersaglio
	var lungo := dir.length()
	if lungo < 0.01:
		return voluta
	dir /= lungo
	for m: Array in maglie:
		var inv: Transform3D = m[2]
		var colpo: Dictionary = (m[0] as TriangleMesh).intersect_segment(inv * bersaglio, inv * (bersaglio + dir * (lungo + MARGINE)))
		if colpo.is_empty():
			continue
		var d := bersaglio.distance_to((m[1] as Transform3D) * (colpo.position as Vector3)) - MARGINE
		if d < lungo:
			lungo = maxf(d, VICINO)
			fine = bersaglio + dir * lungo
	return fine
