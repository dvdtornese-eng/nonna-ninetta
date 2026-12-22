extends Node3D
## La terra della masseria: suolo, campagna fino all'orizzonte, case, muretti, pozzo, Ape e bicicletta.
## Qui si montano i modelli della qualità scelta e si raccontano agli shader stagione, pioggia e lampade.
## I nodi del pozzo (pozzo_*) restano quelli del modello: non si rinominano e non si uniscono.

const Costa := preload("res://mondo/terra/costa.gd")
const ORIZZONTE := 900.0  ## metri: fin dove arriva la campagna
const EXT := 14.0  ## di quanto il terreno della masseria esce dal plastico
const RIQUADRO := 16.0  ## metri di lato dei gruppi di pietre di copertura
const VISTA_COPERTURE := 26.0  ## oltre, le pietre di copertura non si disegnano
const VISTA_MASSI := 34.0  ## i massi al piede si vedono solo dalla costa: da terra li copre il ciglio
## dove stanno: [x, z, giro in radianti, lato lungo in metri]. L'Ape è a est del portale, contro il muro del cortile:
## dalla parte delle spalle di chi guarda il pozzo, così non copre più il secchio (domanda aperta 14).
const APE := [19.9, -6.35, 0.0, 2.6]
const BICI := [-8.4, -9.3, 0.0, 1.85]

var _materiali: Array[ShaderMaterial] = []  ## quelli che cambiano con stagione, pioggia e ora
var _finestre: Node3D
var _bagnato := -1.0
var _lampade := -1.0


func _ready() -> void:
	var suf := "-leggera" if Preferenze.leggera() else ""
	var ombre := not Preferenze.leggera()

	var terreno := _modello("terreno" + suf)
	var suolo := _primo_materiale(terreno)
	_ombre(terreno, false)
	_spezza(terreno.find_children("*", "MeshInstance3D", true, false)[0], 24.0, "Terreno")
	_campagna(suolo)

	var masseria := _modello("masseria-edifici" + suf)
	_ombre(masseria, true)
	_spezza(masseria.find_children("*", "MeshInstance3D", true, false)[0], 16.0, "Masseria")

	var muri := _modello("muri" + suf)
	for m: GeometryInstance3D in muri.find_children("*", "GeometryInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if ombre else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_scogliera(muri)
	_raggruppa_coperture(muri)
	_spezza(muri.get_node("muri") as MeshInstance3D, 34.0)

	var pozzo := _modello("pozzo")
	for m: MeshInstance3D in pozzo.find_children("*", "MeshInstance3D", true, false):
		var fa := ombre and not str(m.name).contains("acqua") and not str(m.name).contains("canna")
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if fa else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	if not Preferenze.leggera():
		_appoggia("ape-camper-arancione", APE)
		_appoggia("bici-vintage", BICI)
		# della bici, fatta di tubi, l'ombra vera non si vede: basta quella di contatto (e sono 4.000 triangoli in meno)
		_ombre(get_node("bici-vintage"), false)
		_ombre_veicoli()

	var arredi := preload("res://mondo/terra/arredi.gd").new()
	arredi.name = "Arredi"
	add_child(arredi)

	for nodo: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false):
		_raccogli(nodo)
	_finestre = preload("res://mondo/terra/finestre.gd").new()
	_finestre.name = "Finestre"
	add_child(_finestre)
	for m in _materiali:
		if m.shader.resource_path.contains("intonaco"):
			_finestre.racconta(m)

	Eventi.ambiente_cambiato.connect(_stagione)
	_stagione()
	_bagnato = 1.0 if Ambiente.tempo == &"pioggia" else 0.0
	_scrivi(&"bagnato", _bagnato)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var meta := 1.0 if Ambiente.tempo == &"pioggia" else 0.0
	if not is_equal_approx(_bagnato, meta):
		# si bagna in pochi secondi, asciuga più piano
		_bagnato = move_toward(_bagnato, meta, delta / (4.0 if meta > _bagnato else 25.0))
		_scrivi(&"bagnato", _bagnato)
	var l := Ambiente.lampade_k
	if absf(l - _lampade) > 0.004 or (l == 0.0 and _lampade != 0.0):
		_lampade = l
		_scrivi(&"lampade", l)
		_finestre.accendi(l)


func _stagione() -> void:
	var s := Ambiente.stagione
	_scrivi(&"erba_secca", {&"estate": 0.8, &"autunno": 0.4}.get(s, 0.0))
	_scrivi(&"erba_fresca", {&"primavera": 1.0, &"inverno": 0.45}.get(s, 0.0))
	_scrivi(&"foglie_cadute", {&"autunno": 1.0, &"inverno": 0.25}.get(s, 0.0))
	_scrivi(&"terra_umida", {&"inverno": 1.0, &"autunno": 0.5}.get(s, 0.0))
	_scrivi(&"fiori", 1.0 if s == &"primavera" else 0.0)
	_scrivi(&"polvere", 1.0 if s == &"estate" else 0.0)


func _scrivi(nome: StringName, valore: float) -> void:
	for m in _materiali:
		m.set_shader_parameter(nome, valore)


func _modello(nome: String) -> Node3D:
	var n := (load("res://modelli/%s.glb" % nome) as PackedScene).instantiate() as Node3D
	add_child(n)
	return n


func _ombre(radice: Node3D, fa: bool) -> void:
	for m: GeometryInstance3D in radice.find_children("*", "GeometryInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if fa else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _primo_materiale(radice: Node3D) -> Material:
	var m := radice.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	return m.mesh.surface_get_material(0)


func _raccogli(nodo: GeometryInstance3D) -> void:
	var mesh: Mesh = null
	if nodo is MeshInstance3D:
		mesh = (nodo as MeshInstance3D).mesh
	elif nodo is MultiMeshInstance3D:
		mesh = (nodo as MultiMeshInstance3D).multimesh.mesh
	if mesh == null:
		return
	for i in mesh.get_surface_count():
		var m := mesh.surface_get_material(i) as ShaderMaterial
		if m and not _materiali.has(m):
			_materiali.append(m)


## Le 1.800 pietre di copertura (sei maglie ripetute su tutta la masseria) diventano un pezzo per ogni riquadro di
## terreno: si disegnano solo quelle vicine. Da lontano la cima dipinta del muro basta. Non fanno ombra: la fa il muro.
func _raggruppa_coperture(muri: Node3D) -> void:
	var riquadri: Dictionary[Vector2i, Array] = {}  ## riquadro → [punti, normali, uv, uv2, colori, indici]
	var materiale: Material = null
	var caso := RandomNumberGenerator.new()
	caso.seed = 7
	for mm: MultiMeshInstance3D in muri.find_children("copertura*", "MultiMeshInstance3D", true, false):
		var dati := mm.multimesh.mesh.surface_get_arrays(0)
		materiale = mm.multimesh.mesh.surface_get_material(0)
		var buf := mm.multimesh.buffer
		var passo := 12
		for i in buf.size() / passo:
			var k := i * passo
			var t := mm.transform * Transform3D(Basis(Vector3(buf[k], buf[k + 4], buf[k + 8]), Vector3(buf[k + 1], buf[k + 5], buf[k + 9]),
				Vector3(buf[k + 2], buf[k + 6], buf[k + 10])), Vector3(buf[k + 3], buf[k + 7], buf[k + 11]))
			var cella := Vector2i(floori(t.origin.x / RIQUADRO), floori(t.origin.z / RIQUADRO))
			if not riquadri.has(cella):
				riquadri[cella] = [PackedVector3Array(), PackedVector3Array(), PackedVector2Array(), PackedVector2Array(), PackedColorArray(), PackedInt32Array()]
			var r: Array = riquadri[cella]
			var base: int = r[0].size()
			var v: PackedVector3Array = dati[Mesh.ARRAY_VERTEX]
			var suo := Vector2(caso.randf(), 0.0)
			r[0].append_array(t * v)
			for n: Vector3 in dati[Mesh.ARRAY_NORMAL]:
				r[1].append((t.basis * n).normalized())
			r[2].append_array(dati[Mesh.ARRAY_TEX_UV])
			for j in v.size():
				r[3].append(suo)
			r[4].append_array(dati[Mesh.ARRAY_COLOR])
			for j: int in dati[Mesh.ARRAY_INDEX]:
				r[5].append(base + j)
		mm.queue_free()
	for cella in riquadri:
		var r: Array = riquadri[cella]
		var a: Array = []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = r[0]
		a[Mesh.ARRAY_NORMAL] = r[1]
		a[Mesh.ARRAY_TEX_UV] = r[2]
		a[Mesh.ARRAY_TEX_UV2] = r[3]
		a[Mesh.ARRAY_COLOR] = r[4]
		a[Mesh.ARRAY_INDEX] = r[5]
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		# le tangenti servono alle normali della pietra
		var st := SurfaceTool.new()
		st.create_from(mesh, 0)
		st.generate_tangents()
		var pezzo := MeshInstance3D.new()
		pezzo.name = "Coperture_%d_%d" % [cella.x, cella.y]
		pezzo.mesh = st.commit()
		pezzo.material_override = materiale
		pezzo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pezzo.visibility_range_end = VISTA_COPERTURE * (0.6 if Preferenze.leggera() else 1.0)
		add_child(pezzo)
		if materiale is ShaderMaterial and not _materiali.has(materiale):
			_materiali.append(materiale)


## Un modello grande un pezzo solo si disegna (e fa ombra) tutto anche quando se ne vede un angolo: lo si taglia
## a riquadri, così ciò che sta alle spalle o fuori dall'ombra si salta. Stessa forma e stesso materiale.
func _spezza(intero: MeshInstance3D, lato: float, nome := "Muri") -> void:
	var dati := intero.mesh.surface_get_arrays(0)
	var punti: PackedVector3Array = dati[Mesh.ARRAY_VERTEX]
	var indici: PackedInt32Array = dati[Mesh.ARRAY_INDEX]
	var riquadri: Dictionary[Vector2i, PackedInt32Array] = {}
	for i in range(0, indici.size(), 3):
		var c := (punti[indici[i]] + punti[indici[i + 1]] + punti[indici[i + 2]]) / 3.0
		var cella := Vector2i(floori(c.x / lato), floori(c.z / lato))
		var lista: PackedInt32Array = riquadri.get(cella, PackedInt32Array())
		lista.append_array(indici.slice(i, i + 3))
		riquadri[cella] = lista
	for cella in riquadri:
		# ogni pezzo tiene solo i suoi vertici: altrimenti la scatola di ingombro resterebbe quella intera
		var nuovo: Dictionary[int, int] = {}
		var usati := PackedInt32Array()
		var loro := PackedInt32Array()
		for j in riquadri[cella]:
			if not nuovo.has(j):
				nuovo[j] = usati.size()
				usati.append(j)
			loro.append(nuovo[j])
		var a: Array = []
		a.resize(Mesh.ARRAY_MAX)
		for tipo: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_COLOR]:
			if dati[tipo] == null:
				continue
			var da: Variant = dati[tipo]
			var in_piu := 4 if tipo == Mesh.ARRAY_TANGENT else 1
			var fuori: Variant = da.slice(0, 0)
			for j in usati:
				fuori.append_array(da.slice(j * in_piu, (j + 1) * in_piu))
			a[tipo] = fuori
		a[Mesh.ARRAY_INDEX] = loro
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		mesh.surface_set_material(0, intero.mesh.surface_get_material(0))
		var pezzo := MeshInstance3D.new()
		pezzo.material_override = intero.material_override
		pezzo.name = "%s_%d_%d" % [nome, cella.x, cella.y]
		pezzo.mesh = mesh
		pezzo.transform = intero.transform
		pezzo.cast_shadow = intero.cast_shadow
		add_child(pezzo)
	intero.queue_free()


## La campagna intorno al plastico, fino all'orizzonte: tre rettangoli a filo sotto il terreno, con lo stesso suolo.
## A sud no: lì c'è il mare, e la costa la disegna `_scogliera`.
func _campagna(suolo: Material) -> void:
	var y := Quote.TERRA_Y - 0.05
	var x0 := Quote.PLASTICO.position.x - EXT + 1.0
	var x1 := Quote.PLASTICO.end.x + EXT - 1.0
	var z0 := Quote.PLASTICO.position.y - EXT + 1.0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for r: Array in [[-ORIZZONTE, ORIZZONTE, -ORIZZONTE, z0], [-ORIZZONTE, x0, z0, Quote.COSTA_Z], [x1, ORIZZONTE, z0, Quote.COSTA_Z]]:
		# a riquadri di 100 m: triangoli troppo grandi perdono precisione
		var nx := ceili((r[1] - r[0]) / 100.0)
		var nz := ceili((r[3] - r[2]) / 100.0)
		for i in nx:
			for k in nz:
				var a := Vector3(lerpf(r[0], r[1], float(i) / nx), y, lerpf(r[2], r[3], float(k) / nz))
				var b := Vector3(lerpf(r[0], r[1], float(i + 1) / nx), y, lerpf(r[2], r[3], float(k + 1) / nz))
				for v: Vector3 in [a, Vector3(b.x, y, a.z), b, a, b, Vector3(a.x, y, b.z)]:
					st.add_vertex(v)
	_pezzo("Campagna", st.commit(), suolo)


## La scogliera: la parete del plastico spezzata a strati, la sua continuazione ai lati e i massi al piede
func _scogliera(muri: Node3D) -> void:
	var scoglio := muri.get_node("scogliera") as MeshInstance3D
	var roccia := scoglio.mesh.surface_get_material(0)
	if roccia is ShaderMaterial and not _materiali.has(roccia):
		_materiali.append(roccia)
	_pezzo("Scogliera", Costa.parete(scoglio.mesh, not Preferenze.leggera()), roccia)
	_spezza(get_node("Scogliera"), 24.0, "Scogliera")
	var ciglio := _ciglio(scoglio.mesh)
	_pezzo("CostaLontana", Costa.lontana(), roccia)
	scoglio.queue_free()
	var leggera := Preferenze.leggera()
	var posti: Array = Costa.posti_massi(ciglio, 24 if leggera else 48)
	for k in posti.size():
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = Costa.masso(11 + k * 6)
		mm.instance_count = posti[k].size()
		for i in posti[k].size():
			mm.set_instance_transform(i, posti[k][i])
		var m := MultiMeshInstance3D.new()
		m.name = "Massi%d" % k
		m.multimesh = mm
		m.material_override = roccia
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if k < 2 or leggera:
			m.visibility_range_end = VISTA_MASSI
		add_child(m)


## La z del ciglio della scogliera a ogni x: il punto più verso il mare fra quelli ancora in alto, ogni 2 m
func _ciglio(mesh: Mesh) -> Callable:
	var bordo: Dictionary[int, float] = {}
	for v: Vector3 in mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		if v.y > Costa.SOTTO:
			var k := roundi(v.x / 2.0)
			bordo[k] = maxf(bordo.get(k, -INF), v.z)
	return func(x: float) -> float: return bordo.get(roundi(x / 2.0), Quote.COSTA_Z)


func _pezzo(nome: String, mesh: Mesh, materiale: Material) -> void:
	var m := MeshInstance3D.new()
	m.name = nome
	m.mesh = mesh
	m.material_override = materiale
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


## L'ombra di contatto sotto l'Ape e la bici
func _ombre_veicoli() -> void:
	const Ombre := preload("res://mondo/terra/ombre.gd")
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Ombre.quadro()
	mm.instance_count = 2
	mm.set_instance_transform(0, Ombre.posa(APE[0], APE[1], APE[3] * 0.5, APE[3] * 0.27, APE[2]))
	mm.set_instance_transform(1, Ombre.posa(BICI[0], BICI[1], BICI[3] * 0.48, 0.2, BICI[2]))
	var m := MultiMeshInstance3D.new()
	m.name = "OmbreVeicoli"
	m.multimesh = mm
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visibility_range_end = 45.0
	add_child(m)


## Mette un modello Meshy con il lato lungo dato, poggiato sul terreno e centrato nel punto
func _appoggia(nome: String, dove: Array) -> void:
	var modello := (load("res://modelli/%s.glb" % nome) as PackedScene).instantiate() as Node3D
	var scatola := AABB()
	var prima := true
	for m: MeshInstance3D in modello.find_children("*", "MeshInstance3D", true, false):
		var t := Transform3D.IDENTITY
		var n: Node = m
		while n != modello:
			t = (n as Node3D).transform * t
			n = n.get_parent()
		var b := t * m.get_aabb()
		scatola = b if prima else scatola.merge(b)
		prima = false
	var k: float = dove[3] / maxf(scatola.size.x, scatola.size.z)
	var perno := Node3D.new()
	perno.name = nome
	perno.position = Vector3(dove[0], Quote.altezza(dove[0], dove[1]) - 0.01, dove[1])
	perno.rotation.y = dove[2]
	var centro := scatola.get_center()
	modello.scale = Vector3.ONE * k
	modello.position = -Vector3(centro.x, scatola.position.y, centro.z) * k
	perno.add_child(modello)
	add_child(perno)
