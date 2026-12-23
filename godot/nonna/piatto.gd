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
const SOPRA_LE_MANI := 0.018  ## m dal polso al fondo del piatto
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
var _t := 0.0
var _peso := 0.0


func prepara(padre: Node3D, sk: Skeleton3D, anim: Animazioni, oggetti: Oggetti) -> void:
	_anim = anim
	_oggetti = oggetti
	_sk = sk
	_mani = [sk.find_bone("mixamorig_LeftHand"), sk.find_bone("mixamorig_RightHand")]
	var base := oggetti.nodo("og_piatto") as MeshInstance3D
	piatto = MeshInstance3D.new()
	piatto.name = "PiattoServito"
	piatto.mesh = base.mesh if base else null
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
	_vuoto(true)


## il piatto vuoto apparecchiato in sala lascia il posto a quello servito
func _vuoto(si: bool) -> void:
	var v := _oggetti.nodo("og_piatto")
	if v:
		v.visible = si


func _tra_le_mani() -> Transform3D:
	var p := Vector3.ZERO
	for m: int in _mani:
		p += (_sk.global_transform * _sk.get_bone_global_pose(m).origin) / 2.0
	var avanti := _sk.global_transform.basis.z.normalized()
	return Transform3D(Basis.IDENTITY, p + Vector3(0, SOPRA_LE_MANI, 0) + avanti * 0.07)


## Lo strato delle braccia: va chiamato dopo il saluto (che riscrive gli strati) e prima di avanzare il miscelatore
func strato(dt: float) -> void:
	if fase != &"porta" and fase != &"offre" and fase != &"via":
		return
	_t = fposmod(_t + dt, maxf(0.1, _anim.durata(&"Porta")))
	_peso = move_toward(_peso, 0.0 if fase == &"via" else 1.0, dt / (VIA_S if fase == &"via" else 0.4))
	if fase == &"via" and _peso <= 0.0:
		togli(true)
		return
	_anim.strati.append({"nome": &"Porta", "t": _t, "peso": _peso})


## Dopo che le ossa sono a posto: il piatto segue le mani, o scende sul suo posto in tavola
func segui(dt: float) -> void:
	if fase == &"":
		return
	var voce := _anim.voce()
	var posato: bool = fase == &"servito" or fase == &"resta" or (fase == &"serve" and voce.get("nome", &"") == &"Serve" and voce.t >= POSA_S)
	if not posato:
		piatto.global_transform = _tra_le_mani()
		var grande := clampf((_peso - 0.15) / 0.75, 0.0, 1.0)
		piatto.global_basis = Basis.IDENTITY.scaled(Vector3.ONE * maxf(0.001, grande * grande * (3.0 - 2.0 * grande)))
		return
	_vuoto(false)  # il piatto apparecchiato lascia il posto solo quando il suo arriva lì
	var tavola := _oggetti.nodo("og_piatto")
	if tavola:
		var meta := tavola.global_position + SERVITO_SPOSTA
		var q := minf(1.0, dt * 14.0) if dt > 0.0 else 1.0
		piatto.global_position = piatto.global_position.lerp(meta, q)
		piatto.global_basis = Basis.IDENTITY.scaled(Vector3.ONE * lerpf(piatto.global_basis.get_scale().x, SERVITO_GRANDE, q))
	if fase == &"resta" and _sk.global_position.distance_to(piatto.global_position) > LONTANA_M:
		togli(true)
