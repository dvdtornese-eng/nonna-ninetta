extends Node
## Il regista delle prove: guida il gioco da un elenco di passi e fa le foto. Solo con --prova=<file.json> (nativo)
## o ?prova=1 (web, dove i passi arrivano da window.passiProva come testo JSON e gli esiti vanno in console con «PROVA»).
## Un passo è un dizionario con UNA di queste chiavi:
##   {"ora":0.42} {"ferma":true} {"salta":"pozzo"} {"vai":"orto"} {"clip":["Pozzo",4.2]} {"aspetta":1.5} {"fotogrammi":10}
##   {"camera":[[x,y,z],[mx,my,mz],fov]} {"camera":null} {"ambiente":["inverno","pioggia","natale"]}
##   {"vista":["ricetta","fave-e-cicorie"]} {"tocca":[x,y]} {"trascina":[[x,y],[x,y],durata]} {"scrivi":"testo"} {"tasto":"Escape"}
##   {"passa":40} fa passare 40 secondi alla nonna senza disegnarli
##   {"piedi":"belvedere"} ci manda la nonna e conta gli scatti dei piedi mentre cammina (con --headless --fixed-fps 60)
##   {"primo_piano":["cane",1.4]} la camera guarda da vicino la nonna o un animale (specie), a quei metri
##   {"vezzo":["cane","zampa"]} fa fare a un animale fermo una delle sue piccole cose (se in quel momento può)
##   {"chiama":["Gioco.nonna","saluta",[]]} {"foto":"/tmp/a.png"} {"misure":"nome"} {"attendi":"mondo_pronto"} {"attendi":"tutto"} {"esci":0}
##   {"apri":"casa"} aspetta un pacco, {"mostra":"res://modelli/pozzo.glb"} aggiunge un modello alla scena (controllo dei pacchi)
##   {"scatto":"nome"} stampa il fotogramma più lungo dall'ultimo scatto (per gli intoppi)
##   {"memoria":25} le immagini più pesanti in memoria video (solo nativo), {"rami":true} chiamate e triangoli per ramo della scena
##   {"campo":[x,y,l,a]} mette un campo di testo di prova (tastiera del telefono), {"leggi_campo":true} ne stampa il testo
## Le coordinate dello schermo sono in punti dell'interfaccia (come i px del CSS).

var _pronto := false
var _tutto := false
var _campo: LineEdit
var _ultimo := 0  ## microsecondi dell'ultimo fotogramma
var _peggiore := 0  ## il fotogramma più lungo dall'ultimo {"scatto":…}


func _process(_delta: float) -> void:
	var adesso := Time.get_ticks_usec()
	if _ultimo > 0:
		_peggiore = maxi(_peggiore, adesso - _ultimo)
	_ultimo = adesso


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Eventi.tutto_pronto.connect(func() -> void: _tutto = true)
	Eventi.mondo_pronto.connect(func() -> void:
		_pronto = true
		print("PROVA mondo"))
	var testo: String
	if OS.has_feature("web"):
		var w := JavaScriptBridge.get_interface("window")
		while w.passiProva == null:
			await get_tree().process_frame
		testo = str(w.passiProva)
	else:
		testo = FileAccess.get_file_as_string(Avvio.parametro("prova"))
	var passi: Variant = JSON.parse_string(testo)
	if not passi is Array:
		push_error("PROVA: passi non leggibili")
		get_tree().quit(2)
		return
	for p: Dictionary in passi:
		await _fai(p)
	print("PROVA fine")
	if not OS.has_feature("web"):
		get_tree().quit(0)


func _fai(p: Dictionary) -> void:
	var chiave: String = p.keys()[0]
	var v: Variant = p[chiave]
	match chiave:
		"ora": Ambiente.imposta_ora(v)
		"ferma": Ambiente.fermo = v
		"ambiente": Ambiente.imposta(StringName(v[0]), StringName(v[1]), StringName(v[2]))
		"salta": Gioco.nonna.salta(StringName(v))
		"piedi":  # manda la nonna in un posto e conta i fotogrammi in cui un piede salta di più di 15 cm
			await _piedi(StringName(v))
		"passa":  # tanti secondi della nonna in un fotogramma solo: per le attese lunghe, senza disegnarle
			for i in int(float(v) / 0.05):
				Gioco.nonna.passo_mondo(0.05)
		"vai": Gioco.nonna.vai_a(StringName(v))
		"clip": Gioco.nonna.forza_clip(StringName(v[0]), v[1])
		"aspetta": await get_tree().create_timer(v).timeout
		"fotogrammi":
			for i in int(v):
				await get_tree().process_frame
		"attendi":
			if v == "tutto":
				while not _tutto:
					await get_tree().process_frame
			if v == "mondo_pronto":
				while not _pronto:
					await get_tree().process_frame
		"camera":
			if Gioco.camera:
				Gioco.camera.fissa(v != null, _v3(v[0]) if v else Vector3.ZERO, _v3(v[1]) if v else Vector3.ZERO, float(v[2]) if v and v.size() > 2 else 0.0)
		"primo_piano": _primo_piano(str(v[0]), float(v[1]) if v.size() > 1 else 1.6)
		"vezzo": _vezzo(str(v[0]), StringName(v[1]))
		"vista": Gioco.interfaccia.apri(StringName(v[0]), v[1] if v.size() > 1 else "")
		"tocca": await _tocca(Vector2(v[0], v[1]))
		"trascina": await _trascina(Vector2(v[0][0], v[0][1]), Vector2(v[1][0], v[1][1]), v[2] if v.size() > 2 else 0.4)
		"scrivi":
			for c in str(v):
				var k := InputEventKey.new()
				k.unicode = c.unicode_at(0)
				k.pressed = true
				Input.parse_input_event(k)
				await get_tree().process_frame
		"tasto":
			for giu: bool in [true, false]:
				var k := InputEventKey.new()
				k.keycode = OS.find_keycode_from_string(v)
				k.physical_keycode = k.keycode
				k.pressed = giu
				Input.parse_input_event(k)
				await get_tree().process_frame
		"chiama":
			var pezzi := str(v[0]).split(".")
			var chi: Object = get_node("/root/" + pezzi[0])
			for i in range(1, pezzi.size()):
				chi = chi.get(pezzi[i])
			print("PROVA ", v[0], ".", v[1], " → ", chi.callv(v[1], v[2] if v.size() > 2 else []))
		"foto":
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			if OS.has_feature("web"):
				# la foto la scatta la pagina (strumenti/prova-web.mjs): si aspetta che l'abbia presa
				print("PROVA foto ", v)
				var w := JavaScriptBridge.get_interface("window")
				while str(w.provaFotoFatta) != str(v):
					await get_tree().process_frame
			else:
				img.save_png(v)
				print("PROVA foto ", v, " ", img.get_size())
		"misure":
			print("PROVA misure ", v, " ", JSON.stringify({"chiamate": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), "triangoli": Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), "immagini_mb": snappedf(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0, 0.1), "video_mb": snappedf(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, 0.1), "fps": Engine.get_frames_per_second(), "nodi": Performance.get_monitor(Performance.OBJECT_NODE_COUNT)}))
		"apri": print("PROVA pacco ", v, " ", await Pacchi.apri(StringName(v)))
		"nitide":
			# in qualità piena si aspetta che le immagini grandi, arrivate dopo l'apertura, siano tutte al loro posto
			while not Preferenze.leggera() and Pacchi.nitide < 0:
				await get_tree().process_frame
			print("PROVA nitide ", Pacchi.nitide)
		"mostra":
			# «%q» diventa «-leggera» con la qualità leggera, se quel modello esiste
			var percorso := str(v).replace("%q", "-leggera" if Preferenze.leggera() else "")
			var scena := load(percorso) as PackedScene
			if scena == null:
				push_error("PROVA: non si carica " + percorso)
			else:
				if get_tree().root.find_children("*", "DirectionalLight3D", true, false).is_empty():
					var sole := DirectionalLight3D.new()
					sole.rotation_degrees = Vector3(-42, 35, 0)
					get_tree().current_scene.add_child(sole)
					var aria := WorldEnvironment.new()
					aria.environment = Environment.new()
					aria.environment.background_mode = Environment.BG_COLOR
					aria.environment.background_color = Color(0.55, 0.7, 0.85)
					aria.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
					aria.environment.ambient_light_color = Color(0.55, 0.6, 0.7)
					get_tree().current_scene.add_child(aria)
				get_tree().current_scene.add_child(scena.instantiate())
				print("PROVA mostrato ", percorso)
		"memoria": load("res://strumenti/memoria.gd").stampa(get_tree(), int(v))
		"rami": await load("res://strumenti/rami.gd").stampa(get_tree())
		"scatto":
			print("PROVA misure scatto-", v, " fotogramma più lungo ", _peggiore / 1000, " ms")
			_peggiore = 0
		"campo":
			var strato := CanvasLayer.new()
			strato.layer = 100
			_campo = LineEdit.new()
			_campo.position = Vector2(v[0], v[1])
			_campo.size = Vector2(v[2], v[3])
			strato.add_child(_campo)
			add_child(strato)
		"leggi_campo": print("PROVA campo ", JSON.stringify(_campo.text))
		"esci": get_tree().quit(int(v))
		_: push_error("PROVA: passo sconosciuto " + chiave)


func _v3(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])


## Le coordinate dell'interfaccia diventano quelle della finestra
func _finestra(p: Vector2) -> Vector2:
	return get_tree().root.get_final_transform() * p


func _bottone(p: Vector2, giu: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = giu
	e.position = _finestra(p)
	e.global_position = e.position
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if giu else 0
	Input.parse_input_event(e)
	await get_tree().process_frame


func _tocca(p: Vector2) -> void:
	await _bottone(p, true)
	await _bottone(p, false)


func _trascina(da: Vector2, a: Vector2, durata: float) -> void:
	await _bottone(da, true)
	var n := maxi(3, int(durata * 30.0))
	for i in n:
		var e := InputEventMouseMotion.new()
		e.position = _finestra(da.lerp(a, (i + 1.0) / n))
		e.global_position = e.position
		e.relative = _finestra(da.lerp(a, (i + 1.0) / n)) - _finestra(da.lerp(a, float(i) / n))
		e.button_mask = MOUSE_BUTTON_MASK_LEFT
		Input.parse_input_event(e)
		await get_tree().process_frame
	await _bottone(a, false)


## La camera da vicino sulla nonna («nonna») o sul primo animale di quella specie, di tre quarti da davanti
func _piedi(dove: StringName) -> void:
	var n: Node3D = Gioco.nonna
	var sk: Skeleton3D = n.scheletro()
	var ossa := [sk.find_bone("mixamorig_LeftFoot"), sk.find_bone("mixamorig_RightFoot")]
	var da: StringName = n.luogo
	n.vai_a(dove)
	var prima: Array[Vector3] = []
	var dentro: bool = n.dentro
	var scatti := 0
	var peggio := 0.0
	var quanti := 0
	var fermi := 0
	while quanti < 3600 and fermi < 120:
		await get_tree().process_frame
		quanti += 1
		fermi = fermi + 1 if not n.in_cammino else 0
		if n.dentro != dentro:  # la porta: cambia il mondo dietro il velo
			dentro = n.dentro
			prima = []
		var ora: Array[Vector3] = []
		for o: int in ossa:
			ora.append((sk.global_transform * sk.get_bone_global_pose(o)).origin - n.global_position)
		for i in prima.size():
			var d := ora[i].distance_to(prima[i])
			peggio = maxf(peggio, d)
			if d > 0.15:
				scatti += 1
		prima = ora
	print("PROVA piedi %s>%s: scatti %d su %d fotogrammi, peggio %.0f cm, arrivata %s" % [da, dove, scatti, quanti, peggio * 100.0, n.luogo == dove])


func _vezzo(chi: String, quale: StringName) -> void:
	var a := get_tree().get_first_node_in_group(&"animali")
	for b: Node3D in (a.bestie if a else []):
		if str(b.specie) == chi and "vezzi" in b:
			b.vezzi.nome = quale
			b.vezzi.durata = 60.0
			b.vezzi.t = 1.0
			print("PROVA vezzo ", chi, " ", quale, " stato=", b.stato)
			return
	print("PROVA vezzo: non trovo ", chi)


func _primo_piano(chi: String, metri: float) -> void:
	var n: Node3D = null
	var alto := 1.45
	if chi == "nonna":
		n = Gioco.nonna
	else:
		var a := get_tree().get_first_node_in_group(&"animali")
		for b: Node3D in (a.bestie if a else []):
			if str(b.specie) == chi:
				n = b
				alto = b.altezza_corpo()
				break
	if n == null or Gioco.camera == null:
		print("PROVA primo piano: non trovo ", chi)
		return
	var mira := n.global_position + Vector3.UP * alto
	var davanti := n.global_basis.z.normalized()
	Gioco.camera.fissa(true, mira + (davanti + davanti.cross(Vector3.UP) * 0.5).normalized() * metri + Vector3.UP * metri * 0.15, mira, 40.0)
	print("PROVA primo piano ", chi, " visibile=", n.is_visible_in_tree())
