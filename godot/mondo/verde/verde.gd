extends Node3D
## Il verde della masseria: ulivi, fichi d'India, fico, mandorlo, melograno, agavi, vigna, orto, gerani, erba, e la
## campagna intorno. Parte da modelli/vegetazione.glb (posti e materiali) e rimonta tutto per spendere poco:
## alberi a tre livelli (alberi.gd), piante ferme unite in poche maglie, erba a cartelli, muretti e filari lontani.

const G := preload("res://mondo/verde/geometrie.gd")
const Campagna := preload("res://mondo/verde/campagna.gd")
const Pezzi := preload("res://mondo/verde/pezzi_campagna.gd")
const Alberi := preload("res://mondo/verde/alberi.gd")
const MATERIALI := "res://materiali/vegetazione/"
const STAGIONI := { # quando si vede; chi non c'è si vede sempre
	"erba_secca": ["estate", "autunno"],
	"vite0_foglie": ["primavera", "estate", "autunno"], "vite1_foglie": ["primavera", "estate", "autunno"], "vite2_foglie": ["primavera", "estate", "autunno"],
	"vite0_uva": ["estate", "autunno"], "vite1_uva": ["estate", "autunno"], "vite2_uva": ["estate", "autunno"],
	"mandorlo_fiori": ["primavera"], "mandorlo_foglie": ["primavera", "estate", "autunno"], "fico_foglie": ["primavera", "estate", "autunno"],
	"melograno_foglie_0": ["primavera", "estate", "autunno"], "melograno_frutti_0": ["autunno"],
	"ficoindia0_frutti": ["estate", "autunno"], "ficoindia1_frutti": ["estate", "autunno"],
}

var _leggera := false
var _maglie := {} ## nome → [Mesh, Array[Transform3D]]
var _materiali: Array[ShaderMaterial] = []
var _unite: Array[Dictionary] = [] ## {nodo, nomi, materiale, stagioni}
var _alberi: Node3D
var _stagionali: Array[Array] = [] ## [nodo, stagioni]
var _erbe: Array[ShaderMaterial] = []


func _ready() -> void:
	_leggera = Preferenze.leggera()
	_leggi_modello()
	_monta_alberi()
	_monta_fissi()
	_monta_erba()
	_monta_lontano()
	Eventi.ambiente_cambiato.connect(_stagione)
	_stagione()


## Prende dal modello le maglie e i posti; il modello in sé non resta in scena
func _leggi_modello() -> void:
	var scena: Node3D = (load("res://modelli/vegetazione.glb") as PackedScene).instantiate()
	for n: Node in scena.find_children("*", "GeometryInstance3D", true, false):
		if n is MultiMeshInstance3D:
			var dove: Array[Transform3D] = []
			for x in G.trasformazioni((n as MultiMeshInstance3D).multimesh):
				dove.append((n as Node3D).transform * x)
			_maglie[str(n.name)] = [(n as MultiMeshInstance3D).multimesh.mesh, dove]
		elif n is MeshInstance3D:
			var una: Array[Transform3D] = [(n as Node3D).transform]
			_maglie[str(n.name)] = [(n as MeshInstance3D).mesh, una]
	scena.free()


func _materiale(nome: String, parametri := {}) -> ShaderMaterial:
	var m := load(MATERIALI + nome + ".tres") as ShaderMaterial
	if not parametri.is_empty():
		m = m.duplicate() as ShaderMaterial
		for k: String in parametri:
			m.set_shader_parameter(StringName(k), parametri[k])
	if not _materiali.has(m):
		_materiali.append(m)
	return m


func _monta_alberi() -> void:
	_alberi = Alberi.new()
	_alberi.name = "Alberi"
	if _leggera:
		_alberi.vicino = Vector2(9.0, 11.0)
		_alberi.medio = Vector2(20.0, 24.0)
	add_child(_alberi)
	var campagna := Campagna.ulivi(_leggera)
	var ombre: Array[Transform3D] = []
	for i in 3:
		var tipo := "ulivo%d" % i
		var dove: Array[Transform3D] = []
		dove.append_array(_maglie[tipo + "_tronco"][1])
		for j in range(i, campagna.size(), 3):
			dove.append(campagna[j])
		_alberi.aggiungi(tipo, [[_maglie[tipo + "_tronco"][0], true], [_maglie[tipo + "_foglie"][0], true]], dove, _leggera)
		for x in dove:
			ombre.append(_ombra(x, 3.0))
	for i in 2:
		var tipo := "ficoindia%d" % i
		var parti := [[_maglie[tipo + "_pale"][0], false]]
		_alberi.aggiungi(tipo, parti, _maglie[tipo + "_pale"][1], _leggera)
		for x: Transform3D in _maglie[tipo + "_pale"][1]:
			ombre.append(_ombra(x, 1.4))
	for nome: String in ["fico_tronco", "mandorlo_tronco", "melograno_tronco_0"]:
		for x: Transform3D in _maglie[nome][1]:
			ombre.append(_ombra(x, 2.4 if nome != "mandorlo_tronco" else 1.7))
	_alberi.ombre(ombre, Vector2(-1, 0) if _leggera else Vector2(26.0, 36.0))


func _ombra(x: Transform3D, raggio: float) -> Transform3D:
	var p := x.origin
	var y := maxf(Campagna.quota(p.x, p.z), Quote.TERRA_Y - 0.05) + 0.07
	return Transform3D(Basis.from_scale(Vector3.ONE * raggio * x.basis.get_scale().x), Vector3(p.x, y, p.z))


## Le piante che non cambiano livello, unite per materiale
func _monta_fissi() -> void:
	var albero := {"chioma": 0.03, "ramo": 0.012, "foglia": 0.008, "unite": true, "argento": 0.0, "cielo": 0.16}
	var basso := {"chioma": 0.014, "ramo": 0.006, "foglia": 0.007, "h0": 0.06, "h1": 0.55, "unite": true, "argento": 0.0, "cielo": 0.08, "tinta": Color(0.56, 0.6, 0.45)}
	_unita(["fico_foglie", "mandorlo_fiori", "mandorlo_foglie", "melograno_foglie_0"], _materiale("foglie", albero), true)
	_unita(["orto_cicoria", "orto_fave", "geranio_pianta"], _materiale("foglie", basso), false)
	_unita(["vite0_foglie", "vite1_foglie", "vite2_foglie", "vite0_uva", "vite1_uva", "vite2_uva"], _materiale("foglie_vite", {"unite": true}), false)
	_unita(["fico_tronco", "mandorlo_tronco", "melograno_tronco_0"], _materiale("corteccia_fico"), false)
	_unita(["vite0_tronco", "vite1_tronco", "vite2_tronco"], _materiale("corteccia"), false)
	_unita(["melograno_frutti_0", "ficoindia0_frutti", "ficoindia1_frutti"], _materiale("frutti"), false)
	for nome: String in ["agave", "geranio_vaso"]:
		var mesh := (G.semplifica(_maglie[nome][0], 0.045) if nome == "agave" else (_maglie[nome][0] as Mesh).duplicate()) as Mesh
		mesh.surface_set_material(0, _materiale("agave" if nome == "agave" else "vaso"))
		var n := MultiMeshInstance3D.new()
		n.name = nome
		n.multimesh = G.ripeti(mesh, _maglie[nome][1])
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)


func _unita(nomi: Array, materiale: ShaderMaterial, ombra: bool) -> void:
	var n := MeshInstance3D.new()
	n.name = "unite_" + str(nomi[0])
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED if ombra and not _leggera else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	_unite.append({"nodo": n, "nomi": nomi, "materiale": materiale, "stagione": &""})


## Il mandorlo del modello ha carte poche e rade (le allargo perché la chioma non sembri fatta di pezzi staccati);
## i ceppi di vite hanno il doppio dei triangoli che servono per un fusto grosso tre dita
func _ritocca(nome: String) -> Mesh:
	if nome == "mandorlo_foglie":
		return G.sfoltisci(_maglie[nome][0], 1, 1.4, 0.82)
	if nome.begins_with("vite") and nome.ends_with("_tronco"):
		return G.semplifica(_maglie[nome][0], 0.05)
	return _maglie[nome][0]


## In leggera: una vite ogni due, l'uva una ogni quattro, sei ortaggi su dieci
func _posti(nome: String) -> Array:
	var dove: Array = _maglie[nome][1]
	if not _leggera:
		return dove
	if nome.begins_with("vite"):
		return dove.slice(0, dove.size(), 4 if nome.ends_with("_uva") else 2)
	if nome.begins_with("orto_"):
		return dove.slice(0, ceili(dove.size() * 0.6))
	return dove


func _rifai_unite(stagione: String) -> void:
	for u in _unite:
		var scelti: Array = (u.nomi as Array).filter(func(n: String) -> bool: return not STAGIONI.has(n) or STAGIONI[n].has(stagione))
		var chiave := StringName(",".join(PackedStringArray(scelti)))
		if chiave == u.stagione:
			continue
		u.stagione = chiave
		# il mandorlo del modello ha poche carte e rade: le allargo perché la chioma non sembri fatta di pezzi staccati
		var pezzi: Array = scelti.map(func(n: String) -> Array: return [_ritocca(n), _posti(n)])
		(u.nodo as MeshInstance3D).mesh = G.unisci(pezzi, u.materiale)
		(u.nodo as MeshInstance3D).visible = not pezzi.is_empty()


func _monta_erba() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = load(MATERIALI + "erba.gdshader")
	mat.set_shader_parameter(&"atlante", load("res://materiali/vegetazione/foglie.tres").get_shader_parameter(&"atlante"))
	mat.set_shader_parameter(&"distanze", Vector2(26, 62) if _leggera else Vector2(48, 115))
	_materiali.append(mat)
	_erbe.append(mat)
	var cartello := G.cartello(mat)
	var caso := RandomNumberGenerator.new()
	caso.seed = 3
	# il plastico: i ciuffi del modello, tolti quelli che ora finirebbero in mare (la riva ha cale e promontori, D-107)
	for nome: String in ["erba", "erba_secca"]:
		var dove: Array[Transform3D] = []
		for x: Transform3D in _maglie[nome][1]:
			if Quote.altezza(x.origin.x, x.origin.z + 1.8) < Quote.MARE_Y + 1.2 or (_leggera and caso.randf() > 0.55):
				continue
			var alto := (0.36 if nome == "erba" else 0.42) * x.basis.get_scale().x
			dove.append(Transform3D(Basis.from_scale(Vector3.ONE * alto), x.origin))
		var n := _ciuffi(cartello, dove, 1.0 if nome == "erba_secca" else 0.0, caso)
		n.name = nome
		if nome == "erba_secca":
			_stagionali.append([n, STAGIONI[nome]])
	# la campagna, in due metà (est e ovest): quella fuori vista non si disegna
	var quarti: Array = [[], []]
	for x in Campagna.erba(_leggera):
		quarti[int(x.origin.x > 4.0 and not _leggera)].append(x)
	for q: Array in quarti:
		if q.is_empty():
			continue
		var dove: Array[Transform3D] = []
		dove.assign(q)
		_ciuffi(cartello, dove, 0.0, caso).name = "erba_campagna"
	# papaveri di primavera, a macchie tra l'erba dei prati e nel plastico
	var rossi := mat.duplicate() as ShaderMaterial
	rossi.set_shader_parameter(&"papavero", true)
	rossi.set_shader_parameter(&"larghezza", 0.6)
	rossi.set_shader_parameter(&"piega", 0.09)
	_materiali.append(rossi)
	var fiori: Array[Transform3D] = []
	var base: Array = _maglie["erba"][1] + Campagna.erba(_leggera)
	for i in base.size():
		var x: Transform3D = base[i]
		var macchia := sin(x.origin.x * 0.21) * sin(x.origin.z * 0.17 + 1.3)
		if macchia > 0.12 and i % (4 if _leggera else 1) == 0 and Quote.altezza(x.origin.x, x.origin.z + 1.8) > Quote.MARE_Y + 1.2:
			var alto := caso.randf_range(0.32, 0.5)
			fiori.append(Transform3D(Basis.from_scale(Vector3.ONE * alto), x.origin + Vector3(caso.randf_range(-0.3, 0.3), 0, caso.randf_range(-0.3, 0.3))))
	_stagionali.append([_ciuffi(G.cartello(rossi), fiori, 0.0, caso), ["primavera"]])


func _ciuffi(mesh: Mesh, dove: Array[Transform3D], cella: float, caso: RandomNumberGenerator) -> MultiMeshInstance3D:
	var dati := PackedColorArray()
	for i in dove.size():
		dati.append(Color(cella, caso.randf(), 0, 0))
	var n := MultiMeshInstance3D.new()
	n.multimesh = G.ripeti(mesh, dove, dati)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.extra_cull_margin = 0.5
	add_child(n)
	return n


func _monta_lontano() -> void:
	var sasso := ShaderMaterial.new()
	sasso.shader = load(MATERIALI + "muretto.gdshader")
	_materiali.append(sasso)
	_lontani(Pezzi.muretto(sasso), Campagna.muretti(_leggera), "muretti")
	var filari := Campagna.filari(_leggera)
	var foglie := _materiale("foglie_vite", {"h0": 0.35, "h1": 1.0, "chioma": 0.025, "cielo": 0.22})
	for n in _lontani(Pezzi.filare_foglie(foglie), filari, "filari"):
		_stagionali.append([n, ["primavera", "estate", "autunno"]])
	_lontani(Pezzi.filare_legno(_materiale("corteccia", {"tinta": Color(0.55, 0.45, 0.36), "cielo": 0.02})), filari, "paletti")


## In piena in due metà (est e ovest), così quella fuori vista non si disegna; in leggera una sola chiamata
func _lontani(mesh: Mesh, dove: Array[Transform3D], nome: String) -> Array[MultiMeshInstance3D]:
	var meta: Array = [[], []]
	for x in dove:
		meta[int(x.origin.x > 4.0 and not _leggera and nome != "paletti")].append(x)
	var fuori: Array[MultiMeshInstance3D] = []
	for q: Array in meta:
		if q.is_empty():
			continue
		var parte: Array[Transform3D] = []
		parte.assign(q)
		var n := MultiMeshInstance3D.new()
		n.multimesh = G.ripeti(mesh, parte)
		n.name = "%s%d" % [nome, fuori.size()]
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)
		fuori.append(n)
	return fuori


func _stagione() -> void:
	var s := str(Ambiente.stagione)
	_rifai_unite(s)
	for c in _stagionali:
		(c[0] as Node3D).visible = (c[1] as Array).has(s)
	var bagnato := 1.0 if Ambiente.tempo == &"pioggia" else 0.0
	var autunno := 0.85 if s == "autunno" else 0.0
	var primavera := 1.0 if s == "primavera" else 0.0
	for m in _materiali + _alberi.materiali():
		m.set_shader_parameter(&"bagnato", bagnato)
		m.set_shader_parameter(&"autunno", autunno)
		m.set_shader_parameter(&"primavera", primavera)
	for m in _erbe:
		m.set_shader_parameter(&"secco", 0.85 if s == "estate" else (0.35 if s == "autunno" else 0.0))
	# i papaveri copiano il materiale dell'erba: la stagione va anche a loro
	for m in _materiali:
		if m.shader == _erbe[0].shader:
			m.set_shader_parameter(&"secco", 0.85 if s == "estate" else (0.35 if s == "autunno" else 0.0))
