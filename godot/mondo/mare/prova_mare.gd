extends Node3D
## Banco di prova del mare: cielo, terra e mare veri, senza nonna né verde, con le viste che contano.
## godot --path . res://mondo/mare/prova_mare.tscn -- --scatti=belvedere,riva --ore=0.42,0.735 --cartella=/tmp/x
##   [--tempo=pioggia] [--stagione=estate] [--qualita=leggera]

## nome → [da dove, verso dove]
const SCATTI := {
	"belvedere": [Vector3(7.8, 1.7, 30.7), Vector3(5.0, 1.45, 31.5)],  # come la camera quando la nonna è al belvedere
	"costa": [Vector3(2.0, 3.2, 24.0), Vector3(8.0, -1.0, 45.0)],
	"riva": [Vector3(-4.0, 3.0, 32.5), Vector3(14.0, -3.0, 40.0)],
	"dalmare": [Vector3(6.0, 1.5, 58.0), Vector3(1.0, -1.6, 36.0)],
	"alto": [Vector3(28.0, 16.0, 18.0), Vector3(-6.0, -3.0, 55.0)],
	"scogli": [Vector3(6.0, 0.8, 33.5), Vector3(7.0, -2.9, 40.0)],
	"barca": [Vector3(-25.5, -1.2, 51.5), Vector3(-28.0, -2.55, 47.5)],
	"barca_nord": [Vector3(-25.0, -0.9, 44.0), Vector3(-28.0, -2.6, 47.5)],
	"largo": [Vector3(-20.0, 2.0, 34.0), Vector3(-60.0, -2.0, 120.0)],
	"luna": [],
	"sole": [],
}


func _ready() -> void:
	for scena: String in ["res://mondo/cielo/cielo.tscn", "res://mondo/terra/terra.tscn", "res://mondo/mare/mare.tscn"]:
		add_child((load(scena) as PackedScene).instantiate())
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED if Preferenze.leggera() else Viewport.MSAA_4X
	var cam := Camera3D.new()
	cam.far = 3000.0
	add_child(cam)
	cam.make_current()
	var finestra := get_viewport().get_visible_rect().size
	cam.fov = 56.0 if finestra.x < finestra.y else 44.0
	Ambiente.fermo = true
	var cartella := Avvio.parametro("cartella", "/tmp")
	for ora: String in Avvio.parametro("ore", "0.42").split(","):
		Ambiente.imposta_ora(float(ora))
		for nome: String in Avvio.parametro("scatti", "belvedere").split(","):
			if nome == "luna" or nome == "sole":
				var d := Ambiente.luna_dir if nome == "luna" else Ambiente.sole_dir
				d.y = 0.06
				cam.look_at_from_position(Vector3(0, 4, 30), Vector3(0, 4, 30) + d.normalized())
			else:
				cam.look_at_from_position(SCATTI[nome][0], SCATTI[nome][1])
			for i in 6:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var file := "%s/%s-%s.png" % [cartella, nome, ora.replace(".", "")]
			get_viewport().get_texture().get_image().save_png(file)
			print("foto ", file, " chiamate=", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " triangoli=", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	get_tree().quit()
