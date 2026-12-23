class_name BarcheMare
extends MultiMeshInstance3D
## Tre gozzi alla fonda che dondolano: scafo appuntito ai due capi, banchi, remi e lanterna a poppa. Una maglia sola in
## tre copie (un disegno), ognuna col suo colore di fascia. La sera uno accende la lanterna (il mare la riflette).

## [x, z, prua in gradi, colore della fascia]; il primo ha la lanterna
const BARCHE := [
	[-28.0, 47.5, 62.0, Color("1f6fb5")],  # si vede dal belvedere anche sul telefono
	[-9.0, 68.0, 112.0, Color("b8352a")],
	[34.0, 58.0, 35.0, Color("2f7d55")],
]
const LUNGA := 4.8  ## metri
const LARGA := 1.75
const SEZIONI := 14
## Profilo di mezza sezione: [quota relativa al bordo (−1 = chiglia), larghezza relativa]
const PROFILO := [[0.0, 1.0], [-0.13, 1.0], [-0.3, 0.97], [-0.45, 0.92], [-0.62, 0.83], [-0.84, 0.56], [-1.0, 0.0]]
const ALTO := 0.78  ## dal bordo (0,48 sopra l'acqua) alla chiglia, a mezzo scafo
const BIANCO := Color("e9e4d6")
const LEGNO := Color("8a5f3a")
const FONDO := Color("7a2f22")

var _t := 0.0
var _pose: Array[Transform3D] = []  ## dove sta ogni gozzo adesso: rileggerlo dalla scheda grafica costa


func _ready() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	# senza colori d'istanza il renderer Compatibility azzera il COLOR dei vertici: li si accende, bianchi
	mm.use_colors = true
	mm.mesh = _gozzo()
	mm.instance_count = BARCHE.size()
	for i in BARCHE.size():
		mm.set_instance_color(i, Color.WHITE)
		var c: Color = BARCHE[i][3]
		mm.set_instance_custom_data(i, Color(c.r, c.g, c.b, 1.0 if i == 0 else 0.0))
	multimesh = mm
	dondola(0.0, 0.3)


## Ogni fotogramma: su e giù, rollio e un filo di giro attorno all'ormeggio
func dondola(delta: float, forza: float) -> void:
	_t += delta
	_pose.resize(BARCHE.size())
	var centri := PackedVector3Array()
	var raggi := PackedFloat32Array()
	for i in BARCHE.size():
		_pose[i] = posa(i, _t, forza)
		multimesh.set_instance_transform(i, _pose[i])
		centri.append(_pose[i].origin)
		raggi.append(LUNGA * 0.75)
	# tre barche lontane fra loro fanno un riquadro enorme: senza questo si disegnavano anche alle spalle
	var camera := get_viewport().get_camera_3d()
	if camera:
		visible = ScogliMare.in_vista(camera.get_frustum(), centri, raggi)


## La posa del gozzo `i` al tempo `t` con il mare mosso quanto `forza` (0…1)
static func posa(i: int, t: float, forza: float) -> Transform3D:
	var b: Array = BARCHE[i]
	var f := t * (1.15 + 0.13 * i) + i * 2.1
	var mosso := 0.4 + forza
	var giro := Basis(Vector3.UP, deg_to_rad(b[2]) + sin(t * 0.09 + i) * 0.12)
	giro = giro * Basis(Vector3.FORWARD, sin(f) * 0.055 * mosso) * Basis(Vector3.RIGHT, sin(f * 0.77 + 1.3) * 0.03 * mosso)
	return Transform3D(giro, Vector3(b[0], Quote.MARE_Y + sin(f * 0.91) * 0.06 * mosso, b[1]))


## Dove sta la lanterna accesa, nel mondo
func lanterna() -> Vector3:
	return _pose[0] * Vector3(0.0, 1.22, -LUNGA * 0.39)


## La prua guarda +Z. Colore nei vertici: alfa 0 = colore della fascia (dall'istanza), alfa 0,5 = vetro della lanterna
func _gozzo() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sezioni: Array[PackedVector3Array] = []
	for i in SEZIONI + 1:
		var u := float(i) / SEZIONI * 2.0 - 1.0  # −1 poppa, 1 prua
		var z := u * LUNGA * 0.5
		var largo := LARGA * 0.5 * pow(maxf(0.0, 1.0 - pow(absf(u), 2.4)), 0.72)
		var bordo := 0.48 + 0.3 * pow(absf(u), 3.0)  # il cavallino: su alle punte
		var fondo := bordo - ALTO - 0.3 * pow(absf(u), 3.0) + 0.42 * pow(absf(u), 8.0)
		var sez := PackedVector3Array()
		for p: Array in PROFILO:
			sez.append(Vector3(largo * p[1], lerpf(bordo, fondo, -p[0]), z))
		sezioni.append(sez)
	var fasce: Array[Color] = [Color(0, 0, 0, 0), BIANCO, BIANCO, Color(0, 0, 0, 0), FONDO, FONDO]
	for i in SEZIONI:
		var a := sezioni[i]
		var b := sezioni[i + 1]
		for k in PROFILO.size() - 1:
			# fuori, dai due lati, a spigoli morbidi
			_quad(st, a[k], a[k + 1], b[k + 1], b[k], fasce[k], 0)
			_quad(st, _specchio(a[k]), _specchio(b[k]), _specchio(b[k + 1]), _specchio(a[k + 1]), fasce[k], 0)
		# il capodibanda di legno e il dentro, più stretto e scuro, col pagliolo in basso
		var ai := Vector3(maxf(0.0, a[0].x - 0.1), a[0].y, a[0].z)
		var bi := Vector3(maxf(0.0, b[0].x - 0.1), b[0].y, b[0].z)
		var af := Vector3(ai.x * 0.72, a[0].y - 0.42, a[0].z)
		var bf := Vector3(bi.x * 0.72, b[0].y - 0.42, b[0].z)
		for lato in 2:
			var v := func(p: Vector3) -> Vector3: return p if lato == 0 else _specchio(p)
			var q: Array = [[a[0], b[0], bi, ai, LEGNO], [ai, bi, bf, af, BIANCO.darkened(0.25)],
				[af, bf, Vector3(0, bf.y, bf.z), Vector3(0, af.y, af.z), LEGNO.darkened(0.3)]]
			for f: Array in q:
				if lato == 0:
					_quad(st, v.call(f[0]), v.call(f[1]), v.call(f[2]), v.call(f[3]), f[4])
				else:
					_quad(st, v.call(f[0]), v.call(f[3]), v.call(f[2]), v.call(f[1]), f[4])
	# tre banchi, due remi appoggiati di traverso, il palo di poppa con la lanterna
	for z: float in [-0.9, 0.15, 1.15]:
		var u := z / (LUNGA * 0.5)
		var largo := LARGA * 0.5 * pow(1.0 - pow(absf(u), 2.4), 0.72) - 0.08
		_cassa(st, Vector3(0, 0.36, z), Vector3(largo * 2.0, 0.07, 0.24), LEGNO)
	for lato: float in [-1.0, 1.0]:
		_cassa(st, Vector3(lato * 0.36, 0.43, -0.1), Vector3(0.07, 0.05, 2.7), LEGNO.lightened(0.15))
		_cassa(st, Vector3(lato * 0.36, 0.43, -1.6), Vector3(0.17, 0.03, 0.55), LEGNO.lightened(0.15))
	_cassa(st, Vector3(0, 0.86, -LUNGA * 0.39), Vector3(0.06, 0.6, 0.06), LEGNO.darkened(0.2))
	_cassa(st, Vector3(0, 1.22, -LUNGA * 0.39), Vector3(0.17, 0.2, 0.17), Color(1.0, 0.82, 0.5, 0.5))
	_cassa(st, Vector3(0, 1.34, -LUNGA * 0.39), Vector3(0.21, 0.05, 0.21), Color("2a2a2c"))
	# le due ruote (i legni a punta) di prua e di poppa
	for verso: float in [-1.0, 1.0]:
		_cassa(st, Vector3(0, 0.62, verso * LUNGA * 0.5), Vector3(0.09, 0.5, 0.1), Color(0, 0, 0, 0))
	st.generate_normals()
	return st.commit()


static func _specchio(p: Vector3) -> Vector3:
	return Vector3(-p.x, p.y, p.z)


## Quattro angoli in senso orario visti da fuori; `gruppo` −1 = spigoli vivi, 0 = liscio coi vicini
static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, colore: Color, gruppo := -1) -> void:
	for t: Array in [[a, b, c], [a, c, d]]:
		if ((t[2] - t[0]) as Vector3).cross(t[1] - t[0]).length_squared() < 1e-9:
			continue
		st.set_smooth_group(gruppo)
		st.set_color(colore)
		for v: Vector3 in t:
			st.add_vertex(v)


static func _cassa(st: SurfaceTool, centro: Vector3, misura: Vector3, colore: Color) -> void:
	var m := misura * 0.5
	for asse in 3:
		for verso: float in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[asse] = verso
			var u := Vector3.ZERO
			u[(asse + 1) % 3] = 1.0
			var v := n.cross(u)
			var c := centro + n * m[asse]
			var du := u * m[(asse + 1) % 3]
			var dv := v * m[(asse + 2) % 3]
			# ordine orario guardando la faccia da fuori
			_quad(st, c - du - dv, c - du + dv, c + du + dv, c + du - dv, colore)
