extends Node3D
## La terra della masseria: suolo, campagna fino all'orizzonte, case, muretti, pozzo, Ape e bicicletta.
## Qui si montano i modelli della qualità scelta e si raccontano agli shader stagione, pioggia e lampade.
## I nodi del pozzo (pozzo_*) restano quelli del modello: non si rinominano e non si uniscono.

const Costa := preload("res://mondo/terra/costa.gd")
const Muretti := preload("res://mondo/terra/muretti.gd")
const ORIZZONTE := 900.0  ## metri: fin dove arriva la campagna
const EXT := 14.0  ## di quanto il terreno della masseria esce dal plastico
const RIQUADRO := 16.0  ## metri di lato dei gruppi di pietre di copertura
const SASSO_DI_CIMA := Vector3(0.86, 1.6, 0.92)  ## quanto si ingrossano i sassi di copertura del modello
const VISTA_COPERTURE := 26.0  ## oltre, le pietre di copertura non si disegnano
const VISTA_MASSI := 34.0  ## in leggera i massi sul ciglio oltre questa distanza non si disegnano
const LATO_EDIFICI := 48.0  ## metri: edifici e muretti a pochi pezzi grandi (ogni pezzo è una chiamata)
## Parete e massi al piede guardano il mare: da terra li copre il ciglio (a z = CIGLIO_Z) e non si disegnano.
## La camera li scorge solo se ci arriva sopra, o se guarda giù oltre il bordo con più di PENDENZA e verso il mare
## (in discesa d'arrivo è alta ma guarda a nord: il mare l'ha alle spalle).
const CIGLIO_Z := 34.0
const PENDENZA := 0.5
const VISTA_PIEDE := 30.0  ## metri: più in là i massi al piede non si distinguono
## dove stanno: [x, z, giro in radianti, lato lungo in metri]. L'Ape è a est del portale, contro il muro del cortile:
## dalla parte delle spalle di chi guarda il pozzo, così non copre più il secchio (domanda aperta 14).
const APE := [19.9, -6.35, 0.0, 2.6]
const BICI := [-8.4, -9.3, 0.0, 1.85]

var _materiali: Array[ShaderMaterial] = []  ## quelli che cambiano con stagione, pioggia e ora
var _finestre: Node3D
var _bagnato := -1.0
var _lampade := -1.0
var _orizzonte := Color(-1, -1, -1)  ## l'ultimo dato alle pozze
var _verso_mare: Array[Node3D] = []  ## si vedono solo dal mare o dal ciglio


func _ready() -> void:
	var suf := "-leggera" if Preferenze.leggera() else ""
	var ombre := not Preferenze.leggera()

	# il terreno è un pezzo solo, semplificato all'importazione (banco_importa.gd): a riquadri erano dieci chiamate
	var terreno := _modello("terreno" + suf)
	var suolo := _primo_materiale(terreno)
	_ombre(terreno, false)

	var masseria := _modello("masseria-edifici" + suf)
	_ombre(masseria, true)
	_spezza(masseria.find_children("*", "MeshInstance3D", true, false)[0], LATO_EDIFICI, "Masseria")

	var muri := _modello("muri" + suf)
	for m: GeometryInstance3D in muri.find_children("*", "GeometryInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if ombre else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_campagna(suolo)
	_scogliera(muri)
	var fianchi := muri.get_node("muri") as MeshInstance3D
	# muretti storti e testate li prepara l'importazione (banco_importa.gd); un modello importato prima li rifà qui
	var cotti := muri.has_meta(&"teste")
	var teste: Array[Transform3D] = []
	teste.assign(muri.get_meta(&"teste") if cotti else Muretti.teste(fianchi.mesh))
	_raggruppa_coperture(muri, teste)
	if not cotti:
		fianchi.mesh = Muretti.storto(fianchi.mesh)
	if Preferenze.leggera():
		fianchi.mesh = Muretti.con_pietre(fianchi.mesh, teste)
	_spezza(fianchi, LATO_EDIFICI)

	var pozzo := _modello("pozzo")
	for m: MeshInstance3D in pozzo.find_children("*", "MeshInstance3D", true, false):
		var fa := ombre and not str(m.name).contains("acqua") and not str(m.name).contains("canna")
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if ombre:
		_ombra_unica(pozzo)

	var arredi := preload("res://mondo/terra/arredi.gd").new()
	arredi.name = "Arredi"
	if not Preferenze.leggera():
		# le loro ombre di contatto stanno nella maglia di quelle degli arredi: una chiamata sola
		const Ombre := preload("res://mondo/terra/ombre.gd")
		arredi.altre_ombre = [_sul_pendio(Ombre.posa(APE[0], APE[1], APE[3] * 0.5, APE[3] * 0.27, APE[2]), APE),
			_sul_pendio(Ombre.posa(BICI[0], BICI[1], BICI[3] * 0.48, 0.2, BICI[2]), BICI)]
	add_child(arredi)
	if not Preferenze.leggera():
		arredi.mostra_altre_ombre(false)
		Pacchi.appena(&"nitido", _mezzi.bind(arredi))

	for nodo: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false):
		_raccogli(nodo)
	_finestre = preload("res://mondo/terra/finestre.gd").new()
	_finestre.name = "Finestre"
	add_child(_finestre)
	for m in _materiali:
		if m.shader.resource_path.contains("intonaco"):
			_finestre.racconta(m)
		elif m.shader.resource_path.contains("suolo"):
			_finestre.rischiara(m)

	Eventi.ambiente_cambiato.connect(_stagione)
	_stagione()
	_bagnato = 1.0 if Ambiente.tempo == &"pioggia" else 0.0
	_scrivi(&"bagnato", _bagnato)


## Ape e bici pesano due megabyte: nella pagina arrivano dopo l'apertura, nell'editor e nelle prove ci sono subito
func _mezzi(arredi: Node3D) -> void:
	_appoggia("ape-camper-arancione", APE)
	_appoggia("bici-vintage", BICI)
	# della bici, fatta di tubi, l'ombra vera non si vede: basta quella di contatto (e sono triangoli in meno)
	_ombre(get_node("bici-vintage"), false)
	arredi.call(&"mostra_altre_ombre", true)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_dal_mare()
	var meta := 1.0 if Ambiente.tempo == &"pioggia" else 0.0
	if not is_equal_approx(_bagnato, meta):
		# si bagna in pochi secondi, asciuga più piano
		_bagnato = move_toward(_bagnato, meta, delta / (4.0 if meta > _bagnato else 25.0))
		_scrivi(&"bagnato", _bagnato)
	if _bagnato > 0.0:
		_specchia()
	var l := Ambiente.lampade_k
	if absf(l - _lampade) > 0.004 or (l == 0.0 and _lampade != 0.0):
		_lampade = l
		_scrivi(&"lampade", l)
		_finestre.accendi(l)


## Alle pozze i colori del cielo di adesso
func _specchia() -> void:
	var cielo: Dictionary = TavolozzaCielo.ora
	if cielo.is_empty() or (cielo.orizzonte as Color).is_equal_approx(_orizzonte):
		return
	_orizzonte = cielo.orizzonte
	_scrivi(&"cielo_basso", _orizzonte)
	_scrivi(&"cielo_alto", cielo.zenit)


func _stagione() -> void:
	var s := Ambiente.stagione
	_scrivi(&"erba_secca", {&"estate": 0.8, &"autunno": 0.4}.get(s, 0.0))
	_scrivi(&"erba_fresca", {&"primavera": 1.0, &"inverno": 0.45}.get(s, 0.0))
	_scrivi(&"foglie_cadute", {&"autunno": 1.0, &"inverno": 0.25}.get(s, 0.0))
	_scrivi(&"terra_umida", {&"inverno": 1.0, &"autunno": 0.5}.get(s, 0.0))
	_scrivi(&"fiori", 1.0 if s == &"primavera" else 0.0)
	_scrivi(&"polvere", 1.0 if s == &"estate" else 0.0)


func _scrivi(nome: StringName, valore: Variant) -> void:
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
	# anche il materiale messo sul nodo (la rete delle olive): sennò non sente pioggia, stagione e sera
	var tutti: Array = [nodo.material_override]
	for i in mesh.get_surface_count():
		tutti.append(mesh.surface_get_material(i))
	for v: Variant in tutti:
		var m := v as ShaderMaterial
		if m and not _materiali.has(m):
			_materiali.append(m)


## Le 1.800 pietre di copertura (sei maglie ripetute su tutta la masseria) diventano un pezzo per ogni riquadro di
## terreno: si disegnano solo quelle vicine. Da lontano la cima dipinta del muro basta. Non fanno ombra: la fa il muro.
func _raggruppa_coperture(muri: Node3D, teste: Array[Transform3D]) -> void:
	var riquadri: Dictionary[Vector2i, Array] = {}  ## riquadro → [punti, normali, uv, uv2, colori, indici]
	var materiale: Material = null
	var bozze: Array = []  ## le pietre squadrate per le testate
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
			# più alte e più corte delle lastre del modello: sassi appoggiati, non piatti che si incrociano
			_posa_pietra(riquadri, dati, t * Transform3D(Basis.from_scale(SASSO_DI_CIMA), Vector3.ZERO), caso.randf())
		mm.queue_free()
	# le testate dei muri, di bozze piene (le lastre di copertura ingrossate parevano cocci infilati uno nell'altro):
	# stanno negli stessi pezzi, nessuna chiamata in più. In leggera i sassi non ci sono (vedi `con_pietre`)
	if materiale != null:
		for i in 4:
			bozze.append(Muretti.bozza(i))
		for i in teste.size():
			_posa_pietra(riquadri, bozze[i % bozze.size()], teste[i], caso.randf())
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
		# le tangenti servono alle normali della pietra: si fanno prima di dare la maglia alla scheda, una volta sola
		var st := SurfaceTool.new()
		st.create_from_arrays(a)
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


## Una pietra aggiunta al pezzo del suo riquadro, al posto `t`; `suo` è il numero che la fa diversa dalle altre.
## La luce la gira tonda: a spigoli vivi le lastre parevano cocci
func _posa_pietra(riquadri: Dictionary[Vector2i, Array], dati: Array, t: Transform3D, suo: float) -> void:
	var cella := Vector2i(floori(t.origin.x / RIQUADRO), floori(t.origin.z / RIQUADRO))
	if not riquadri.has(cella):
		riquadri[cella] = [PackedVector3Array(), PackedVector3Array(), PackedVector2Array(), PackedVector2Array(), PackedColorArray(), PackedInt32Array()]
	var r: Array = riquadri[cella]
	var base: int = r[0].size()
	var v: PackedVector3Array = dati[Mesh.ARRAY_VERTEX]
	var quanti := v.size()
	r[0].append_array(t * v)
	var giro := t.basis.inverse().transposed()  # le pietre sono stirate: le normali vanno così
	var normali: PackedVector3Array = dati[Mesh.ARRAY_NORMAL]
	var girate := PackedVector3Array()
	girate.resize(quanti)
	for j in quanti:
		var n := normali[j]
		# la normale dell'uovo che avvolge il sasso (misure medie 40 × 16 × 29 cm), mischiata alla sua
		n = (n * 0.6 + Vector3(v[j].x / 0.04, v[j].y / 0.0064, v[j].z / 0.021).normalized()).normalized()
		girate[j] = (giro * n).normalized()
	r[1].append_array(girate)
	r[2].append_array(dati[Mesh.ARRAY_TEX_UV])
	var due := PackedVector2Array()
	due.resize(quanti)
	due.fill(Vector2(suo, 0.0))
	r[3].append_array(due)
	r[4].append_array(dati[Mesh.ARRAY_COLOR])
	for j: int in dati[Mesh.ARRAY_INDEX]:
		r[5].append(base + j)


## Un modello grande un pezzo solo si disegna (e fa ombra) tutto anche quando se ne vede un angolo: lo si taglia
## a riquadri, così ciò che sta alle spalle o fuori dall'ombra si salta. Stessa forma e stesso materiale.
func _spezza(intero: MeshInstance3D, lato: float, nome := "Muri") -> void:
	var dati := intero.mesh.surface_get_arrays(0)
	var punti: PackedVector3Array = dati[Mesh.ARRAY_VERTEX]
	var indici: PackedInt32Array = dati[Mesh.ARRAY_INDEX]
	var celle: Dictionary[Vector2i, int] = {}  ## riquadro → posto in `liste`
	var liste: Array[PackedInt32Array] = []
	for i in range(0, indici.size(), 3):
		var a := indici[i]
		var b := indici[i + 1]
		var d := indici[i + 2]
		var c := (punti[a] + punti[b] + punti[d]) / 3.0
		var cella := Vector2i(floori(c.x / lato), floori(c.z / lato))
		var k: int = celle.get(cella, -1)
		if k < 0:
			k = liste.size()
			celle[cella] = k
			liste.append(PackedInt32Array())
		liste[k].append(a)
		liste[k].append(b)
		liste[k].append(d)
	var nuovo := PackedInt32Array()  ## vertice intero → vertice del pezzo (-1: non c'è)
	nuovo.resize(punti.size())
	for cella in celle:
		# ogni pezzo tiene solo i suoi vertici: altrimenti la scatola di ingombro resterebbe quella intera
		var suoi := liste[celle[cella]]
		nuovo.fill(-1)
		var usati := PackedInt32Array()
		var loro := PackedInt32Array()
		loro.resize(suoi.size())
		for i in suoi.size():
			var j := suoi[i]
			var n := nuovo[j]
			if n < 0:
				n = usati.size()
				nuovo[j] = n
				usati.append(j)
			loro[i] = n
		var a: Array = []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = _scelti3(punti, usati)
		if dati[Mesh.ARRAY_NORMAL] != null:
			a[Mesh.ARRAY_NORMAL] = _scelti3(dati[Mesh.ARRAY_NORMAL], usati)
		if dati[Mesh.ARRAY_TEX_UV] != null:
			var da_uv: PackedVector2Array = dati[Mesh.ARRAY_TEX_UV]
			var uv := PackedVector2Array()
			uv.resize(usati.size())
			for i in usati.size():
				uv[i] = da_uv[usati[i]]
			a[Mesh.ARRAY_TEX_UV] = uv
		if dati[Mesh.ARRAY_COLOR] != null:
			var da_col: PackedColorArray = dati[Mesh.ARRAY_COLOR]
			var colori := PackedColorArray()
			colori.resize(usati.size())
			for i in usati.size():
				colori[i] = da_col[usati[i]]
			a[Mesh.ARRAY_COLOR] = colori
		if dati[Mesh.ARRAY_TANGENT] != null:
			var da_tg: PackedFloat32Array = dati[Mesh.ARRAY_TANGENT]
			var tg := PackedFloat32Array()
			tg.resize(usati.size() * 4)
			for i in usati.size():
				var j := usati[i] * 4
				tg[i * 4] = da_tg[j]
				tg[i * 4 + 1] = da_tg[j + 1]
				tg[i * 4 + 2] = da_tg[j + 2]
				tg[i * 4 + 3] = da_tg[j + 3]
			a[Mesh.ARRAY_TANGENT] = tg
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


static func _scelti3(da: PackedVector3Array, usati: PackedInt32Array) -> PackedVector3Array:
	var fuori := PackedVector3Array()
	fuori.resize(usati.size())
	for i in usati.size():
		fuori[i] = da[usati[i]]
	return fuori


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
	for v in Costa.ciglio_lontano():
		st.add_vertex(v)
	_pezzo("Campagna", st.commit(), suolo)


## La scogliera: la parete del plastico spezzata a strati, la sua continuazione ai lati e i massi al piede.
## I nomi «Scogliera_…» e «CostaLontana» servono al mare per trovare la riva (mondo/mare/riva.gd).
func _scogliera(muri: Node3D) -> void:
	var scoglio := muri.get_node("scogliera") as MeshInstance3D
	var roccia := scoglio.mesh.surface_get_material(0)
	if roccia is ShaderMaterial and not _materiali.has(roccia):
		_materiali.append(roccia)
	var leggera := Preferenze.leggera()
	_verso_mare.append(_pezzo("Scogliera_0", Costa.parete(scoglio.mesh, not leggera), roccia))
	_verso_mare.append(_pezzo("CostaLontana", Costa.lontana(), roccia))
	var posti: Array = Costa.posti_massi(_ciglio(scoglio.mesh), 24 if leggera else 48)
	scoglio.queue_free()
	# i massi al piede, di due forme, in una maglia sola
	var piede: Array = []
	for k in 2:
		var forma := Costa.masso(11 + k * 6)
		for t: Transform3D in posti[k]:
			piede.append([forma, t])
	var sotto := _pezzo("MassiAlPiede", Costa.unite(piede), roccia)
	sotto.visibility_range_end = VISTA_PIEDE
	_verso_mare.append(sotto)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Costa.masso(23)
	mm.instance_count = posti[2].size()
	for i in posti[2].size():
		mm.set_instance_transform(i, posti[2][i])
	var m := MultiMeshInstance3D.new()
	m.name = "MassiSulCiglio"
	m.multimesh = mm
	m.material_override = roccia
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if leggera:
		m.visibility_range_end = VISTA_MASSI
	add_child(m)


## Da terra parete e massi al piede sono nascosti dal ciglio: non si disegnano
func _dal_mare() -> void:
	var camera := get_viewport().get_camera_3d()
	var si := true
	if camera:
		var p := camera.global_position
		var d := CIGLIO_Z - p.z
		var avanti := -camera.global_basis.z.z  ## > 0 guarda verso il mare (+z)
		si = d < 1.0 or (p.y - Quote.TERRA_Y > PENDENZA * d and avanti > -0.5)
	for n in _verso_mare:
		n.visible = si


## Il pozzo è fatto di sei pezzi (nodi che servono così come sono): la loro ombra si fa con una maglia sola
func _ombra_unica(pozzo: Node3D) -> void:
	var pezzi: Array = []
	var materiale: Material = null
	for m: MeshInstance3D in pozzo.find_children("*", "MeshInstance3D", true, false):
		if str(m.name).contains("acqua") or str(m.name).contains("canna"):
			continue
		var t := m.transform
		var su := m.get_parent()
		while su != pozzo:
			t = (su as Node3D).transform * t
			su = su.get_parent()
		pezzi.append([m.mesh, t])
		if str(m.name).contains("leccese"):
			materiale = m.mesh.surface_get_material(0)
	var ombra := _pezzo("OmbraPozzo", Costa.unite(pezzi), materiale)
	ombra.transform = pozzo.transform
	ombra.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY


## La z del ciglio della scogliera a ogni x: il punto più verso il mare fra quelli ancora in alto, ogni 2 m
func _ciglio(mesh: Mesh) -> Callable:
	var bordo: Dictionary[int, float] = {}
	for v: Vector3 in mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		if v.y > Costa.SOTTO:
			var k := roundi(v.x / 2.0)
			bordo[k] = maxf(bordo.get(k, -INF), v.z)
	return func(x: float) -> float: return bordo.get(roundi(x / 2.0), Quote.COSTA_Z)


func _pezzo(nome: String, mesh: Mesh, materiale: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = nome
	m.mesh = mesh
	m.material_override = materiale
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m


## Il terreno sotto Ape e bici non è in piano: la retta fra le altezze dove poggiano le ruote, come posizione del
## centro (stessa x e z, y e inclinazione prese dal terreno). In piano una ruota affonda e l'altra resta sollevata.
func _pendio(dove: Array) -> Transform3D:
	var lungo := Basis(Vector3.UP, dove[2]) * Vector3.RIGHT
	var passo: Vector3 = lungo * (dove[3] * 0.3)  # dal centro alle ruote
	var a := Quote.altezza(dove[0] - passo.x, dove[1] - passo.z)
	var b := Quote.altezza(dove[0] + passo.x, dove[1] + passo.z)
	var inclina := Basis(lungo.cross(Vector3.UP).normalized(), atan2(b - a, 2.0 * passo.length()))
	return Transform3D(inclina, Vector3(dove[0], (a + b) * 0.5, dove[1]))


## La macchia di contatto, piatta, coricata sullo stesso pendio (altrimenti entra nel terreno e si taglia netta)
func _sul_pendio(macchia: Transform3D, dove: Array) -> Transform3D:
	var p := _pendio(dove)
	return Transform3D(p.basis * macchia.basis, Vector3(macchia.origin.x, p.origin.y + 0.012, macchia.origin.z))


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
	var p := _pendio(dove)
	perno.transform = Transform3D(p.basis * Basis(Vector3.UP, dove[2]), p.origin - Vector3(0.0, 0.01, 0.0))
	var centro := scatola.get_center()
	modello.scale = Vector3.ONE * k
	modello.position = -Vector3(centro.x, scatola.position.y, centro.z) * k
	perno.add_child(modello)
	add_child(perno)
