@tool
extends EditorScenePostImport
## Rifinisce ogni modello appena importato (vedi strumenti/converti.mjs):
## materiali e immagini da modelli/<nome>.json, istanze ripetute in MultiMesh, extra dei nodi come metadati.
## Un materiale scritto a mano in `res://materiali/<nome modello>/<nome materiale>.tres` (o in `materiali/comuni/`) vince.

const TEX := "res://modelli/tex/"
## Le chiavi delle animazioni si arrotondano prima di salvarle: tre centesimi di grado e un decimo di millimetro non si
## vedono, ma così si comprimono molto di più (la nonna scarica 0,8 MB in meno prima della masseria).
const PASSO_ROTAZIONE := 1.0 / 4096.0
const PASSO_POSIZIONE := 1.0 / 8192.0

var _info: Dictionary
var _nome: String
var _fatti: Dictionary[String, Material] = {}


func _post_import(scena: Node) -> Object:
	_nome = get_source_file().get_file().get_basename()
	var testo := FileAccess.get_file_as_string("res://modelli/%s.json" % _nome)
	_info = JSON.parse_string(testo) if testo != "" else {"materiali": {}, "istanze": {}, "extra": {}}
	scena.name = _nome
	_visita(scena, scena)
	for ap: AnimationPlayer in scena.find_children("*", "AnimationPlayer", true, false):
		for clip in ap.get_animation_list():
			_arrotonda(ap.get_animation(clip))
	return scena


func _arrotonda(a: Animation) -> void:
	for i in a.get_track_count():
		var tipo := a.track_get_type(i)
		for k in a.track_get_key_count(i):
			var v: Variant = a.track_get_key_value(i, k)
			if tipo == Animation.TYPE_ROTATION_3D:
				var q := (Vector4(v.x, v.y, v.z, v.w) / PASSO_ROTAZIONE).round() * PASSO_ROTAZIONE
				a.track_set_key_value(i, k, Quaternion(q.x, q.y, q.z, q.w))
			elif tipo == Animation.TYPE_POSITION_3D or tipo == Animation.TYPE_SCALE_3D:
				a.track_set_key_value(i, k, ((v as Vector3) / PASSO_POSIZIONE).round() * PASSO_POSIZIONE)


func _visita(nodo: Node, radice: Node) -> void:
	for figlio in nodo.get_children():
		_visita(figlio, radice)
	var chiave := _originale(nodo.name, _info.extra)
	if chiave != "":
		for k: String in _info.extra[chiave]:
			nodo.set_meta(k, _info.extra[chiave][k])
	if nodo is MeshInstance3D:
		_vesti(nodo.mesh)
		var ripetuto := _originale(nodo.name, _info.istanze)
		if ripetuto != "":
			_ripeti(nodo, _info.istanze[ripetuto], radice)


## Godot cambia i caratteri vietati nei nomi dei nodi (il punto e i due punti diventano «_»)
func _originale(nome: String, dove: Dictionary) -> String:
	if dove.has(nome):
		return nome
	for k: String in dove:
		if k.validate_node_name() == nome or k.replace(".", "_") == nome:
			return k
	return ""


func _vesti(mesh: Mesh) -> void:
	for i in mesh.get_surface_count():
		var vecchio := mesh.surface_get_material(i)
		if vecchio and vecchio.resource_name != "":
			mesh.surface_set_material(i, _materiale(vecchio.resource_name, mesh, i))


func _materiale(nome: String, mesh: Mesh, sup: int) -> Material:
	if _fatti.has(nome):
		return _fatti[nome]
	for cartella: String in [_nome, _nome.trim_suffix("-leggera"), "comuni"]:
		var scritto := "res://materiali/%s/%s.tres" % [cartella, nome.validate_filename()]
		if ResourceLoader.exists(scritto):
			_fatti[nome] = load(scritto)
			return _fatti[nome]
	var d: Dictionary = _info.materiali.get(nome, {})
	var m := StandardMaterial3D.new()
	m.resource_name = nome
	if not d.is_empty():
		_riempi(m, d)
	if mesh is ArrayMesh and (mesh as ArrayMesh).surface_get_format(sup) & Mesh.ARRAY_FORMAT_COLOR:
		m.vertex_color_use_as_albedo = true
	_fatti[nome] = m
	return m


func _riempi(m: StandardMaterial3D, d: Dictionary) -> void:
	var c: Array = d.base
	m.albedo_color = Color(c[0], c[1], c[2], c[3]).linear_to_srgb()
	m.roughness = d.ruvido
	m.metallic = d.metallo
	m.metallic_specular = 0.5 * float(d.speculare)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED if d.due else BaseMaterial3D.CULL_BACK
	m.texture_repeat = d.ripeti
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if d.colore:
		m.albedo_texture = load(TEX + d.colore)
	if d.normali:
		m.normal_enabled = true
		m.normal_scale = d.normale
		m.normal_texture = load(TEX + d.normali)
	if d.orm:
		m.roughness_texture = load(TEX + d.orm)
		m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		m.metallic_texture = m.roughness_texture
		m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	if d.emissione:
		m.emission_enabled = true
		m.emission_texture = load(TEX + d.emissione)
	var e: Array = d.emette
	if e[0] + e[1] + e[2] > 0.0:
		m.emission_enabled = true
		m.emission = Color(e[0], e[1], e[2]).linear_to_srgb()
	if d.alfa == "MASK":
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = d.taglio
	elif d.alfa == "BLEND" or d.trasmissione > 0.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA


## MeshInstance3D → MultiMeshInstance3D con le posizioni del modello di partenza
func _ripeti(nodo: MeshInstance3D, v: Array, radice: Node) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = nodo.mesh
	mm.instance_count = v.size() / 10
	# tutto il buffer in una volta: senza schermo (--headless) set_instance_transform() non lascia traccia
	var buf := PackedFloat32Array()
	buf.resize(mm.instance_count * 12)
	for i in mm.instance_count:
		var k := i * 10
		var b := Basis(Quaternion(v[k + 3], v[k + 4], v[k + 5], v[k + 6]).normalized()).scaled_local(Vector3(v[k + 7], v[k + 8], v[k + 9]))
		for r in 3:
			buf[i * 12 + r * 4] = b.x[r]
			buf[i * 12 + r * 4 + 1] = b.y[r]
			buf[i * 12 + r * 4 + 2] = b.z[r]
			buf[i * 12 + r * 4 + 3] = v[k + r]
	mm.buffer = buf
	var nuovo := MultiMeshInstance3D.new()
	var nome := nodo.name
	nuovo.multimesh = mm
	nuovo.transform = nodo.transform
	nodo.replace_by(nuovo)
	nodo.free()
	nuovo.name = nome
	nuovo.owner = radice
