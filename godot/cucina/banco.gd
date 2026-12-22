## Il banco di ripiego, se la casa non c'è: tavolo di noce, muro di calce, due luci calde.

static func fai(padre: Node3D, dove: Vector3) -> Node3D:
	var banco := Node3D.new()
	banco.position = dove
	padre.add_child(banco)
	Forme.pezzo(banco, Forme.lastra(2.4, 1.3, 0.05, 0.03), Forme.legno(false), Vector3(0, -0.062, 0))
	var muro := Forme.materiale(Color("d9cbb0"), 0.95)
	muro.albedo_texture = Forme.tessitura("calce", Color("e4ddd0"), Color.WHITE, Vector2.ONE, 0.05)
	muro.uv1_triplanar = true
	Forme.pezzo(banco, Forme.lastra(5.0, 2.4, 0.04, 0.02), muro, Vector3(0, 0.5, -0.7)).rotation.x = deg_to_rad(90.0)
	var sole := OmniLight3D.new()
	sole.position = Vector3(-0.55, 0.75, 0.3)
	sole.omni_range = 3.0
	sole.light_energy = 0.65
	sole.light_color = Color(1.0, 0.88, 0.7)
	banco.add_child(sole)
	var cielo := OmniLight3D.new()
	cielo.position = Vector3(0.8, 0.45, 0.45)
	cielo.omni_range = 2.5
	cielo.light_energy = 0.22
	cielo.light_color = Color(0.72, 0.82, 1.0)
	banco.add_child(cielo)
	return banco
