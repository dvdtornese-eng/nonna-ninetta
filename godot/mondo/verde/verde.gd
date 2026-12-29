extends Node3D
## Il verde della masseria: ulivi secolari, fichi d'India, fico, mandorlo, melograno, agavi, vigna, orto, gerani, erba,
## e la campagna intorno. Parte da modelli/vegetazione.glb (posti delle piante) e rimonta tutto per spendere poco:
## alberi a tre livelli (alberi.gd), piante ferme unite in poche maglie, erba a cartelli, muretti e filari lontani.

const G := preload("res://mondo/verde/geometrie.gd")
const Campagna := preload("res://mondo/verde/campagna.gd")
const Pezzi := preload("res://mondo/verde/pezzi_campagna.gd")
const Alberi := preload("res://mondo/verde/alberi.gd")
const Basse := preload("res://mondo/verde/piante_basse.gd")
const Erba := preload("res://mondo/verde/erba.gd")
const Spogli := preload("res://mondo/verde/spogli.gd")
const Frutteto := preload("res://mondo/verde/frutteto.gd")
const FicoIndia := preload("res://mondo/verde/fico_india.gd")
const Orto := preload("res://mondo/verde/orto.gd")
const Macchia := preload("res://mondo/verde/macchia.gd")
const Olive := preload("res://mondo/verde/olive.gd")
const MATERIALI := "res://materiali/vegetazione/"
const FIATO_US := 22000
const CORTECCIA_CHIARA := {"tinta": Color(0.53, 0.47, 0.4), "cielo": 0.12, "forza_rilievo": 0.6} ## grigio-bruno: più chiaro e freddo pareva gelato
const STAGIONI := { # quando si vede; chi non c'è si vede sempre
	"vite0_foglie": ["primavera", "estate", "autunno"], "vite1_foglie": ["primavera", "estate", "autunno"], "vite2_foglie": ["primavera", "estate", "autunno"],
	"vite0_uva": ["estate", "autunno"], "vite1_uva": ["estate", "autunno"], "vite2_uva": ["estate", "autunno"],
	"fico_foglie": ["primavera", "estate", "autunno"], "fico_rami": ["inverno"], "fico_branche": ["inverno"], "fico_frutti": ["estate"],
	"mandorlo_foglie": ["primavera", "estate", "autunno"], "mandorlo_fiori": ["primavera"], "mandorlo_rami": ["inverno"], "mandorlo_branche": ["inverno"], "mandorlo_frutti": ["estate"],
	"melograno_foglie_0": ["primavera", "estate", "autunno"], "melograno_fiori": ["primavera"], "melograno_rami": ["inverno"], "melograno_branche": ["inverno"], "melograno_frutti_0": ["autunno"],
	"ficoindia0_frutti": ["estate", "autunno"], "ficoindia1_frutti": ["estate", "autunno"],
	"ficoindia0_fiori": ["primavera"], "ficoindia1_fiori": ["primavera"],
}

var _leggera := false
var _maglie := {} ## nome → [Mesh, Array[Transform3D]]
var _materiali: Array[ShaderMaterial] = []
var _unite: Array[Dictionary] = [] ## {nodo, nomi, materiale, morbide, ombra, chiave}
var _alberi: Node3D
var _stagionali: Array[Array] = [] ## [nodo, stagioni]
var _erbe: Array[ShaderMaterial] = []
var _a_rate := false ## nel gioco il montaggio si spalma su più fotogrammi; nelle prove è tutto subito
var _da := 0 ## µs: quando è cominciato il montaggio in questo fotogramma


func _ready() -> void:
	_leggera = Preferenze.leggera()
	# nel gioco la masseria è già a vista quando arriva il verde: montato in un fotogramma solo fermava la discesa
	# per mezzo secondo, così va un passo alla volta
	_a_rate = get_parent() == Gioco.fuori
	_da = Time.get_ticks_usec()
	# il ramo che la nonna raccoglie è del suo modello: di solito lei è già in scena, sennò a mondo finito
	if not Olive.sistema(get_tree().root):
		Eventi.tutto_pronto.connect(_olive, CONNECT_ONE_SHOT)
	_leggi_modello()
	await _respiro()
	_olivi_nuovi()
	await _respiro()
	Basse.aggiungi(_maglie, _leggera)
	Spogli.viti(_maglie)
	_frutti_appesi()
	_chiome_nude()
	_fichi_india()
	if _leggera: # in leggera i tronchi degli alberi da frutto con meno triangoli
		for nome: String in ["fico_tronco", "mandorlo_tronco", "melograno_tronco_0"]:
			var intera: Mesh = _maglie[nome][0]
			var poca := G.semplifica(intera, 0.07)
			poca.surface_set_material(0, intera.surface_get_material(0))
			_maglie[nome][0] = poca
	await _respiro()
	_riva()
	await _respiro()
	await _monta_alberi()
	await _respiro()
	_monta_fissi()
	var s := str(Ambiente.stagione)
	_prepara_orto(s)
	await _respiro()
	for u in _unite:
		_rifai_una(u, s)
		await _respiro()
	await _monta_erba()
	_monta_lontano()
	await _respiro()
	Eventi.ambiente_cambiato.connect(_stagione)
	Preferenze.cambiate.connect(_stagione)
	_stagione()


func _olive() -> void:
	Olive.sistema(get_tree().root)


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


## Fra un pezzo del montaggio e l'altro: se questo fotogramma ha già lavorato abbastanza, si passa al prossimo
func _respiro() -> void:
	if _a_rate and Time.get_ticks_usec() - _da > FIATO_US:
		await get_tree().process_frame
		_da = Time.get_ticks_usec()


## Tronco e chioma degli olivi vengono da modelli/vegetazione-ulivi.glb (materiali/vegetazione/olivi.py);
## i posti restano quelli di vegetazione.glb
func _olivi_nuovi() -> void:
	var scena: Node3D = (load("res://modelli/vegetazione-ulivi.glb") as PackedScene).instantiate()
	for n: Node in scena.find_children("*", "MeshInstance3D", true, false):
		var nome := str(n.name)
		var mesh := (n as MeshInstance3D).mesh
		mesh.surface_set_material(0, _materiale("foglie" if nome.ends_with("_foglie") else "ulivo_corteccia"))
		_maglie[nome][0] = mesh
	scena.free()


## I frutti che il modello non ha, appesi alle sue chiome (frutteto.gd)
func _frutti_appesi() -> void:
	for nome: String in Frutteto.QUANTI:
		var chioma := {"fico_frutti": "fico_foglie", "mandorlo_frutti": "mandorlo_foglie", "melograno_fiori": "melograno_foglie_0"}[nome] as String
		_maglie[nome] = [Frutteto.appesi(nome, _maglie[chioma][0]), _maglie[chioma][1]]


## La chioma d'inverno degli alberi da frutto (spogli.gd): il legno va con i tronchi, i rametti con le chiome
func _chiome_nude() -> void:
	var seme := 41
	for nome: String in ["fico", "mandorlo", "melograno"]:
		var coda := "_0" if nome == "melograno" else ""
		var tronco: Array = _maglie[nome + "_tronco" + coda]
		var parti := Spogli.nuda(tronco[0], _ritocca(nome + "_foglie" + coda), seme, 5 if _leggera else 3)
		_maglie[nome + "_branche"] = [parti[0], tronco[1]]
		_maglie[nome + "_rami"] = [parti[1], _maglie[nome + "_foglie" + coda][1]]
		seme += 1


## Una forma sola per tutti i fichi d'India (ognuno è girato a modo suo): due chiamate in meno
func _fichi_india() -> void:
	var parti := FicoIndia.pianta(31)
	(parti.pale as Mesh).surface_set_material(0, _materiale("pala"))
	(parti.lontane as Mesh).surface_set_material(0, _materiale("pala"))
	for i in 2:
		var tipo := "ficoindia%d" % i
		var posti: Array = _maglie[tipo + "_pale"][1]
		_maglie[tipo + "_pale"] = [parti.pale, posti]
		_maglie[tipo + "_lontane"] = [parti.lontane, posti]
		_maglie[tipo + "_frutti"] = [parti.frutti, posti]
		_maglie[tipo + "_fiori"] = [parti.fiori, posti]


## Le piante della riva (macchia.gd) entrano nelle liste che ci sono; le foglie secche stanno sotto tutti gli ulivi
## della masseria in ogni stagione
func _riva() -> void:
	# l'agave del modello stava sul sentiero dal pozzo all'orto e la nonna ci passava in mezzo: un passo e mezzo più in là
	var agavi: Array = _maglie["agave"][1]
	for k in agavi.size():
		var x: Transform3D = agavi[k]
		if Vector2(x.origin.x + 4.3, x.origin.z - 3.9).length() < 0.5:
			x.origin += Vector3(0.2, Campagna.quota(-4.1, 5.4) - Campagna.quota(-4.3, 3.9), 1.5)
			agavi[k] = x
	(_maglie["ulivo0_tronco"][1] as Array).append_array(Macchia.posti(Macchia.ULIVI))
	(_maglie["ficoindia0_pale"][1] as Array).append_array(Macchia.posti(Macchia.FICHI))
	(_maglie["agave"][1] as Array).append_array(Macchia.posti(Macchia.AGAVI))
	for i in 2:
		_maglie["macchia%d" % i] = [Macchia.cespuglio(i, _leggera), Macchia.cespugli(i)]
	var ulivi: Array = []
	for i in 3:
		ulivi.append_array(_maglie["ulivo%d_tronco" % i][1])
	# d'autunno ne aggiunge ancora il suolo del reparto terra (foglie_cadute)
	var uno: Array[Transform3D] = [Transform3D.IDENTITY]
	_maglie["secche"] = [Macchia.secche(ulivi, 34 if _leggera else 80), uno]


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
		_alberi.medio = Vector2(21.0, 23.0)
		_alberi.pale = Vector2(10.0, 13.0)
	var ombre: Array[Transform3D] = []
	var ulivi: Array[Transform3D] = []
	for i in 3:
		var tipo := "ulivo%d" % i
		var dove: Array[Transform3D] = []
		dove.append_array(_maglie[tipo + "_tronco"][1])
		_alberi.ulivi_vicini([_maglie[tipo + "_tronco"][0], _maglie[tipo + "_foglie"][0]], dove)
		ulivi.append_array(dove)
	await _respiro()
	ulivi.append_array(Campagna.ulivi(_leggera))
	_alberi.ulivi_lontani("ulivo0", [_maglie["ulivo0_tronco"][0], _maglie["ulivo0_foglie"][0]], ulivi, _leggera)
	await _respiro()
	for x in ulivi:
		ombre.append(_ombra(x, 3.2))
	# l'ombra vera la fa per tutti una chioma sola, con un terzo delle carte: è sfocata, e costa una chiamata invece di tre
	if not _leggera:
		_alberi.ombra_vera(G.sfoltisci(_maglie["ulivo0_foglie"][0], 3, 1.7), ulivi)
	var fichi: Array[Transform3D] = []
	for i in 2:
		fichi.append_array(_maglie["ficoindia%d_pale" % i][1])
	_alberi.fichi(_maglie["ficoindia0_pale"][0], _maglie["ficoindia0_lontane"][0], fichi)
	for x in fichi:
		ombre.append(_ombra(x, 1.3))
	for nome: String in ["fico_tronco", "mandorlo_tronco", "melograno_tronco_0"]:
		for x: Transform3D in _maglie[nome][1]:
			ombre.append(_ombra(x, 1.7 if nome == "mandorlo_tronco" else 2.4))
	for i in 2:
		for x: Transform3D in _maglie["macchia%d" % i][1]:
			ombre.append(_ombra(x, 1.15))
	# vasi e agavi senza un'ombra ai piedi parevano sospesi: stessa maglia, nessuna chiamata in più
	for x: Transform3D in _maglie["geranio_vaso"][1]:
		ombre.append(_contatto(x, 0.36))
	for x: Transform3D in _maglie["agave"][1]:
		ombre.append(_contatto(x, 0.85))
	_alberi.ombre(ombre, Vector2(-1, 0) if _leggera else Vector2(26.0, 36.0))
	# in scena solo adesso: a metà, le liste aggiunte dopo resterebbero vuote finché la camera non si muove
	add_child(_alberi)


func _ombra(x: Transform3D, raggio: float) -> Transform3D:
	var p := x.origin
	var y := maxf(Campagna.quota(p.x, p.z), Quote.TERRA_Y - 0.05) + 0.07
	return Transform3D(Basis.from_scale(Vector3.ONE * raggio * x.basis.get_scale().x), Vector3(p.x, y, p.z))


## L'ombra di contatto (scala Y quasi nulla: lo shader la distingue da quella di un albero)
func _contatto(x: Transform3D, raggio: float) -> Transform3D:
	var r := raggio * x.basis.get_scale().x
	var p := x.origin
	p.y = maxf(p.y, Quote.altezza(p.x, p.z)) + 0.018
	return Transform3D(Basis.from_scale(Vector3(r, 0.01, r)), p)


## Le piante che non cambiano livello, unite per materiale
func _monta_fissi() -> void:
	# per primo il legno: montando a pezzi, all'arrivo i rametti non restano per aria
	# corteccia grigio-bruna chiara, la stessa per fico, mandorlo, melograno e viti
	_unita("ceppi", ["vite0_tronco", "vite1_tronco", "vite2_tronco", "fico_tronco", "mandorlo_tronco", "melograno_tronco_0",
		"fico_branche", "mandorlo_branche", "melograno_branche"],
		_materiale("ulivo_corteccia", CORTECCIA_CHIARA), false)
	# verde oliva chiaro anche dentro la chioma, e niente carte di taglio
	var albero := {"chioma": 0.03, "ramo": 0.012, "foglia": 0.008, "unite": true, "argento": 0.0, "cielo": 0.22, "tinta": Color(1.1, 1.05, 1.1), "di_taglio": 0.36}
	_unita("chiome", ["fico_foglie", "mandorlo_fiori", "mandorlo_foglie", "melograno_foglie_0", "fico_rami", "mandorlo_rami", "melograno_rami", "macchia0", "macchia1"], _materiale("foglie", albero), true, true)
	_unita("frutti", ["fico_frutti", "mandorlo_frutti", "melograno_frutti_0", "melograno_fiori", "ficoindia0_frutti", "ficoindia1_frutti", "ficoindia0_fiori", "ficoindia1_fiori"], _materiale("frutti"), false)
	_unita("orto_foglie", ["orto_{s}_foglie"], _materiale("orto_foglie"), false)
	# i gerani a parte (stanno davanti a casa, l'orto a ovest): dal pozzo le verdure alle spalle non si disegnano
	# più per colpa loro, e sono 11 mila triangoli in meno al prezzo di una chiamata
	_unita("gerani", ["geranio_pianta"], _materiale("orto_foglie"), false)
	_unita("orto_solidi", ["orto_{s}_solidi"], _materiale("frutti"), false)
	# pali e ortaggi da lontano sono pochi punti: restano le porche e le foglie
	(get_node("unite_orto_solidi") as MeshInstance3D).visibility_range_end = 22.0 if _leggera else 32.0
	# tutto ciò che è a tinta unita e c'è sempre (porche, vasi dei gerani, agavi) è una maglia sola
	_maglie["agave"][0] = Basse.agave(_leggera)
	_unita("sodo", ["orto_{s}_terra", "agave", "geranio_vaso", "secche"], _materiale("frutti"), false)
	_unita("viti", ["vite0_foglie", "vite1_foglie", "vite2_foglie", "vite0_uva", "vite1_uva", "vite2_uva"], _materiale("foglie_vite", {"unite": true}), false)


## «{s}» in un nome è la stagione di adesso
func _unita(nome: String, nomi: Array, materiale: ShaderMaterial, ombra: bool, morbide := false) -> void:
	var n := MeshInstance3D.new()
	n.name = "unite_" + nome
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED if ombra and not _leggera else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	_unite.append({"nodo": n, "nomi": nomi, "materiale": materiale, "morbide": morbide, "ombra": ombra and not _leggera, "chiave": "-"})


## L'orto si disegna solo per la stagione che serve, la prima volta che serve
func _prepara_orto(stagione: String) -> void:
	if _maglie.has("orto_%s_foglie" % stagione):
		return
	var parti := Orto.stagione(stagione, _leggera)
	var uno: Array[Transform3D] = [Transform3D.IDENTITY]
	for parte: String in parti:
		_maglie["orto_%s_%s" % [stagione, parte]] = [parti[parte], uno]


## Via le carte isolate dagli alberi da frutto (il mandorlo, rado, va anche stretto e allargato)
func _ritocca(nome: String) -> Mesh:
	match nome:
		"mandorlo_foglie":
			return G.sfoltisci(G.raduna(_maglie[nome][0], 0.55, 2), 1, 1.45, 0.82)
		"fico_foglie", "melograno_foglie_0", "mandorlo_fiori":
			return G.raduna(_maglie[nome][0], 0.5, 2)
	return _maglie[nome][0]


## In leggera: una vite ogni due, l'uva una ogni quattro
func _posti(nome: String) -> Array:
	var nudi := nome.ends_with("_rami")
	nome = nome.replace("_rami", "_foglie_0" if nome.begins_with("melograno") else "_foglie")
	var dove: Array = _maglie[nome][1]
	# melograno e mandorlo da soli sono radi (si vedono in primo piano): una seconda chioma girata li riempie (e al
	# mandorlo anche una seconda fioritura, sugli stessi rami)
	# (d'inverno no: con i rametti doppi la chioma nuda diventa un batuffolo di fili)
	if not nudi and nome in ["melograno_foglie_0", "mandorlo_foglie", "mandorlo_fiori"]:
		var doppi: Array[Transform3D] = []
		for x: Transform3D in dove:
			doppi.append(x)
			doppi.append(Transform3D(x.basis.rotated(Vector3.UP, 2.4).scaled(Vector3.ONE * 0.9), x.origin + Vector3(0, 0.15, 0)))
		return doppi
	if _leggera and nome.begins_with("vite"):
		dove = dove.slice(0, dove.size(), 4 if nome.ends_with("_uva") else 2)
	return dove


func _rifai_unite(stagione: String) -> void:
	_prepara_orto(stagione)
	for u in _unite:
		_rifai_una(u, stagione)


func _rifai_una(u: Dictionary, stagione: String) -> void:
	var scelti: Array = []
	for n: String in u.nomi:
		var vero := n.replace("{s}", stagione)
		if not STAGIONI.has(vero) or STAGIONI[vero].has(stagione):
			scelti.append(vero)
	var chiave := ",".join(PackedStringArray(scelti))
	if chiave == u.chiave:
		return
	u.chiave = chiave
	var pezzi: Array = []
	for n: String in scelti:
		var maglia := _ritocca(n)
		if maglia.get_surface_count() > 0:
			pezzi.append([maglia, _posti(n)])
	var nodo := u.nodo as MeshInstance3D
	nodo.mesh = G.unisci(pezzi, u.materiale, u.morbide)
	nodo.visible = nodo.mesh.get_surface_count() > 0
	# i rametti d'inverno non fanno ombra vera (c'è la macchia ai piedi): una chiamata in meno
	if u.ombra:
		var rami := scelti.all(func(n: String) -> bool: return n.ends_with("_rami") or n.begins_with("macchia"))
		nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if rami else GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED


func _monta_erba() -> void:
	var erba := Erba.new()
	erba.name = "Erba"
	add_child(erba)
	await erba.monta(_maglie["erba"][1], _maglie["erba_secca"][1], _leggera, _respiro)
	erba.papaveri.visible = Ambiente.stagione == &"primavera"
	_materiali.append_array(erba.materiali)
	_erbe.append_array(erba.materiali)
	_stagionali.append([erba.papaveri, ["primavera"]])


func _monta_lontano() -> void:
	var sasso := ShaderMaterial.new()
	sasso.shader = load(MATERIALI + "muretto.gdshader")
	_materiali.append(sasso)
	_lontani(Pezzi.muretto(sasso), Campagna.muretti(_leggera), "muretti")
	var filari := Campagna.filari(_leggera)
	var foglie := _materiale("foglie_vite", {"h0": 0.35, "h1": 1.0, "chioma": 0.025, "cielo": 0.22})
	_stagionali.append([_lontani(Pezzi.filare_foglie(foglie), filari, "filari"), ["primavera", "estate", "autunno"]])
	# i paletti, larghi quattro centimetri, da lontano non si vedono: solo quelli vicini
	var vicini: Array[Transform3D] = filari.filter(func(x: Transform3D) -> bool: return x.origin.length() < (50.0 if _leggera else 72.0))
	_lontani(Pezzi.filare_legno(_materiale("ulivo_corteccia", {"tinta": Color(0.8, 0.7, 0.58), "cielo": 0.18})), vicini, "paletti")


## Una chiamata per muretti, filari e paletti lontani
func _lontani(mesh: Mesh, dove: Array[Transform3D], nome: String) -> MultiMeshInstance3D:
	var n := MultiMeshInstance3D.new()
	n.multimesh = G.ripeti(mesh, dove)
	n.name = nome
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	return n


func _stagione() -> void:
	var s := str(Ambiente.stagione)
	_rifai_unite(s)
	for c in _stagionali:
		(c[0] as Node3D).visible = (c[1] as Array).has(s)
	var bagnato := 1.0 if Ambiente.tempo == &"pioggia" else 0.0
	var autunno := 0.85 if s == "autunno" else 0.0
	var primavera := 1.0 if s == "primavera" else 0.0
	var quiete := 0.25 if Preferenze.calmo() else 1.0
	for m in _materiali + _alberi.materiali():
		m.set_shader_parameter(&"bagnato", bagnato)
		m.set_shader_parameter(&"autunno", autunno)
		m.set_shader_parameter(&"primavera", primavera)
		m.set_shader_parameter(&"quiete", quiete)
	for m in _erbe:
		m.set_shader_parameter(&"secco", {"estate": 0.95, "autunno": 0.5}.get(s, 0.0))
		m.set_shader_parameter(&"fresco", {"primavera": 1.0, "inverno": 0.7}.get(s, 0.0))
