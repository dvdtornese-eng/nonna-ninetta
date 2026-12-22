class_name Gatto
extends Bestia
## Il gatto: dorme acciambellato (sul muretto della vigna, o in casa davanti al focolare), ogni tanto apre gli occhi,
## si stira, si siede a lavarsi, guarda la nonna.

var corpo: Quadrupede
const PASSO_M_S := 0.24
## i punti fra cui passeggia (coordinate del padre): la cima del muretto, o il pavimento fino al focolare
var posti: PackedVector3Array = []
var _meta := 0
var _da_quando := 0.0  ## s nello stato: si parte solo dopo essersi alzato
var fondo := Color(0.86, 0.55, 0.24)
var righe := Color(0.55, 0.27, 0.08)


func prepara(mantello: Color, strisce: Color, chiaro: Color) -> void:
	specie = &"gatto"
	recinto = null
	corpo = Quadrupede.new()
	add_child(corpo)
	var m := Modelli.scena("gatto")
	corpo.prepara(m, Ricette.gatto())
	if not nel_mondo:
		corpo.quota = func(_x: float, _z: float) -> float: return global_position.y
	else:
		corpo.quota = func(_x: float, _z: float) -> float: return position.y
	corpo.passo_lungo = 0.3
	corpo.alza_piede = 0.035
	corpo.morbido = 2.5
	var maglia: MeshInstance3D = m.find_children("*", "MeshInstance3D", true, false)[0]
	for s in maglia.mesh.get_surface_count():
		var mat := maglia.mesh.surface_get_material(s) as ShaderMaterial
		if mat and mat.shader.resource_path.ends_with("gatto.gdshader"):
			var mio := mat.duplicate() as ShaderMaterial
			mio.set_shader_parameter(&"fondo", mantello)
			mio.set_shader_parameter(&"riga", strisce)
			mio.set_shader_parameter(&"chiaro", chiaro)
			maglia.set_surface_override_material(s, mio)
	for k in corpo.voglio:
		corpo.voglio[k] = 0.0 if k != "occhi" else 1.0
	cambia(&"dorme", randf_range(10.0, 30.0))
	for i in 60:
		corpo.aggiorna(0.1)


func altezza_corpo() -> float:
	return 0.2


func scegli() -> void:
	var va := posti.size() > 1 and not calmo
	if stato == &"cammina":
		# arrivato: si lava o si accuccia dove sta
		cambia(&"lava" if randf() < 0.6 else &"sveglio", randf_range(3.0, 7.0))
		return
	if (stato == &"stira" and va and randf() < 0.7) or (stato == &"lava" and va and randf() < 0.45):
		cambia(&"cammina", 30.0)
		return
	if stato == &"dorme":
		if Ambiente.notte_k > 0.7 and nel_mondo and randf() < 0.7:
			cambia(&"dorme", randf_range(20.0, 40.0))
		else:
			cambia(&"sveglio", randf_range(3.0, 6.0))
	elif stato == &"sveglio":
		cambia(&"stira" if randf() < 0.5 else &"lava", randf_range(2.5, 3.5) if stato == &"sveglio" else 5.0)
	elif stato == &"stira":
		cambia(&"lava", randf_range(4.0, 8.0))
	else:
		cambia(&"dorme", randf_range(18.0, 45.0))


func entra() -> void:
	var v := corpo.voglio
	for k: String in ["sdraiato", "seduto", "inarca", "collo", "testa", "collo_gira", "testa_gira", "coda_gira", "coda_alza", "abbassa", "orecchie"]:
		v[k] = 0.0
	v.occhi = 1.0
	_da_quando = 0.0
	if stato != &"cammina":
		fermati()
	match stato:
		&"cammina":
			_meta = (_meta + 1) % posti.size()
			_strada = PackedVector2Array([Vector2(posti[_meta].x, posti[_meta].z)])
			v.coda_alza = 0.95  # coda dritta di gatto che passeggia
			v.collo = -0.1
		&"dorme":
			v.sdraiato = 1.0
			v.occhi = 0.0
			v.collo = 0.75
			v.testa = 0.15
			v.collo_gira = 0.7
			v.testa_gira = 0.35
			v.coda_gira = 0.85
			v.coda_alza = -0.55
		&"sveglio":
			v.sdraiato = 1.0
			v.coda_gira = 0.6
			v.coda_alza = -0.45
		&"stira":
			v.inarca = 1.0
			v.coda_alza = 0.9
			v.collo = 0.35
		&"lava":
			v.seduto = 1.0
			v.coda_gira = 0.7
			v.coda_alza = -0.3


## Al tocco si tira su e si stiracchia, poi guarda chi l'ha chiamato
func reagisci() -> void:
	super()
	cambia(&"stira", 3.0)
	corpo.voglio.orecchie = -0.2


func anima(dt: float) -> void:
	var v := corpo.voglio
	v.coda_onda = 0.04 if stato == &"dorme" else 0.22
	v.coda_ritmo = 1.3 if stato == &"dorme" else 2.4
	if stato == &"sveglio":
		var n := dov_e_la_nonna()
		var a := sin(_t * 0.5) * 0.6
		if distanza_nonna() < 5.0:
			a = angolo_verso(n, 1.6)
		v.collo_gira = a * 0.55
		v.testa_gira = a * 0.45
	if stato == &"lava":
		# si lecca il petto e la zampa, a colpetti
		v.collo = 0.9 + sin(_t * 7.0) * 0.14
		v.testa = 0.5 + sin(_t * 7.0 + 0.8) * 0.18
		v.collo_gira = 0.35 * sin(_t * 0.6)
	corpo.velocita = velocita
	corpo.aggiorna(dt)


## Niente recinto: va dritto da un punto all'altro (il muretto è stretto), girandosi piano
func _muovi(dt: float) -> void:
	_da_quando += dt
	velocita = 0.0
	if _strada.is_empty() or _da_quando < 0.9:
		return
	var d := _strada[0] - piano()
	var lungo := d.length()
	if lungo < 0.04:
		_strada.clear()
		_resta = 0.0
		return
	var scarto := angle_difference(_yaw, atan2(d.x, d.y))
	_yaw += clampf(scarto, -2.8 * dt, 2.8 * dt)
	rotation.y = _yaw
	velocita = PASSO_M_S * clampf(1.0 - absf(scarto) / 1.0, 0.0, 1.0)
	var passo := minf(velocita * dt, lungo)
	var quota_meta: float = posti[_meta].y
	position.y = lerpf(position.y, quota_meta, passo / lungo)
	position.x += d.x / lungo * passo
	position.z += d.y / lungo * passo
