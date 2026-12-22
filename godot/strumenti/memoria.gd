extends RefCounted
## Le immagini che il gioco ha in scena: misura, formato, peso in memoria video e chi le usa.
## Si chiama dal regista con {"memoria":25} (le prime 25). Il peso è quello dei dati dell'immagine con le mipmap,
## cioè ciò che va nella scheda grafica; il resto del contatore «immagini_mb» sono i buffer di disegno.

const FORMATI := ["L8", "LA8", "R8", "RG8", "RGB8", "RGBA8", "RGBA4444", "RGB565", "RF", "RGF", "RGBF", "RGBAF", "RH", "RGH", "RGBH",
	"RGBAH", "RGBE9995", "DXT1", "DXT3", "DXT5", "RGTC_R", "RGTC_RG", "BPTC", "BPTC_F", "BPTC_UF", "ETC", "ETC2_R11", "ETC2_R11S",
	"ETC2_RG11", "ETC2_RG11S", "ETC2_RGB8", "ETC2_RGBA8", "ETC2_RGB8A1", "ETC2_RA_AS_RG", "DXT5_RA_AS_RG", "ASTC_4x4", "ASTC_4x4_HDR"]


static func stampa(albero: SceneTree, quante: int) -> void:
	var usi := {}  # texture → elenco di chi la usa
	_visita(albero.root, usi)
	var voci: Array = []
	var totale := 0
	for t: Variant in usi:
		var img: Image = t.get_image() if t is Texture2D else null
		if img == null:
			continue
		var byte := img.get_data().size()
		totale += byte
		var nome: String = t.resource_path.trim_prefix("res://")
		voci.append([byte, img.get_width(), img.get_height(), FORMATI[img.get_format()] if img.get_format() < FORMATI.size() else str(img.get_format()),
			nome if nome != "" else "(fatta dal codice, %s)" % t.get_class(), ", ".join(usi[t].slice(0, 2))])
	voci.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var contatore := Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0
	print("PROVA memoria: %d immagini in scena %.1f MB; contatore %.1f MB; buffer di disegno e il resto %.1f MB" % [voci.size(), totale / 1048576.0, contatore, contatore - totale / 1048576.0])
	for i in mini(quante, voci.size()):
		var v: Array = voci[i]
		print("PROVA mem %2d %6.2f MB %4dx%-4d %-9s %s  ← %s" % [i + 1, v[0] / 1048576.0, v[1], v[2], v[3], v[4], v[5]])


static func _visita(n: Node, usi: Dictionary) -> void:
	var materiali: Array = []
	if n is MeshInstance3D and n.mesh:
		for i in n.mesh.get_surface_count():
			materiali.append(n.get_active_material(i))
	elif n is MultiMeshInstance3D and n.multimesh and n.multimesh.mesh:
		for i in n.multimesh.mesh.get_surface_count():
			materiali.append(n.multimesh.mesh.surface_get_material(i))
	elif n is GPUParticles3D or n is CPUParticles3D:
		var m: Mesh = n.draw_pass_1 if n is GPUParticles3D else n.mesh
		if m:
			for i in m.get_surface_count():
				materiali.append(m.surface_get_material(i))
	elif n is WorldEnvironment and n.environment and n.environment.sky:
		materiali.append(n.environment.sky.sky_material)
	if n is GeometryInstance3D:
		materiali.append(n.material_override)
	elif n is CanvasItem:
		materiali.append(n.material)
		for p: String in ["texture", "icon"]:
			var t: Variant = n.get(p)
			if t is Texture2D:
				_segna(usi, t, n)
	for m: Variant in materiali:
		var mat := m as Material
		while mat:
			for p: Dictionary in mat.get_property_list():
				if p.type == TYPE_OBJECT:
					_segna(usi, mat.get(p.name), n)
			if mat is ShaderMaterial and mat.shader:
				for u: Dictionary in mat.shader.get_shader_uniform_list():
					_segna(usi, mat.get_shader_parameter(u.name), n)
			mat = mat.next_pass
	for f in n.get_children(true):
		_visita(f, usi)


static func _segna(usi: Dictionary, t: Variant, n: Node) -> void:
	if not t is Texture:
		return
	if not usi.has(t):
		usi[t] = []
	var nome := str(n.get_path()).trim_prefix("/root/Principale/Mondo/")
	if usi[t].size() < 3 and not usi[t].has(nome):
		usi[t].append(nome)
