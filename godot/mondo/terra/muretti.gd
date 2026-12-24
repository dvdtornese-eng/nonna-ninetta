extends RefCounted
## I muretti del modello sono tirati a filo, come un estruso: qui prendono pance e rientranze di qualche
## centimetro, come un muro fatto a mano. Si fa una volta al montaggio (non nello shader): così luce e ombra
## vedono la stessa forma. Lo spostamento viene dal posto, quindi i vertici doppi restano uniti, senza fessure.

const PANCIA := 0.06  ## metri: di quanto il fianco esce o rientra
const CRESTA := 0.045  ## metri: su e giù della cima
const STRINGE := 0.16  ## di quanto il muro si stringe arrivando alla testata
const TRATTO := 0.6  ## metri: in quanto spazio si stringe


static func storto(intera: Mesh) -> ArrayMesh:
	var dati := intera.surface_get_arrays(0)
	var punti: PackedVector3Array = dati[Mesh.ARRAY_VERTEX]
	var vecchie: PackedVector3Array = dati[Mesh.ARRAY_NORMAL]
	var indici: PackedInt32Array = dati[Mesh.ARRAY_INDEX]
	var testate := tagli(intera)
	for i in punti.size():
		var p := punti[i]
		# verso le testate il muro si stringe e si abbassa appena: non finisce col filo dritto di un taglio
		for testata: Array in testate:
			var fuori: Vector3 = testata[0]
			var da := p - (testata[1] as Vector3)
			var indietro := -da.dot(fuori)
			var di_lato := da.dot(Vector3.UP.cross(fuori))
			if indietro > -0.05 and indietro < TRATTO and absf(di_lato) < testata[2] + 0.02 and da.y < testata[3] + 0.1:
				var k := 1.0 - smoothstep(0.0, TRATTO, indietro)
				punti[i] -= Vector3.UP.cross(fuori) * di_lato * STRINGE * k + Vector3.UP * maxf(da.y, 0.0) * 0.05 * k
				break
		punti[i] += Vector3(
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


## Le testate dei muri nel modello sono un taglio piatto (un salame affettato). Un muro a secco finisce invece con
## pietre grosse impilate a mano: per ogni testata, a corsi di una o due pietre che si accavallano e sporgono poco.
## Torna le pietre da aggiungere a quelle di copertura, ognuna con il suo posto, giro e misura.
static func teste(intera: Mesh) -> Array[Transform3D]:
	var caso := RandomNumberGenerator.new()
	caso.seed = 24
	var pietre: Array[Transform3D] = []
	for testata: Array in tagli(intera):
		var fuori: Vector3 = testata[0]  # verso in cui il muro finisce
		var piede: Vector3 = testata[1]  # mezzeria, a terra
		var largo: float = testata[2] * (1.0 - STRINGE)  # mezza larghezza al piede, dopo la rastrematura
		var alto: float = testata[3]
		var lato := Vector3.UP.cross(fuori)  # con lato, su e fuori la base è destra
		var y := -0.04
		var corso := 0
		while y < alto - 0.12:
			var h := minf(caso.randf_range(0.17, 0.26), alto - y)
			var k := clampf(y / alto, 0.0, 1.0)
			var mezza := largo * (1.02 - 0.32 * k * k)  # la scarpa: in cima il muro si stringe
			var quante := 1 if corso % 3 == 2 else 2  # ogni tanto una pietra lunga che lega le altre
			var bordi: Array[float] = [-mezza]
			for i in range(1, quante):  # dove si toccano, mai sulla stessa riga
				bordi.append(mezza * (2.0 * i / quante - 1.0 + caso.randf_range(-0.2, 0.2)))
			bordi.append(mezza)
			for i in quante:
				# al piede sporgono un filo di più, come un contrafforte
				var avanti := lerpf(-0.02, -0.09, k) + caso.randf_range(-0.025, 0.035)
				var posto := piede + lato * ((bordi[i] + bordi[i + 1]) * 0.5) + fuori * avanti + Vector3.UP * (y + h * caso.randf_range(0.42, 0.55))
				var giro := Basis(lato, Vector3.UP, fuori) * Basis.from_euler(
					Vector3(caso.randf_range(-0.14, 0.14), caso.randf_range(-0.3, 0.3), caso.randf_range(-0.16, 0.16)))
				# i sassi di copertura sono lastre di circa 40 × 10 × 29 cm: qui diventano bozze
				var misura := Vector3((bordi[i + 1] - bordi[i]) * 1.12 / 0.4, h * 1.14 / 0.1, caso.randf_range(0.85, 1.1))
				pietre.append(Transform3D(giro * Basis.from_scale(misura), posto))
			y += h * 0.9
			corso += 1
	return pietre


## Le testate: le facce chiuse ai due capi di ogni muro (muri.py), quelle con tutta la tessitura sulla stessa riga.
## Torna [verso di uscita, mezzeria a terra, mezza larghezza, altezza] per ognuna.
static func tagli(intera: Mesh) -> Array:
	var dati := intera.surface_get_arrays(0)
	var punti: PackedVector3Array = dati[Mesh.ARRAY_VERTEX]
	var normali: PackedVector3Array = dati[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = dati[Mesh.ARRAY_TEX_UV]
	var indici: PackedInt32Array = dati[Mesh.ARRAY_INDEX]
	var gruppi: Array = []  # [u, verso, punti]
	for t in range(0, indici.size(), 3):
		var a := indici[t]
		var b := indici[t + 1]
		var c := indici[t + 2]
		if absf(uv[a].x - uv[b].x) > 0.001 or absf(uv[a].x - uv[c].x) > 0.001:
			continue
		var n := (punti[b] - punti[a]).cross(punti[c] - punti[a])
		if n.length() < 0.001 or absf(n.normalized().y) > 0.4:
			continue
		n = Vector3(n.x, 0.0, n.z).normalized()
		if n.dot(normali[a] + normali[b] + normali[c]) < 0.0:
			n = -n
		var suo: Array = []
		for g: Array in gruppi:
			if absf(g[0] - uv[a].x) < 0.001 and (g[1] as Vector3).dot(n) > 0.9 and (g[2] as PackedVector3Array)[0].distance_to(punti[a]) < 2.0:
				suo = g
				break
		if suo.is_empty():
			suo = [uv[a].x, n, PackedVector3Array()]
			gruppi.append(suo)
		var loro: PackedVector3Array = suo[2]
		loro.append_array([punti[a], punti[b], punti[c]])
		suo[2] = loro
	var fatte: Array = []
	for g: Array in gruppi:
		var verso: Vector3 = g[1]
		var lato := Vector3(-verso.z, 0.0, verso.x)
		var basso := INF
		var su := -INF
		var sx := INF
		var dx := -INF
		var avanti := 0.0
		for p: Vector3 in g[2]:
			basso = minf(basso, p.y)
			su = maxf(su, p.y)
			sx = minf(sx, p.dot(lato))
			dx = maxf(dx, p.dot(lato))
			avanti += p.dot(verso)
		avanti /= (g[2] as PackedVector3Array).size()
		var terra := basso + 0.25  # il muro è interrato di 25 cm
		if su - terra < 0.4 or dx - sx < 0.4:
			continue
		var piede := lato * ((sx + dx) * 0.5) + verso * avanti
		piede.y = terra
		fatte.append([verso, piede, (dx - sx) * 0.5, su - terra])
	return fatte


## Due onde di passo diverso: fra -1 e 1, senza un disegno che si riconosca lungo il muro
static func _onda(a: float, b: float) -> float:
	return sin(a) * 0.6 + sin(b * 2.0 + a * 0.37) * 0.4
