extends RefCounted
## Il cibo di una ricetta: una maglia sola a colori per vertice (un disegno solo), poche centinaia di triangoli.
## La forma segue il genere del disegno sulla scheda (`DisegnoPiatto.genere`) e il nome; i colori sono della ricetta.

const FONDO := 0.016  ## m: il fondo del piatto, sopra la sua base
const PASTA := Color("ecca74")
const COCCIO := Color("a85a32")
const LUNGHE := ["tria", "sagne", "tagliatell", "spaghett", "linguin", "maccher", "fettucc", "vermicell", "pici"]

var _st := SurfaceTool.new()
var _caso := RandomNumberGenerator.new()
var _colori: Array = []
var _nome := ""
var _primitive: Dictionary = {}  ## chiave → array della primitiva

func maglia(r: Dictionary) -> ArrayMesh:
	_nome = (str(r.get("slug", "")) + " " + str(r.get("titolo", ""))).to_lower()
	_colori = r.get("colori", []) if r.get("colori") is Array else []
	_caso.seed = str(r.get("slug", "orecchiette")).hash()
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if r.is_empty():
		_orecchiette(Color("a82a12"))
	else:
		match str(r.get("categoria", "")):
			"bevande": _bicchiere()
			"salse": _ciotola()
			"risotti": _riso()
			_:
				match DisegnoPiatto.genere(r):
					&"zuppa": _zuppa()
					&"pasta": _pasta()
					&"pesce": _pesce()
					&"carne": _carne()
					&"dolce": _dolce()
					&"pane": _pane()
					&"fritto": _fritto()
					&"conserva": _barattolo()
					_: _verdura()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.5
	m.cull_mode = BaseMaterial3D.CULL_DISABLED  # la scodella e il bicchiere si vedono anche da dentro
	_st.set_material(m)
	return _st.commit()

func _dice(parole: Array) -> bool:
	return parole.any(func(p: String) -> bool: return p in _nome)

func _colore(i: int, altrimenti: String) -> Color:
	return Color.from_string(str(_colori[i]), Color(altrimenti)) if i < _colori.size() else Color(altrimenti)

## il colore del condimento: il primo della ricetta che non sia quello della pasta né bianco
func _sugo() -> Color:
	for i in _colori.size():
		var c := _colore(i, "#a82a12")
		if c.s > 0.35 and (c.h < 0.08 or c.h > 0.17):
			return c
	return Color("b8862e")

func _aggiungi(dati: Array, t: Transform3D, colore: Color) -> void:
	var v: PackedVector3Array = dati[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = dati[Mesh.ARRAY_NORMAL]
	var per_le_normali := t.basis.inverse().transposed()
	var lineare := colore.srgb_to_linear()
	for k: int in dati[Mesh.ARRAY_INDEX]:
		_st.set_color(lineare)
		_st.set_normal((per_le_normali * n[k]).normalized())
		_st.add_vertex(t * v[k])

func _colore_vario(c: Color, quanto := 0.1) -> Color:
	return c.darkened(_caso.randf() * quanto).lightened(_caso.randf() * quanto)

## un ovale di mezze misure «misura», girato di «a» e un poco inclinato
func _palla(dove: Vector3, misura: Vector3, colore: Color, a := 0.0, storto := 0.0) -> void:
	if not _primitive.has("palla"):
		var s := SphereMesh.new()
		s.radius = 1.0
		s.height = 2.0
		s.radial_segments = 7
		s.rings = 2
		_primitive.palla = s.get_mesh_arrays()
	var giro := Basis.from_euler(Vector3(_caso.randf_range(-storto, storto), a, _caso.randf_range(-storto, storto)))
	_aggiungi(_primitive.palla, Transform3D(giro.scaled_local(misura), dove), colore)

## un tronco di cono appoggiato a «base»; senza coperchio è una scodella
func _tronco(base: Vector3, sotto: float, sopra: float, alto: float, colore: Color, coperchio := true) -> void:
	var c := CylinderMesh.new()
	c.bottom_radius = sotto
	c.top_radius = sopra
	c.height = alto
	c.radial_segments = 16
	c.rings = 0
	c.cap_top = coperchio
	_aggiungi(c.get_mesh_arrays(), Transform3D(Basis.IDENTITY, base + Vector3(0, alto / 2.0, 0)), colore)

func _ciambella(dove: Vector3, raggio: float, grosso: float, colore: Color, storto := 0.0) -> void:
	var t := TorusMesh.new()
	t.inner_radius = raggio - grosso
	t.outer_radius = raggio + grosso
	t.rings = 12
	t.ring_segments = 5
	var giro := Basis.from_euler(Vector3(_caso.randf_range(-storto, storto), 0.0, _caso.randf_range(-storto, storto)))
	_aggiungi(t.get_mesh_arrays(), Transform3D(giro, dove), colore)

## un punto a caso entro «raggio», sul fondo del piatto più «su»
func _sparso(raggio: float, su := 0.0) -> Vector3:
	var r := sqrt(_caso.randf()) * raggio
	var a := _caso.randf() * TAU
	return Vector3(r * cos(a), FONDO + su, r * sin(a))

## un mucchio: più alto in mezzo
func _mucchio(quanti: int, raggio: float, alto: float, misura: Vector3, colore: Color, storto := 0.5) -> void:
	for i in quanti:
		var p := _sparso(raggio)
		p.y += misura.y * 0.5 + (1.0 - Vector2(p.x, p.z).length() / raggio) * alto * _caso.randf_range(0.4, 1.0)
		_palla(p, misura, _colore_vario(colore), _caso.randf() * TAU, storto)

func _foglie(quante: int, raggio: float, su: float, colore := Color("2f6b1c")) -> void:
	for i in quante:
		_palla(_sparso(raggio, su), Vector3(0.018, 0.0025, 0.01), _colore_vario(colore), _caso.randf() * TAU, 0.35)

func _orecchiette(sugo: Color) -> void:
	for i in 32:
		var p := _sparso(0.07)
		p.y += (0.07 - Vector2(p.x, p.z).length()) * 0.35 * _caso.randf()
		_palla(p, Vector3(0.017, 0.007, 0.014), PASTA.lerp(sugo, _caso.randf_range(0.1, 0.75)), _caso.randf() * TAU, 0.5)
	_foglie(2, 0.015, 0.032)

func _pasta() -> void:
	var sugo := _sugo()
	if _dice(["gnocch"]):
		_mucchio(26, 0.062, 0.022, Vector3(0.015, 0.011, 0.012), PASTA.lightened(0.15), 0.8)
		_mucchio(9, 0.045, 0.034, Vector3(0.011, 0.005, 0.01), sugo)
		_foglie(2, 0.02, 0.04)
	elif _dice(["lasagn", "timball", "pasticcio"]):
		for strato in 4:
			_tronco(Vector3(0, FONDO + strato * 0.011, 0), 0.062, 0.06, 0.008, _colore_vario(PASTA))
			_tronco(Vector3(0, FONDO + strato * 0.011 + 0.008, 0), 0.06, 0.06, 0.003, sugo)
		_foglie(3, 0.03, 0.048)
	elif _dice(LUNGHE):
		# il nido: anelli storti uno sull'altro, col sugo sopra
		for i in 11:
			var p := _sparso(0.028, 0.006 + i * 0.0022)
			_ciambella(p, _caso.randf_range(0.022, 0.048), 0.0038, _colore_vario(PASTA, 0.12), 0.3)
		_mucchio(9, 0.04, 0.02, Vector3(0.013, 0.006, 0.012), sugo)
		_foglie(2, 0.015, 0.042)
	else:
		_orecchiette(sugo)

## la scodella di coccio con dentro il liquido
func _scodella(dentro: Color) -> void:
	_tronco(Vector3(0, FONDO - 0.004, 0), 0.055, 0.088, 0.038, COCCIO, false)
	_ciambella(Vector3(0, FONDO + 0.034, 0), 0.088, 0.0045, COCCIO.lightened(0.15))
	_tronco(Vector3(0, FONDO + 0.022, 0), 0.076, 0.082, 0.008, dentro)  # quasi fino all'orlo: in tavola si deve vedere

func _zuppa() -> void:
	if _dice(["fave e cicor", "fave-e-cicor"]):
		# il purè chiaro di fave da una parte, la cicoria dall'altra
		_palla(Vector3(-0.022, FONDO + 0.004, 0), Vector3(0.062, 0.02, 0.068), Color("e3cd8c"))
		for i in 24:
			var p := _sparso(0.034, _caso.randf() * 0.02) + Vector3(0.05, 0, 0)
			_palla(p, Vector3(0.026, 0.004, 0.007), _colore_vario(Color("3f6b2f"), 0.2), _caso.randf() * TAU, 0.6)
		return
	var legume := Color("e0b45c")
	var grosso := Vector3(0.009, 0.007, 0.009)
	if _dice(["fagiol"]):
		legume = Color("8c4a2c")
		grosso = Vector3(0.012, 0.007, 0.008)
	elif _dice(["pisell", "fave"]):
		legume = Color("8fa23c") if _dice(["pisell"]) else Color("c9b06a")
	elif _dice(["lenticch"]):
		legume = Color("8a5a2c")
		grosso = Vector3(0.007, 0.0035, 0.007)
	var brodo := _colore(0, "#c99a4a").darkened(0.12)
	_scodella(brodo)
	for i in 26:
		_palla(_sparso(0.068, 0.032), grosso, _colore_vario(legume), _caso.randf() * TAU)
	if _dice(["tria"]):
		for i in 5:
			_ciambella(_sparso(0.04, 0.033), 0.022, 0.0035, PASTA.lightened(0.2), 0.25)
		for i in 7:  # la tria fritta, dorata scura
			_palla(_sparso(0.05, 0.04), Vector3(0.019, 0.0028, 0.005), _colore_vario(Color("b56a22")), _caso.randf() * TAU, 0.5)
	_foglie(5, 0.052, 0.039)

func _ciotola() -> void:
	_scodella(_colore(0, "#b83a22"))
	_foglie(3, 0.03, 0.033)

func _riso() -> void:
	var c := _colore(0, "#efe3bb")
	_palla(Vector3(0, FONDO, 0), Vector3(0.074, 0.02, 0.074), c.darkened(0.06))
	_mucchio(44, 0.066, 0.016, Vector3(0.0065, 0.004, 0.004), c.lightened(0.1), 1.0)
	_mucchio(6, 0.045, 0.026, Vector3(0.009, 0.005, 0.009), _colore(1, "#3f6b2f"))

func _dolce() -> void:
	var pasta := _colore(0, "#d89a3e")
	if _dice(["pasticciott"]):
		for p: Vector3 in [Vector3(-0.045, 0, -0.032), Vector3(0.045, 0, -0.025), Vector3(-0.002, 0, 0.048)]:
			var su := p + Vector3(0, FONDO + 0.016, 0)
			var a := _caso.randf_range(-0.5, 0.5)
			_palla(su, Vector3(0.045, 0.023, 0.031), pasta.lightened(0.12), a)  # la frolla ovale, dorata
			_palla(su + Vector3(0, 0.014, 0), Vector3(0.033, 0.012, 0.022), pasta.darkened(0.2), a)  # la cupola lucida, più cotta
	elif _dice(["purceddh", "porcedd", "struffol", "cartellat"]):
		_mucchio(34, 0.056, 0.04, Vector3(0.012, 0.011, 0.012), pasta, 0.3)
		for i in 16:
			_palla(_sparso(0.042, 0.04 - _caso.randf() * 0.012), Vector3.ONE * 0.0035, [Color("fff1e6"), Color("e74c8c"), Color("3f8fc0")][i % 3])
	elif _dice(["ciambell"]):
		_ciambella(Vector3(0, FONDO + 0.022, 0), 0.056, 0.026, pasta)
	elif _dice(["torta", "crostata", "bûche", "buche", "pandi", "zuccotto", "budino", "tirami"]):
		_tronco(Vector3(0, FONDO, 0), 0.076, 0.074, 0.032, pasta.darkened(0.12))
		_tronco(Vector3(0, FONDO + 0.032, 0), 0.066, 0.064, 0.006, _colore(1, "#f5d77d"))
		for i in 8:
			_palla(Vector3(cos(i * TAU / 8.0) * 0.048, FONDO + 0.042, sin(i * TAU / 8.0) * 0.048), Vector3.ONE * 0.008, _colore(2, "#7a2a1c"))
	else:  # biscotti
		for i in 13:
			var p := _sparso(0.056, 0.007 + (0.012 if i > 8 else 0.0))
			_palla(p, Vector3(0.026, 0.008, 0.017), _colore_vario(pasta, 0.18), _caso.randf() * TAU, 0.15)

func _pane() -> void:
	var crosta := _colore(0, "#d9a05b")
	if _dice(["pizza"]):
		_tronco(Vector3(0, FONDO - 0.004, 0), 0.098, 0.098, 0.008, Color("e3b86f"))
		_tronco(Vector3(0, FONDO + 0.004, 0), 0.084, 0.084, 0.002, Color("b5331c"))
		_ciambella(Vector3(0, FONDO + 0.006, 0), 0.09, 0.009, Color("c98a3e"))
		for i in 8:
			_palla(_sparso(0.062, 0.008), Vector3(0.017, 0.004, 0.015), _colore_vario(Color("f7f0dc"), 0.05), _caso.randf() * TAU)
		_foglie(4, 0.055, 0.013)
	elif _dice(["frisa", "frise", "frisell"]):
		for x: float in [-0.042, 0.042]:
			_ciambella(Vector3(x, FONDO + 0.012, 0), 0.027, 0.015, _colore_vario(crosta))
		for i in 22:
			var lato := -0.042 if i % 2 else 0.042
			var p := Vector3(lato, FONDO + 0.028, 0) + _sparso(0.028) * Vector3(1, 0, 1)
			_palla(p, Vector3(0.01, 0.006, 0.008), _colore_vario(_colore(1, "#c8402f")), _caso.randf() * TAU, 0.8)
		_foglie(5, 0.065, 0.036)
	elif _dice(["tarall"]):
		for i in 9:
			_ciambella(_sparso(0.055, 0.008 + (0.012 if i > 5 else 0.0)), 0.021, 0.007, _colore_vario(crosta, 0.15), 0.25)
	elif _dice(["focacc", "piadin", "puccia"]):
		_palla(Vector3(0, FONDO + 0.008, 0), Vector3(0.086, 0.017, 0.086), crosta)
		for i in 9:
			_palla(_sparso(0.06, 0.022), Vector3(0.008, 0.006, 0.008), _colore_vario(Color("2f2a26")))
	else:  # la pagnotta coi tagli
		_palla(Vector3(0, FONDO + 0.022, 0), Vector3(0.076, 0.042, 0.056), crosta)
		for x: float in [-0.03, 0.0, 0.03]:
			_aggiungi_taglio(Vector3(x, FONDO + 0.061 - absf(x) * 0.12, 0), crosta.lightened(0.35))

func _aggiungi_taglio(dove: Vector3, colore: Color) -> void:
	_palla(dove, Vector3(0.006, 0.005, 0.033), colore, 0.5)

func _fritto() -> void:
	var oro := _colore(0, "#e0a24a")
	for i in 22:
		var p := _sparso(0.062)
		p.y += 0.013 + (0.062 - Vector2(p.x, p.z).length()) * 0.75 * _caso.randf_range(0.3, 1.0)
		var g := _caso.randf_range(0.014, 0.022)
		_palla(p, Vector3(g, g * 0.85, g), _colore_vario(oro, 0.22), _caso.randf() * TAU, 0.9)

func _barattolo() -> void:
	var dentro := _colore(0, "#8a2a2a")
	_tronco(Vector3(0, FONDO - 0.004, 0), 0.04, 0.043, 0.072, dentro)
	_tronco(Vector3(0, FONDO + 0.018, 0), 0.0432, 0.0438, 0.026, Color("f7f1e2"), false)  # l'etichetta
	_tronco(Vector3(0, FONDO + 0.068, 0), 0.049, 0.036, 0.014, _colore(1, "#c8402f"))  # il tappo di stoffa
	_ciambella(Vector3(0, FONDO + 0.069, 0), 0.044, 0.0025, Color("d8b46a"))
	for i in 5:
		_palla(_sparso(0.022, 0.0) + Vector3(0.062, 0.006, 0), Vector3(0.012, 0.009, 0.012), _colore_vario(dentro, 0.2))

func _bicchiere() -> void:
	_tronco(Vector3(0, FONDO - 0.004, 0), 0.028, 0.034, 0.066, _colore(0, "#d8b46a"))
	_tronco(Vector3(0, FONDO + 0.062, 0), 0.034, 0.037, 0.022, Color("dfeae6"), false)

func _pesce() -> void:
	var pelle := _colore(0, "#a9a294")
	if _dice(["cozze", "vongol", "frutti di mare", "frutti-di-mare"]):
		for i in 18:
			var p := _sparso(0.064, 0.008 + (0.012 if i > 11 else 0.0))
			var a := _caso.randf() * TAU
			_palla(p, Vector3(0.026, 0.009, 0.013), Color("23262f"), a, 0.35)
			_palla(p + Vector3(0, 0.007, 0), Vector3(0.014, 0.004, 0.006), Color("e89a3e"), a)
	elif _dice(["polpo", "seppi", "calamar"]):
		for i in 9:
			_ciambella(_sparso(0.05, 0.008 + i * 0.002), _caso.randf_range(0.014, 0.028), 0.006, _colore_vario(Color("a8464a"), 0.2), 0.4)
	else:  # il pesce intero, con la coda, l'occhio e il limone
		_palla(Vector3(-0.008, FONDO + 0.013, 0), Vector3(0.072, 0.017, 0.028), pelle)
		_palla(Vector3(-0.008, FONDO + 0.022, 0.0), Vector3(0.058, 0.01, 0.014), pelle.darkened(0.3))
		for z: float in [-1.0, 1.0]:
			_palla(Vector3(0.07, FONDO + 0.01, z * 0.012), Vector3(0.024, 0.004, 0.008), pelle.darkened(0.2), -z * 0.55)
		_palla(Vector3(-0.058, FONDO + 0.027, 0.008), Vector3.ONE * 0.0045, Color("151515"))
	for x: float in [-0.04, 0.035]:
		_tronco(Vector3(x, FONDO, 0.062), 0.019, 0.019, 0.005, Color("f3d24a"))
	_foglie(3, 0.06, 0.004)

func _carne() -> void:
	if _dice(["uov", "frittat"]):
		if _dice(["frittat"]):
			_tronco(Vector3(0, FONDO, 0), 0.082, 0.078, 0.016, Color("edc04a"))
			_mucchio(12, 0.062, 0.0, Vector3(0.012, 0.018, 0.012), Color("c08a2c"), 0.1)
		else:
			for p: Vector3 in [Vector3(-0.034, 0, -0.02), Vector3(0.034, 0, -0.012), Vector3(0, 0, 0.038)]:
				_palla(p + Vector3(0, FONDO + 0.004, 0), Vector3(0.036, 0.006, 0.032), Color("f7f3e8"), _caso.randf() * TAU)
				_palla(p + Vector3(0, FONDO + 0.011, 0), Vector3(0.012, 0.008, 0.012), Color("f0a81c"))
		_foglie(3, 0.04, 0.022)
		return
	var carne := _colore(0, "#8a5a3a")
	if _dice(["polpett"]):
		_tronco(Vector3(0, FONDO - 0.002, 0), 0.078, 0.076, 0.006, Color("a82a12"))
		for i in 9:
			var a := i * TAU / 7.0
			var p := Vector3(cos(a), 0, sin(a)) * (0.046 if i < 7 else 0.012 * (i - 7))
			_palla(p + Vector3(0, FONDO + 0.018, 0), Vector3.ONE * 0.018, _colore_vario(carne, 0.18), a, 0.4)
		_foglie(3, 0.04, 0.038)
		return
	for p: Vector3 in [Vector3(-0.026, 0, -0.018), Vector3(0.022, 0, -0.028), Vector3(0.002, 0, 0.022), Vector3(-0.012, 0.02, -0.002)]:
		_palla(p + Vector3(0, FONDO + 0.014, 0), Vector3(0.033, 0.017, 0.024), _colore_vario(carne, 0.22), _caso.randf() * TAU, 0.45)
	for i in 7:  # le patate a spicchi, sul bordo
		var a := 0.4 + i * 0.8
		_palla(Vector3(cos(a) * 0.065, FONDO + 0.009, sin(a) * 0.065), Vector3(0.019, 0.012, 0.012), _colore_vario(_colore(1, "#e3b75e")), -a, 0.3)
	for i in 9:
		_palla(_sparso(0.04, 0.047), Vector3(0.014, 0.0015, 0.0022), _colore(2, "#3f6b2f"), _caso.randf() * TAU, 0.4)

func _verdura() -> void:
	var tre := [_colore(0, "#4f7a3a"), _colore(1, "#c8402f"), _colore(2, "#d9a05b")]
	for i in 40:
		var p := _sparso(0.072)
		p.y += 0.006 + (0.072 - Vector2(p.x, p.z).length()) * 0.5 * _caso.randf()
		var forma: Vector3 = [Vector3(0.022, 0.004, 0.012), Vector3(0.012, 0.01, 0.012), Vector3(0.018, 0.005, 0.016)][i % 3]
		var quale := 0 if i % 2 == 0 else 1 + i % 4 / 2
		_palla(p, forma, _colore_vario(tre[quale], 0.14), _caso.randf() * TAU, 0.6)
