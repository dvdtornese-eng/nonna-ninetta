class_name Recinto
extends RefCounted
## Il recinto di un animale: un rettangolo di masseria con i muri, il pozzo e le cose dentro (`GrigliaAnimali`), gonfiati
## del suo raggio. Dà percorsi che restano sempre sulle caselle libere.

static var _bit := PackedByteArray()

var zona: Rect2
var raggio: float
var _a := AStarGrid2D.new()
var _o := Vector2i.ZERO
var _n := Vector2i.ZERO
var _libere: Array[Vector2i] = []


static func ostacolo(x: float, z: float) -> bool:
	if _bit.is_empty():
		_bit = Marshalls.base64_to_raw(GrigliaAnimali.DATI).decompress(GrigliaAnimali.BYTE, FileAccess.COMPRESSION_DEFLATE)
	var i := floori((x - GrigliaAnimali.X0) / GrigliaAnimali.PASSO)
	var k := floori((z - GrigliaAnimali.Z0) / GrigliaAnimali.PASSO)
	if i < 0 or k < 0 or i >= GrigliaAnimali.NX or k >= GrigliaAnimali.NZ:
		return true
	var n := k * GrigliaAnimali.NX + i
	return _bit[n >> 3] & (1 << (n & 7)) != 0


func _init(zona_: Rect2, raggio_: float) -> void:
	zona = zona_
	raggio = raggio_
	var p := GrigliaAnimali.PASSO
	_o = Vector2i(floori(zona.position.x / p), floori(zona.position.y / p))
	_n = Vector2i(ceili(zona.size.x / p), ceili(zona.size.y / p))
	_a.region = Rect2i(Vector2i.ZERO, _n)
	_a.cell_size = Vector2(p, p)
	_a.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_a.update()
	var r := ceili(raggio / p)
	for k in _n.y:
		for i in _n.x:
			var c := Vector2i(i, k)
			var m := _mondo(c)
			# le caselle a cavallo del bordo restano fuori
			var pieno := not zona.grow(0.001).encloses(Rect2(m - Vector2(p, p) * 0.5, Vector2(p, p)))
			for dk in range(-r, r + 1):
				for di in range(-r, r + 1):
					if Vector2(di, dk).length() * p <= raggio + 0.01 and ostacolo(m.x + di * p, m.y + dk * p):
						pieno = true
			if pieno:
				_a.set_point_solid(c)
			else:
				_libere.append(c)


func _mondo(c: Vector2i) -> Vector2:
	return (Vector2(_o + c) + Vector2(0.5, 0.5)) * GrigliaAnimali.PASSO


func _cella(p: Vector2) -> Vector2i:
	return Vector2i((p / GrigliaAnimali.PASSO).floor()) - _o


func libero(p: Vector2) -> bool:
	var c := _cella(p)
	return c.x >= 0 and c.y >= 0 and c.x < _n.x and c.y < _n.y and not _a.is_point_solid(c)


## Il punto libero più vicino a «p»
func vicino(p: Vector2) -> Vector2:
	if libero(p):
		return p
	var meglio := Vector2i.ZERO
	var d := INF
	for c in _libere:
		var q := _mondo(c).distance_squared_to(p)
		if q < d:
			d = q
			meglio = c
	return _mondo(meglio)


## Un punto libero a caso entro «r» metri da «attorno»
func a_caso(attorno: Vector2, r: float, minimo: float = 0.3) -> Vector2:
	for i in 24:
		var p := attorno + Vector2.from_angle(randf() * TAU) * lerpf(minimo, r, randf())
		if libero(p):
			return p
	return _mondo(_libere[randi() % _libere.size()])


## In linea retta si passa?
func dritto(a: Vector2, b: Vector2) -> bool:
	var n := int(a.distance_to(b) / (GrigliaAnimali.PASSO * 0.4)) + 1
	for i in n + 1:
		if not libero(a.lerp(b, float(i) / n)):
			return false
	return true


## I punti da toccare per andare da «da» a «a» (senza «da»)
func percorso(da: Vector2, a: Vector2) -> PackedVector2Array:
	var meta := vicino(a)
	if dritto(da, meta):
		return PackedVector2Array([meta])
	var celle := _a.get_id_path(_cella(vicino(da)), _cella(meta))
	var punti := PackedVector2Array()
	var qui := da
	var i := 0
	while i < celle.size():
		# il più lontano che si vede da qui
		var j := celle.size() - 1
		while j > i and not dritto(qui, _mondo(celle[j])):
			j -= 1
		qui = _mondo(celle[j])
		punti.append(qui)
		i = j + 1
	return punti
