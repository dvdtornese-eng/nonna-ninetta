extends SceneTree
## Cuoce le due immagini del viso, da rilanciare se cambia il modello:
##   godot --headless --path godot -s res://nonna/mappa_viso.gd
## Il modello non ha forme né ossa del viso, quindi `viso.gdshader` deve sapere dove sta sulla testa a riposo ogni punto
## dell'immagine della nonna (`viso_uv.png`: R = x, G = altezza, B = 1) e avere il viso visto di fronte
## (`viso_fronte.png`): da lì pesca la pelle quando sposta labbra, sopracciglia e palpebre, senza inciampare nei tagli
## dell'immagine originale, che è a toppe. I riquadri qui sotto devono restare uguali a quelli dello shader.

const MODELLO := "res://modelli/nonna-ninetta.glb"
const MODELLO_HD := "res://modelli/nonna-ninetta-hd.glb"
const ORIGINE := Vector2(-0.06, 1.465)  ## m, angolo basso a sinistra del riquadro (modello non scalato)
const AMPIEZZA := Vector2(0.12, 0.14)
const LATO := 1024  ## la mappa
const FRONTE := Vector2i(360, 420)  ## 3 punti per millimetro

var _v: PackedVector3Array
var _uv: PackedVector2Array
var _idx: PackedInt32Array


func _init() -> void:
	var scena := (load(MODELLO) as PackedScene).instantiate()
	var corpo := scena.find_child("Mesh_0", true, false) as MeshInstance3D
	var a := corpo.mesh.surface_get_arrays(0)
	_v = a[Mesh.ARRAY_VERTEX]
	_uv = a[Mesh.ARRAY_TEX_UV]
	_idx = a[Mesh.ARRAY_INDEX]
	_mappa().save_png("res://nonna/viso_uv.png")
	_di_fronte(_colore(corpo)).save_png("res://nonna/viso_fronte.png")
	scena.free()
	print("scritte viso_uv.png e viso_fronte.png")
	quit()


## L'immagine del colore più grande che c'è, leggibile
func _colore(corpo: MeshInstance3D) -> Image:
	var mat := corpo.mesh.surface_get_material(0) as BaseMaterial3D
	var hd := (load(MODELLO_HD) as PackedScene).instantiate()
	var grande := hd.find_child("nonna_hd", true, false) as MeshInstance3D
	if grande:
		mat = grande.mesh.surface_get_material(0) as BaseMaterial3D
	hd.free()
	var img := mat.albedo_texture.get_image()
	img.decompress()
	img.clear_mipmaps()
	return img


## I triangoli del davanti della testa che toccano il riquadro
func _del_viso() -> Array[PackedInt32Array]:
	var esito: Array[PackedInt32Array] = []
	var fine := ORIGINE + AMPIEZZA
	for t in range(0, _idx.size(), 3):
		var tre := PackedInt32Array([_idx[t], _idx[t + 1], _idx[t + 2]])
		var su := PackedFloat32Array()
		var lato := PackedFloat32Array()
		var dietro := false
		for i in tre:
			su.append(_v[i].y)
			lato.append(_v[i].x)
			dietro = dietro or _v[i].z < 0.02
		lato.sort()
		su.sort()
		if dietro or su[2] < ORIGINE.y or su[0] > fine.y or lato[2] < ORIGINE.x or lato[0] > fine.x:
			continue
		esito.append(tre)
	return esito


## Pesi baricentrici di «p» nel triangolo «a b c»; vuoto se il triangolo è schiacciato
static func _pesi(p: Vector2, a: Vector2, b: Vector2, c: Vector2) -> Vector3:
	var den := (b.y - c.y) * (a.x - c.x) + (c.x - b.x) * (a.y - c.y)
	if absf(den) < 1e-9:
		return Vector3.INF
	var u := ((b.y - c.y) * (p.x - c.x) + (c.x - b.x) * (p.y - c.y)) / den
	var v := ((c.y - a.y) * (p.x - c.x) + (a.x - c.x) * (p.y - c.y)) / den
	return Vector3(u, v, 1.0 - u - v)


func _mappa() -> Image:
	var img := Image.create(LATO, LATO, false, Image.FORMAT_RGB8)
	var pieni := {}  # punti già dentro un triangolo: il margine degli altri non li copre
	for tre in _del_viso():
		var q: Array[Vector2] = []
		for i in tre:
			q.append(_uv[i] * LATO)
		var basso := q[0].min(q[1]).min(q[2]) - Vector2(2, 2)
		var alto := q[0].max(q[1]).max(q[2]) + Vector2(2, 2)
		var area := absf((q[1] - q[0]).cross(q[2] - q[0]))
		if area < 1e-9:
			continue
		# un margine di 1,5 punti intorno: ai bordi delle isole il filtro non pesca il nero
		var soglia := Vector3(q[1].distance_to(q[2]), q[2].distance_to(q[0]), q[0].distance_to(q[1])) * (-1.5 / area)
		for y in range(maxi(0, floori(basso.y)), mini(LATO, ceili(alto.y))):
			for x in range(maxi(0, floori(basso.x)), mini(LATO, ceili(alto.x))):
				var w := _pesi(Vector2(x + 0.5, y + 0.5), q[0], q[1], q[2])
				var pieno := w.x >= 0.0 and w.y >= 0.0 and w.z >= 0.0
				if not pieno and (pieni.has(Vector2i(x, y)) or w.x < soglia.x or w.y < soglia.y or w.z < soglia.z):
					continue
				var p := _v[tre[0]] * w.x + _v[tre[1]] * w.y + _v[tre[2]] * w.z
				var n := (Vector2(p.x, p.y) - ORIGINE) / AMPIEZZA
				img.set_pixel(x, y, Color(clampf(n.x, 0, 1), clampf(n.y, 0, 1), 1.0))
				if pieno:
					pieni[Vector2i(x, y)] = true
	return img


## Il viso visto di fronte: riga 0 in alto, colonna 0 alla sua destra (x negativa)
func _di_fronte(colore: Image) -> Image:
	var img := Image.create(FRONTE.x, FRONTE.y, false, Image.FORMAT_RGB8)
	var fondo := PackedFloat32Array()
	fondo.resize(FRONTE.x * FRONTE.y)
	fondo.fill(-1e9)
	var scala := Vector2(FRONTE) / AMPIEZZA
	for tre in _del_viso():
		var q: Array[Vector2] = []
		for i in tre:
			q.append(Vector2((_v[i].x - ORIGINE.x) * scala.x, (ORIGINE.y + AMPIEZZA.y - _v[i].y) * scala.y))
		var basso := q[0].min(q[1]).min(q[2])
		var alto := q[0].max(q[1]).max(q[2])
		for y in range(maxi(0, floori(basso.y)), mini(FRONTE.y, ceili(alto.y))):
			for x in range(maxi(0, floori(basso.x)), mini(FRONTE.x, ceili(alto.x))):
				var w := _pesi(Vector2(x + 0.5, y + 0.5), q[0], q[1], q[2])
				if w.x < -1e-4 or w.y < -1e-4 or w.z < -1e-4:
					continue
				var z := _v[tre[0]].z * w.x + _v[tre[1]].z * w.y + _v[tre[2]].z * w.z
				if z <= fondo[y * FRONTE.x + x]:
					continue
				fondo[y * FRONTE.x + x] = z
				img.set_pixel(x, y, _campiona(colore, _uv[tre[0]] * w.x + _uv[tre[1]] * w.y + _uv[tre[2]] * w.z))
	return img


## Il colore in «uv» con la media dei quattro punti vicini
static func _campiona(img: Image, uv: Vector2) -> Color:
	var p := uv * Vector2(img.get_size()) - Vector2(0.5, 0.5)
	var a := Vector2i(floori(p.x), floori(p.y)).clamp(Vector2i.ZERO, img.get_size() - Vector2i.ONE)
	var b := (a + Vector2i.ONE).min(img.get_size() - Vector2i.ONE)
	var f := (p - Vector2(a)).clamp(Vector2.ZERO, Vector2.ONE)
	var su := img.get_pixel(a.x, a.y).lerp(img.get_pixel(b.x, a.y), f.x)
	var giu := img.get_pixel(a.x, b.y).lerp(img.get_pixel(b.x, b.y), f.x)
	return su.lerp(giu, f.y)
