class_name ModelloCasa
extends RefCounted
## Prepara il modello degli interni (già alleggerito da strumenti/cuoci.mjs e ripulito da strumenti/togli.py): il guscio diviso per stanza, i materiali del modello portati nel nostro shader di superficie.

const F := preload("res://casa/forme.gd")
const Pane := preload("res://casa/dettagli_pane.gd")
const SUPERFICIE := preload("res://materiali/interni/superficie.gdshader")
const SUPERFICIE_DUE := preload("res://materiali/interni/superficie_due.gdshader")
const VISTA := preload("res://materiali/interni/vista.gdshader")
const MURATURA := preload("res://materiali/interni/muratura.gdshader")  ## pavimenti, tufo e calce del guscio
const DETTAGLIO := "res://materiali/interni/dettaglio.webp"  ## si apre con load: lo script sta nella base, l'immagine nel pacco casa
## in quanti passi si vestono le maglie del modello e si uniscono gli arredi: un passo, un fotogramma
const FETTE_VESTI := 3
const FETTE_UNISCI := 5
## ciò che in qualità leggera si disegna anche di una stanza vista solo da un arco (muri, botti, credenza)
const GRANDI: Array[String] = ["interni_casa", "muratura", "botte", "wine_barrel_01", "vintage_wooden_drawer_01"]
## il cassettone del modello è montato al contrario (i cassetti verso il muro): si gira intorno a questo asse
const CASSETTONE := Vector3(6.7, 0.0, -2.39)
## la legna sotto il forno era un fascio di tubetti: la rifà dettagli_cucina.gd
const LEGNAIA := {"legnaia": [-3.16, -0.02, -1.68, -2.22, 0.46, -1.08]}
## la grana vicina, per materiale: [canale R venature | B pietra, forza, metri di una ripetizione, farina]
const GRANA := {"WoodenTable_01": [0, 0.3, 0.8, 0.25], "painted_wooden_table": [0, 0.25, 0.8, 0.0],
	"tagliere": [0, 0.6, 0.45, 0.4], "interni_casa": [1, 0.28, 1.1, 0.0]}

## quanto riflette ogni materiale (gli altri: 0)
const LUCIDI := {"oggetti_smalto": 0.35, "maioliche": 0.5, "Lantern_01_brass": 0.7, "brass_pot_01": 0.75, "jug_01": 0.3,
	"antique_ceramic_vase_01": 0.35, "ceramic_pot": 0.22, "pot_enamel_01": 0.45, "Lantern_01_glass": 0.8, "interni_cotto": 0.1,
	"ricordi_cotto": 0.12}

var radice: Node3D
var materiali: Array[ShaderMaterial] = []  ## tutti quelli di superficie, per i valori che cambiano
var pannelli: ShaderMaterial  ## porta e finestre
var arredi: Array[Dictionary] = []  ## {nodo, stanza, gruppo}: il gruppo è ciò che si può togliere
var _fatti: Dictionary = {}
var _nascoste: Array = []  ## [nodo, superficie] da non disegnare
var _leggera := false
var _botte_mat: ShaderMaterial  ## lo usa anche ciò che si apparecchia
var _lette: Array[Resource] = []  ## le immagini lette in un passo tutto loro, tenute finché non le prende un materiale
var _guscio := {}  ## fra un passo e l'altro: il guscio letto, da tagliare
var _unioni: Array = []  ## fra un passo e l'altro: [chiave, pezzi da unire, punti prima di loro]
var _unite: Array[MeshInstance3D] = []  ## le maglie che le unioni sostituiscono
var _punti_unioni := 0


## `subito` falso: solo il modello coi suoi segni; il resto a passi (`passi()`), uno per fotogramma
func _init(leggera: bool, subito := true) -> void:
	_leggera = leggera
	var nome := "interni-leggera" if leggera else "interni"
	radice = (load("res://modelli/%s.glb" % nome) as PackedScene).instantiate() as Node3D
	radice.name = "Modello"
	pannelli = ShaderMaterial.new()
	if subito:
		for passo in passi():
			passo.call()


## Ciò che resta da fare dopo aver letto il modello, nell'ordine: passi brevi, uno per fotogramma
func passi() -> Array[Callable]:
	var ricordi := "interni-ricordi-leggera" if _leggera else "interni-ricordi"  # sui telefoni deboli un terzo dei triangoli
	var p: Array[Callable] = [_prepara, _aggiungi.bind("interni-forno"), _aggiungi.bind("interni-oggetti"), _aggiungi.bind(ricordi),
		_togli_doppi, _togli_legnaia, _gira_cassettone, _leggi.bind(DETTAGLIO), _leggi.bind(DettagliCasa.ATLANTE)]
	for k in FETTE_VESTI:
		p.append(_vesti_fetta.bind(k))
	p.append_array([_botte, _rame, _pomodori])
	for nome: StringName in Pane.POSTI:
		p.append(_apparecchia.bind(nome))
	p.append(_leggi_guscio)
	for k in StanzeCasa.ORDINE.size():
		p.append(_pezzo_guscio.bind(k))
	return p


func _prepara() -> void:
	pannelli.shader = VISTA
	pannelli.set_shader_parameter("ricca", not _leggera)
	# la pizza napoletana senza piatto non sta in una masseria: al suo posto dettagli_sala.gd mette le friselle
	_togli("piatto_pizza-margherita")
	_cerchi_botti()


## Nelle botti ritte della cantina i cerchi stavano a filo delle doghe, che li bucavano a chiazze: si allargano
func _cerchi_botti() -> void:
	var fatte := {}
	for nome: String in ["botte_1", "botte_2"]:
		var botte := radice.find_child(nome, true, false) as Node3D
		if botte == null:
			continue
		for n: MeshInstance3D in botte.find_children("*", "MeshInstance3D", true, false):
			if not fatte.has(n.mesh):
				var t := _verso_radice(n)
				fatte[n.mesh] = RifattiCasa.cerchi(n.mesh, t, _verso_radice(botte).origin)
			n.mesh = fatte[n.mesh]


## Il forno, la ciotola e i ricordi, che hanno un modello loro
func _aggiungi(nome_glb: String) -> void:
	radice.add_child((load("res://modelli/%s.glb" % nome_glb) as PackedScene).instantiate())


## Aprire un'immagine grande costa un fotogramma da sola
func _leggi(percorso: String) -> void:
	_lette.append(load(percorso))


func _togli_doppi() -> void:
	# il vaso del modello era bianco a macchie che parevano buchi: dettagli_brocca.gd mette la brocca dipinta
	_togli("vaso_fiori")
	# lo sportello di ferro fermo del forno: ce n'è già uno, quello che la nonna apre (chiusino.gd)
	_togli("forno_ferro")


func _vesti_fetta(k: int) -> void:
	var nodi := radice.find_children("*", "MeshInstance3D", true, false)
	@warning_ignore("integer_division")
	for i in range(nodi.size() * k / FETTE_VESTI, nodi.size() * (k + 1) / FETTE_VESTI):
		_vesti(nodi[i] as MeshInstance3D)


## La botte e il rame rifatti a mano (un disegno ciascuno, come quelli che c'erano) e i pomodori nella ciotola
func _botte() -> void:
	var botte := F.new()
	botte.appoggia(0.0, 0.14)
	RifattiCasa.botte(botte)
	_botte_mat = _materiale_rifatto("botte", SUPERFICIE_DUE,
		{"albedo_tex": load(DettagliCasa.ATLANTE), "ruvido": 0.7, "speculare": 0.35, "riflesso": 0.1, "rimbalzo": 0.8})
	_pezzo("botte", botte.maglia(), _botte_mat)


func _rame() -> void:
	var rame := F.new()
	RifattiCasa.rame(rame)
	_pezzo("rame", rame.maglia(), _materiale_rifatto("rame", SUPERFICIE, {"ruvido": 0.42, "metallo": 0.55, "riflesso": 0.6, "rimbalzo": 0.85}))


func _pomodori() -> void:
	var ciotola := radice.find_child("ciotola", true, false) as MeshInstance3D
	if ciotola:
		var mat := ciotola.get_surface_override_material(0)
		ciotola.mesh = RifattiCasa.ciotola(ciotola.mesh)
		ciotola.set_surface_override_material(0, mat)


## Al posto dei due panini, pane e olive: stesso nodo (così il gruppo si toglie come prima), stesso materiale della botte
func _apparecchia(nome: StringName) -> void:
	var nodo := radice.find_child(nome, true, false) as Node3D
	if nodo == null:
		return
	for figlio: Node in nodo.find_children("*", "MeshInstance3D", true, false):
		figlio.get_parent().remove_child(figlio)
		figlio.free()
	if nodo is MeshInstance3D:
		(nodo as MeshInstance3D).mesh = Pane.maglia(nome)
		(nodo as MeshInstance3D).set_surface_override_material(0, _botte_mat)
		nodo.transform = _verso_radice(nodo.get_parent() as Node3D).affine_inverse() if nodo.get_parent() != radice else Transform3D.IDENTITY
		return
	var n := MeshInstance3D.new()
	n.mesh = Pane.maglia(nome)
	n.set_surface_override_material(0, _botte_mat)
	n.transform = _verso_radice(nodo).affine_inverse()  # la maglia è già in misure della casa
	nodo.add_child(n)


func _materiale_rifatto(nome: String, shader: Shader, valori: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.resource_name = nome
	m.shader = shader
	m.set_shader_parameter("colore_vertice", true)
	for k: String in valori:
		m.set_shader_parameter(k, valori[k])
	materiali.append(m)
	return m


func _pezzo(nome: String, maglia: Mesh, materiale: Material) -> void:
	var n := MeshInstance3D.new()
	n.name = nome
	n.mesh = maglia
	n.set_surface_override_material(0, materiale)
	radice.add_child(n)


## Il cassettone coi cassetti verso la stanza: mezzo giro di ogni suo pezzo intorno al suo centro
func _gira_cassettone() -> void:
	var mezzo_giro := Transform3D(Basis.IDENTITY, CASSETTONE) * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO) 		* Transform3D(Basis.IDENTITY, -CASSETTONE)
	for nome: String in ["body", "drawer01", "drawer02", "drawer03", "drawer04", "drawer05", "drawer06"]:
		var n := radice.find_child("vintage_wooden_drawer_01_" + nome, true, false) as Node3D
		if n:
			var sopra := _verso_radice(n.get_parent() as Node3D) if n.get_parent() != radice else Transform3D.IDENTITY
			n.transform = sopra.affine_inverse() * mezzo_giro * sopra * n.transform


## La legna a tubetti sta nella maglia di legno del forno insieme a pala e manici: si tolgono solo i suoi ciocchi
func _togli_legnaia() -> void:
	var legno := radice.find_child("forno_legno", true, false) as MeshInstance3D
	if legno == null:
		return
	var a := legno.mesh.surface_get_arrays(0)
	var ind: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var via := PuliziaCasa.da_togliere(a[Mesh.ARRAY_VERTEX], ind, _verso_radice(legno), LEGNAIA)
	var restano := PackedInt32Array()
	for i in range(0, ind.size(), 3):
		@warning_ignore("integer_division")
		if not via.has(i / 3):
			restano.append(ind[i])
			restano.append(ind[i + 1])
			restano.append(ind[i + 2])
	var mat := legno.mesh.surface_get_material(0)
	legno.mesh = _compatta(a, restano)
	legno.mesh.surface_set_material(0, mat)


## Toglie dal modello un pezzo che non si vuole disegnare (se c'è)
func _togli(nome: String) -> void:
	# tutti: il modello grande tiene un nodo vuoto con lo stesso nome del pezzo rifatto (il posto del vaso)
	while true:
		var n := radice.find_child(nome, true, false)
		if n == null:
			return
		n.get_parent().remove_child(n)
		n.free()


func _vesti(nodo: MeshInstance3D) -> void:
	var mesh := nodo.mesh
	for i in mesh.get_surface_count():
		var vecchio := mesh.surface_get_material(i) as BaseMaterial3D
		if vecchio == null:
			continue
		var nome := vecchio.resource_name
		if nome == "carved_wooden_plate":
			# il piatto intagliato sul tavolo sembrava un centrino trasparente a righe: non si disegna
			_nascoste.append([nodo, i])
			continue
		if nome.contains("_wine_"):
			# il vino sta dentro bottiglie di vetro scuro, che non lo lasciano vedere: non si disegna
			_nascoste.append([nodo, i])
			continue
		if nome in ["luce_porta", "cielo_finestra"]:
			nodo.set_surface_override_material(i, pannelli)
			nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			continue
		var colori := (mesh as ArrayMesh).surface_get_format(i) & Mesh.ARRAY_FORMAT_COLOR != 0
		nodo.set_surface_override_material(i, _materiale(vecchio, colori))


func _materiale(v: BaseMaterial3D, colori: bool) -> ShaderMaterial:
	var nome := v.resource_name
	# copie dello stesso materiale («.001») si riconoscono da tessiture e valori, così si uniscono nello stesso disegno
	var chiave := str([v.albedo_texture, v.albedo_color, v.normal_texture, v.roughness_texture, v.roughness, v.metallic, v.cull_mode,
		v.emission_enabled, nome.get_slice(".0", 0)])
	if _fatti.has(chiave):
		return _fatti[chiave]
	var m := ShaderMaterial.new()
	m.resource_name = nome
	m.shader = SUPERFICIE_DUE if v.cull_mode == BaseMaterial3D.CULL_DISABLED else SUPERFICIE
	var p := {"albedo_col": v.albedo_color, "ruvido": v.roughness, "metallo": v.metallic, "speculare": v.metallic_specular,
		"colore_vertice": colori, "riflesso": LUCIDI.get(nome, LUCIDI.get(nome.get_slice(".0", 0), 0.0))}
	if v.albedo_texture:
		p["albedo_tex"] = v.albedo_texture
	if v.normal_enabled and v.normal_texture:
		p["normali_tex"] = v.normal_texture
		p["normali_k"] = v.normal_scale
	if v.roughness_texture:
		p["orm_tex"] = v.roughness_texture
	if v.emission_enabled:
		p["emis_col"] = v.emission
		if v.emission_texture:
			p["emis_tex"] = v.emission_texture
			p["emis_col"] = Color.WHITE
	if v.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
		p["alfa_taglio"] = v.alpha_scissor_threshold
	if nome.begins_with("wine_bottles_01_") and not (nome.contains("glass") or nome.contains("cork")):
		p["gonfia"] = 0.0007
	if nome.begins_with("wine_bottles_01_glass"):
		# vetro scuro e lucido (senza trasparenza: il vino dentro non si disegna)
		p["albedo_col"] = v.albedo_color * Color(0.42, 0.5, 0.3)
		p["ruvido"] = 0.55
		p["riflesso"] = 0.7
	match nome:
		"interni_casa":
			p["fuliggine"] = true
			p["rimbalzo"] = 0.7
		"brace":
			p["brace"] = true
		"WoodenTable_01", "painted_wooden_table":
			# legno unto e consumato: niente specchio della lampada sul piano
			p["ruvido"] = 1.25
			p["speculare"] = 0.25
		"maioliche":
			p["ruvido"] = 0.18
		"interni_cotto", "ricordi_cotto":
			# cibi e oggetti ricotti in un atlante solo: un filo di luce propria, che in cantina e di sera non diventino macchie scure
			p["emis_tex"] = v.albedo_texture
			p["emis_col"] = Color(1.0, 0.8, 0.6)
			p["emis_k"] = 0.1
	if nome.begins_with("wicker_basket"):
		# il vimini del modello è quasi nero: il cesto accanto al camino sembrava una catasta bruciata
		p["albedo_col"] = v.albedo_color * Color(1.5, 1.4, 1.25)
		p["emis_tex"] = v.albedo_texture
		p["emis_col"] = Color(1.0, 0.8, 0.58)
		p["emis_k"] = 0.18
	if nome.begins_with("forno_"):
		p["albedo_tex"] = load(DETTAGLIO)
		p["solo_grana"] = true
		p["rimbalzo"] = 0.6
		p["calce_forno"] = nome == "forno_pietra"
		p["calce_rilievo"] = not _leggera
		match nome:
			"forno_camera":
				p["bagliore"] = 2.4
			"forno_brace":
				p["brace"] = true
	if GRANA.has(nome):
		_grana(p, GRANA[nome])
	for k: String in p:
		m.set_shader_parameter(k, p[k])
	materiali.append(m)
	_fatti[chiave] = m
	return m


static func _grana(p: Dictionary, g: Array) -> void:
	p["grana_tex"] = load(DETTAGLIO)
	p["grana_pietra"] = float(g[0])
	p["grana_k"] = g[1]
	p["grana_passo"] = g[2]
	p["farina_k"] = g[3]


## Un materiale di casa senza modello (la spianatoia): stessa luce degli altri, con la sua grana
func materiale_legno(colore: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.resource_name = "tagliere"
	m.shader = SUPERFICIE
	var p := {"albedo_col": colore, "ruvido": 0.85, "speculare": 0.25}
	_grana(p, GRANA["tagliere"])
	for k: String in p:
		m.set_shader_parameter(k, p[k])
	materiali.append(m)
	return m


## Il guscio (muri, volte, pavimenti) è una maglia sola: tre pezzi, uno per stanza, così quelle lontane si spengono.
## Cosa va dove l'ha già scritto l'importazione nel modello (`StanzeCasa.prepara_guscio`): qui si legge e si taglia.
func _leggi_guscio() -> void:
	var casa := radice.find_child("casa", true, false) as MeshInstance3D
	if casa == null:
		return
	var a := casa.mesh.surface_get_arrays(0)
	var punti := (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var ind: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var fatto: Dictionary = casa.get_meta(&"guscio", {})
	if fatto.get("chiave", 0) != StanzeCasa.chiave_guscio(punti, ind.size()):
		# modello importato prima dell'ultima modifica: si rifà qui (lento, ma giusto)
		fatto = StanzeCasa.prepara_guscio(a[Mesh.ARRAY_VERTEX], ind, casa.transform)
	var tipi: PackedByteArray = fatto.tipi
	var uv2 := PackedVector2Array()
	uv2.resize(punti)
	for i in punti:
		uv2[i] = Vector2(tipi[i], 0.0)
	a[Mesh.ARRAY_TEX_UV2] = uv2
	var muro := (casa.get_surface_override_material(0) as ShaderMaterial).duplicate() as ShaderMaterial
	muro.resource_name = "muratura"
	muro.shader = MURATURA
	muro.set_shader_parameter("grana_k", 0.0)
	muro.set_shader_parameter("grana_muri", 0.0 if _leggera else 1.0)
	materiali.append(muro)
	var stanze: PackedByteArray = fatto.stanze
	var gruppi: Array[PackedInt32Array] = [PackedInt32Array(), PackedInt32Array(), PackedInt32Array()]
	for n in stanze.size():
		var k := stanze[n]
		if k != StanzeCasa.SCARTATO:
			gruppi[k].append(ind[n * 3])
			gruppi[k].append(ind[n * 3 + 1])
			gruppi[k].append(ind[n * 3 + 2])
	_guscio = {"nodo": casa, "dati": a, "gruppi": gruppi, "muro": muro}


func _pezzo_guscio(k: int) -> void:
	if _guscio.is_empty():
		return
	var casa: MeshInstance3D = _guscio.nodo
	var pezzo := MeshInstance3D.new()
	pezzo.name = "guscio_" + String(StanzeCasa.ORDINE[k])
	pezzo.mesh = _compatta(_guscio.dati, _guscio.gruppi[k])
	pezzo.transform = casa.transform
	pezzo.set_surface_override_material(0, _guscio.muro)
	casa.get_parent().add_child(pezzo)
	if k == StanzeCasa.ORDINE.size() - 1:
		casa.get_parent().remove_child(casa)
		casa.free()
		_guscio = {}


static func _compatta(a: Array, ind: PackedInt32Array) -> ArrayMesh:
	var mappa := {}
	var usati := PackedInt32Array()
	var nuovi := PackedInt32Array()
	nuovi.resize(ind.size())
	for i in ind.size():
		var o := ind[i]
		var n: int = mappa.get(o, -1)
		if n < 0:
			n = usati.size()
			mappa[o] = n
			usati.append(o)
		nuovi[i] = n
	var b := []
	b.resize(Mesh.ARRAY_MAX)
	for canale: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_COLOR]:
		if a[canale] == null or a[canale].size() == 0:
			continue
		var s: Variant = a[canale]
		var d: Variant = s.duplicate()
		d.resize(usati.size())
		for i in usati.size():
			d[i] = s[usati[i]]
		b[canale] = d
	if a[Mesh.ARRAY_TANGENT] != null and a[Mesh.ARRAY_TANGENT].size() > 0:
		var tg: PackedFloat32Array = a[Mesh.ARRAY_TANGENT]
		var d := PackedFloat32Array()
		d.resize(usati.size() * 4)
		for i in usati.size():
			for k in 4:
				d[i * 4 + k] = tg[usati[i] * 4 + k]
		b[Mesh.ARRAY_TANGENT] = d
	b[Mesh.ARRAY_INDEX] = nuovi
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b)
	return mesh


## Unisce tutte le maglie ferme che hanno lo stesso materiale nella stessa stanza: un disegno invece di tanti.
## Restano fuori i pannelli (porta e finestre) e la brace.
func unisci_arredi() -> void:
	for passo in passi_unisci():
		passo.call()


## La stessa unione a passi, per non fermare il gioco
func passi_unisci() -> Array[Callable]:
	var p: Array[Callable] = [_raccogli_unioni]
	for k in FETTE_UNISCI:
		p.append(_unisci_fetta.bind(k))
	p.append(_chiudi_unioni)
	return p


func _raccogli_unioni() -> void:
	var gruppi := {}  ## [stanza, materiale, gruppo] -> [[maglia, superficie, posto], punti]
	_unite = []
	for nodo: MeshInstance3D in radice.find_children("*", "MeshInstance3D", true, false):
		var mat0 := nodo.get_surface_override_material(0)
		if mat0 == pannelli or str(nodo.name) == "brace":
			continue
		var t := _verso_radice(nodo)
		var stanza := StanzeCasa.di((t * nodo.mesh.get_aabb()).get_center())
		if str(nodo.name).begins_with("guscio_"):
			stanza = StringName(str(nodo.name).trim_prefix("guscio_"))
		for i in nodo.mesh.get_surface_count():
			if _nascoste.has([nodo, i]):
				continue
			var mat := nodo.get_surface_override_material(i) as ShaderMaterial
			if mat == null:
				continue
			var k := [stanza, mat, ManiCasa.gruppo_di(nodo, radice)]
			if not gruppi.has(k):
				gruppi[k] = [[], 0]
			gruppi[k][0].append([nodo.mesh, i, t])
			gruppi[k][1] += (nodo.mesh as ArrayMesh).surface_get_array_len(i)
		_unite.append(nodo)
	_unioni = []
	_punti_unioni = 0
	for k: Array in gruppi:
		_unioni.append([k, gruppi[k][0], _punti_unioni])
		_punti_unioni += gruppi[k][1]


## Le unioni della fetta `fetta`: ogni fetta ha circa gli stessi punti da copiare
func _unisci_fetta(fetta: int) -> void:
	for unione: Array in _unioni:
		@warning_ignore("integer_division")
		if int(unione[2]) * FETTE_UNISCI / maxi(1, _punti_unioni) != fetta:
			continue
		var k: Array = unione[0]
		var st := SurfaceTool.new()
		for p: Array in unione[1]:
			st.append_from(p[0], p[1], p[2])
		var pezzo := MeshInstance3D.new()
		pezzo.mesh = st.commit()
		pezzo.set_surface_override_material(0, k[1])
		radice.add_child(pezzo)
		arredi.append({"nodo": pezzo, "stanza": k[0], "gruppo": k[2], "grande": (k[1] as ShaderMaterial).resource_name in GRANDI})


func _chiudi_unioni() -> void:
	for nodo in _unite:
		nodo.get_parent().remove_child(nodo)
		nodo.free()
	_unite = []
	_unioni = []
	_unisci_pannelli()


## I pannelli di porta e finestre hanno tutti lo shader della vista: uniti, sono un disegno invece di quattro
func _unisci_pannelli() -> void:
	var st := SurfaceTool.new()
	var vecchi: Array[MeshInstance3D] = []
	for nodo: MeshInstance3D in radice.find_children("*", "MeshInstance3D", true, false):
		if nodo.get_surface_override_material(0) == pannelli:
			for i in nodo.mesh.get_surface_count():
				st.append_from(nodo.mesh, i, _verso_radice(nodo))
			vecchi.append(nodo)
	if vecchi.is_empty():
		return
	for nodo in vecchi:
		nodo.get_parent().remove_child(nodo)
		nodo.free()
	var uno := MeshInstance3D.new()
	uno.name = "Vedute"
	uno.mesh = st.commit()
	uno.material_override = pannelli
	uno.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	radice.add_child(uno)


func _verso_radice(n: Node3D) -> Transform3D:
	var t := n.transform
	var su := n.get_parent()
	while su != radice and su is Node3D:
		t = (su as Node3D).transform * t
		su = su.get_parent()
	return t
