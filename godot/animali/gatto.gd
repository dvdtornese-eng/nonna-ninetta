class_name Gatto
extends Bestia
## Il gatto: dorme acciambellato (sul muretto della vigna, o in casa davanti al focolare), ogni tanto apre gli occhi,
## si stira, si siede a lavarsi, guarda la nonna.

const PASSO_M_S := 0.24
## vezzi a pagnotta e dormendo, e i gesti della toeletta ([s minimi, massimi])
const SVEGLIO := {&"guarda": Vector2(2.2, 3.6), &"orecchie": Vector2(0.7, 1.1), &"coda": Vector2(1.6, 2.6),
	&"sbadiglio": Vector2(1.5, 2.0), &"fianco": Vector2(2.4, 3.6), &"ammicca": Vector2(1.3, 2.2)}
const APPENA_GIU := {&"orecchie": Vector2(0.7, 1.1), &"coda": Vector2(1.4, 2.6)}
const NEL_SONNO := {&"orecchie": Vector2(0.7, 1.1), &"coda": Vector2(1.4, 2.6), &"alza_testa": Vector2(2.4, 3.4), &"rigira": Vector2(2.6, 3.8)}
const TOELETTA := {&"zampa": Vector2(2.0, 2.8), &"muso": Vector2(1.8, 2.6), &"petto": Vector2(1.6, 2.4), &"fianco": Vector2(1.8, 2.8)}

var corpo: Quadrupede
var vezzi := Vezzi.new(Vector2(0.6, 2.6))
## i punti fra cui passeggia (coordinate del padre): la cima del muretto, o il pavimento fino al focolare
var posti: PackedVector3Array = []
var _meta := 0
var _da_quando := 0.0  ## s nello stato: si parte solo dopo essersi alzato
var _quota_meta := 0.0
var _toccato := false
var _pausa_coccole := 3.0
## in casa il gatto sta sul pavimento libero a destra dello sgabello (Luoghi.SGABELLO, fino a x 1,36), accanto al
## focolare; se lei gli arriva addosso scappa anche più in là. La x parte da 1,65 perché testa e fianco sporgono
## di quasi 30 cm dal centro: più vicino si strusciava dentro lo sgabello
const ZONA_CASA := Rect2(1.65, -1.6, 0.75, 0.35)
const FUGA_CASA := Rect2(1.65, -1.6, 1.4, 1.25)
var fondo := Color(0.86, 0.55, 0.24)
var righe := Color(0.55, 0.27, 0.08)


func prepara(mantello: Color, strisce: Color, chiaro: Color, iride: Color = Color(0.74, 0.66, 0.2), acceso: float = 0.0) -> void:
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
	corpo.andatura.durata_min = 0.24  # trottando via fa passi fitti: a passo lento le zampe restavano indietro
	vel_scanso = 1.1
	var maglia: MeshInstance3D = m.find_children("*", "MeshInstance3D", true, false)[0]
	for s in maglia.mesh.get_surface_count():
		var mat := maglia.mesh.surface_get_material(s) as ShaderMaterial
		if mat and mat.shader.resource_path.ends_with("gatto.gdshader"):
			var mio := mat.duplicate() as ShaderMaterial
			mio.set_shader_parameter(&"fondo", mantello)
			mio.set_shader_parameter(&"riga", strisce)
			mio.set_shader_parameter(&"chiaro", chiaro)
			mio.set_shader_parameter(&"iride", iride)
			mio.set_shader_parameter(&"acceso", acceso)
			maglia.set_surface_override_material(s, mio)
	for k in corpo.voglio:
		corpo.voglio[k] = 0.0 if k != "occhi" else 1.0
	cambia(&"dorme", randf_range(10.0, 30.0))
	for i in 60:
		corpo.aggiorna(0.1)


func altezza_corpo() -> float:
	return 0.2


func riposa_piedi() -> void:
	if corpo:
		corpo.andatura.pronta = false


func scegli() -> void:
	# dopo la scena del tocco resta un po' lì dove si è fatto coccolare
	if _toccato:
		_toccato = false
		cambia(&"lava", randf_range(4.0, 6.0))
		return
	if stato == &"struscia" or stato == &"scansa":
		cambia(&"lava", randf_range(3.0, 5.0))
		return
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
			cambia(&"sveglio", randf_range(5.0, 9.0))
	elif stato == &"sveglio":
		cambia(&"stira", randf_range(2.8, 3.6)) if randf() < 0.5 else cambia(&"lava", randf_range(6.0, 10.0))
	elif stato == &"stira":
		cambia(&"lava", randf_range(6.0, 10.0))
	elif Ambiente.notte_k > 0.7:
		cambia(&"dorme", randf_range(18.0, 45.0))
	else:  # di giorno sonnellini corti
		cambia(&"dorme", randf_range(8.0, 16.0)) if randf() < 0.5 else cambia(&"sveglio", randf_range(5.0, 9.0))


func entra() -> void:
	var v := corpo.voglio
	for k: String in ["inchino", "lecca", "sdraiato", "seduto", "raccolto", "curva", "inarca", "collo", "testa", "collo_gira", "testa_gira", "coda_gira", "coda_alza", "abbassa", "orecchie", "zampa", "testa_inclina"]:
		v[k] = 0.0
	v.occhi = 1.0
	_da_quando = 0.0
	if stato != &"cammina" and stato != &"accorre":
		fermati()
	match stato:
		&"cammina", &"accorre":
			if stato == &"cammina":
				_meta = (_meta + 1) % posti.size()
				_strada = PackedVector2Array([Vector2(posti[_meta].x, posti[_meta].z)])
				_quota_meta = posti[_meta].y
			v.coda_alza = 0.95  # coda dritta di gatto che passeggia
			v.collo = -0.1
		&"dorme":
			# a ciambella: la schiena si piega, il muso scende sulle zampe e la coda gli viene incontro
			v.sdraiato = 1.0
			v.raccolto = 1.0
			v.curva = 1.0
			v.occhi = 0.0
			# la testa resta un po' alta e girata dalla parte di chi guarda: affondata, da lontano era un mucchio senza forma
			var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
			var lato := -1.0 if camera and (camera.global_position - global_position).dot(global_basis.x) > 0.0 else 1.0
			v.collo = 0.75
			v.testa = 0.15
			v.collo_gira = 0.6 * lato
			v.testa_gira = 0.4 * lato
			v.coda_gira = -0.75
			v.coda_alza = -0.4
		&"sveglio":
			# a pagnotta: le zampe davanti ripiegate sotto il petto, spuntano appena
			v.sdraiato = 1.0
			v.raccolto = 0.7
			v.coda_gira = -0.65
			v.coda_alza = -0.4
		&"scansa":
			v.coda_alza = 0.95
		&"stira":
			v.inchino = 1.0
			v.inarca = -0.4
			v.coda_alza = 0.9
			v.collo = -0.15
			v.testa = -0.3
		&"lava":
			v.seduto = 1.0
			v.coda_gira = 0.7
			v.coda_alza = -0.3


## Toccato, scatta: un salto con la gobba e la coda dritta; poi resta lì, si stira, si siede, ti guarda con la testa di lato, chiude gli occhi piano (il bacio del
## gatto) e si passa la zampa sul muso
func reagisci() -> void:
	super()
	_toccato = true
	vezzi.smetti()
	corpo.vezzo_peso = 0.0
	corpo.scosse = {}
	cambia(&"stira", DURATA_TOCCO)


func _scena(dt: float) -> void:
	var v := corpo.voglio
	var t := da_tocco()
	var scatto := t < 0.65
	corpo.morbido = 12.0 if t < 0.9 else 5.0
	corpo.alzata = 0.0 if calmo else balzo(t, 0.26, 0.45) + balzo(t, 0.09, 0.22, 0.45)
	var girato := volgi_a(guarda_chi, dt, 1.3, 7.0 if scatto else 0.0)
	rotation.y = _yaw
	var a := angolo_verso(guarda_chi, 1.5)
	var si_stira := t < 1.9
	v.inarca = -1.1 if scatto else (1.0 if si_stira and girato else 0.0)  # prima la gobba, poi si stiracchia
	v.seduto = 0.0 if si_stira or in_scanso > 0.0 else 1.0
	v.sdraiato = 0.0
	v.raccolto = 0.0
	v.curva = 0.0
	v.inchino = 0.0
	v.coda_alza = 1.25 if scatto else (0.9 if si_stira else -0.25)
	v.coda_gira = 0.0 if si_stira else 0.7
	v.coda_onda = 0.25
	v.coda_ritmo = 3.0
	v.collo = -0.3 if scatto else (0.35 if si_stira else -0.1)
	v.testa = -0.3 if scatto else -0.1
	v.collo_gira = a * 0.55
	v.testa_gira = a * 0.45
	v.testa_inclina = 0.4 if (t > 2.4 and t < 3.6) else 0.0
	v.occhi = 0.08 if (t > 3.7 and t < 4.6) else 1.0
	v.orecchie = -0.4 if scatto else -0.2
	v.zampa = 0.85 if t > 4.9 else 0.0
	if t > 4.9:
		v.testa = 0.35 + sin(t * 10.0) * 0.15
		v.testa_gira = 0.25
		v.collo = 0.25


## Se la nonna si ferma vicino si alza e va a strusciarsi (sul muretto arriva fin dove il muretto la porta)
func _coccole(dt: float) -> void:
	_pausa_coccole = maxf(0.0, _pausa_coccole - dt)
	# lei riparte: lui resta dov'è, non le va dietro (sembrava che se lo trascinasse)
	if (stato == &"accorre" or stato == &"struscia") and nonna_ferma_da < 0.3 and _nonna_qui() != Vector3.INF:
		fermati()
		cambia(&"sveglio", randf_range(3.0, 5.0))
		return
	if stato == &"accorre":
		if not in_cammino():
			cambia(&"struscia", 6.0)
		return
	if _pausa_coccole > 0.0 or calmo or posti.size() < 2 or nonna_ferma_da < 1.0 or stato == &"cammina":
		return
	var lei := _nonna_qui()
	if lei == Vector3.INF:
		return
	var p := Vector2(lei.x, lei.z)
	if piano().distance_to(p) > (2.8 if nel_mondo else 1.8) or (stato == &"dorme" and randf() > dt * 0.5):
		return
	var dove: Vector2
	if nel_mondo:
		var a := Vector2(posti[0].x, posti[0].z)
		var b := Vector2(posti[1].x, posti[1].z)
		dove = Geometry2D.get_closest_point_to_segment(p, a, b)
		_quota_meta = lerpf(posti[0].y, posti[1].y, clampf(a.distance_to(dove) / a.distance_to(b), 0.0, 1.0))
	else:
		dove = p + (piano() - p).normalized() * 0.62  # accanto alla gonna, non dentro
		dove = dove.clamp(ZONA_CASA.position, ZONA_CASA.end)
		_quota_meta = 0.0
		if dove.distance_to(p) < GONNA + 0.28 or dove.distance_to(p) > 1.0:  # troppo addosso, o si struscerebbe nel vuoto
			return
	_pausa_coccole = 35.0
	if dove.distance_to(piano()) > 0.1:
		_strada = PackedVector2Array([dove])
		cambia(&"accorre", 20.0)
	else:
		cambia(&"struscia", 6.0)


## In casa non le sta fra i piedi: quando lei sta per arrivargli addosso si alza, si volta e trotta di lato. Sul muretto
## no: è più in alto della sua gonna e le strade passano a quasi un metro
func _schiva(dt: float) -> void:
	var lei := _nonna_qui()
	if nel_mondo or lei == Vector3.INF:
		return
	var qui := Vector2(lei.x, lei.z)
	if in_arrivo(qui):
		alzati()
	var passo := scansata(qui, dt)
	if passo == Vector2.ZERO:
		return
	alzati()
	passo *= ritta()
	var p := (piano() + passo).clamp(FUGA_CASA.position, FUGA_CASA.end)
	if p.distance_to(piano()) < passo.length() * 0.5:  # è nell'angolo: passa dall'altra parte
		p = (piano() - passo).clamp(FUGA_CASA.position, FUGA_CASA.end)
	volta_scansando(p - piano(), dt, qui)
	position.x = p.x
	position.z = p.y


func ritta() -> float:
	return 1.0 if corpo == null else corpo.ritto()


func c_e_posto(p: Vector2) -> bool:
	return nel_mondo or FUGA_CASA.has_point(p)


## La nonna dove sta il gatto (dentro o fuori); INF se è dall'altra parte
func _nonna_qui() -> Vector3:
	var n := Gioco.nonna
	if n == null or not is_instance_valid(n) or n.dentro == nel_mondo:
		return Vector3.INF
	return n.global_position


func anima(dt: float) -> void:
	var v := corpo.voglio
	corpo.alzata = 0.0
	if fermo_per > 0.0:
		_schiva(dt)  # anche mentre fa la sua scena non si lascia attraversare
		_scena(dt)
		corpo.velocita = 0.0
		corpo.aggiorna(dt)
		return
	_coccole(dt)
	_schiva(dt)
	corpo.morbido = 12.0 if stato == &"scansa" else 2.5
	v.coda_onda = 0.04 if stato == &"dorme" else 0.22
	v.coda_ritmo = 1.3 if stato == &"dorme" else 2.4
	if stato == &"sveglio":
		var n := _nonna_qui()
		var a := sin(_t * 0.5) * 0.6
		if n != Vector3.INF and Vector2(n.x, n.z).distance_to(piano()) < 5.0:
			a = angolo_verso(n, 1.6)
		v.collo_gira = a * 0.55
		v.testa_gira = a * 0.45
	if stato == &"struscia":
		# coda dritta, testa che si strofina di qua e di là, occhi socchiusi
		var n := _nonna_qui()
		var a := angolo_verso(n, 1.3) if n != Vector3.INF else 0.0
		v.coda_alza = 1.0
		v.coda_onda = 0.3
		v.coda_ritmo = 4.0
		v.collo = 0.1
		v.collo_gira = a * 0.5 + sin(_t * 3.2) * 0.25
		v.testa_gira = a * 0.4
		v.testa_inclina = sin(_t * 3.2) * 0.5
		v.occhi = 0.3
		v.abbassa = 0.015 * (0.5 + 0.5 * sin(_t * 3.2))
	if stato == &"lava":
		# fra un gesto e l'altro della toeletta si guarda attorno
		v.collo = 0.1
		v.collo_gira = 0.4 * sin(_t * 0.9)
		v.testa_gira = 0.3 * sin(_t * 0.9)
	_vezzo(dt)
	corpo.velocita = velocita
	corpo.aggiorna(dt)


## Niente recinto: va dritto da un punto all'altro (il muretto è stretto), girandosi piano
func _muovi(dt: float) -> void:
	_da_quando += dt
	velocita = 0.0
	if _strada.is_empty() or _da_quando < 0.4 or not corpo.in_piedi():
		return
	var d := _strada[0] - piano()
	var lungo := d.length()
	if lungo < 0.04:
		_strada.clear()
		if stato == &"cammina":
			_resta = 0.0
		return
	var scarto := angle_difference(_yaw, atan2(d.x, d.y))
	_yaw += clampf(scarto, -2.8 * dt, 2.8 * dt)
	rotation.y = _yaw
	velocita = PASSO_M_S * clampf(1.0 - absf(scarto) / 1.0, 0.0, 1.0)
	var passo := minf(velocita * dt, lungo)
	position.y = lerpf(position.y, _quota_meta, passo / lungo)
	position.x += d.x / lungo * passo
	position.z += d.y / lungo * passo


func _si_puo() -> Dictionary:
	if calmo or fermo_per > 0.0 or in_scanso > 0.0 or in_cammino():
		return {}
	match stato:
		&"sveglio":
			return SVEGLIO
		&"dorme":  # alza la testa o si rigira solo dopo essersi assestato
			return NEL_SONNO if _da_quando > 6.0 else APPENA_GIU
		&"lava":
			return TOELETTA if corpo.voglio.seduto > 0.5 else {}
	return {}


## Mai un soprammobile: si lava davvero (zampa, muso, petto, fianco), sbadiglia, muove orecchie e coda
func _vezzo(dt: float) -> void:
	vezzi.pausa = Vector2(0.1, 0.4) if stato == &"lava" else Vector2(0.6, 2.6)
	vezzi.avanza(dt, _si_puo())
	var k := vezzi.t
	var lato := vezzi.lato
	var posa := {}
	var colpi := {}
	match vezzi.nome:
		&"guarda":
			var gira := sin(k * 1.6) * lato
			posa = {"collo_gira": gira * 0.65, "testa_gira": gira * 0.55, "testa": -0.15}
		&"orecchie":
			colpi = {"orecchie": sin(k * 25.0) * 0.45, "testa_inclina": sin(k * 5.0) * 0.12}
		&"coda":
			posa = {"coda_onda": 0.65, "coda_ritmo": 6.0}
		&"sbadiglio":
			posa = {"collo": -0.35, "testa": -0.85, "occhi": 0.05, "orecchie": 0.7, "testa_inclina": 0.2 * lato}
		&"fianco":
			posa = {"collo_gira": 1.3 * lato, "testa_gira": 0.8 * lato, "collo": 0.55, "testa": 0.45, "occhi": 0.3}
			colpi = {"testa": sin(k * 9.0) * 0.18}
		&"ammicca":
			posa = {"occhi": 0.1, "testa_inclina": 0.35 * lato, "testa": -0.1}
		&"zampa":
			posa = {"lecca": 1.0, "collo": 0.65, "testa": 0.45, "occhi": 0.5}
			colpi = {"testa": sin(k * 9.0) * 0.2, "collo": sin(k * 9.0) * 0.07}
		&"muso":
			posa = {"lecca": 1.0, "collo": 0.45, "testa": 0.25, "testa_inclina": 0.45, "occhi": 0.05}
			colpi = {"lecca": -0.18 * (0.5 - 0.5 * cos(k * 8.0)), "testa_inclina": sin(k * 8.0) * 0.3, "testa": sin(k * 8.0) * 0.15}
		&"petto":
			posa = {"collo": 1.15, "testa": 0.7, "occhi": 0.3}
			colpi = {"testa": sin(k * 8.0) * 0.18}
		&"alza_testa":
			posa = {"collo": 0.35, "testa": -0.2, "collo_gira": 0.3 * lato, "testa_gira": 0.2 * lato, "occhi": 0.35, "curva": 0.6}
		&"rigira":
			posa = {"curva": 0.55, "collo": 0.8, "collo_gira": -0.2, "testa_inclina": 0.5 * lato}
			colpi = {"orecchie": sin(k * 7.0) * 0.15}
	vezzi.vesti(corpo, posa, colpi)
