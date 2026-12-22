extends RefCounted
## Dove vanno le chiamate di disegno e i triangoli: si spegne un ramo della scena alla volta e si guarda la differenza.
## Si chiama dal regista con {"rami":true} (lento: due fotogrammi per ramo).


static func stampa(albero: SceneTree) -> void:
	var tutto := await _misura(albero)
	print("PROVA ramo %-34s %4d chiamate %7d triangoli" % ["(tutto)", tutto.x, tutto.y])
	var luci := albero.root.find_children("*", "DirectionalLight3D", true, false)
	var accese: Array = luci.filter(func(l: DirectionalLight3D) -> bool: return l.shadow_enabled)
	for l: DirectionalLight3D in accese:
		l.shadow_enabled = false
	await _riga(albero, tutto, "(ombre del sole)")
	for l: DirectionalLight3D in accese:
		l.shadow_enabled = true
	var scena := albero.current_scene
	var rami: Array[Node] = [scena.get_node("%Interfaccia")]
	for n: Node in scena.get_node("%Mondo").get_children():
		if n.name == "Fuori":
			for parte: Node in n.get_children():
				rami.append(parte)
				rami.append_array(parte.get_children())
		elif n.name != "Dentro":
			rami.append(n)
	for n: Node in rami:
		var proprieta := "visible"
		if not proprieta in n or not n.get(proprieta):
			continue
		n.set(proprieta, false)
		await _riga(albero, tutto, str(scena.get_path_to(n)).trim_prefix("Mondo/"))
		n.set(proprieta, true)


static func _riga(albero: SceneTree, tutto: Vector2i, nome: String) -> void:
	var m := await _misura(albero)
	if tutto.x - m.x > 0 or tutto.y - m.y > 500:
		print("PROVA ramo %-34s %4d chiamate %7d triangoli" % [nome.left(34), tutto.x - m.x, tutto.y - m.y])


static func _misura(albero: SceneTree) -> Vector2i:
	for i in 2:
		await albero.process_frame
		await RenderingServer.frame_post_draw
	return Vector2i(int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
