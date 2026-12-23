class_name ContattoCasa
extends RefCounted
## Le ombre di contatto dei mobili, senza luci né disegni in più: una piantina della casa (5 cm a punto) che
## lo shader di superficie legge. R scurisce il pavimento, G i ripiani, B dice a che quota sta il ripiano.
## Si disegna una volta, dalle scatole degli oggetti, prima che gli arredi vengano uniti.

const DA := Vector2(-8.8, -2.9)  ## l'angolo della piantina, locale della casa
const LATI := Vector2(18.4, 5.8)  ## metri coperti (gli stessi numeri stanno nello shader)
const PUNTI := Vector2i(368, 116)
const RIPIANO := Vector2(0.68, 1.1)  ## fra queste quote un oggetto piccolo sta su un tavolo o una mensola


## `radice` è il modello degli interni: le sue maglie sono ancora una per oggetto
static func disegna(radice: Node3D) -> ImageTexture:
	var dati := PackedByteArray()
	dati.resize(PUNTI.x * PUNTI.y * 3)
	for nodo: MeshInstance3D in radice.find_children("*", "MeshInstance3D", true, false):
		if str(nodo.name).begins_with("guscio_") or str(nodo.name) == "Vedute":
			continue
		var t := nodo.transform
		var su := nodo.get_parent()
		while su != radice and su is Node3D:
			t = (su as Node3D).transform * t
			su = su.get_parent()
		var c := t * nodo.mesh.get_aabb()
		var largo := maxf(c.size.x, c.size.z)
		var area := Rect2(c.position.x, c.position.z, c.size.x, c.size.z)
		if c.position.y < 0.07 and c.size.y > 0.08 and largo < 2.6:
			# ciò che poggia a terra: fitta sotto le cose basse, leggera e sfumata sotto tavoli e sedie
			var basso := c.size.y < 0.6
			_stendi(dati, 0, area.grow(-0.02 if basso else -0.08), 0.13 if basso else 0.22, 0.75 if basso else 0.5, -1.0)
		elif c.position.y > RIPIANO.x and c.position.y < RIPIANO.y and largo < 0.7 and c.size.y > 0.025:
			_stendi(dati, 1, area.grow(-largo * 0.18), 0.06, 0.6, c.position.y)
	return ImageTexture.create_from_image(Image.create_from_data(PUNTI.x, PUNTI.y, false, Image.FORMAT_RGB8, dati))


## Un rettangolo sfumato: `morbido` metri di sfumatura, `forza` 0…1; resta il più scuro di quelli che si toccano
static func _stendi(dati: PackedByteArray, canale: int, area: Rect2, morbido: float, forza: float, quota: float) -> void:
	var passo := LATI / Vector2(PUNTI)
	var fuori := area.grow(morbido)
	var da := Vector2i(((fuori.position - DA) / passo).floor()).clamp(Vector2i.ZERO, PUNTI - Vector2i.ONE)
	var a := Vector2i(((fuori.end - DA) / passo).ceil()).clamp(Vector2i.ZERO, PUNTI - Vector2i.ONE)
	var mezzo := area.size * 0.5
	var centro := area.get_center()
	for y in range(da.y, a.y + 1):
		for x in range(da.x, a.x + 1):
			var p := DA + (Vector2(x, y) + Vector2(0.5, 0.5)) * passo
			var q := (p - centro).abs() - mezzo
			var d := Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0)
			var k := forza * (1.0 - smoothstep(-morbido, morbido, d))
			var i := (y * PUNTI.x + x) * 3
			# la quota si scrive un poco oltre l'ombra, così il filtro non la mescola con lo zero
			if quota >= 0.0 and d < morbido:
				dati[i + 2] = roundi(quota * 0.5 * 255.0)
			dati[i + canale] = maxi(dati[i + canale], roundi(k * 255.0))
