extends Node3D
## Le bestie in aria: rondini sull'aia (primavera ed estate), gabbiani verso il mare, farfalle sull'orto e sui
## vasi, lucciole nelle notti d'estate. Un disegno per specie, il movimento è tutto negli shader.

var _rondini: MultiMeshInstance3D
var _gabbiani: MultiMeshInstance3D
var _farfalle: MultiMeshInstance3D
var _lucciole: MultiMeshInstance3D
var _controllo := 0.0


func _ready() -> void:
	var leggera := Preferenze.leggera()
	var r := RandomNumberGenerator.new()
	r.seed = 11
	_rondini = _stormo(_maglia_uccello(Color(0.04, 0.05, 0.09), Color(0.75, 0.7, 0.62), 0.17, 0.2, true),
		{"battito": 17.0, "ampiezza": 0.8, "planata": 0.55, "zigzag": 0.18, "schiaccia": 0.65})
	_posa(_rondini, 6 if leggera else 12, func(i: int) -> Array:
		return [Vector3(r.randf_range(-4.0, 14.0), r.randf_range(6.0, 11.0), r.randf_range(-22.0, 4.0)),
			Color(r.randf(), r.randf_range(5.0, 12.0), r.randf_range(5.5, 8.0), r.randf_range(0.5, 1.6))])
	_gabbiani = _stormo(_maglia_uccello(Color(0.82, 0.83, 0.86), Color(0.95, 0.94, 0.9), 0.62, 0.42, false),
		{"battito": 4.5, "ampiezza": 0.45, "planata": 0.72, "zigzag": 0.08, "schiaccia": 0.8})
	_posa(_gabbiani, 3 if leggera else 5, func(i: int) -> Array:
		return [Vector3(r.randf_range(-20.0, 30.0), r.randf_range(5.0, 12.0), r.randf_range(48.0, 66.0)),
			Color(r.randf(), r.randf_range(8.0, 16.0), r.randf_range(2.5, 4.0), r.randf_range(0.4, 1.2))])
	_farfalle = _stormo(_maglia_farfalla(), {"battito": 19.0, "ampiezza": 1.25, "planata": 0.08, "zigzag": 0.6, "schiaccia": 0.9})
	var fiori := [Vector3(-14.0, 0.9, 1.0), Vector3(-22.0, 0.9, 0.0), Vector3(-2.6, 0.8, 2.6), Vector3(3.6, 0.7, 4.3), Vector3(-7.0, 0.8, 3.6), Vector3(12.0, 0.8, 27.0)]
	_posa(_farfalle, 7 if leggera else 14, func(i: int) -> Array:
		var c: Vector3 = fiori[i % fiori.size()]
		return [Vector3(c.x, Quote.altezza(c.x, c.z) + r.randf_range(0.45, 1.0), c.z),
			Color(r.randf(), r.randf_range(0.5, 1.4), r.randf_range(0.35, 0.6), r.randf_range(0.12, 0.3))])
	_lucciole = _stormo(_quadro(), {})
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://animali/lucciole.gdshader")
	_lucciole.material_override = sm
	## poche e lontane: l'orto, gli ulivi e la costa, mai sull'aia
	var zone := [Rect2(-24.0, -4.0, 14.0, 10.0), Rect2(-6.0, 12.0, 12.0, 12.0), Rect2(15.0, 6.0, 10.0, 12.0), Rect2(-2.0, 25.5, 20.0, 6.0)]
	_posa(_lucciole, 28 if leggera else 48, func(i: int) -> Array:
		var z: Rect2 = zone[i % zone.size()]
		var x := r.randf_range(z.position.x, z.end.x)
		var zz := r.randf_range(z.position.y, z.end.y)
		return [Vector3(x, Quote.altezza(x, zz) + r.randf_range(0.3, 1.7), zz), Color(r.randf(), r.randf(), r.randf(), r.randf())])
	_aggiorna()


func _process(delta: float) -> void:
	_controllo -= delta
	if _controllo <= 0.0:
		_controllo = 0.5
		_aggiorna()


func _aggiorna() -> void:
	var piove := Ambiente.tempo == &"pioggia"
	var calda := Ambiente.stagione in [&"primavera", &"estate"]
	var giorno := Ambiente.giorno_k > 0.25
	_rondini.visible = giorno and calda and not piove
	_gabbiani.visible = giorno and not piove
	_farfalle.visible = giorno and calda and not piove
	_lucciole.visible = Ambiente.stagione == &"estate" and Ambiente.notte_k > 0.4 and not piove
	visible = not Preferenze.calmo()  # movimento ridotto: in aria non si muove niente
	if _lucciole.visible:
		(_lucciole.material_override as ShaderMaterial).set_shader_parameter(&"forza", smoothstep(0.4, 0.9, Ambiente.notte_k))


func _stormo(maglia: Mesh, parametri: Dictionary) -> MultiMeshInstance3D:
	var m := MultiMeshInstance3D.new()
	m.multimesh = MultiMesh.new()
	m.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	m.multimesh.use_custom_data = true
	# senza colori d'istanza il renderer Compatibility passa COLOR nero: li accendo e li lascio bianchi
	m.multimesh.use_colors = true
	m.multimesh.mesh = maglia
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not parametri.is_empty():
		var sm := ShaderMaterial.new()
		sm.shader = preload("res://animali/volo.gdshader")
		for k: String in parametri:
			sm.set_shader_parameter(k, parametri[k])
		m.material_override = sm
	add_child(m)
	return m


func _posa(m: MultiMeshInstance3D, quante: int, che: Callable) -> void:
	var mm := m.multimesh
	mm.instance_count = quante
	var tutto := AABB()
	for i in quante:
		var d: Array = che.call(i)
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, d[0]))
		mm.set_instance_custom_data(i, d[1])
		mm.set_instance_color(i, Color.WHITE)
		var a := AABB(d[0], Vector3.ZERO).grow(22.0)
		tutto = a if i == 0 else tutto.merge(a)
	# lo shader le porta lontano dall'origine dell'istanza: il riquadro va detto a mano
	m.custom_aabb = tutto


## Uccello in pochi triangoli: corpo affusolato, ali a freccia, coda (a forbice per la rondine)
func _maglia_uccello(dorso: Color, ventre: Color, apertura: float, lungo: float, forcuta: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var l := lungo * 0.5
	var g := lungo * 0.11
	var testa := Vector3(0, 0, l)
	var coda := Vector3(0, 0, -l * 0.6)
	var sx := Vector3(-g, 0, l * 0.3)
	var dx := Vector3(g, 0, l * 0.3)
	var su := Vector3(0, g * 0.8, l * 0.25)
	var giu := Vector3(0, -g, l * 0.2)
	for t: Array in [[testa, su, sx], [testa, dx, su], [sx, su, coda], [su, dx, coda]]:
		_tri(st, t[0], t[1], t[2], dorso)
	for t: Array in [[testa, sx, giu], [testa, giu, dx], [sx, coda, giu], [giu, coda, dx]]:
		_tri(st, t[0], t[1], t[2], ventre)
	for s: float in [-1.0, 1.0]:
		var radice := Vector3(s * g * 0.6, 0, l * 0.45)
		var dietro := Vector3(s * g * 0.6, 0, -l * 0.1)
		var gomito := Vector3(s * apertura * 0.5, 0, l * 0.32)
		var gomito_d := Vector3(s * apertura * 0.45, 0, -l * 0.08)
		var punta := Vector3(s * apertura, 0, -l * 0.35)
		_tri(st, radice, gomito, dietro, dorso)
		_tri(st, dietro, gomito, gomito_d, dorso)
		_tri(st, gomito, punta, gomito_d, dorso.darkened(0.4))
		var fine := Vector3(s * lungo * (0.2 if forcuta else 0.14), 0, -l * (1.4 if forcuta else 1.05))
		_tri(st, coda + Vector3(0, 0, l * 0.3), coda, fine, dorso)
	return st.commit()


func _maglia_farfalla() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var giallo := Color(0.85, 0.62, 0.08)
	var bordo := Color(0.12, 0.07, 0.03)
	for s: float in [-1.0, 1.0]:
		var c := Vector3(s * 0.004, 0, 0)
		var a := Vector3(s * 0.038, 0, 0.038)
		var b := Vector3(s * 0.045, 0, 0.008)
		var d := Vector3(s * 0.03, 0, -0.03)
		var e := Vector3(s * 0.01, 0, -0.03)
		_tri(st, c + Vector3(0, 0, 0.012), a, b, giallo)
		_tri(st, a, a + Vector3(s * 0.008, 0, -0.012), b, bordo)
		_tri(st, c, b, d, giallo.darkened(0.12))
		_tri(st, c, d, e, giallo.darkened(0.25))
		_tri(st, Vector3(0, 0, 0.022), Vector3(s * 0.003, 0, 0), Vector3(0, 0, -0.022), bordo)
	return st.commit()


## Le normali sono tutte in su: le facce si vedono da sopra e da sotto con la stessa luce
func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	for v: Vector3 in [a, b, c]:
		st.set_color(col)
		st.set_normal(Vector3.UP)
		st.add_vertex(v)


func _quadro() -> Mesh:
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	return q
