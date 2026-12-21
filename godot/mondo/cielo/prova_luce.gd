extends Node3D
## Banco di prova di cielo e mare coi modelli grezzi (non parte col gioco).
## godot --path . res://mondo/cielo/prova_luce.tscn -- --scatti=aia,costa --ore=0.42,0.735 --cartella=/tmp/x [--tempo=pioggia]

const SCATTI := {
	"aia": [Vector3(5.5, 2.6, 7.5), Vector3(0.0, 1.6, -1.5)],
	"portale": [Vector3(13.0, 2.4, 6.0), Vector3(13.0, 3.6, -8.0)],
	"costa": [Vector3(2.0, 3.2, 24.0), Vector3(8.0, -1.0, 45.0)],
	"mare": [Vector3(-14.0, 4.5, 33.0), Vector3(40.0, -4.0, 70.0)],
	"cielo": [Vector3(0.0, 2.0, 8.0), Vector3(0.0, 9.0, -12.0)],
	"cielo_sud": [Vector3(0.0, 6.0, 22.0), Vector3(3.0, 11.0, 50.0)],
	"ovest": [Vector3(10.0, 2.2, 4.0), Vector3(-20.0, 5.0, -8.0)],
	"est": [Vector3(-8.0, 2.2, 4.0), Vector3(22.0, 5.0, -8.0)],
	"alto": [Vector3(28.0, 24.0, 34.0), Vector3(2.0, 0.0, -4.0)],
	"luna": [],
	"sole": [],
	"su": [Vector3(0, 8, 0), Vector3(6, 20, 8)],
	"campagna": [Vector3(-6, 14, -30), Vector3(10, 0, 40)],
	"scia": [Vector3(2.0, 5.0, 30.0), Vector3(-7.0, -0.5, 52.0)],
	"nonna": [Vector3(1.9, 1.7, 3.3), Vector3(0.6, 0.9, 1.0)],
}


func _ready() -> void:
	for nome: String in ["masseria-edifici", "terreno", "muri", "pozzo", "nonna-ninetta"]:
		var m: Node3D = (load("res://modelli/%s.glb" % nome) as PackedScene).instantiate()
		if nome == "nonna-ninetta":
			m.position = Vector3(0.6, Quote.altezza(0.6, 1.4), 1.4)
		add_child(m)
		if nome == "terreno":
			var terra := StandardMaterial3D.new()
			terra.albedo_color = Color("9a6a48")  # terra provvisoria: la vera la fa il reparto terra
			for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
				mi.material_override = terra
	for scena: String in ["res://mondo/cielo/cielo.tscn", "res://mondo/mare/mare.tscn"]:
		add_child((load(scena) as PackedScene).instantiate())
	Preferenze.cambiate.connect(_misura)
	_misura()
	var cam := Camera3D.new()
	add_child(cam)
	cam.make_current()
	var finestra := get_viewport().get_visible_rect().size
	cam.fov = 56.0 if finestra.x < finestra.y else 44.0
	Ambiente.fermo = true
	var cartella := Avvio.parametro("cartella", "/tmp")
	for ora: String in Avvio.parametro("ore", "0.42").split(","):
		Ambiente.imposta_ora(float(ora))
		for nome: String in Avvio.parametro("scatti", "aia").split(","):
			if nome == "luna" or nome == "sole":
				var d := Ambiente.luna_dir if nome == "luna" else Ambiente.sole_dir
				cam.look_at_from_position(Vector3(0, 7, 24), Vector3(0, 7, 24) + d)
			else:
				cam.look_at_from_position(SCATTI[nome][0], SCATTI[nome][1])
			for i in 8:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var file := "%s/%s-%s.png" % [cartella, nome, ora.replace(".", "")]
			get_viewport().get_texture().get_image().save_png(file)
			print("foto ", file, " chiamate=", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " triangoli=", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	get_tree().quit()


func _misura() -> void:
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED if Preferenze.leggera() else Viewport.MSAA_4X
