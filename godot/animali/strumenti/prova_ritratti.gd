extends Node3D
## Ritratti degli animali: ogni specie da vicino, da più lati, su un fondo neutro con la luce del gioco, in un colpo
## solo (avviare il mondo per ogni foto costerebbe un minuto a foto).
## Uso: SCENA=res://animali/strumenti/prova_ritratti.tscn animali/prova.sh 480x480 '[]' --cartella=/tmp/x [--quali=asino,cane]
## (--prova=… lo aggiunge lo script ma qui non serve)

## vista: [giro attorno all'animale in gradi (0 = di fronte al muso), distanza in m, alzo in gradi, mira (metà corpo
## o muso)]
const VISTE := {
	"tre_quarti": [35.0, 1.0, 18.0, false],
	"lato": [90.0, 1.0, 8.0, false],
	"muso": [25.0, 0.45, 8.0, true],
	"dietro": [145.0, 1.0, 28.0, false],
}

## specie → [distanza del corpo, altezza del centro, muso davanti all'osso della testa (m), stati da ritrarre]
const SOGGETTI := {
	"asino": [2.6, 0.95, 0.18, ["guarda"]],
	"cane": [1.35, 0.38, 0.09, ["ferma", "guardia", "dorme"]],
	"gatto_nero": [0.95, 0.2, 0.05, ["sveglio", "lava", "dorme"]],
	"gatto_rosso": [0.95, 0.2, 0.05, ["sveglio"]],
	"gallina": [0.95, 0.22, 0.0, ["ferma"]],
	"gallo": [1.3, 0.34, 0.0, ["ferma"]],
	"pulcino": [0.45, 0.06, 0.0, ["ferma"]],
}

var _cam := Camera3D.new()
var _sole := DirectionalLight3D.new()
var _suolo := MeshInstance3D.new()


func _ready() -> void:
	var cartella := Avvio.parametro("cartella")
	if cartella == "":
		cartella = "/tmp/ritratti"
	DirAccess.make_dir_recursive_absolute(cartella)
	var quali := Avvio.parametro("quali").split(",", false)
	var viste := Avvio.parametro("viste").split(",", false)
	_scena()
	Ambiente.fermo = true
	Ambiente.imposta_ora(float(Avvio.parametro("ora")) if Avvio.parametro("ora") != "" else 0.45)
	var animali := (load("res://animali/animali.tscn") as PackedScene).instantiate()
	add_child(animali)
	animali.set_process(false)
	await get_tree().process_frame
	_sole.look_at_from_position(Ambiente.sole_dir, Vector3.ZERO)
	var soggetti := _soggetti(animali.bestie)
	animali.volanti.visible = false
	if animali._macchie:
		animali._macchie.visible = false
	for nome: String in SOGGETTI:
		if not quali.is_empty() and not quali.has(nome):
			continue
		var b: Bestia = soggetti[nome]
		for a: Bestia in animali.bestie:
			a.visible = a == b
		var dentro := not b.nel_mondo
		b.get_parent().visible = true
		(animali.get_node("%Fuori") as Node3D).visible = not dentro
		for stato: String in SOGGETTI[nome][3]:
			_posa(b, StringName(stato))
			_suolo.global_position = b.global_position - Vector3(0, 0.002, 0)
			for v: String in VISTE:
				if not viste.is_empty() and not viste.has(v):
					continue
				_inquadra(b, SOGGETTI[nome], VISTE[v])
				for i in 3:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("%s/%s_%s_%s.png" % [cartella, nome, stato, v])
		print("PROVA ritratto ", nome, " triangoli ", _triangoli(b))
	get_tree().quit()


func _scena() -> void:
	var w := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.62, 0.68, 0.74)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.68, 0.74, 0.88)
	e.ambient_light_energy = 0.65
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	w.environment = e
	add_child(w)
	_sole.shadow_enabled = true
	_sole.directional_shadow_max_distance = 12.0
	_sole.light_color = Color(1.0, 0.94, 0.85)
	_sole.light_energy = 1.15
	add_child(_sole)
	var piano := PlaneMesh.new()
	piano.size = Vector2(30, 30)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.56, 0.42, 0.28)
	mat.roughness = 1.0
	piano.material = mat
	_suolo.mesh = piano
	add_child(_suolo)
	_cam.fov = 32.0
	_cam.near = 0.02
	add_child(_cam)
	_cam.current = true


func _soggetti(bestie: Array) -> Dictionary:
	var s := {}
	for b: Bestia in bestie:
		var nome := String(b.specie)
		if b is Gatto:
			nome = "gatto_nero" if b.nel_mondo else "gatto_rosso"
		if not s.has(nome):
			s[nome] = b
	return s


## Ferma l'animale in una posa: entra nello stato e fa girare l'animazione finché si assesta
func _posa(b: Bestia, stato: StringName) -> void:
	b.fermati()
	b.velocita = 0.0
	b.cambia(stato, 100.0)
	for i in 50:
		b._t += 0.033
		b.anima(0.033)


func _inquadra(b: Bestia, s: Array, v: Array) -> void:
	var muso: bool = v[3]
	var mira: Vector3 = b.global_position + Vector3(0, s[1], 0)
	if muso:
		# il muso segue la testa: chi dorme o si lava la tiene altrove
		var q := b.get("corpo") as Quadrupede
		mira = q.posizione_osso(&"testa") + b.global_basis.z * float(s[2]) if q else b.to_global(Vector3(0, s[1] * 1.7, s[1] * 0.6))
	var yaw := b.global_rotation.y + deg_to_rad(v[0])
	var alzo := deg_to_rad(v[2])
	var d: float = s[0] * v[1]
	_cam.look_at_from_position(mira + Vector3(sin(yaw) * cos(alzo), sin(alzo), cos(yaw) * cos(alzo)) * d, mira)


func _triangoli(b: Node) -> int:
	var n := 0
	for m: MeshInstance3D in b.find_children("*", "MeshInstance3D", true, false):
		for s in m.mesh.get_surface_count():
			var a := m.mesh.surface_get_arrays(s)
			n += (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	return n
