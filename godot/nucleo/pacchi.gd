extends Node
## Il gioco arriva a pezzi: prima l'interfaccia con le ricette, poi la masseria, la casa, le piante, le voci.
## Ogni pacco è uno o più file .pck (parte comune + parte della qualità scelta) elencati in res://pacchi.json,
## che scrive strumenti/pubblica.sh (la divisione sta in pacchi.cfg). Nell'editor e nelle prove native i pacchi
## non esistono: è già tutto dentro. Il pacco «base» è quello con cui parte il motore e non sta nell'elenco.
## Finché la masseria non si vede, è da qui che avanza la schermata d'attesa della pagina (web/avvio.js).

signal avanzamento(nome: StringName, quota: float)

const ELENCO := "res://pacchi.json"
## I pacchi che servono prima di vedere la masseria, nell'ordine in cui arrivano, e la barra che riempiono
const PRIMA_DEL_MONDO: Array[StringName] = [&"fuori", &"nonna"]
const QUOTA_MOTORE := 0.55  ## la parte di barra già riempita da web/avvio.js
const TENTATIVI := 3

var _elenco: Dictionary = {}
var _aperti: Dictionary[String, bool] = {}  ## file .pck già caricati
var _in_arrivo: Dictionary[StringName, bool] = {}
var _chiesti: Dictionary[StringName, bool] = {}  ## pacchi aperti almeno una volta
var _mondo_visto := false
var _qualita: StringName = &""
var _fermo := ""  ## perché non ha più senso scaricare: «scaduto», «nuova», «link»


func _enter_tree() -> void:
	if FileAccess.file_exists(ELENCO):
		var letto: Variant = JSON.parse_string(FileAccess.get_file_as_string(ELENCO))
		if letto is Dictionary:
			_elenco = letto
	Eventi.mondo_pronto.connect(_mondo_pronto, CONNECT_ONE_SHOT)


func _ready() -> void:
	Preferenze.cambiate.connect(_cambiate)
	Eventi.tutto_pronto.connect(_scalda, CONNECT_ONE_SHOT)
	_qualita = Preferenze.qualita()


## I file che servono a questo pacco con la qualità di adesso e non ancora caricati
func mancanti(nome: StringName) -> Array:
	var voce: Dictionary = _elenco.get(String(nome), {})
	var tutti: Array = voce.get("comune", []) + voce.get(String(Preferenze.qualita()), [])
	return tutti.filter(func(f: Dictionary) -> bool: return not _aperti.has(str(f.nome)))


func pronto(nome: StringName) -> bool:
	return mancanti(nome).is_empty()


## Scarica e apre il pacco; torna true quando i suoi file si possono caricare.
## Uso: `if await Pacchi.apri(&"fuori"): add_child(load("res://mondo/terra/terra.tscn").instantiate())`
func apri(nome: StringName) -> bool:
	while _in_arrivo.get(nome, false):
		await get_tree().process_frame
	_chiesti[nome] = true
	var file := mancanti(nome)
	if file.is_empty():
		return true
	_in_arrivo[nome] = true
	var riuscito := true
	for i in file.size():
		if not await _scarica(nome, file[i], i, file.size()):
			riuscito = false
			break
	_in_arrivo[nome] = false
	if riuscito:
		Eventi.pacco_pronto.emit(nome)
	elif not _mondo_visto and nome in PRIMA_DEL_MONDO:
		# senza la masseria si gioca comunque con le ricette: via la schermata d'attesa
		_mondo_visto = true
		Ponte.attesa(1.0)
	return riuscito


## Cambiata la qualità: ciò che è già aperto va completato con l'altra metà. Le immagini e le forme già in memoria
## però restano quelle di prima: si propone di ricaricare.
func _cambiate() -> void:
	if Preferenze.qualita() == _qualita:
		return
	_qualita = Preferenze.qualita()
	if not _elenco.is_empty() and not _chiesti.is_empty():
		_avvisa("qualita")
	for nome: StringName in _chiesti.keys():
		if not pronto(nome):
			apri(nome)


## Gli shader si compilano la prima volta che qualcosa si vede: senza questo, entrando in casa il gioco si inchioda.
## Si fa in un mondo a parte, disegnato in una finestrella fuori dallo schermo: copie dei pezzi della casa (e della
## nonna) con le lampade e l'ambiente di casa e senza il sole, cioè le varianti che serviranno dentro. Un pezzo per
## fotogramma, e la scena vera non si tocca. Se la casa ha un suo scalda(), fa lei.
func _scalda() -> void:
	var dentro := Gioco.dentro
	if dentro == null or dentro.visible:
		return
	for figlio in dentro.get_children():
		if figlio.has_method(&"scalda"):
			await figlio.call(&"scalda")
			return
	var vista := SubViewport.new()
	vista.size = Vector2i(64, 64)
	vista.own_world_3d = true
	vista.msaa_3d = get_viewport().msaa_3d
	vista.scaling_3d_scale = get_viewport().scaling_3d_scale
	vista.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vista)
	var occhio := Camera3D.new()
	occhio.projection = Camera3D.PROJECTION_ORTHOGONAL
	occhio.size = 24.0  # metri: tutta la casa, da cucina a cantina
	occhio.far = 40.0
	occhio.environment = load("res://casa/ambiente_casa.tres") as Environment
	vista.add_child(occhio)
	occhio.global_transform = Transform3D(Basis.from_euler(Vector3(-PI / 2.0, 0.0, 0.0)), Vector3(0.0, Quote.INTERNI_Y + 20.0, 0.0))
	for luce: Light3D in dentro.find_children("*", "Light3D", true, false):
		if luce.visible:
			var copia := luce.duplicate(0) as Light3D
			vista.add_child(copia)
			copia.global_transform = luce.global_transform
	var pezzi: Array[Node] = dentro.find_children("*", "MeshInstance3D", true, false)
	pezzi.append_array(dentro.find_children("*", "MultiMeshInstance3D", true, false))
	if Gioco.nonna != null:
		pezzi.append_array(Gioco.nonna.find_children("*", "MeshInstance3D", true, false))
	# un pezzo per ogni insieme di materiali mai visto: gli altri userebbero gli stessi shader
	var visti: Dictionary[String, bool] = {}
	for g: GeometryInstance3D in pezzi:
		var chiave := _materiali_di(g)
		if visti.has(chiave):
			continue
		visti[chiave] = true
		var copia := _copia(g)
		vista.add_child(copia)
		# al centro della finestrella, sennò la camera lo scarta senza compilare niente
		var scatola := copia.get_aabb()
		copia.global_position = Vector3(0.0, Quote.INTERNI_Y, 0.0) - scatola.get_center()
		await get_tree().process_frame
		if not is_instance_valid(g):
			break
	await get_tree().process_frame
	vista.queue_free()


func _copia(g: GeometryInstance3D) -> GeometryInstance3D:
	var copia: GeometryInstance3D
	if g is MeshInstance3D:
		var m := MeshInstance3D.new()
		m.mesh = (g as MeshInstance3D).mesh
		for i in (g as MeshInstance3D).get_surface_override_material_count():
			m.set_surface_override_material(i, (g as MeshInstance3D).get_surface_override_material(i))
		copia = m
	else:
		var mm := MultiMeshInstance3D.new()
		mm.multimesh = (g as MultiMeshInstance3D).multimesh
		copia = mm
	copia.material_override = g.material_override
	copia.material_overlay = g.material_overlay
	copia.cast_shadow = g.cast_shadow
	return copia


func _materiali_di(g: GeometryInstance3D) -> String:
	var chiave := g.get_class()
	if g.material_override != null:
		return chiave + str(g.material_override.get_rid().get_id())
	var maglia: Mesh = null
	if g is MeshInstance3D:
		maglia = (g as MeshInstance3D).mesh
	elif g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh != null:
		maglia = (g as MultiMeshInstance3D).multimesh.mesh
	if maglia != null:
		for i in maglia.get_surface_count():
			var m := maglia.surface_get_material(i)
			if g is MeshInstance3D and (g as MeshInstance3D).get_surface_override_material(i) != null:
				m = (g as MeshInstance3D).get_surface_override_material(i)
			chiave += " " + str(m.get_rid().get_id() if m != null else 0)
	return chiave


func _mondo_pronto() -> void:
	_mondo_visto = true
	# un fotogramma disegnato dietro il velo, poi il velo si toglie
	for i in 2:
		await get_tree().process_frame
	Ponte.attesa(1.0)


func _barra(nome: StringName, quota: float) -> void:
	avanzamento.emit(nome, quota)
	var i := PRIMA_DEL_MONDO.find(nome)
	if _mondo_visto or i < 0:
		return
	var testo := "Apro la masseria…" if nome == &"fuori" else "La nonna sta arrivando…"
	Ponte.attesa(minf(0.99, QUOTA_MOTORE + (1.0 - QUOTA_MOTORE) * (i + quota) / PRIMA_DEL_MONDO.size()), testo)


func _scarica(nome: StringName, file: Dictionary, indice: int, quanti: int) -> bool:
	if _fermo != "":
		return false
	# Nella cartella temporanea: sul web è solo in memoria. In user:// finirebbe nell'archivio del browser due volte.
	var destinazione := OS.get_temp_dir().path_join(str(file.nome))
	var http := HTTPRequest.new()
	http.download_file = destinazione
	http.use_threads = false
	http.accept_gzip = false
	add_child(http)
	var riuscito := false
	var tentativo := 0
	while tentativo < TENTATIVI:
		var esito: Array = []
		var fatto := func(r: int, codice: int, _i: PackedStringArray, _c: PackedByteArray) -> void: esito.append_array([r, codice])
		http.request_completed.connect(fatto, CONNECT_ONE_SHOT)
		if http.request(Rete.vicino(str(file.nome) + "?v=" + str(file.versione))) != OK:
			http.request_completed.disconnect(fatto)
			break
		while esito.is_empty():
			_barra(nome, (indice + clampf(http.get_downloaded_bytes() / maxf(1.0, float(file.peso)), 0.0, 1.0)) / quanti)
			await get_tree().process_frame
		# il peso si controlla: una pagina d'accesso scaduto o un file a metà non devono passare per un pacco
		if esito[0] == HTTPRequest.RESULT_SUCCESS and esito[1] == 200 and _peso(destinazione) == int(file.peso):
			riuscito = ProjectSettings.load_resource_pack(destinazione)
			if riuscito:
				_aperti[str(file.nome)] = true
			else:
				push_error("Pacco non leggibile: " + str(file.nome))
			break
		var perche: String = await _perche()
		if perche in ["scaduto", "nuova", "link"]:
			_fermo = perche
			_avvisa(perche)
			break
		if perche == "rete":
			# senza rete i tentativi non si consumano: si aspetta che torni e si ricomincia il file
			_avvisa("rete")
			while perche == "rete":
				await get_tree().create_timer(3.0).timeout
				perche = await _perche()
			_avvisa("")
			continue
		tentativo += 1
		if tentativo < TENTATIVI:
			await get_tree().create_timer(2.0 * tentativo - 1.0).timeout
	if not riuscito:
		push_warning("Pacco non scaricato: " + str(file.nome))
	http.queue_free()
	return riuscito


## Che cosa è successo, chiesto al browser (web/ponte.js); fuori dal web non si sa e si riprova
func _perche() -> String:
	var ponte := JavaScriptBridge.get_interface("NinettaPonte") if OS.has_feature("web") else null
	if ponte == null:
		return "server"
	var risposta: Array[String] = []
	var richiamo := JavaScriptBridge.create_callback(func(a: Array) -> void: risposta.append(str(a[0])))
	ponte.perche(richiamo)
	while risposta.is_empty():
		await get_tree().process_frame
	return risposta[0]


func _avvisa(tipo: String) -> void:
	var ponte := JavaScriptBridge.get_interface("NinettaPonte") if OS.has_feature("web") else null
	if ponte != null:
		ponte.avviso(tipo)


func _peso(percorso: String) -> int:
	var f := FileAccess.open(percorso, FileAccess.READ)
	return -1 if f == null else int(f.get_length())
