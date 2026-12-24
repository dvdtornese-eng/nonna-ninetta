extends RefCounted
## Il fazzoletto in testa, annodato dietro sulla nuca (sul viso non passa niente): lo mette quando piove e sta all'aperto. È una maglia fatta qui,
## tagliata sulla forma della sua testa (capelli e crocchia compresi) e legata all'osso della testa come la pelle,
## così la segue in ogni gesto senza conti a ogni fotogramma.

const GRIGLIA_GIRO := 32  ## spicchi intorno all'asse del viso
const GRIGLIA_FONDO := 12  ## anelli dal bordo alla nuca
const ARIA := 0.011  ## m fra i capelli e la stoffa (meno, e le ciocche bucano fra un vertice e l'altro)
const CENTRO := Vector3(0.0, 1.565, -0.005)  ## il mezzo della testa nella posa di riposo (m del modello)
const VISO := Vector3(0.0, -0.196, 0.981)  ## l'asse del viso: avanti e un poco in giù
const FONDO := Color(0.30, 0.07, 0.09)  ## rosso vinaccia: si vede sui capelli neri e sul vestito grigio
const POIS := Color(0.80, 0.72, 0.58)

var maglia: MeshInstance3D

var _bin: PackedFloat32Array
var _su: Vector3
var _lato: Vector3
var _vert := PackedVector3Array()
var _norm := PackedVector3Array()
var _uv := PackedVector2Array()
var _idx := PackedInt32Array()


## null se il modello non ha testa o pelle da cui partire
func prepara(scheletro: Skeleton3D) -> MeshInstance3D:
	var corpo: MeshInstance3D = null
	for m: MeshInstance3D in scheletro.find_children("*", "MeshInstance3D", true, false):
		if m.skin and m.mesh:
			corpo = m
			break
	var testa := scheletro.find_bone("mixamorig_Head")
	if not corpo or testa < 0:
		return null
	var legame := -1
	for i in corpo.skin.get_bind_count():
		if corpo.skin.get_bind_name(i) == &"mixamorig_Head" or corpo.skin.get_bind_bone(i) == testa:
			legame = i
	if legame < 0:
		return null
	_su = (Vector3.UP - VISO * VISO.y).normalized()
	_lato = _su.cross(VISO)
	_misura(corpo.mesh.surface_get_arrays(0), legame)
	_cuffia()
	_nodo()
	maglia = MeshInstance3D.new()
	maglia.name = "Fazzoletto"
	maglia.mesh = _monta(legame)
	maglia.material_override = _stoffa()
	if Preferenze.leggera():
		maglia.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	maglia.skin = corpo.skin
	scheletro.add_child(maglia)
	maglia.skeleton = NodePath("..")  # senza, la maglia resta ferma nella posa di riposo
	maglia.custom_aabb = maglia.mesh.get_aabb().grow(0.8)
	return maglia


## quanto sporge la testa in ogni direzione (a caselle)
func _misura(dati: Array, legame: int) -> void:
	_bin = PackedFloat32Array()
	_bin.resize(GRIGLIA_GIRO * (GRIGLIA_FONDO + 8))
	var v: PackedVector3Array = dati[Mesh.ARRAY_VERTEX]
	var ossa: PackedInt32Array = dati[Mesh.ARRAY_BONES]
	var pesi: PackedFloat32Array = dati[Mesh.ARRAY_WEIGHTS]
	@warning_ignore("integer_division")
	var per := ossa.size() / v.size()
	var righe := GRIGLIA_FONDO + 8
	for i in v.size():
		var peso := 0.0
		for k in per:
			if ossa[i * per + k] == legame:
				peso += pesi[i * per + k]
		if peso < 0.5:
			continue
		var d := v[i] - CENTRO
		var r := d.length()
		d /= maxf(r, 0.001)
		var fondo := acos(clampf(d.dot(VISO), -1.0, 1.0))
		var giro := atan2(d.dot(_lato), d.dot(_su))
		var c := posmod(roundi(giro / TAU * GRIGLIA_GIRO), GRIGLIA_GIRO)
		var f := clampi(int(fondo / PI * righe), 0, righe - 1)
		_bin[f * GRIGLIA_GIRO + c] = maxf(_bin[f * GRIGLIA_GIRO + c], r)


func _raggio(giro: float, fondo: float) -> float:
	var righe := GRIGLIA_FONDO + 8
	var c := roundi(giro / TAU * GRIGLIA_GIRO)
	var f := clampi(int(fondo / PI * righe), 0, righe - 1)
	var largo := GRIGLIA_GIRO / 2 if f >= righe - 2 else 1  # in fondo gli spicchi si stringono in un punto
	var r := 0.0
	for df in [-1, 0, 1]:
		for dc in range(-largo, largo + 1):
			r = maxf(r, _bin[clampi(f + df, 0, righe - 1) * GRIGLIA_GIRO + posmod(c + dc, GRIGLIA_GIRO)])
	return (r if r > 0.04 else 0.09) + ARIA


## dove comincia la stoffa: sopra l'attaccatura in fronte, davanti alle orecchie di lato, sotto la crocchia dietro
static func _bordo(giro: float) -> float:
	var c := cos(giro)
	if c >= 0.0:
		return lerpf(deg_to_rad(74.0), deg_to_rad(54.0), c)
	return lerpf(deg_to_rad(74.0), deg_to_rad(132.0), smoothstep(0.0, 1.0, -c))


func _direzione(giro: float, fondo: float) -> Vector3:
	return VISO * cos(fondo) + (_su * cos(giro) + _lato * sin(giro)) * sin(fondo)


func _cuffia() -> void:
	var colonne := GRIGLIA_GIRO + 1
	for f in GRIGLIA_FONDO + 1:
		for c in colonne:
			var giro := TAU * (c % GRIGLIA_GIRO) / GRIGLIA_GIRO
			var fondo := lerpf(_bordo(giro), PI, float(f) / GRIGLIA_FONDO)
			var d := _direzione(giro, fondo)
			var r := maxf(_raggio(giro, fondo), (_raggio(giro - 0.2, fondo) + _raggio(giro + 0.2, fondo)) * 0.5)
			if f == 0:
				r += 0.003  # l'orlo un poco staccato
			_vert.append(CENTRO + d * r)
			_norm.append(d)
			_uv.append(_disegno(CENTRO + d * r))
	for f in GRIGLIA_FONDO:
		for c in GRIGLIA_GIRO:
			var a := f * colonne + c
			_idx.append_array([a, a + colonne, a + colonne + 1, a, a + colonne + 1, a + 1])


## i pallini si aprono a ventaglio dal mezzo della stoffa (in alto verso la nuca): così restano tondi quasi ovunque
func _disegno(p: Vector3) -> Vector2:
	var mezzo := _direzione(0.0, deg_to_rad(125.0))
	var d := (p - CENTRO).normalized()
	var fianco := _lato
	var lungo := mezzo.cross(fianco)
	var piatto := Vector2(d.dot(fianco), d.dot(lungo)).normalized()
	return piatto * mezzo.angle_to(d) * 0.1 * 38.0


## sulla nuca, sotto la crocchia: la punta del triangolo che pende, il nodo e i due capi
func _nodo() -> void:
	var dietro := _direzione(PI, _bordo(PI))
	var nuca := CENTRO + dietro * (_raggio(PI, _bordo(PI)) + 0.004)
	_striscia(PackedVector3Array([nuca + Vector3(0.0, 0.012, 0.0), nuca + Vector3(0.0, -0.024, -0.016),
		nuca + Vector3(0.0, -0.066, -0.02)]), 0.085, 0.006)
	_striscia(PackedVector3Array([nuca + Vector3(-0.018, 0.0, -0.012), nuca + Vector3(0.0, -0.002, -0.022),
		nuca + Vector3(0.018, 0.0, -0.012)]), 0.02, 0.02)
	for segno: float in [-1.0, 1.0]:
		_striscia(PackedVector3Array([nuca + Vector3(segno * 0.008, -0.004, -0.02),
			nuca + Vector3(segno * 0.034, -0.026, -0.028), nuca + Vector3(segno * 0.052, -0.06, -0.026)]), 0.022, 0.008)


func _striscia(strada: PackedVector3Array, largo: float, in_fondo: float) -> void:
	var primo := _vert.size()
	for i in strada.size():
		var avanti := (strada[mini(i + 1, strada.size() - 1)] - strada[maxi(i - 1, 0)]).normalized()
		var fuori := strada[i] - Vector3(0.0, strada[i].y + 0.03, -0.01)
		var lato := avanti.cross(fuori).normalized()
		var meta := lerpf(largo, in_fondo, float(i) / (strada.size() - 1)) * 0.5
		for s: float in [-1.0, 1.0]:
			_vert.append(strada[i] + lato * meta * s)
			_norm.append(fuori.normalized())
			_uv.append(_disegno(_vert[-1]))
	for i in strada.size() - 1:
		var a := primo + i * 2
		_idx.append_array([a, a + 2, a + 3, a, a + 3, a + 1])


func _monta(legame: int) -> ArrayMesh:
	var ossa := PackedInt32Array()
	var pesi := PackedFloat32Array()
	ossa.resize(_vert.size() * 4)
	pesi.resize(_vert.size() * 4)
	for i in _vert.size():
		ossa[i * 4] = legame
		pesi[i * 4] = 1.0
	var dati := []
	dati.resize(Mesh.ARRAY_MAX)
	dati[Mesh.ARRAY_VERTEX] = _vert
	dati[Mesh.ARRAY_NORMAL] = _norm
	dati[Mesh.ARRAY_TEX_UV] = _uv
	dati[Mesh.ARRAY_BONES] = ossa
	dati[Mesh.ARRAY_WEIGHTS] = pesi
	dati[Mesh.ARRAY_INDEX] = _idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dati)
	return am


## cotone rosso scuro a puntini chiari, con la trama
static func _stoffa() -> StandardMaterial3D:
	var img := Image.create_empty(32, 32, false, Image.FORMAT_RGB8)
	for x in 32:
		for y in 32:
			var trama := 0.93 + 0.07 * float((x + y) % 2)
			var d := Vector2(x - 8, y - 8).length()
			d = minf(d, Vector2(x - 24, y - 24).length())
			img.set_pixel(x, y, POIS if d < 2.2 else FONDO * trama)
	img.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.roughness = 1.0
	m.metallic_specular = 0.1
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m
