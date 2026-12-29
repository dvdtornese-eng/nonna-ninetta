class_name Casa
extends Node3D
## La casa: cucina, sala e cantina. La scena ha y = 0 al pavimento (la radice «Dentro» è già a Quote.INTERNI_Y).
## Gli altri reparti la leggono da `Casa.attiva` (può mancare: controllare). Tutte le posizioni rese sono GLOBALI.
##   ancora(&"tavola")      dove sta la nonna in quel luogo, rivolta dalla parte giusta (+z del transform = davanti)
##   camera_di(&"tavola")   il punto di vista consigliato per quel luogo
##   punto(&"TOCCO_forno_bocca")   un segno del modello (TOCCO_*, ST_*, CAM_*, L_*)
##   stanza_di(p), stanza_aabb(&"cucina")   le stanze e lo spazio libero per la camera
##   fuoco(&"focolare", 0..1), fuoco(&"forno", 0..1)
##   punto(&"SPIANATOIA"|&"TAGLIERE"|&"PENTOLA"), posto(nome) -> Transform3D, camera_mani(nome) -> Transform3D
##   nascondi(&"SPIANATOIA"|&"TAGLIERE"|&"panini"|&"ciotola"|&"tagliere"|&"pentola", si)

signal montata  ## la casa è tutta montata (luci, dettagli, materiali)

static var attiva: Casa

const AMBIENTE := preload("res://casa/ambiente_casa.tres")
## di quanto la nonna si avvicina al mobile e si sposta di lato rispetto al segno ST_* (come il gioco di prima)
const VICINO := {&"focolare": 0.44, &"tavola": 0.16, &"sala": 0.84, &"forno": 0.15, &"tagliere": 0.16, &"cantina": 0.15}
const LATO := {&"tagliere": -0.52}
const STAGIONI: Array[StringName] = [&"inverno", &"primavera", &"estate", &"autunno"]  ## l'ordine che legge vista.gdshader
const SEGNO := {&"porta_dentro": "porta", &"tagliere": "tavola"}
## dove il punto di vista di Blender non serve: quello della dispensa stava dietro il battente della porta; da qui si
## guarda a ovest, con la credenza dietro la nonna e il forno fuori campo
const CAMERE := {&"dispensa": Vector3(-1.25, 1.75, 2.45)}
const LUOGHI: Array[StringName] = [&"tavola", &"focolare", &"forno", &"dispensa", &"sala", &"cantina", &"porta_dentro", &"tagliere"]

var ambiente: Environment
var taglio := true  ## le prove lo spengono per confrontare le foto
## in gioco la casa si monta un passo per fotogramma (tutta in uno fermava il gioco) mentre la nonna è fuori: chi entra
## prima la trova finita in quell'istante. Le prove senza schermo, che la interrogano appena aggiunta, la vogliono intera
var a_rate := DisplayServer.get_name() != "headless"
var pronta := false
var _passi: Array[Callable] = []  ## ciò che resta da montare
var _contatto: ImageTexture
var _fuochi_voluti: Dictionary = {}  ## chiesti prima che il fuoco ci fosse
var _modello: ModelloCasa
var _luci: LuciCasa
var _fuoco: FuocoCasa
var _aria: AriaCasa
var _lampade: LampadeCasa
var _lucine: LucineCasa
var _dettagli: DettagliCasa
var _punti: Dictionary = {}  ## nome -> Transform3D locale
var _visibili: Array[StringName] = [StanzeCasa.CUCINA]
var _taglio_k := 0.0
var _pareti := Vector4.ZERO  ## quanto è aperto ogni muro (est, ovest, sud, nord)
var _volte := 0.0
var _dentro := false
var _leggera := false
var _scaldata := false
var _tolti: Dictionary = {}  ## gruppo di oggetti -> true quando è tolto


func _enter_tree() -> void:
	attiva = self


func _exit_tree() -> void:
	if attiva == self:
		attiva = null
	_metti_ambiente(false)


func _ready() -> void:
	_leggera = Preferenze.leggera()
	ambiente = AMBIENTE.duplicate()
	ambiente.glow_enabled = not _leggera
	# subito il modello coi suoi segni: gli altri reparti chiedono posti e camere appena la casa è in scena
	_modello = ModelloCasa.new(_leggera, false)
	_modello.radice.visible = false  # non si disegna a metà: compilerebbe shader che poi non servono
	add_child(_modello.radice)
	_leggi_punti()
	Eventi.dentro_fuori.connect(_dentro_fuori)
	_dentro_fuori(Gioco.nonna != null and Gioco.nonna.dentro)
	_monta()


## Il resto della casa, a passi
func _monta() -> void:
	_passi = _modello.passi()
	_passi.append_array([_sistema_arredi, _disegna_contatto])
	_passi.append_array(_modello.passi_unisci())
	_passi.append(_nuovi_dettagli)
	while not _passi.is_empty():
		if a_rate and not _dentro:
			await get_tree().process_frame
			if _passi.is_empty():  # finita intanto, perché qualcuno è entrato
				return
		_passo()


func _passo() -> void:
	_passi.pop_front().call()
	if _passi.is_empty():
		pronta = true
		montata.emit()


func _disegna_contatto() -> void:
	_contatto = ContattoCasa.disegna(_modello.radice)


## I passi dei dettagli si conoscono solo quando ci sono: si mettono in coda qui, seguiti dagli ultimi
func _nuovi_dettagli() -> void:
	_dettagli = DettagliCasa.new()
	_passi.append_array(_dettagli.passi(_modello.radice))
	_passi.append_array([_accendi_luci, _accendi_lampade, _accendi])


## Gli ultimi passi: dettagli in scena, luci, fuoco e aria; poi le lampade; poi i valori dei materiali
func _accendi_luci() -> void:
	_modello.arredi.append_array(_dettagli.pezzi)
	_modello.materiali.append_array([_dettagli.opaco, _dettagli.lucido])
	add_child(_dettagli)
	_luci = LuciCasa.new(ambiente)
	add_child(_luci)
	var bocca := _punto_locale("TOCCO_forno_bocca", Vector3(-2.29, 0.95, -1.2))
	var fuori := _punto_locale("ST_forno", Vector3(-2.0, 0.0, -0.7)) - bocca
	fuori.y = 0.0
	_fuoco = FuocoCasa.new(_brace(), bocca, fuori.normalized(), _leggera)
	_fuoco.intensita.merge(_fuochi_voluti, true)
	add_child(_fuoco)
	_aria = AriaCasa.new(_leggera)
	add_child(_aria)


func _accendi_lampade() -> void:
	var rame := _materiale(&"rame")
	_lampade = LampadeCasa.new({StanzeCasa.CUCINA: [Vector3(0.0, 2.5, 0.35), 3.95], StanzeCasa.SALA: [Vector3(6.7, 2.3, -0.3), 3.75],
		StanzeCasa.CANTINA: [Vector3(-6.3, 2.3, 0.0), 3.6]}, rame, _leggera)
	add_child(_lampade)
	_lucine = LucineCasa.new()
	add_child(_lucine)
	if Gioco.fuori != null:
		Gioco.fuori.add_child.call_deferred(PortaAccesa.new())


func _accendi() -> void:
	_soglia()
	var brace := _brace()
	for m in _modello.materiali:
		m.set_shader_parameter("fuoco_pos", global_position + brace)
		m.set_shader_parameter("pavimento_y", global_position.y)
		m.set_shader_parameter("casa_origine", global_position)
		m.set_shader_parameter("contatto_tex", _contatto)
	add_child(ManiCasa.spianatoia(_modello.materiale_legno(Color(0.62, 0.45, 0.24))))
	for d in _modello.arredi:
		if _tolti.get(d.gruppo, false):  # tolti mentre si montava
			(d.nodo as Node3D).visible = false
	_modello.radice.visible = true
	_ombre.call_deferred()
	ChiusinoCasa.vesti.call_deferred(_dettagli.lucido)
	scalda.call_deferred()


func _brace() -> Vector3:
	return _punto_locale("brace_cima", Vector3(0.09, 0.5, -2.25))


## La soglia di pietra, nello spessore del muro della porta (fuori dalla stanza, perciò non sta fra i dettagli):
## tre lastre chiare con le fughe
func _soglia() -> void:
	var o := preload("res://casa/forme.gd").new()
	var piana := func(x0: float, x1: float, z0: float, z1: float, y: float, c: Color) -> void:
		o.quadro(Vector3(x0, y, z1), Vector3(x1, y, z1), Vector3(x1, y, z0), Vector3(x0, y, z0), o.LISCIO, c)
	piana.call(-0.75, 0.75, 2.79, 3.31, -0.006, Color(0.6, 0.52, 0.4))  # il fondo, che si vede solo nelle fughe
	for lastra: Array in [[-0.75, -0.285], [-0.277, 0.277], [0.285, 0.75]]:
		for i in 4:
			for k in 4:
				var x: float = lerpf(lastra[0], lastra[1], i / 4.0)
				var z := 2.79 + 0.13 * k
				var c := Color(1.0, 0.95, 0.82).darkened(0.035 * RifattiCasa.caso(x * 9.0, z * 9.0) + 0.07 * RifattiCasa.caso(lastra[0], 3.0))
				piana.call(x, x + (lastra[1] - lastra[0]) * 0.25, z, z + 0.13, 0.0, c)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.95
	var n := MeshInstance3D.new()
	n.name = "Soglia"
	n.mesh = o.maglia()
	n.material_override = m
	add_child(n)


func _materiale(nome: StringName) -> ShaderMaterial:
	for m in _modello.materiali:
		if m.resource_name == nome:
			return m
	return null


## Disegna la casa una volta di nascosto (shader compilati prima del primo ingresso)
func scalda() -> void:
	if _scaldata:  # la chiama anche nucleo/pacchi.gd a caricamento finito: due insieme raddoppierebbero il peso
		return
	_scaldata = true
	if not pronta:
		await montata
	await ScaldaCasa.fai(self)


## Ombra di contatto sotto la nonna (il gatto del focolare ha già la sua)
func _ombre() -> void:
	if Gioco.nonna != null:
		add_child(OmbraContatto.new(Gioco.nonna, 0.48, global_position.y))


## Quali muri devono aprirsi: quelli oltre i quali si trova la camera (coordinate globali)
static func pareti_volute(cam: Vector3, minimo: Vector3, massimo: Vector3) -> Vector4:
	return Vector4(float(cam.x > massimo.x), float(cam.x < minimo.x), float(cam.z > massimo.z), float(cam.z < minimo.z))


func _dentro_fuori(dentro: bool) -> void:
	_dentro = dentro
	_taglio_k = 0.0
	_metti_ambiente(dentro)
	while dentro and not _passi.is_empty():
		_passo()


func _metti_ambiente(si: bool) -> void:
	if Gioco.camera == null or not is_instance_valid(Gioco.camera):
		return
	if si:
		Gioco.camera.environment = ambiente
	elif Gioco.camera.environment == ambiente:
		Gioco.camera.environment = null


## I segni vuoti del modello (posti, camere, luci, tocchi) come trasformazioni locali della casa
func _leggi_punti() -> void:
	for n: Node3D in _modello.radice.find_children("*", "Node3D", true, false):
		var s := str(n.name)
		if s.begins_with("ST_") or s.begins_with("CAM_") or s.begins_with("L_") or s.begins_with("TOCCO_"):
			_punti[s] = _locale(n)
	var br := _modello.radice.find_child("brace", true, false) as MeshInstance3D
	if br:
		var b := _locale(br) * br.mesh.get_aabb()
		_punti["brace_cima"] = Transform3D(Basis.IDENTITY, Vector3(b.get_center().x, b.end.y - 0.015, b.get_center().z))


## La trasformazione di un nodo del modello rispetto alla casa (vale anche prima di entrare in scena)
func _locale(n: Node3D) -> Transform3D:
	var t := n.transform
	var su := n.get_parent()
	while su != null and su != self and su is Node3D:
		t = (su as Node3D).transform * t
		su = su.get_parent()
	return t


func _punto_locale(nome: String, riserva: Vector3) -> Vector3:
	return (_punti[nome] as Transform3D).origin if _punti.has(nome) else riserva


## Come nel gioco di prima: il coperchio della pentola sta posato sul camino, la brocca e il tagliere fanno posto
func _sistema_arredi() -> void:
	var coperchio := _modello.radice.find_child("pot_enamel_01_lid", true, false) as Node3D
	if coperchio:
		var maglie := coperchio.find_children("*", "MeshInstance3D", true, false)
		if not maglie.is_empty():
			var m := maglie[0] as MeshInstance3D
			var b := _locale(m) * m.mesh.get_aabb()
			_sposta(coperchio, Vector3(0.32, 0.452 - b.position.y, 0.21))
	_sposta(_modello.radice.find_child("tagliere", false, false) as Node3D, Vector3(-0.05, 0.0, 0.16))


func _sposta(n: Node3D, di: Vector3) -> void:
	if n == null:
		return
	var padre := n.get_parent() as Node3D
	var base := _locale(padre).basis if padre and padre != _modello.radice else Basis.IDENTITY
	n.position += base.inverse() * di


# --- ciò che serve agli altri reparti ------------------------------------------------------------

func ancora(nome: StringName) -> Transform3D:
	var segno := "ST_" + String(SEGNO.get(nome, nome))
	if not _punti.has(segno):
		return global_transform
	var t: Transform3D = _punti[segno]
	var avanti := t.basis * Vector3(0, 0, -1)
	var f := atan2(avanti.x, avanti.z)
	var v: float = VICINO.get(nome, 0.0)
	var l: float = LATO.get(nome, 0.0)
	var p := t.origin + Vector3(sin(f) * v + cos(f) * l, 0.0, cos(f) * v - sin(f) * l)
	p.y = 0.0
	return global_transform * Transform3D(Basis(Vector3.UP, f), p)


func camera_di(nome: StringName) -> Vector3:
	if CAMERE.has(nome):
		return global_transform * (CAMERE[nome] as Vector3)
	var segno := "CAM_" + String(SEGNO.get(nome, nome))
	if _punti.has(segno):
		return global_transform * (_punti[segno] as Transform3D).origin
	return ancora(nome).origin + Vector3(1.5, 1.7, 1.5)


func punto(nome: StringName) -> Vector3:
	if ManiCasa.POSTI.has(nome):
		return posto(nome).origin
	return global_transform * _punto_locale(String(nome), Vector3.ZERO)


## Il piano di un gesto (globale), con +z = davanti della nonna
func posto(nome: StringName) -> Transform3D:
	var p: Dictionary = ManiCasa.POSTI.get(nome, ManiCasa.POSTI[&"SPIANATOIA"])
	return Transform3D(ancora(p.luogo).basis, global_transform * (p.dove as Vector3))


## La camera ravvicinata consigliata per le mani: guarda il piano dall'altro lato, così la nonna resta dietro il lavoro
func camera_mani(nome: StringName) -> Transform3D:
	var p: Dictionary = ManiCasa.POSTI.get(nome, ManiCasa.POSTI[&"SPIANATOIA"])
	var qui := posto(nome).origin
	return Transform3D(Basis.IDENTITY, qui + (p.occhio as Vector3)).looking_at(qui, Vector3.UP)


## Toglie o rimette ciò che ingombra un posto (o un solo gruppo di oggetti)
func nascondi(gruppo: StringName, si: bool) -> void:
	for g: StringName in ManiCasa.INGOMBRI.get(gruppo, [gruppo]):
		_tolti[g] = si
	for d in _modello.arredi:
		if d.gruppo != &"":
			(d.nodo as Node3D).visible = not _tolti.get(d.gruppo, false) and _visibili.has(d.stanza)


func stanza_di(p: Vector3) -> StringName:
	return StanzeCasa.di(to_local(p))


## Lo spazio interno libero di una stanza (globale), già tolti 25 cm dai muri e il colmo della volta
func stanza_aabb(nome: StringName) -> AABB:
	var v := StanzeCasa.volume(nome)
	v.position += Vector3(0.25, 0.25, 0.25)
	v.size = Vector3(v.size.x - 0.5, minf(v.size.y - 0.25, 2.75), v.size.z - 0.5)
	return global_transform * v


## I passaggi fra le stanze: [{da, a, centro (globale, a terra), mezza_larghezza, alto}]
func varchi() -> Array[Dictionary]:
	var r: Array[Dictionary] = []
	for v: Dictionary in StanzeCasa.VARCHI:
		r.append({"da": v.da, "a": v.a, "centro": global_transform * Vector3(v.x, 0.0, v.z), "mezza_larghezza": v.mezzo, "alto": v.alto})
	return r


func fuoco(nome: StringName, intensita: float) -> void:
	if _fuoco == null:
		_fuochi_voluti[nome] = clampf(intensita, 0.0, 1.0)
	elif _fuoco.intensita.has(nome):
		_fuoco.intensita[nome] = clampf(intensita, 0.0, 1.0)


func stanze_visibili() -> Array[StringName]:
	return _visibili


# --- ogni fotogramma -----------------------------------------------------------------------------

func _process(delta: float) -> void:
	if not pronta or not is_visible_in_tree():
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	if _dentro and cam == Gioco.camera and cam.environment != ambiente:
		cam.environment = ambiente
	var t := Ambiente.secondi
	var calmo := Preferenze.calmo()
	_fuoco.aggiorna(t, calmo)
	var bersaglio := _bersaglio(cam)
	_aggiorna_stanze(cam, bersaglio)
	var k_fuoco: float = _fuoco.intensita[&"focolare"]
	_luci.aggiorna(_fuoco.tremolio, k_fuoco, _visibili)
	var n := Gioco.nonna
	_luci.viso_su(n if _dentro and n != null and is_instance_valid(n) else null)
	_aria.aggiorna(_luci.giorno_col, _luci.giorno_forza, _visibili)
	_lampade.aggiorna(t, _fuoco.tremolio)
	if _dettagli.visible:
		_dettagli.aggiorna(t, calmo)
	_aggiorna_materiali(cam, bersaglio, delta, k_fuoco)


## Il punto che deve restare in vista: il petto della nonna, se è in casa
func _bersaglio(cam: Camera3D) -> Vector3:
	var n := Gioco.nonna
	if n != null and is_instance_valid(n) and n.is_inside_tree() and n.global_position.y < global_position.y + 50.0:
		return n.global_position + Vector3(0, 1.2, 0)
	return cam.global_position - cam.global_basis.z * 2.5


func _aggiorna_stanze(cam: Camera3D, bersaglio: Vector3) -> void:
	var qui := stanza_di(cam.global_position)
	var viste: Array[StringName] = [qui]
	var sua := stanza_di(bersaglio)
	if not viste.has(sua):
		viste.append(sua)
	# le stanze che si vedono attraverso un arco, a catena
	for giro in 2:
		for v: Dictionary in StanzeCasa.VARCHI:
			for coppia: Array in [[v.da, v.a], [v.a, v.da]]:
				if viste.has(coppia[0]) and not viste.has(coppia[1]) and _arco_in_vista(cam, v):
					viste.append(coppia[1])
	_visibili = viste
	for d in _modello.arredi:
		(d.nodo as Node3D).visible = viste.has(d.stanza) and not _tolti.get(d.gruppo, false) 			and (not _leggera or d.grande or d.stanza == qui or d.stanza == sua)
	for stanza: StringName in _lampade.per_stanza:
		(_lampade.per_stanza[stanza] as Node3D).visible = viste.has(stanza)
	_fuoco.visible = viste.has(StanzeCasa.CUCINA)
	_dettagli.visible = viste.has(StanzeCasa.SALA)  # solo orologio e lampada: le maglie ferme stanno fra gli arredi
	_lucine.visible = viste.has(StanzeCasa.SALA) and LucineCasa.di_festa(Ambiente.festa)


## L'arco è (anche in parte) dentro ciò che la camera inquadra: se no la stanza di là non si disegna
func _arco_in_vista(cam: Camera3D, v: Dictionary) -> bool:
	var vano := global_transform * AABB(Vector3(v.x - 0.2, 0.0, v.z - v.mezzo), Vector3(0.4, v.alto, v.mezzo * 2.0))
	return scatola_in_vista(cam.get_frustum(), vano)


## Vero se la scatola non sta tutta oltre uno dei piani (le normali dei piani guardano fuori)
static func scatola_in_vista(piani: Array[Plane], scatola: AABB) -> bool:
	for piano in piani:
		var fuori := true
		for i in 8:
			if not piano.is_point_over(scatola.get_endpoint(i)):
				fuori = false
				break
		if fuori:
			return false
	return true


func _aggiorna_materiali(cam: Camera3D, bersaglio: Vector3, delta: float, k_fuoco: float) -> void:
	var voluto := 0.0
	if taglio and Gioco.nonna != null and bersaglio.y < global_position.y + 50.0 and _dentro:
		voluto = 1.0
	_taglio_k = move_toward(_taglio_k, voluto, delta * 4.0)
	var box := StanzeCasa.volume(stanza_di(bersaglio))
	var a := global_position + box.position
	var b := global_position + box.end
	var volute := pareti_volute(cam.global_position, a, b)
	for i in 4:
		_pareti[i] = move_toward(_pareti[i], volute[i], delta * 15.0)  # quasi di scatto: a mezza via il muro è a puntini
	_volte = move_toward(_volte, float(cam.global_position.y > b.y), delta * 15.0)
	for m in _modello.materiali:
		m.set_shader_parameter("pareti_k", _pareti)
		m.set_shader_parameter("volte_k", _volte)
		m.set_shader_parameter("taglio_k", _taglio_k)
		m.set_shader_parameter("taglio_punto", bersaglio)
		m.set_shader_parameter("stanza_min", a)
		m.set_shader_parameter("stanza_max", b)
		m.set_shader_parameter("aria_col", _luci.aria)
		m.set_shader_parameter("fuoco_k", k_fuoco * _fuoco.tremolio)
		m.set_shader_parameter("tempo", fmod(Ambiente.secondi, 600.0))
	_modello.pannelli.set_shader_parameter("sole_dir", Ambiente.sole_dir if Ambiente.alto > 0.0 else Ambiente.luna_dir)
	_modello.pannelli.set_shader_parameter("coperto", 0.0 if Ambiente.tempo == &"sereno" else (1.0 if Ambiente.tempo == &"pioggia" else 0.6))
	_modello.pannelli.set_shader_parameter("piove", 1.0 if Ambiente.tempo == &"pioggia" else 0.0)
	_modello.pannelli.set_shader_parameter("stagione", STAGIONI.find(Ambiente.stagione))
	_modello.pannelli.set_shader_parameter("quota_terra", global_position.y)
