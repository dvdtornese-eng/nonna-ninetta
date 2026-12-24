@tool
extends "res://strumenti/importa_modello.gd"
## Il banco d'importazione di terreno, pozzo, Ape e bici: lavoro in più dopo quello di tutti (importa_modello.gd).
## Terreno e pozzo si semplificano col motore stesso (le stesse riduzioni dei LOD), entro un errore che a occhio non si
## vede: il terreno dimezzato si disegna in un pezzo solo (una chiamata invece di dieci) senza sforare il tetto.
## Ape e bici sono Meshy da 20.000 triangoli: su maglie così piene di cuciture i LOD dell'importazione non riducono
## niente, e ridurle davvero le rompe da vicino. Da vicino restano intere; qui nascono una copia da lontano (maglia
## saldata, colori presi dall'immagine e messi sui vertici) e, per l'Ape, una ancora più leggera che fa l'ombra.
## Sta nei `banco*`, fuori dall'esportazione: nel gioco arriva solo la maglia già pronta.
## Qui si fa anche il lavoro di montaggio che dà sempre lo stesso risultato, per non rifarlo a ogni apertura: i muretti
## storti con le loro testate (muri, muri-leggera) e la mappa del guscio di casa (interni, interni-leggera).

const Muretti := preload("res://mondo/terra/muretti.gd")
const Stanze := preload("res://casa/stanze.gd")
## modello → di quanto, al più, può spostarsi la superficie (metri)
const ERRORE := {"terreno": 0.04, "terreno-leggera": 0.06, "pozzo": 0.012}
## modello → [metri oltre i quali si vede la copia da lontano, suoi triangoli al più, triangoli dell'ombra (0: niente)]
const LONTANO := {"ape-camper-arancione": [22.0, 10000, 2500], "bici-vintage": [14.0, 5500, 0]}


func _post_import(scena: Node) -> Object:
	super(scena)
	var nome := get_source_file().get_file().get_basename()
	for m: MeshInstance3D in scena.find_children("*", "MeshInstance3D", true, false):
		if ERRORE.has(nome):
			m.mesh = _semplifica(m.mesh as ArrayMesh, ERRORE[nome])
		elif LONTANO.has(nome):
			_da_lontano(m, LONTANO[nome], scena)
	if nome.begins_with("muri"):
		_muretti(scena)
	elif nome.begins_with("interni"):
		_guscio(scena)
	return scena


## Le testate si cercano sul muro diritto, poi il muro si storce
func _muretti(scena: Node) -> void:
	var fianchi := scena.get_node("muri") as MeshInstance3D
	scena.set_meta(&"testate", Muretti.tagli(fianchi.mesh).size())  # per le prove: sul muro storto non si ritrovano
	scena.set_meta(&"teste", Muretti.teste(fianchi.mesh))
	fianchi.mesh = Muretti.storto(fianchi.mesh)


## Il guscio resta com'è: gli si scrive accanto, a un byte per triangolo e per punto, ciò che il gioco ne ricava
func _guscio(scena: Node) -> void:
	var casa := scena.find_child("casa", true, false) as MeshInstance3D
	var a := casa.mesh.surface_get_arrays(0)
	casa.set_meta(&"guscio", Stanze.prepara_guscio(a[Mesh.ARRAY_VERTEX], a[Mesh.ARRAY_INDEX], casa.transform))


func _da_lontano(vicino: MeshInstance3D, scelta: Array, radice: Node) -> void:
	var dati := vicino.mesh.surface_get_arrays(0)
	var materiale := vicino.mesh.surface_get_material(0) as StandardMaterial3D
	var immagine := Image.new()
	immagine.load_webp_from_buffer(FileAccess.get_file_as_bytes(TEX + str(_info.materiali.values()[0].colore)))
	immagine.resize(256, 256, Image.INTERPOLATE_LANCZOS)  # ogni punto porta il colore medio di un intorno

	# una copia sola di ogni posizione: senza cuciture la maglia si lascia ridurre
	var posti: Dictionary[Vector3, int] = {}
	var punti := PackedVector3Array()
	var normali := PackedVector3Array()
	var colori := PackedColorArray()
	var quanti := PackedInt32Array()
	var indici := PackedInt32Array()
	for j: int in dati[Mesh.ARRAY_INDEX]:
		var v: Vector3 = dati[Mesh.ARRAY_VERTEX][j]
		var chiave := v.snappedf(0.0001)
		if not posti.has(chiave):
			posti[chiave] = punti.size()
			punti.append(v)
			normali.append(Vector3.ZERO)
			colori.append(Color(0, 0, 0, 0))
			quanti.append(0)
		var k := posti[chiave]
		var uv: Vector2 = dati[Mesh.ARRAY_TEX_UV][j]
		var c := immagine.get_pixel(int(fposmod(uv.x, 1.0) * 255.0), int(fposmod(uv.y, 1.0) * 255.0))
		colori[k] += Color(c.r, c.g, c.b, 1.0)
		normali[k] += dati[Mesh.ARRAY_NORMAL][j]
		quanti[k] += 1
		indici.append(k)
	for k in punti.size():
		colori[k] = colori[k] / float(quanti[k])
		normali[k] = normali[k].normalized()
	var saldata: Array = []
	saldata.resize(Mesh.ARRAY_MAX)
	saldata[Mesh.ARRAY_VERTEX] = punti
	saldata[Mesh.ARRAY_NORMAL] = normali
	saldata[Mesh.ARRAY_COLOR] = colori
	saldata[Mesh.ARRAY_INDEX] = indici

	var semplice := StandardMaterial3D.new()
	semplice.resource_name = "da_lontano"
	semplice.vertex_color_use_as_albedo = true
	semplice.vertex_color_is_srgb = true
	semplice.albedo_color = materiale.albedo_color
	semplice.roughness = 0.5
	semplice.metallic_specular = 0.4

	var copia := _copia(vicino, "DaLontano", _ridotta(saldata, scelta[1], semplice), radice)
	# taglio netto, senza margine: con l'isteresi di Godot un modello che entra in quadro proprio sul confine non ha
	# ancora né l'una né l'altra copia «accesa», e sparisce
	copia.visibility_range_begin = scelta[0]
	vicino.visibility_range_end = scelta[0]
	if scelta[2] > 0:
		# l'ombra la fa sempre la maglia leggera: a terra la differenza non si legge
		vicino.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		copia.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var ombra := _copia(vicino, "SoloOmbra", _ridotta(saldata, scelta[2], semplice), radice)
		ombra.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY


## Il primo livello di riduzione che sta nei triangoli chiesti
func _ridotta(dati: Array, triangoli: int, materiale: Material) -> ArrayMesh:
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, dati)
	im.generate_lods(25.0, 60.0, [])
	var indici: PackedInt32Array = dati[Mesh.ARRAY_INDEX]
	for l in im.get_surface_lod_count(0):
		indici = im.get_surface_lod_indices(0, l)
		if indici.size() / 3 <= triangoli:
			break
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _stringi(im.get_surface_arrays(0), indici))
	mesh.surface_set_material(0, materiale)
	return mesh


func _copia(di: MeshInstance3D, nome: String, mesh: Mesh, radice: Node) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = nome
	m.mesh = mesh
	m.transform = di.transform
	di.get_parent().add_child(m)
	m.owner = radice
	return m


func _semplifica(intera: ArrayMesh, errore: float) -> ArrayMesh:
	var fuori := ArrayMesh.new()
	fuori.resource_name = intera.resource_name
	for s in intera.get_surface_count():
		var dati := intera.surface_get_arrays(s)
		var indici: PackedInt32Array = dati[Mesh.ARRAY_INDEX]
		var im := ImporterMesh.new()
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, dati)
		im.generate_lods(25.0, 60.0, [])
		# il livello più leggero che sta ancora entro l'errore (nessuno: la maglia resta com'è)
		for l in im.get_surface_lod_count(0):
			if im.get_surface_lod_size(0, l) <= errore:
				indici = im.get_surface_lod_indices(0, l)
		fuori.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _stringi(dati, indici))
		fuori.surface_set_material(s, intera.surface_get_material(s))
		fuori.surface_set_name(s, intera.surface_get_name(s))
	return fuori


## Tiene solo i vertici che i triangoli rimasti usano
func _stringi(dati: Array, indici: PackedInt32Array) -> Array:
	var nuovo: Dictionary[int, int] = {}
	var usati := PackedInt32Array()
	var loro := PackedInt32Array()
	for j in indici:
		if not nuovo.has(j):
			nuovo[j] = usati.size()
			usati.append(j)
		loro.append(nuovo[j])
	var quanti: int = (dati[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var a: Array = []
	a.resize(Mesh.ARRAY_MAX)
	for tipo in Mesh.ARRAY_MAX:
		if tipo == Mesh.ARRAY_INDEX or dati[tipo] == null:
			continue
		var da: Variant = dati[tipo]
		var per: int = da.size() / quanti  # le tangenti sono quattro numeri per vertice
		var presi: Variant = da.slice(0, 0)
		for j in usati:
			presi.append_array(da.slice(j * per, (j + 1) * per))
		a[tipo] = presi
	a[Mesh.ARRAY_INDEX] = loro
	return a
