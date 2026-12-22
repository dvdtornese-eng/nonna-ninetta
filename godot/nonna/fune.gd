extends RefCounted
## La fune del pozzo: un tubo di canapa ritorta, rifatto quando il secchio o le mani si muovono. Va dal manico del
## secchio alla carrucola, scende nelle mani (og_corda_a e og_corda_b, mossi dalla clip), fa la pancia fino al gancio
## e finisce nella matassa. È tesa finché il secchio le sta appeso sotto la carrucola; quando lei il secchio lo prende
## in mano per versare, il peso non c'è più e la fune si affloscia.

const PASSO_TREFOLO := 0.03  ## m di fune per un giro del disegno: trefoli a circa 34° come in una fune vera
const LATI := 6
const APPESO := 0.02  ## m: entro tanto fuori piombo il secchio è ancora appeso
const SCOSTATO := 0.3  ## m fuori piombo: la fune è del tutto molle
const PANCIA_SECCHIO := 0.13  ## m di freccia fra secchio e carrucola quando è molle
const PANCIA_MANI := 0.05  ## m, fra una mano e l'altra quando è molle
const PANCIA_GANCIO := 0.07  ## m al massimo, fra le mani e il gancio
const SMUSSO := 0.03  ## m: la fune non fa spigoli dentro il pugno
const CIMASA_R := 0.56  ## m dal mezzo del pozzo: fin qui sotto la fune c'è la pietra
## canapa: il solco fra i trefoli, il colmo di un trefolo
const SOLCO := Color(0.23, 0.16, 0.08)
const COLMO := Color(0.66, 0.50, 0.28)

var maglia: MeshInstance3D
var punti := PackedVector3Array()  ## l'asse della fune, nel gruppo del pozzo (dal secchio alla matassa)
var tratto_secchio := 0  ## quanti dei primi punti stanno fra il secchio e la carrucola

var _gruppo: Node3D
var _nodi: Array[Node3D] = []
var _dati: Dictionary = {}
var _cimasa := 0.8905  ## quota della pietra in cima al pozzo (dalla scena di Blender)
var _firma := Vector3.INF


func prepara(gruppo: Node3D, secchio: Node3D, mano_a: Node3D, mano_b: Node3D, pancia: Node3D, matassa: MeshInstance3D) -> void:
	_gruppo = gruppo
	_nodi = [secchio, mano_a, mano_b, pancia]
	_dati = gruppo.get_meta("corda")
	if gruppo.has_meta("acqua"):
		_cimasa = gruppo.get_meta("acqua").cimasa
	maglia = MeshInstance3D.new()
	maglia.name = "Fune"
	maglia.mesh = ArrayMesh.new()
	var canapa := StandardMaterial3D.new()
	canapa.albedo_texture = _trefoli()
	canapa.roughness = 1.0
	canapa.metallic_specular = 0.15
	canapa.cull_mode = BaseMaterial3D.CULL_DISABLED
	maglia.material_override = canapa
	if Preferenze.leggera():  # come gli altri oggetti: un disegno d'ombra in meno
		maglia.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gruppo.add_child(maglia)
	if matassa:
		var avvolta := canapa.duplicate() as StandardMaterial3D
		avvolta.albedo_texture = null
		avvolta.albedo_color = SOLCO.lerp(COLMO, 0.7)
		matassa.material_override = avvolta


## Tre trefoli in obliquo con qualche filo: si ripete senza giunte in tutti e due i versi
static func _trefoli() -> ImageTexture:
	var img := Image.create_empty(48, 48, false, Image.FORMAT_RGB8)
	for x in img.get_width():
		for y in img.get_height():
			var u := float(x) / img.get_width()
			var v := float(y) / img.get_height()
			var colmo := pow(sin(PI * fposmod(3.0 * u + v, 1.0)), 0.55)
			var filo := 0.09 * sin(TAU * (11.0 * u + 6.0 * v)) + 0.06 * sin(TAU * (7.0 * u - 9.0 * v))
			img.set_pixel(x, y, SOLCO.lerp(COLMO, clampf(colmo + filo, 0.0, 1.0)))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## Quanto è molle (0 = tesa): il secchio appeso sta a piombo sotto il lato sinistro della ruota
static func mollezza(secchio: Vector3, ruota: Vector3, raggio: float) -> float:
	var fuori := Vector2(secchio.x - (ruota.x - raggio), secchio.z - ruota.z).length()
	return smoothstep(APPESO, SCOSTATO, fuori)


func ritendi() -> void:
	if not maglia.is_visible_in_tree():
		return
	var inv := _gruppo.global_transform.affine_inverse()
	var S: Vector3 = inv * _nodi[0].global_position
	var A: Vector3 = inv * _nodi[1].global_position
	var B: Vector3 = inv * _nodi[2].global_position
	var P: Vector3 = inv * _nodi[3].global_position
	var firma := S + A * 3.0 + B * 7.0 + P * 11.0
	if firma.distance_to(_firma) < 0.0005:
		return  # ferma: non si rifà
	_firma = firma
	_asse(S, A, B, P)
	_tubo(_dati.spessore)


func _v(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])


## l'asse: i punti per cui passa la fune
func _asse(S: Vector3, A: Vector3, B: Vector3, P: Vector3) -> void:
	var c := _v(_dati.ruota)
	var r: float = _dati.raggio
	var gancio := _v(_dati.gancio)
	var molle := mollezza(S, c, r)
	# dove la corda tocca la ruota (piano x-y): dal secchio a sinistra, dalle mani a destra, e l'arco sopra
	var tocca := func(p: Vector3, segno: float) -> float:
		return atan2(p.y - c.y, p.x - c.x) + segno * acos(minf(1.0, r / Vector2(p.x - c.x, p.y - c.y).length()))
	var f1: float = tocca.call(S, -1.0)
	var f2: float = tocca.call(A, 1.0)
	while f1 < f2:
		f1 += TAU
	while f1 - f2 > TAU:
		f1 -= TAU
	var sopra := func(f: float) -> Vector3: return Vector3(c.x + r * cos(f), c.y + r * sin(f), c.z)
	punti = PackedVector3Array([S])
	_pancia(S, sopra.call(f1), PANCIA_SECCHIO * molle, 8)
	tratto_secchio = punti.size()
	for i in range(1, 9):
		_punto(sopra.call(f1 + (f2 - f1) * i / 8.0))
	# nelle mani: gli spigoli dei pugni si arrotondano
	var prima: Vector3 = sopra.call(f2)
	_punto(A.move_toward(prima, SMUSSO))
	_curva(punti[-1], A, A.move_toward(B, minf(SMUSSO, A.distance_to(B) * 0.5)), 3)
	_pancia(punti[-1], B.move_toward(A, minf(SMUSSO, A.distance_to(B) * 0.5)), PANCIA_MANI * molle, 4)
	var avanti := B.move_toward(P, minf(SMUSSO, B.distance_to(gancio) * 0.3))
	_curva(punti[-1], B, avanti, 3)
	# dal pugno al gancio pende quanto è lunga la campata
	var giu := Vector3.DOWN * minf(PANCIA_GANCIO, B.distance_to(gancio) * 0.3)
	_curva(avanti, P + giu * 2.0, gancio, 8)
	_sulla_pietra(tratto_secchio + 8, c)
	var coda: Array = _dati.coda
	_punto(_v(coda[0]))
	_curva(punti[-1], _v(coda[1]), _v(coda[2]), 6)


func _punto(p: Vector3) -> void:
	if p.distance_squared_to(punti[-1]) > 1e-6:
		punti.append(p)


func _curva(a: Vector3, m: Vector3, b: Vector3, n: int) -> void:
	for i in range(1, n + 1):
		var u := float(i) / n
		_punto(a * (1.0 - u) * (1.0 - u) + m * 2.0 * u * (1.0 - u) + b * u * u)


## la pancia si posa sulla cimasa: senza, spariva dentro la pietra e la fune pareva tagliata
func _sulla_pietra(da: int, asse: Vector3) -> void:
	var piano: float = _cimasa + _dati.spessore
	for i in range(da, punti.size()):
		var p := punti[i]
		if p.y < piano and Vector2(p.x - asse.x, p.z - asse.z).length() < CIMASA_R:
			punti[i] = Vector3(p.x, piano, p.z)


## un tratto che pende di «freccia» nel mezzo
func _pancia(a: Vector3, b: Vector3, freccia: float, n: int) -> void:
	_curva(a, (a + b) * 0.5 + Vector3.DOWN * freccia * 2.0, b, n)


func _tubo(raggio: float) -> void:
	var N := punti.size()
	var giri := LATI + 1  # un vertice doppio per chiudere il disegno
	var vert := PackedVector3Array()
	var norm := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	vert.resize(N * giri)
	norm.resize(N * giri)
	uv.resize(N * giri)
	var n := Vector3.BACK
	var t := Vector3.UP
	var lungo := 0.0  # contato dal secchio: tirandola, il disegno sale con lei
	for i in N:
		if i > 0:
			lungo += punti[i].distance_to(punti[i - 1])
		var d := punti[mini(i + 1, N - 1)] - punti[maxi(i - 1, 0)]
		if d.length_squared() > 1e-10:
			t = d.normalized()
		n -= t * n.dot(t)
		if n.length_squared() < 1e-6:
			n = Vector3(t.y, -t.x, 0)
		n = n.normalized()
		var b := t.cross(n)
		for j in giri:
			var f := TAU * j / LATI
			var dir := n * cos(f) + b * sin(f)
			norm[i * giri + j] = dir
			vert[i * giri + j] = punti[i] + dir * raggio
			uv[i * giri + j] = Vector2(float(j) / LATI, lungo / PASSO_TREFOLO)
	for i in N - 1:
		for k in LATI:
			var a := i * giri + k
			idx.append_array([a, a + 1, a + 1 + giri, a, a + 1 + giri, a + giri])
	var dati := []
	dati.resize(Mesh.ARRAY_MAX)
	dati[Mesh.ARRAY_VERTEX] = vert
	dati[Mesh.ARRAY_NORMAL] = norm
	dati[Mesh.ARRAY_TEX_UV] = uv
	dati[Mesh.ARRAY_INDEX] = idx
	var am := maglia.mesh as ArrayMesh
	am.clear_surfaces()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dati)
