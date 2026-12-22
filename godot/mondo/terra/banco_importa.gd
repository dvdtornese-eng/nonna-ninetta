@tool
extends "res://strumenti/importa_modello.gd"
## Il banco d'importazione di terreno e pozzo: dopo il lavoro di tutti (importa_modello.gd) le maglie si semplificano
## col motore stesso (le stesse riduzioni dei LOD), entro un errore che a occhio non si vede. Il terreno dimezzato si
## può disegnare in un pezzo solo (una chiamata invece di dieci) senza sforare il tetto dei triangoli.
## Sta nei `banco*`, fuori dall'esportazione: nel gioco arriva solo la maglia già ridotta.

## modello → di quanto, al più, può spostarsi la superficie (metri)
const ERRORE := {"terreno": 0.04, "terreno-leggera": 0.06, "pozzo": 0.012}


func _post_import(scena: Node) -> Object:
	super(scena)
	var nome := get_source_file().get_file().get_basename()
	if not ERRORE.has(nome):
		return scena
	for m: MeshInstance3D in scena.find_children("*", "MeshInstance3D", true, false):
		m.mesh = _semplifica(m.mesh as ArrayMesh, ERRORE[nome])
	return scena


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
