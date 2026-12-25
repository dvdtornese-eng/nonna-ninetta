extends RefCounted
## La fine della ricetta: porta il piatto (le braccia di «Porta» sopra la camminata, il piatto fra le mani), lo posa in
## tavola con «Serve» e lo offre; al belvedere, dove un tavolo non c'è, resta voltata verso chi gioca col piatto in mano.
## Il piatto non compare né sparisce di colpo: cresce mentre le braccia salgono, resta in tavola finché lei è lì.
## Dentro c'è la ricetta finita (IPAD-05: erano sempre orecchiette al sugo, anche per il pasticciotto).
## Dipende da: oggetti (la maglia del piatto), animazioni (lo strato «Porta»), DisegnoPiatto (il genere della ricetta).

const Animazioni := preload("res://nonna/animazioni.gd")
const Oggetti := preload("res://nonna/oggetti.gd")
const Pietanza := preload("res://nonna/pietanza.gd")

const POSA_S := 2.45  ## istante di «Serve» in cui le mani lasciano il piatto sul tavolo
const SOPRA_LE_MANI := 0.018  ## m dal polso al fondo del piatto, se nessun dito sta sotto
## il fondo della maglia «piatto»: (raggio, quota) — il piede a terra, il bordo in alto (m)
const FONDO := [Vector2(0.08, 0.0), Vector2(0.09, 0.004), Vector2(0.11, 0.015), Vector2(0.126, 0.024)]
## le giunture che lo reggono e quanta carne hanno sopra l'osso (m): prima stava a una quota fissa dal polso e
## galleggiava 3 cm sopra le dita
const DITA := {"Index1": 0.012, "Index2": 0.01, "Index3": 0.009, "Middle1": 0.012, "Middle2": 0.01, "Middle3": 0.009,
	"Ring1": 0.011, "Ring2": 0.009, "Ring3": 0.008, "Pinky1": 0.01, "Pinky2": 0.008, "Pinky3": 0.007, "Thumb2": 0.011, "Thumb3": 0.009}
const PIEGA_MAX := 0.09  ## rad: quanto si inclina per posare su tutte e due le mani, che camminando non sono pari
## m dal petto (Spine1) al centro del piatto, avanti: più indietro il bordo entra nel grembiule
const DAVANTI_M := 0.255
## istante di «Serve» in cui le braccia della clip sono partite: fino a lì restano quelle di «Porta», se no nel
## passaggio dalla camminata le mani scendevano sui fianchi e il piatto attraversava la pancia
const SERVE_PRONTE_S := 0.7
## in tavola sta 6 cm più verso di lei e un filo più grande: dalla camera la brocca di fiori della sala lo copriva (23/12)
const SERVITO_SPOSTA := Vector3(0.0, 0.0, 0.06)
const SERVITO_GRANDE := 1.18
const LONTANA_M := 4.5  ## m: oltre, il piatto lasciato in tavola è fuori vista e si sparecchia
const VIA_S := 0.3  ## s per farlo rientrare se lei va altrove col piatto in mano

## &"" niente · &"porta" · &"serve" (la clip) · &"servito" (il piatto è in tavola) · &"offre" (lo tiene, ferma)
## · &"resta" (servito, e lei sta andando via) · &"via" (lo aveva in mano e va altrove)
var fase: StringName = &""
var piatto: MeshInstance3D
var _cibo: MeshInstance3D

var _anim: Animazioni
var _oggetti: Oggetti
var _sk: Skeleton3D
var _mani := PackedInt32Array()
var _dita: Array = [[], []]  ## per mano: [osso, carne]
var _petto := -1
var _t := 0.0
var _peso := 0.0  ## quanto è «comparso» (0..1)
var _braccia := 0.0  ## peso dello strato «Porta»
var _vuoto_scala := Vector3.ONE  ## la misura del piatto apparecchiato, per rimetterlo


func prepara(padre: Node3D, sk: Skeleton3D, anim: Animazioni, oggetti: Oggetti) -> void:
	_anim = anim
	_oggetti = oggetti
	_sk = sk
	_mani = [sk.find_bone("mixamorig_LeftHand"), sk.find_bone("mixamorig_RightHand")]
	_petto = sk.find_bone("mixamorig_Spine1")
	_dita = [[], []]
	for i in 2:
		for d: String in DITA:
			var osso := sk.find_bone("mixamorig_%sHand%s" % [["Left", "Right"][i], d])
			if osso >= 0:
				_dita[i].append([osso, DITA[d]])
	var base := oggetti.nodo("og_piatto") as MeshInstance3D
	piatto = MeshInstance3D.new()
	piatto.name = "PiattoServito"
	piatto.mesh = base.mesh if base else null
	_vuoto_scala = base.scale if base else Vector3.ONE
	piatto.top_level = true
	piatto.visible = false
	_cibo = MeshInstance3D.new()
	_cibo.name = "Cibo"
	piatto.add_child(_cibo)
	cucinato({})
	padre.add_child(piatto)


## Che cosa c'è nel piatto: quello della ricetta appena finita ({} = le orecchiette di casa)
func cucinato(ricetta: Dictionary) -> void:
	_cibo.mesh = Pietanza.new().maglia(ricetta)


func comincia() -> void:
	fase = &"porta"
	_t = 0.0
	_peso = 0.0
	_braccia = 0.0
	piatto.visible = true
	piatto.global_basis = Basis.IDENTITY.scaled(Vector3.ONE * 0.001)


## Lei va altrove. «subito» = dietro un salto, dove nessuno vede: sparisce e basta.
func togli(subito: bool) -> void:
	if fase == &"":
		return
	if not subito:
		if fase == &"servito" or fase == &"resta":
			fase = &"resta"
		else:
			fase = &"via"
		return
	fase = &""
	piatto.visible = false
	_vuoto(0.0)


## il piatto vuoto apparecchiato in sala lascia il posto a quello servito: si rimpicciolisce mentre il suo cresce,
## così in tavola non se ne vedono mai due (quanto = 0 c'è tutto, 1 non c'è)
func _vuoto(quanto: float) -> void:
	var v := _oggetti.nodo("og_piatto")
	if v:
		v.visible = quanto < 0.99
		v.scale = _vuoto_scala * maxf(0.001, 1.0 - quanto)


func _mondo(osso: int) -> Vector3:
	return _sk.global_transform * _sk.get_bone_global_pose(osso).origin


## quanto sta alto il fondo del piatto, a «r» dal centro, rispetto al suo piede
static func fondo(r: float) -> float:
	for i in range(1, FONDO.size()):
		if r <= FONDO[i].x:
			return lerpf(FONDO[i - 1].y, FONDO[i].y, clampf((r - FONDO[i - 1].x) / (FONDO[i].x - FONDO[i - 1].x), 0.0, 1.0))
	return FONDO[-1].y


## la quota a cui la mano «i» tiene il piede del piatto centrato in «centro»: il dito che arriva più in alto
func _regge(i: int, centro: Vector3) -> float:
	var alta := -INF
	for d: Array in _dita[i]:
		var q := _mondo(d[0])
		var r := Vector2(q.x - centro.x, q.z - centro.z).length()
		if r <= FONDO[-1].x + 0.004:
			alta = maxf(alta, q.y + float(d[1]) - fondo(r))
	return alta if alta > -INF else _mondo(_mani[i]).y + SOPRA_LE_MANI


## poggiato sulle dita: la quota dalle due mani, e un filo di piega se una sta più alta
func _tra_le_mani() -> Transform3D:
	var p := (_mondo(_mani[0]) + _mondo(_mani[1])) / 2.0
	var avanti := _sk.global_transform.basis.z.normalized()
	p += avanti * 0.07
	p += avanti * maxf(0.0, DAVANTI_M - (p - _mondo(_petto)).dot(avanti))
	var sinistra := _regge(0, p)
	var destra := _regge(1, p)
	p.y = (sinistra + destra) / 2.0
	return Transform3D(Basis(avanti, clampf(atan2(sinistra - destra, 0.22), -PIEGA_MAX, PIEGA_MAX)), p)


## Lo strato delle braccia: va chiamato dopo il saluto (che riscrive gli strati) e prima di avanzare il miscelatore
func strato(dt: float) -> void:
	if fase != &"porta" and fase != &"offre" and fase != &"via" and fase != &"serve":
		return
	_t = fposmod(_t + dt, maxf(0.1, _anim.durata(&"Porta")))
	# anche servendo: se era già in sala il piatto non era mai «comparso» e posava il nulla (23/12)
	_peso = move_toward(_peso, 0.0 if fase == &"via" else 1.0, dt / (VIA_S if fase == &"via" else 0.4))
	if fase == &"via" and _peso <= 0.0:
		togli(true)
		return
	var voce := _anim.voce()
	if fase == &"serve" and voce.get("nome", &"") == &"Serve" and voce.t >= SERVE_PRONTE_S:
		_braccia = move_toward(_braccia, 0.0, dt / 0.3)  # da qui in poi muove la clip
	else:
		_braccia = _peso
	if _braccia > 0.0:
		_anim.strati.append({"nome": &"Porta", "t": _t, "peso": _braccia, "alto": true})


## Dopo che le ossa sono a posto: il piatto segue le mani, o scende sul suo posto in tavola
func segui(dt: float) -> void:
	if fase == &"":
		return
	var voce := _anim.voce()
	var posato: bool = fase == &"servito" or fase == &"resta" or (fase == &"serve" and voce.get("nome", &"") == &"Serve" and voce.t >= POSA_S)
	if not posato:
		var mani := _tra_le_mani()
		var grande := smoothstep(0.15, 0.9, _peso)
		piatto.global_position = mani.origin
		piatto.global_basis = mani.basis * Basis.IDENTITY.scaled(Vector3.ONE * maxf(0.001, grande))
		_vuoto(grande)
		return
	_vuoto(1.0)
	var tavola := _oggetti.nodo("og_piatto")
	if tavola:
		var meta := tavola.global_position + SERVITO_SPOSTA
		var q := minf(1.0, dt * 14.0) if dt > 0.0 else 1.0
		piatto.global_position = piatto.global_position.lerp(meta, q)
		var diritto := piatto.global_basis.get_rotation_quaternion().slerp(Quaternion.IDENTITY, q)
		piatto.global_basis = Basis(diritto) * Basis.IDENTITY.scaled(Vector3.ONE * lerpf(piatto.global_basis.get_scale().x, SERVITO_GRANDE, q))
	if fase == &"resta" and _sk.global_position.distance_to(piatto.global_position) > LONTANA_M:
		togli(true)
