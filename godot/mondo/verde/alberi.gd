extends Node3D
## Ulivi e fichi d'India a tre livelli: modello intero vicino, modello leggero a media distanza (solo gli ulivi),
## impostore lontano. Fra un livello e l'altro c'è una fascia in cui si disegnano tutti e due a retino complementare,
## così non si vede il salto. Le liste si rifanno solo quando la camera si muove o gira, poche volte al secondo,
## senza allocare niente (un buffer già pronto per ogni lista).

const G := preload("res://mondo/verde/geometrie.gd")
const IMP := "res://mondo/verde/imp/"
const IMPOSTORE := preload("res://materiali/vegetazione/impostore.gdshader")
const OMBRA := preload("res://materiali/vegetazione/ombra.gdshader")
const ALTO := 1.5 ## m: il punto dell'albero da cui si misura la distanza (lo stesso negli shader)

var vicino := Vector2(11.0, 14.0) ## fascia modello intero → leggero, m
var medio := Vector2(32.0, 34.0) ## fascia modello → impostore, m: stretta, perché a camera ferma dentro la fascia l'albero resta a retino
var pale := Vector2(15.0, 19.0) ## fascia fico d'India intero → semplificato, m
var _tipi: Array[Dictionary] = []
var _materiali: Array[ShaderMaterial] = []
var _ombre: ShaderMaterial
var _occhio := Vector3(1e9, 0, 0)
var _guarda := Vector3.ZERO
var _attesa := 0.0


## Ulivi vicini: il modello intero, ognuno dei tre con la sua forma. `parti`: [maglia del tronco, maglia delle foglie]
func ulivi_vicini(parti: Array, dove: Array[Transform3D]) -> void:
	var lista := _lista(dove.size(), 0.0, vicino.y)
	for mesh: Mesh in parti:
		lista.nodi.append(_nodo(mesh, Vector2(-2, -1), vicino, lista.mm_n, false))
	_tipi.append({"dove": dove, "liste": [lista]})


## Gli ulivi oltre la fascia vicina hanno una forma sola (la prima: ognuno è già girato e grande a modo suo),
## così la campagna intera costa tre chiamate invece di nove: modello leggero a media distanza, impostore lontano
func ulivi_lontani(tipo: String, parti: Array, dove: Array[Transform3D], leggera: bool) -> void:
	var t := {"dove": dove, "liste": []}
	var centro := AABB()
	for i in parti.size():
		var scatola: AABB = (parti[i] as Mesh).get_aabb()
		centro = scatola if i == 0 else centro.merge(scatola)
	var c := centro.get_center()
	var raggio := 0.0
	for mesh: Mesh in parti:
		for v: Vector3 in mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			raggio = maxf(raggio, v.distance_to(c))
	var m := _lista(dove.size(), vicino.x, medio.y)
	for mesh: Mesh in parti:
		var foglie: bool = mesh.surface_get_material(0).resource_name == "foglie"
		var leggero: Mesh = G.sfoltisci(mesh, 2, 1.38) if foglie else G.semplifica(mesh, 0.13)
		m.nodi.append(_nodo(leggero, vicino, medio, m.mm_n, false))
	t.liste.append(m)
	var lontano := _lista(dove.size(), medio.x, 1e9)
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	var mat := ShaderMaterial.new()
	mat.shader = IMPOSTORE
	var suffisso := "-imp-leggera" if leggera else "-imp"
	mat.set_shader_parameter(&"atlante", load(IMP + tipo + suffisso + ".webp"))
	var normali := not leggera
	if normali:
		mat.set_shader_parameter(&"normali", load(IMP + tipo + "-imp-n.webp"))
	mat.set_shader_parameter(&"con_normali", normali)
	mat.set_shader_parameter(&"quattro", not leggera)
	mat.set_shader_parameter(&"centro", c)
	mat.set_shader_parameter(&"raggio", raggio)
	mat.set_shader_parameter(&"argento", 0.16)
	mat.set_shader_parameter(&"ombra_tronco", 1.0)
	# misurati sul confronto con le maglie nello stesso punto (l'atlante esce più chiaro della pianta vera)
	mat.set_shader_parameter(&"tinta", Color(0.42, 0.44, 0.4) if leggera else Color(0.5, 0.52, 0.46))
	mat.set_shader_parameter(&"contrasto", 0.09)
	mat.set_shader_parameter(&"lod_entra", medio)
	_materiali.append(mat)
	q.material = mat
	lontano.nodi.append(_nodo(q, Vector2.ZERO, Vector2.ZERO, lontano.mm_n, false))
	t.liste.append(lontano)
	_tipi.append(t)


## Fichi d'India: intero vicino, semplificato lontano (stessa forma e stesso colore, così non si vede il cambio)
func fichi(intera: Mesh, lontana: Mesh, dove: Array[Transform3D]) -> void:
	var lista := _lista(dove.size(), 0.0, pale.y)
	lista.nodi.append(_nodo(intera, Vector2(-2, -1), pale, lista.mm_n, false))
	var semplici := _lista(dove.size(), pale.x, 1e9)
	semplici.nodi.append(_nodo(lontana, pale, Vector2(1e5, 1e5 + 1.0), semplici.mm_n, false))
	_tipi.append({"dove": dove, "liste": [lista, semplici]})


## La chioma che fa solo ombra, agli ulivi vicini: con due fette di ombra ogni triangolo si paga tre volte, perciò
## è una maglia leggera, la stessa per i tre tipi
func ombra_vera(chioma: Mesh, dove: Array[Transform3D]) -> void:
	var lista := _lista(dove.size(), 0.0, vicino.y)
	var nodo := _nodo(chioma, Vector2(-2, -1), Vector2(1e5, 1e5 + 1.0), lista.mm_n, true)
	nodo.name = "ombra_vera"
	nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	lista.nodi.append(nodo)
	_tipi.append({"dove": dove, "liste": [lista]})


## Le macchie d'ombra ai piedi: `dove` = posizioni, scala = raggio della chioma. `da` = da che distanza compaiono
func ombre(dove: Array[Transform3D], da: Vector2) -> void:
	var q := PlaneMesh.new()
	q.size = Vector2.ONE
	_ombre = ShaderMaterial.new()
	_ombre.shader = OMBRA
	_ombre.set_shader_parameter(&"sfuma", da)
	_ombre.render_priority = -1
	q.material = _ombre
	var n := MultiMeshInstance3D.new()
	n.multimesh = G.ripeti(q, dove)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb = AABB(Vector3(-300, -5, -300), Vector3(600, 12, 600))
	add_child(n)


func stagione(bagnato: float) -> void:
	for m in _materiali:
		m.set_shader_parameter(&"bagnato", bagnato)


func materiali() -> Array[ShaderMaterial]:
	return _materiali


func _lista(n: int, da: float, a: float) -> Dictionary:
	var buf := PackedFloat32Array()
	buf.resize(n * 12)
	var mms: Array[MultiMesh] = []
	return {"buf": buf, "da": da, "a": a, "nodi": [], "mm_n": mms, "n": n}


func _nodo(mesh: Mesh, entra: Vector2, esce: Vector2, mms: Array[MultiMesh], ombra: bool) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mms.append(mm)
	var nodo := MultiMeshInstance3D.new()
	nodo.multimesh = mm
	var base := mesh.surface_get_material(0) as ShaderMaterial
	if base.shader != IMPOSTORE:
		var mat := base.duplicate() as ShaderMaterial
		mat.resource_name = base.resource_name
		mat.set_shader_parameter(&"lod_entra", entra)
		mat.set_shader_parameter(&"lod_esce", esce)
		nodo.material_override = mat
		_materiali.append(mat)
	nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED if ombra else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nodo.custom_aabb = AABB(Vector3(-320, -5, -320), Vector3(640, 16, 640))
	add_child(nodo)
	return nodo


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	if _ombre:
		var s := Ambiente.sole_dir
		var k := 1.0 / maxf(s.y, 0.35)
		_ombre.set_shader_parameter(&"allunga", Vector2(-s.x, -s.z) * k)
		_ombre.set_shader_parameter(&"quanto", 0.2 + 0.36 * Ambiente.giorno_k * (0.35 if Ambiente.tempo != &"sereno" else 1.0))
	_attesa -= delta
	var cam := get_viewport().get_camera_3d()
	if cam == null or _attesa > 0.0:
		return
	var p := cam.global_position
	var g := -cam.global_basis.z
	if p.distance_squared_to(_occhio) < 0.25 and g.dot(_guarda) > 0.985:
		return
	_attesa = 0.15
	_occhio = p
	_guarda = g
	for m in _materiali:
		m.set_shader_parameter(&"occhio", p)
	# mezzo angolo dello schermo in diagonale, con un margine largo per le chiome (e perché si gira fra un conto e l'altro)
	var s := get_viewport().get_visible_rect().size
	var mezzo := atan(tan(deg_to_rad(cam.fov * 0.5)) * sqrt(1.0 + pow(s.x / s.y, 2.0)))
	var coseno := cos(minf(mezzo + 0.45, PI))
	for t in _tipi:
		var dove: Array[Transform3D] = t.dove
		for lista: Dictionary in t.liste:
			var buf: PackedFloat32Array = lista.buf
			var n := 0
			var da: float = lista.da - 1.0
			var a: float = lista.a + 1.0
			for x in dove:
				var verso := x.origin + Vector3(0, ALTO, 0) - p
				var d := verso.length()
				if d < da or d > a or (d > 14.0 and verso.dot(g) < coseno * d):
					continue
				G.scrivi(buf, n * 12, x)
				n += 1
			for mm: MultiMesh in lista.mm_n:
				if mm.instance_count != lista.n:
					mm.instance_count = lista.n
				mm.buffer = buf
				mm.visible_instance_count = n
			for nodo: MultiMeshInstance3D in lista.nodi:
				nodo.visible = n > 0
