class_name ContattoCasa
extends RefCounted
## Le ombre di contatto dei mobili, senza luci né disegni in più: una piantina della casa (5 cm a punto) che
## lo shader di superficie legge. R scurisce il pavimento, G i ripiani, B dice a che quota sta il ripiano.
## Si disegna una volta, dalle scatole degli oggetti, prima che gli arredi vengano uniti.

const DA := Vector2(-8.8, -2.9)  ## l'angolo della piantina, locale della casa
const LATI := Vector2(18.4, 5.8)  ## metri coperti (gli stessi numeri stanno nello shader)
const PUNTI := Vector2i(368, 116)
const RIPIANO := Vector2(0.68, 1.1)  ## fra queste quote un oggetto piccolo sta su un tavolo o una mensola
const PIEDE := 0.035  ## m: i vertici fin qui sopra la base di un mobile sono i suoi piedi
## ciò che sta a terra ma non è un pezzo del modello (dettagli_*.gd) o è murato nel guscio: [x, z, mezzo x, mezzo z]
const FATTI_A_MANO := [
	[2.65, -2.43, 0.36, 0.2], [2.6, -1.9, 0.2, 0.2], [1.45, -2.42, 0.13, 0.13], [-3.33, 2.55, 0.18, 0.18],  # catasta, cesta, secchio, sacco
	[-3.38, 2.1, 0.13, 0.13], [3.18, 2.42, 0.22, 0.22], [-1.45, -2.42, 0.26, 0.26], [-2.2, 2.56, 0.5, 0.24],  # orci, capasa, pila
	[-1.3, 2.5, 0.1, 0.07], [8.0, 1.9, 0.17, 0.17], [-4.55, -0.8, 0.34, 0.34], [-4.55, -1.55, 0.34, 0.34],  # scopa, pomodori, cassette
	[-7.9, -0.85, 0.34, 0.34], [-4.4, 1.15, 0.15, 0.15], [-6.05, -2.3, 0.36, 0.36], [-4.55, 2.33, 0.22, 0.22],  # tino, aglio, capase
	[-4.32, -2.38, 0.18, 0.18], [4.35, -2.38, 0.19, 0.19]]  # damigiana, limoni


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
			_stendi(dati, 0, area.grow(-0.02 if basso else -0.04), 0.14 if basso else 0.24, 0.85 if basso else 0.62, -1.0)
			if not basso:
				_piedi(dati, nodo, t, c.position.y)
		elif c.position.y > RIPIANO.x and c.position.y < RIPIANO.y and largo < 0.7 and c.size.y > 0.025:
			_stendi(dati, 1, area.grow(-largo * 0.18), 0.06, 0.6, c.position.y)
	for f: Array in FATTI_A_MANO:
		var mezzo := Vector2(f[2], f[3])
		var area := Rect2(Vector2(f[0], f[1]) - mezzo, mezzo * 2.0)
		_stendi(dati, 0, area, 0.18, 0.6, -1.0)  # l'alone largo
		_stendi(dati, 0, area.grow(-0.04), 0.06, 0.9, -1.0)  # il buio dove tocca
	return ImageTexture.create_from_image(Image.create_from_data(PUNTI.x, PUNTI.y, false, Image.FORMAT_RGB8, dati))


## Un'ombra piccola e scura sotto ogni piede (sedie, tavoli, credenze): senza, i mobili alti parevano sospesi
static func _piedi(dati: PackedByteArray, nodo: MeshInstance3D, t: Transform3D, base: float) -> void:
	var gia := {}
	var passo := LATI / Vector2(PUNTI)
	for i in nodo.mesh.get_surface_count():
		var v: PackedVector3Array = nodo.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
		for p in v:
			var q := t * p
			if q.y > base + PIEDE:
				continue
			var cella := Vector2i(((Vector2(q.x, q.z) - DA) / passo).floor())
			if gia.has(cella):
				continue
			gia[cella] = true
			_stendi(dati, 0, Rect2(Vector2(q.x, q.z), Vector2.ZERO).grow(0.015), 0.07, 0.85, -1.0)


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
