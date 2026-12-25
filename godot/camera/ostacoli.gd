extends RefCounted
## Ciò che la camera non deve attraversare, senza motore fisico: un raggio contro i triangoli di edifici e muretti
## (fuori) o della casa (dentro), e le chiome di alberi e fichi d'India come ellissoidi.

const MODELLI := ["res://modelli/masseria-edifici.glb", "res://modelli/muri.glb"]
const CASA := "res://modelli/interni.glb"  ## di questo conta solo il guscio («casa»: muri e volte)
const VERDE := "res://modelli/vegetazione.glb"  ## i posti delle piante
const ULIVI := "res://modelli/vegetazione-ulivi.glb"  ## le chiome nuove degli ulivi
const Geometrie := preload("res://mondo/verde/geometrie.gd")
const MARGINE := 0.3  ## m fra la camera e il muro
const VICINO := 1.2  ## m: più vicino di così alla nonna la camera non viene
const ARIA := 0.14  ## m liberi intorno alla camera (il piano vicino è a 0,08)
const GIRI_CHIOMA := [0.5, -0.5, 1.0, -1.0, 1.6, -1.6, 2.4, -2.4]  ## rad provati se le foglie la coprono
const CHIOMA_PIENA := 0.85  ## la scatola delle foglie ha gli angoli vuoti: l'ellissoide è un poco più stretto
const ARCO_POZZO := AABB(Vector3(-0.65, 0.9, -0.25), Vector3(1.3, 1.95, 0.5))  ## il ferro, la corda e il secchio
const LANTERNA_POZZO := AABB(Vector3(-0.93, 1.66, -0.17), Vector3(0.34, 0.46, 0.34))

var _maglie: Array = []  ## [TriangleMesh, Transform3D, inversa]
var _fatte := false
var _maglie_casa: Array = []
var _casa_fatta := false
## i mobili di casa: [scatola, maglia, inversa, triangoli]. I triangoli si preparano solo per quelli che servono
## (tutti insieme costerebbero mezzo secondo)
var _arredo: Array = []
var _chiome: Array = []  ## [centro, raggi]


func prepara() -> void:
	if _fatte:
		return
	_fatte = true
	for via: String in MODELLI:
		_aggiungi(_maglie, via, "*", Vector3.ZERO)


## il guscio della casa si legge la prima volta che serve (il pacco degli interni può arrivare dopo), e con lui
## le scatole dei mobili: il file si apre una volta sola
func maglie_casa() -> Array:
	if not _casa_fatta and ResourceLoader.exists(CASA):
		_casa_fatta = true
		var scena := load(CASA) as PackedScene
		_aggiungi(_maglie_casa, CASA, "casa", Vector3(0, Quote.INTERNI_Y, 0))
		var radice := scena.instantiate()
		for n: MeshInstance3D in radice.find_children("*", "MeshInstance3D", true, false):
			if n.name != &"casa":
				var x := _posto(n, radice)
				x.origin.y += Quote.INTERNI_Y
				_arredo.append([x * n.mesh.get_aabb(), n.mesh, x.affine_inverse(), null])
		radice.free()
	return _maglie_casa


## un mobile copre la vista da «da» (l'animale) a «a» (la camera), o la camera ci finirebbe dentro
func mobile_in_mezzo(da: Vector3, a: Vector3) -> bool:
	maglie_casa()
	for m: Array in _arredo:
		var b: AABB = m[0]
		if b.has_point(a) and not b.has_point(da):
			return true
		if not b.has_point(da) and b.intersects_segment(da, a) == null:
			continue
		if m[3] == null:
			m[3] = (m[1] as Mesh).generate_triangle_mesh()
		var inv: Transform3D = m[2]
		if m[3] and not (m[3] as TriangleMesh).intersect_segment(inv * da, inv * a).is_empty():
			return true
	return false


## dove sta una maglia nel suo modello
func _posto(n: Node3D, radice: Node) -> Transform3D:
	var x := Transform3D.IDENTITY
	var p: Node = n
	while p != radice:
		x = (p as Node3D).transform * x
		p = p.get_parent()
	return x


func libera_dentro(bersaglio: Vector3, voluta: Vector3) -> Vector3:
	return libera(bersaglio, voluta, maglie_casa())


func _aggiungi(maglie: Array, via: String, nome: String, sposta: Vector3) -> void:
	if not ResourceLoader.exists(via):
		return
	var radice: Node = (load(via) as PackedScene).instantiate()
	for n: MeshInstance3D in radice.find_children(nome, "MeshInstance3D", true, false):
		var x := _posto(n, radice)
		x.origin += sposta
		var t := n.mesh.generate_triangle_mesh()
		if t:
			maglie.append([t, x, x.affine_inverse()])
	radice.free()


## le chiome, quando il verde è arrivato
func prepara_chiome() -> void:
	if not _chiome.is_empty() or not ResourceLoader.exists(VERDE) or not ResourceLoader.exists(ULIVI):
		return
	var ulivi: Node = (load(ULIVI) as PackedScene).instantiate()
	var radice: Node = (load(VERDE) as PackedScene).instantiate()
	for n: Node3D in radice.find_children("*", "GeometryInstance3D", true, false):
		var nome := str(n.name)
		# le viti sono basse, i tronchi sottili: contano le chiome e le pale
		if nome.begins_with("vite") or not (nome.contains("foglie") or nome.ends_with("_pale")):
			continue
		var scatola: AABB
		var dove: Array[Transform3D] = []
		if n is MultiMeshInstance3D:
			scatola = (n as MultiMeshInstance3D).multimesh.mesh.get_aabb()
			for x: Transform3D in Geometrie.trasformazioni((n as MultiMeshInstance3D).multimesh):
				dove.append(n.transform * x)
		else:
			scatola = (n as MeshInstance3D).mesh.get_aabb()
			dove.append(n.transform)
		var nuova := ulivi.find_child(nome, true, false) as MeshInstance3D
		if nuova:
			scatola = nuova.mesh.get_aabb()
		for x in dove:
			var b := x * scatola
			_chiome.append([b.get_center(), b.size * 0.5 * CHIOMA_PIENA])
	ulivi.free()
	radice.free()
	_ulivo_del_gesto()


## L'ulivo sotto cui lei raccoglie è un oggetto suo, non del verde (e resta in scena anche quando lei è altrove):
## senza, camminando lì intorno la camera ci finiva dietro o dentro. Tronco e foglie sono le sue due superfici
func _ulivo_del_gesto() -> void:
	var albero := Gioco.nonna.find_child("og_tronco", true, false) as MeshInstance3D if Gioco.nonna else null
	if albero == null:
		return
	for i in albero.mesh.get_surface_count():
		var punti: PackedVector3Array = albero.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
		var b := AABB(punti[0], Vector3.ZERO)
		for p in punti:
			b = b.expand(p)
		b = albero.global_transform * b
		_chiome.append([b.get_center(), b.size * 0.5])


## il punto sta dentro una chioma (allargata di «margine» metri)
func in_chioma(q: Vector3, margine: float = 0.15) -> bool:
	for c: Array in _chiome:
		if ((q - (c[0] as Vector3)) / ((c[1] as Vector3) + Vector3.ONE * margine)).length_squared() < 1.0:
			return true
	return false


## le foglie coprono la vista da «da» a «a» (una chioma in cui sta già «da» non conta: lei è sotto l'albero)
func chioma_in_mezzo(da: Vector3, a: Vector3) -> bool:
	for c: Array in _chiome:
		var r: Vector3 = (c[1] as Vector3) * 0.8
		var p: Vector3 = (da - (c[0] as Vector3)) / r
		var u: Vector3 = (a - (c[0] as Vector3)) / r - p
		if p.length_squared() < 1.0:
			continue
		var t := clampf(-p.dot(u) / maxf(0.0001, u.length_squared()), 0.0, 1.0)
		if (p + u * t).length_squared() < 1.0:
			return true
	return false


## tira la camera verso il bersaglio finché esce dalle foglie
func fuori_dalle_chiome(bersaglio: Vector3, q: Vector3, vicino: float = VICINO) -> Vector3:
	while in_chioma(q) and q.distance_to(bersaglio) > vicino:
		q = q.move_toward(bersaglio, 0.15)
	return q


## se le foglie di un albero la coprono (o la camera ci finisce dentro) si gira un poco intorno a lei
func scoperta(piedi: Vector3, testa: Vector3, voluta: Vector3) -> Vector3:
	if not in_chioma(voluta) and not chioma_in_mezzo(testa, voluta):
		return voluta
	for giro: float in GIRI_CHIOMA:
		var q := piedi + (voluta - piedi).rotated(Vector3.UP, giro)
		q.y = maxf(q.y, Quote.altezza(q.x, q.z) + 0.5)
		if guarda_oltre(piedi, q).is_equal_approx(q) and not in_chioma(q) and not chioma_in_mezzo(testa, q):
			return q
	return fuori_dalle_chiome(testa, voluta)


## l'arco di ferro del pozzo le passerebbe davanti al viso o al busto
func arco_in_mezzo(testa: Vector3, da: Vector3) -> bool:
	return ARCO_POZZO.intersects_segment(testa, da) != null or ARCO_POZZO.intersects_segment(testa + Vector3.DOWN * 0.4, da) != null


## la lanterna del pozzo (effetti/lanterne.gd) davanti al viso: si gira ancora un poco, quanto basta a scansarla
func scansa_lanterna(piedi: Vector3, testa: Vector3, voluta: Vector3) -> Vector3:
	for giro: float in [0.0, 0.2, -0.2, 0.4, -0.4, 0.6, -0.6]:
		var q := piedi + (voluta - piedi).rotated(Vector3.UP, giro)
		if LANTERNA_POZZO.intersects_segment(testa, q) == null and LANTERNA_POZZO.intersects_segment(testa + Vector3.DOWN * 0.12, q) == null:
			return q
	return voluta


## mentre lei cammina dal pozzo la camera non va dall'altra parte del ferro, né ci passa per arrivarci girandole
## intorno: si prende il posto pulito più vicino a quello voluto, se no si resta dov'è
func scansa_arco(piedi: Vector3, testa: Vector3, voluta: Vector3, da: Vector3) -> Vector3:
	var a := Vector2(da.x - piedi.x, da.z - piedi.z)
	for giro: float in [0.0] + GIRI_CHIOMA:
		var q := piedi + (voluta - piedi).rotated(Vector3.UP, giro)
		var mezzo := a.angle_to(Vector2(q.x - piedi.x, q.z - piedi.z)) / 2.0
		var via := piedi + Vector3(a.x, da.y - piedi.y, a.y).rotated(Vector3.UP, -mezzo)
		if not arco_in_mezzo(testa, q) and not arco_in_mezzo(testa, via):
			return q
	return da


## l'asino e il cane sono alti: la camera passa loro accanto, non attraverso
func scansa_bestie(q: Vector3, albero: SceneTree) -> Vector3:
	var gruppo := albero.get_first_node_in_group(&"animali")
	if not gruppo:
		return q
	for b: Bestia in gruppo.get("bestie"):
		var alta := b.altezza_corpo()
		if alta < 0.4 or not b.is_visible_in_tree():
			continue
		var c := b.global_position + Vector3.UP * alta * 0.7
		var raggio := alta * 0.8 + 0.25
		var d := q.distance_to(c)
		if d < raggio and d > 0.01:
			q = c + (q - c) / d * raggio
	return q


## tira la camera verso il bersaglio finché ha un palmo d'aria intorno (mai dentro un muro o una volta)
func stacca(bersaglio: Vector3, q: Vector3, dentro: bool, vicino: float = 0.6, aria: float = ARIA) -> Vector3:
	var maglie := maglie_casa() if dentro else _maglie
	for i in 12:
		if q.distance_to(bersaglio) <= vicino or not tocca(q, maglie, aria):
			break
		q = q.move_toward(bersaglio, 0.1)
	return q


func tocca(q: Vector3, maglie: Array, aria: float = ARIA) -> bool:
	for d: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.FORWARD, Vector3.BACK]:
		if colpisce(q, q + d * aria, maglie):
			return true
	return false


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
		if not colpisce(caviglie, c) and not colpisce(c, c + Vector3(0, -1.0, 0)) and not colpisce(davanti, davanti + Vector3(0, -0.6, 0)):
			return i * 0.3
	return 1.8


func colpisce(da: Vector3, a: Vector3, maglie: Array = _maglie) -> bool:
	for m: Array in maglie:
		var inv: Transform3D = m[2]
		if not (m[0] as TriangleMesh).intersect_segment(inv * da, inv * a).is_empty():
			return true
	return false


func libera(bersaglio: Vector3, voluta: Vector3, maglie: Array = _maglie, vicino: float = VICINO) -> Vector3:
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
			lungo = maxf(d, vicino)
			fine = bersaglio + dir * lungo
	return fine
