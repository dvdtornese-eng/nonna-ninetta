extends Node
## Il gioco arriva a pezzi: prima l'interfaccia con le ricette, poi la masseria, la casa, le piante, le immagini grandi, le voci.
## Ogni pacco è uno o più file .pck (parte comune + parte della qualità scelta) elencati in res://pacchi.json,
## che scrive strumenti/pubblica.sh (la divisione sta in pacchi.cfg). Nell'editor e nelle prove native i pacchi
## non esistono: è già tutto dentro. Il pacco «base» è quello con cui parte il motore e non sta nell'elenco.
## Finché la masseria non si vede, è da qui che avanza la schermata d'attesa della pagina (web/avvio.js).

signal avanzamento(nome: StringName, quota: float)

const ELENCO := "res://pacchi.json"
## I pacchi che servono prima di vedere la masseria, nell'ordine in cui arrivano, e la barra che riempiono
const PRIMA_DEL_MONDO: Array[StringName] = [&"fuori", &"nonna"]
const QUOTA_MOTORE := 0.35  ## la parte di barra già riempita da web/avvio.js
const QUOTA_PACCHI := 0.88  ## fin qui arrivano i pacchi; il resto è la grafica che si prepara
const TENTATIVI := 5  ## con pause di 1, 3, 5 e 7 secondi: un server che inciampa ha il tempo di riprendersi
const FERMO_S := 20.0  ## se in questo tempo di gioco che gira non arriva neanche un byte, si ricomincia il file
const PASSO_MAX_MS := 500  ## quanto di una pausa fra due fotogrammi entra nel conto qui sopra
const PREPARA_MAX_S := 45.0  ## oltre, si apre lo stesso: ciò che manca compare man mano
const PAUSA_NITIDA_S := 0.4  ## fra un'immagine grande e l'altra: rimetterle tutte insieme fermerebbe il gioco per un secondo

var _elenco: Dictionary = {}
var _aperti: Dictionary[String, bool] = {}  ## file .pck già caricati
var _in_arrivo: Dictionary[StringName, bool] = {}
var _chiesti: Dictionary[StringName, bool] = {}  ## pacchi aperti almeno una volta
var _mondo_visto := false
var _qualita: StringName = &""
var nitide := -1  ## quante immagini hanno preso la misura intera, a giro finito (lo guardano le prove)
var _fermo := ""  ## perché non ha più senso scaricare: «scaduto», «nuova», «link»


func _enter_tree() -> void:
	if FileAccess.file_exists(ELENCO):
		var letto: Variant = JSON.parse_string(FileAccess.get_file_as_string(ELENCO))
		if letto is Dictionary:
			_elenco = letto
	Eventi.mondo_pronto.connect(_mondo_pronto, CONNECT_ONE_SHOT)


func _ready() -> void:
	Preferenze.cambiate.connect(_cambiate)
	Eventi.tutto_pronto.connect(func() -> void:
		await _scalda()
		_nitide(), CONNECT_ONE_SHOT)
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
	var arrivato := 0.0
	for f: Dictionary in file:
		if not await _scarica(nome, f, arrivato, _peso_di(file)):
			riuscito = false
			break
		arrivato += float(f.peso)
	_in_arrivo[nome] = false
	if riuscito:
		if nome != &"nitido":  # le nitide si mettono a posto con calma, una alla volta (vedi sotto)
			for percorso: String in _elenco[String(nome)].get("immagini", []):
				rinnova(percorso)
		Eventi.pacco_pronto.emit(nome)
	else:
		# senza le immagini grandi si gioca lo stesso: restano quelle a metà
		if _fermo == "" and nome != &"nitido":
			_avvisa("pacco")
		if not _mondo_visto and nome in PRIMA_DEL_MONDO:
			# senza la masseria si gioca comunque con le ricette: via la schermata d'attesa
			_mondo_visto = true
			Ponte.attesa(1.0)
			Ponte.aperto()
	return riuscito


## Chiama `poi` appena il pacco c'è: subito se è già aperto (nell'editor e nelle prove native sempre), sennò quando arriva
func appena(nome: StringName, poi: Callable) -> void:
	while not pronto(nome):
		await Eventi.pacco_pronto
	if poi.is_valid():
		poi.call()


## In qualità piena si apre con le immagini di fuori a metà misura; quelle intere arrivano per ultime e prendono il loro
## posto una alla volta. I materiali non se ne accorgono: l'immagine è la stessa, cambia solo ciò che ha dentro.
func _nitide() -> void:
	if Preferenze.leggera() or not _elenco.has("nitido") or not await apri(&"nitido"):
		return
	var fatte := 0
	for percorso: String in _elenco.nitido.get("immagini", []):
		await get_tree().create_timer(PAUSA_NITIDA_S).timeout
		if Preferenze.leggera():
			return
		if rinnova(percorso):
			fatte += 1
	nitide = fatte


## Rilegge dal suo file un'immagine già in uso; false se nessuno la usa (chi la chiederà dopo avrà già quella intera)
static func rinnova(percorso: String) -> bool:
	if not ResourceLoader.has_cached(percorso):
		return false
	var figura := ResourceLoader.get_cached_ref(percorso)
	if figura is CompressedTexture2D:
		var compressa := figura as CompressedTexture2D
		return compressa.load(compressa.load_path) == OK
	if figura is ImageTexture:
		var dentro := Image.new()
		if dentro.load_ktx_from_buffer(FileAccess.get_file_as_bytes(percorso)) == OK:
			(figura as ImageTexture).set_image(dentro)
			return true
	return false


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
	await _grafica_pronta(PREPARA_MAX_S)
	vista.queue_free()


## Prima di togliere il velo si aspetta che la grafica in vista sia pronta: la barra avanza e la pagina non si blocca
func prepara() -> void:
	await _grafica_pronta(PREPARA_MAX_S, func(quota: float) -> void:
		if not _mondo_visto:
			Ponte.attesa(QUOTA_PACCHI + (0.99 - QUOTA_PACCHI) * quota, "Preparo la luce del Salento…"))


func _grafica_pronta(massimo: float, avanza: Callable = Callable()) -> void:
	var inizio := Time.get_ticks_msec()
	var fermi := 0
	var tanti := 1
	# tre fotogrammi di fila senza richieste nuove: il primo disegno di un pezzo ne chiede altre (ombre, luci)
	while fermi < 3 and Time.get_ticks_msec() - inizio < massimo * 1000.0:
		await get_tree().process_frame
		var mancano := Ponte.da_preparare()
		fermi = fermi + 1 if mancano == 0 else 0
		tanti = maxi(tanti, mancano)
		if avanza.is_valid() and mancano > 0:
			avanza.call(1.0 - float(mancano) / tanti)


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
	Ponte.aperto()


func _barra(nome: StringName, quota: float) -> void:
	avanzamento.emit(nome, quota)
	if _mondo_visto or nome not in PRIMA_DEL_MONDO:
		return
	var testo := "Apro la masseria…" if nome == &"fuori" else "La nonna sta arrivando…"
	Ponte.attesa(QUOTA_MOTORE + (QUOTA_PACCHI - QUOTA_MOTORE) * _quota_prima(nome, quota), testo)


## Quanta parte di ciò che serve prima della masseria è arrivata, a peso: il pacco grosso muove la barra più del piccolo
func _quota_prima(nome: StringName, quota: float) -> float:
	var fatto := 0.0
	var tutto := 0.0
	for p: StringName in PRIMA_DEL_MONDO:
		var voce: Dictionary = _elenco.get(String(p), {})
		var peso := _peso_di(voce.get("comune", []) + voce.get(String(Preferenze.qualita()), []))
		tutto += peso
		if PRIMA_DEL_MONDO.find(p) < PRIMA_DEL_MONDO.find(nome):
			fatto += peso
		elif p == nome:
			fatto += peso * quota
	return fatto / maxf(1.0, tutto)


func _peso_di(file: Array) -> float:
	var somma := 0.0
	for f: Dictionary in file:
		somma += float(f.peso)
	return somma


## `gia` e `totale` in byte: quanto del pacco è già arrivato con gli altri suoi file, e quanto pesa in tutto
func _scarica(nome: StringName, file: Dictionary, gia: float, totale: float) -> bool:
	if _fermo != "":
		return false
	# Nella cartella temporanea: sul web è solo in memoria. In user:// finirebbe nell'archivio del browser due volte.
	var destinazione := OS.get_temp_dir().path_join(str(file.nome))
	var http := HTTPRequest.new()
	http.download_file = destinazione
	http.use_threads = false
	http.accept_gzip = false
	# senza thread ne legge un pezzo per fotogramma: con i 64 kB di partenza un pacco da 10 MB vorrebbe 160 fotogrammi
	http.download_chunk_size = 2 * 1024 * 1024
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
		var arrivati := 0
		var fermo_ms := 0
		var prima := Time.get_ticks_msec()
		while esito.is_empty():
			var adesso := http.get_downloaded_bytes()
			var ora := Time.get_ticks_msec()
			fermo_ms = 0 if adesso != arrivati else conta_fermo(fermo_ms, ora - prima)
			arrivati = adesso
			prima = ora
			if fermo_ms > FERMO_S * 1000.0:
				# il server ha smesso di rispondere senza chiudere: HTTPRequest aspetterebbe per sempre
				http.request_completed.disconnect(fatto)
				http.cancel_request()
				esito = [HTTPRequest.RESULT_TIMEOUT, 0]
				break
			_barra(nome, (gia + minf(arrivati, float(file.peso))) / maxf(1.0, totale))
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
		# si scrive anche il tentativo andato male (finisce nel diario dell'apertura): senza, un pacco che si ripete pare fermo
		push_warning("Pacco %s non arrivato (%s): codice %s, %d byte su %d" % [file.nome, perche, esito, _peso(destinazione), int(file.peso)])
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


## Quanto tempo il file è rimasto fermo mentre il gioco girava. Un fotogramma che arriva dopo una pausa lunga (scheda
## nascosta, pagina inchiodata da uno shader) conta al massimo PASSO_MAX_MS: in quella pausa nessuno leggeva la rete,
## e senza questo al ritorno si buttava via un pacco quasi arrivato, fino a rinunciare dopo tre volte.
static func conta_fermo(finora_ms: int, passati_ms: int) -> int:
	return finora_ms + mini(passati_ms, PASSO_MAX_MS)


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
