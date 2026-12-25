extends RefCounted
## I muretti del modello sono tirati a filo, come un estruso: qui prendono pance e rientranze di qualche
## centimetro, come un muro fatto a mano. Si fa una volta all'importazione del modello (banco_importa.gd; cambiato
## questo file si cancella .godot/imported/muri*) e non nello shader: così luce e ombra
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
	# al mezzo millimetro: a occhio è lo stesso, e il muro già storto nel modello pesa meno da scaricare
	for i in punti.size():
		punti[i] = punti[i].snappedf(1.0 / 1024.0)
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


## In leggera i sassi di copertura non ci sono: le pietre delle testate si mettono nella maglia del muro, col suo
## materiale (nessuna chiamata né immagine in più). Sono icosaedri storti, venti triangoli l'una.
static func con_pietre(muro: Mesh, pietre: Array[Transform3D]) -> ArrayMesh:
	var dati := muro.surface_get_arrays(0)
	var punti: PackedVector3Array = dati[Mesh.ARRAY_VERTEX]
	var normali: PackedVector3Array = dati[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = dati[Mesh.ARRAY_TEX_UV]
	var colori: PackedColorArray = dati[Mesh.ARRAY_COLOR]
	var indici: PackedInt32Array = dati[Mesh.ARRAY_INDEX]
	var tangenti := PackedFloat32Array()
	if dati[Mesh.ARRAY_TANGENT] != null:
		tangenti = dati[Mesh.ARRAY_TANGENT]
	# i dodici vertici dell'icosaedro e le sue venti facce (le terne di vertici tutti vicini fra loro)
	var f := (1.0 + sqrt(5.0)) * 0.5
	var ico: Array[Vector3] = []
	for a: float in [-1.0, 1.0]:
		for b: float in [-f, f]:
			ico.append_array([Vector3(0, a, b), Vector3(a, b, 0), Vector3(b, 0, a)])
	var facce := PackedInt32Array()
	for i in 12:
		for j in range(i + 1, 12):
			for k in range(j + 1, 12):
				if ico[i].distance_to(ico[j]) < 2.1 and ico[j].distance_to(ico[k]) < 2.1 and ico[i].distance_to(ico[k]) < 2.1:
					# davanti è il giro orario: il prodotto dei lati deve guardare in dentro
					var dentro := (ico[j] - ico[i]).cross(ico[k] - ico[i]).dot(ico[i] + ico[j] + ico[k]) < 0.0
					facce.append_array([i, j, k] if dentro else [i, k, j])
	var caso := RandomNumberGenerator.new()
	caso.seed = 12
	for t in pietre:
		var vertici: Array[Vector3] = []
		for v in ico:  # le misure di un sasso di copertura, un po' più pieno: le trasformazioni sono fatte per quelli
			vertici.append(t * (v.normalized() * caso.randf_range(0.92, 1.12) * Vector3(0.22, 0.065, 0.16)))
		var tono := caso.randf_range(0.82, 1.0)
		# ogni faccia i suoi tre punti: a facce nette è una pietra, a luce morbida era un ciottolo di mare
		for k in range(0, facce.size(), 3):
			var tre: Array[Vector3] = [vertici[facce[k]], vertici[facce[k + 1]], vertici[facce[k + 2]]]
			var piatta := (tre[2] - tre[0]).cross(tre[1] - tre[0]).normalized()
			for p in tre:
				var n := (piatta + (p - t.origin).normalized() * 0.8).normalized()
				indici.append(punti.size())
				punti.append(p)
				normali.append(n)
				# tessitura tirata in un verso solo, come sulle testate: lo shader la proietta allora dal mondo
				uv.append(Vector2(0.0, (p.x + p.y + p.z) * 0.5))
				colori.append(Color(tono, tono, tono))
				if not tangenti.is_empty():
					var tg := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
					tangenti.append_array([tg.x, tg.y, tg.z, 1.0])
	dati[Mesh.ARRAY_VERTEX] = punti
	dati[Mesh.ARRAY_NORMAL] = normali
	dati[Mesh.ARRAY_TEX_UV] = uv
	dati[Mesh.ARRAY_COLOR] = colori
	dati[Mesh.ARRAY_INDEX] = indici
	if not tangenti.is_empty():
		dati[Mesh.ARRAY_TANGENT] = tangenti
	var nuova := ArrayMesh.new()
	nuova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dati)
	nuova.surface_set_material(0, muro.surface_get_material(0))
	return nuova


## Una pietra squadrata dagli spigoli smussati, grande come un sasso di copertura (le trasformazioni delle testate
## sono fatte per quello): un cubo con ogni faccia in quattro, tirato verso la palla, 48 triangoli. Torna le sue
## liste come quelle di una maglia.
static func bozza(seme: int) -> Array:
	var caso := RandomNumberGenerator.new()
	caso.seed = 40 + seme
	var scosse: Dictionary[Vector3i, float] = {}  # stesso punto, stessa scossa: fra le facce non si aprono fessure
	var punti := PackedVector3Array()
	var normali := PackedVector3Array()
	var uv := PackedVector2Array()
	var colori := PackedColorArray()
	var indici := PackedInt32Array()
	var assi: Array[Vector3] = [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]
	for n: Vector3 in assi:
		var a := Vector3(n.y, n.z, n.x)
		var b := n.cross(a)
		var base := punti.size()
		for j in 3:
			for i in 3:
				var c := n + a * (i - 1.0) + b * (j - 1.0)
				var chiave := Vector3i(c.round())
				if not scosse.has(chiave):
					scosse[chiave] = caso.randf_range(0.86, 1.14)
				var p := c.lerp(c.normalized() * 1.25, 0.45) * scosse[chiave] * Vector3(0.2, 0.05, 0.135)
				punti.append(p)
				normali.append((n + c.normalized() * 1.2).normalized())
				# stesa faccia per faccia: proiettata solo dall'alto, sui fianchi si tirava in righe
				uv.append(Vector2(2.0 * p.x, 1.0 + 2.0 * p.z) if n.y != 0.0 else Vector2(2.0 * (p.z if n.x != 0.0 else p.x), 1.0 + 2.0 * p.y))
				colori.append(Color(0.55, 0.55, 0.54) if n.y > -0.5 else Color(0.48, 0.47, 0.46))
		for j in 2:
			for i in 2:
				var v := base + j * 3 + i
				# davanti è il giro orario
				indici.append_array([v, v + 3, v + 1, v + 1, v + 3, v + 4])
	var dati: Array = []
	dati.resize(Mesh.ARRAY_MAX)
	dati[Mesh.ARRAY_VERTEX] = punti
	dati[Mesh.ARRAY_NORMAL] = normali
	dati[Mesh.ARRAY_TEX_UV] = uv
	dati[Mesh.ARRAY_COLOR] = colori
	dati[Mesh.ARRAY_INDEX] = indici
	return dati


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
