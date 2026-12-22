extends SceneTree
## Disegna una volta ogni shader e ogni ShaderMaterial del progetto: senza disegno Godot non compila niente e un
## errore passa inosservato. Va lanciato con uno schermo (xvfb) e il renderer Compatibility; strumenti/controlla.sh
## guarda il registro e fallisce se trova «SHADER ERROR».


func _initialize() -> void:
	var camera := Camera3D.new()
	camera.position = Vector3(0, 0, 30)
	root.add_child(camera)
	var luce := DirectionalLight3D.new()
	luce.shadow_enabled = true
	root.add_child(luce)
	var quanti := [0]
	_cartella("res://", quanti)
	for i in 4:
		await process_frame
	print("SHADER disegnati ", quanti[0])
	quit.call_deferred(0)


func _cartella(dove: String, quanti: Array) -> void:
	for d in DirAccess.get_directories_at(dove):
		if not d.begins_with(".") and d != "addons" and d != "esporta":
			_cartella(dove.path_join(d), quanti)
	for f in DirAccess.get_files_at(dove):
		if not f.get_extension() in ["gdshader", "tres"]:
			continue
		var r := load(dove.path_join(f))
		if r is Shader:
			var m := ShaderMaterial.new()
			m.shader = r
			_disegna(m, quanti)
		elif r is ShaderMaterial:
			_disegna(r, quanti)


func _disegna(m: ShaderMaterial, quanti: Array) -> void:
	if m.shader == null:
		return
	var n: int = quanti[0]
	quanti[0] = n + 1
	var posto := Vector3((n % 12) * 2.0 - 11.0, floorf(n / 12.0) * 2.0 - 9.0, 0.0)
	match m.shader.get_mode():
		Shader.MODE_SPATIAL:
			var q := MeshInstance3D.new()
			q.mesh = QuadMesh.new()
			q.material_override = m
			q.position = posto
			root.add_child(q)
		Shader.MODE_CANVAS_ITEM:
			var c := ColorRect.new()
			c.size = Vector2(8, 8)
			c.position = Vector2((n % 40) * 9.0, floorf(n / 40.0) * 9.0)
			c.material = m
			root.add_child(c)
		Shader.MODE_PARTICLES:
			var p := GPUParticles3D.new()
			p.process_material = m
			p.draw_pass_1 = QuadMesh.new()
			p.amount = 1
			p.position = posto
			root.add_child(p)
		Shader.MODE_SKY:
			var aria := WorldEnvironment.new()
			aria.environment = Environment.new()
			aria.environment.background_mode = Environment.BG_SKY
			aria.environment.sky = Sky.new()
			aria.environment.sky.sky_material = m
			root.add_child(aria)
