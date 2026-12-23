extends RefCounted
## I muretti del modello sono tirati a filo, come un estruso: qui prendono pance e rientranze di qualche
## centimetro, come un muro fatto a mano. Si fa una volta al montaggio (non nello shader): così luce e ombra
## vedono la stessa forma. Lo spostamento viene dal posto, quindi i vertici doppi restano uniti, senza fessure.

const PANCIA := 0.06  ## metri: di quanto il fianco esce o rientra
const CRESTA := 0.045  ## metri: su e giù della cima


static func storto(intera: Mesh) -> ArrayMesh:
	var dati := intera.surface_get_arrays(0)
	var punti: PackedVector3Array = dati[Mesh.ARRAY_VERTEX]
	var vecchie: PackedVector3Array = dati[Mesh.ARRAY_NORMAL]
	var indici: PackedInt32Array = dati[Mesh.ARRAY_INDEX]
	for i in punti.size():
		var p := punti[i]
		punti[i] = p + Vector3(
			_onda(p.z * 5.3 + p.y * 6.1, p.x * 2.1 - p.z * 1.3) * PANCIA,
			_onda(p.x * 3.7 + p.z * 4.9, p.x * 1.1 + p.z * 1.7) * CRESTA,
			_onda(p.x * 5.9 - p.y * 5.3, p.z * 2.3 + p.x * 1.6) * PANCIA)
	# le normali seguono la forma nuova (sommate per posto, come erano lisciate): sennò l'ombra faceva righe
	var somme: Dictionary[Vector3i, Vector3] = {}
	for t in range(0, indici.size(), 3):
		var a := indici[t]
		var b := indici[t + 1]
		var c := indici[t + 2]
		var n := (punti[b] - punti[a]).cross(punti[c] - punti[a])
		if n.dot(vecchie[a] + vecchie[b] + vecchie[c]) < 0.0:
			n = -n
		for j: int in [a, b, c]:
			var posto := Vector3i((punti[j] * 500.0).round())
			somme[posto] = somme.get(posto, Vector3.ZERO) + n
	var normali := PackedVector3Array()
	normali.resize(punti.size())
	for i in punti.size():
		var n: Vector3 = somme.get(Vector3i((punti[i] * 500.0).round()), vecchie[i])
		normali[i] = n.normalized() if n.dot(vecchie[i]) > 0.0 else vecchie[i]
	dati[Mesh.ARRAY_VERTEX] = punti
	dati[Mesh.ARRAY_NORMAL] = normali
	var nuova := ArrayMesh.new()
	nuova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dati)
	nuova.surface_set_material(0, intera.surface_get_material(0))
	return nuova


## Due onde di passo diverso: fra -1 e 1, senza un disegno che si riconosca lungo il muro
static func _onda(a: float, b: float) -> float:
	return sin(a) * 0.6 + sin(b * 2.0 + a * 0.37) * 0.4
