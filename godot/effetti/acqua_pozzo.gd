class_name AcquaPozzo
extends Node3D
## L'acqua del pozzo (dal gioco three.js, `acquaPozzo()`): fra `versa_acqua` e `versa_fine` un nastro dal becco del
## secchio alla conca, i cerchi sull'acqua, gli spruzzi dove cade e la chiazza a terra che si asciuga in ~20 s; dal
## secchio pieno che sale cadono gocce. Legge la posa degli oggetti del modello (`og_*`), non la tocca: nasconde solo
## la maglia di `og_getto`, che il nastro sostituisce. Un disegno; spento del tutto quando non c'è niente da vedere.

const SEGMENTI := 18
const ASCIUGA_S := 20.0
const VERSA_MASSIMO_S := 6.0  ## se «versa_fine» non arriva il getto si chiude da solo
const SECCHIO_MASSIMO_S := 20.0  ## oltre questo, dopo l'ultimo gesto, il secchio non gocciola più
const LONTANO := 30.0

var _caso := RandomNumberGenerator.new()  ## suo: non sposta le scelte del gioco (le prove fissano il seme)
var bagnato := 0.0  ## quanto è bagnata la terra, 0…1

var _maglia := MeshInstance3D.new()
var _mat := ShaderMaterial.new()
var _gruppo: Node3D
var _getto: Node3D
var _secchio: Node3D
var _secchio_acqua: Node3D
var _conca: Node3D
var _conca_acqua: Node3D
var _getto_pieno := 1.5789  ## scala x di og_getto a getto pieno
var _cimasa := 0.8905
var _fondo := 0.0937
var _q := 1.0
var _calmo := false
var _in_casa := false
var _versa := false
var _versa_s := 0.0
var _forza := 0.0
var _cerchi := 0.0
var _secchio_s := 0.0  ## quanto resta da guardare il secchio
var _sgocciola := 0.0  ## le ultime gocce dopo il versamento
var _ha_versato := false
var _prima_y := NAN
var _acc_spruzzi := 0.0
var _acc_gocce := 0.0


func _ready() -> void:
	var leggera := Preferenze.leggera()
	_q = 0.5 if leggera else 1.0
	_mat.shader = preload("res://effetti/acqua_pozzo.gdshader")
	_mat.set_shader_parameter(&"onde", 2 if leggera else 3)
	_mat.set_shader_parameter(&"fine", not leggera)
	_mat.render_priority = 1
	_maglia.mesh = _crea_maglia(12 if leggera else SEGMENTI)
	_maglia.material_override = _mat
	_maglia.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_maglia.top_level = true
	_maglia.visible = false
	add_child(_maglia)
	set_process(false)
	Eventi.gesto.connect(_gesto)
	Eventi.nonna_partita.connect(_partita)
	Eventi.dentro_fuori.connect(_dentro_fuori)
	Preferenze.cambiate.connect(_preferenze)
	_in_casa = Gioco.nonna != null and Gioco.nonna.dentro
	_preferenze()


## Prende da «radice» (la nonna col suo modello) gli oggetti del pozzo; falso se ne manca uno
func collega(radice: Node) -> bool:
	_getto = radice.find_child("og_getto", true, false) as Node3D
	_secchio = radice.find_child("og_secchio", true, false) as Node3D
	_secchio_acqua = radice.find_child("og_secchio_acqua", true, false) as Node3D
	_conca = radice.find_child("og_conca", true, false) as Node3D
	_conca_acqua = radice.find_child("og_conca_acqua", true, false) as Node3D
	if not (_getto and _secchio and _secchio_acqua and _conca and _conca_acqua):
		_getto = null
		return false
	_gruppo = _getto.get_parent() as Node3D
	if _gruppo.has_meta("acqua"):
		var d: Dictionary = _gruppo.get_meta("acqua")
		_getto_pieno = d.get("getto", _getto_pieno)
		_cimasa = d.get("cimasa", _cimasa)
		_fondo = d.get("fondo", _fondo)
	_maglia.custom_aabb = AABB(_gruppo.global_position - Vector3(3, 0.5, 3), Vector3(6, 3, 6))
	_getto.visible = _calmo
	return true


func _collegato() -> bool:
	if is_instance_valid(_getto):
		return true
	return Gioco.nonna != null and collega(Gioco.nonna)


func _gesto(nome: StringName, _p: Vector3) -> void:
	if _calmo or _in_casa:
		return
	match nome:
		&"secchio_su", &"versa_acqua":
			if not _collegato():
				return
			_secchio_s = SECCHIO_MASSIMO_S
			if nome == &"versa_acqua":
				_versa = true
				_versa_s = 0.0
			set_process(true)
		&"versa_fine":
			_versa = false


## Se ne va a metà del gesto: il getto si chiude, la terra resta bagnata e si asciuga
func _partita(_luogo: StringName) -> void:
	_versa = false
	_secchio_s = 0.0
	_sgocciola = 0.0
	_ha_versato = false


func _dentro_fuori(dentro: bool) -> void:
	_in_casa = dentro
	if dentro:
		_partita(&"")
		_forza = 0.0
		_cerchi = 0.0
		_maglia.visible = false


func _preferenze() -> void:
	_calmo = Preferenze.calmo()
	if is_instance_valid(_getto):
		_getto.visible = _calmo  # col movimento ridotto torna il filo fermo del modello
	if _calmo:
		_spegni()


func _spegni() -> void:
	_partita(&"")
	_forza = 0.0
	_cerchi = 0.0
	bagnato = 0.0
	_prima_y = NAN
	_maglia.visible = false
	set_process(false)


func _process(delta: float) -> void:
	if not is_instance_valid(_getto):
		_spegni()
		return
	var dt := minf(delta, 0.05)
	_secchio_s -= dt
	# in casa, o con gli oggetti del pozzo tolti di scena: non si disegna niente, la terra intanto si asciuga
	var cam := get_viewport().get_camera_3d()
	if _in_casa or not _gruppo.is_visible_in_tree() or (cam and cam.global_position.distance_squared_to(_gruppo.global_position) > LONTANO * LONTANO):
		_maglia.visible = false
		_forza = 0.0
		_cerchi = 0.0
		_prima_y = NAN
		bagnato = maxf(0.0, bagnato - dt / ASCIUGA_S)
		if bagnato <= 0.0 and _secchio_s <= 0.0:
			_versa = false
			set_process(false)
		return

	var gt := clampf(_getto.scale.x / _getto_pieno, 0.0, 1.0)
	if _versa:
		_versa_s += dt
		_versa = _versa_s < VERSA_MASSIMO_S
	_forza = move_toward(_forza, gt if _versa else 0.0, dt * 8.0)
	_cerchi = move_toward(_cerchi, 1.0 if _forza > 0.1 else 0.0, dt * 2.5)
	if _forza > 0.1:
		bagnato = minf(1.0, bagnato + dt * _forza)
	else:
		bagnato = maxf(0.0, bagnato - dt / ASCIUGA_S)

	var becco := _getto.global_position
	var secchio := _secchio.global_position
	var acqua := _conca_acqua.global_position
	var raggio := _conca_acqua.global_transform.basis.x.length()
	# l'acqua esce dal centro del secchio verso il becco e cade un poco più in là, dentro la conca
	var avanti := Vector3(becco.x - secchio.x, 0.0, becco.z - secchio.z)
	avanti = avanti.normalized() if avanti.length_squared() > 1e-6 else Vector3.BACK
	var arrivo := acqua + avanti * raggio * 0.18
	_maglia.visible = _forza > 0.02 or _cerchi > 0.005 or bagnato > 0.005
	if _maglia.visible:
		var guida := becco + avanti * 0.06
		guida.y = becco.y - 0.02
		var terra := _conca.global_position
		terra.y = maxf(terra.y, Quote.altezza(terra.x, terra.z)) + 0.006
		var fx := Effetti.attivo
		var luce := fx.particelle.luce_fuori if fx else Color.WHITE
		_mat.set_shader_parameter(&"becco", becco)
		_mat.set_shader_parameter(&"guida", guida)
		_mat.set_shader_parameter(&"arrivo", arrivo)
		_mat.set_shader_parameter(&"conca", Vector4(acqua.x, acqua.y + 0.004, acqua.z, raggio))
		_mat.set_shader_parameter(&"chiazza", Vector4(terra.x, terra.y, terra.z, raggio * 2.5 + 0.12))
		_mat.set_shader_parameter(&"impatto", Vector2(arrivo.x - acqua.x, arrivo.z - acqua.z) / maxf(raggio, 0.001))
		_mat.set_shader_parameter(&"forza", _forza)
		_mat.set_shader_parameter(&"cerchi", _cerchi)
		_mat.set_shader_parameter(&"bagnato", bagnato)
		_mat.set_shader_parameter(&"luce", Vector3(luce.r, luce.g, luce.b))

	_spruzzi(dt, arrivo)
	_gocce_del_secchio(dt, secchio)
	if not _versa and _forza <= 0.0 and _cerchi <= 0.0 and bagnato <= 0.0 and _sgocciola <= 0.0 \
			and (_secchio_s <= 0.0 or _secchio_acqua.scale.y < 0.5):
		_maglia.visible = false
		_prima_y = NAN
		set_process(false)


## Gli spruzzi dove il getto batte sull'acqua della conca
func _spruzzi(dt: float, arrivo: Vector3) -> void:
	if _forza <= 0.15 or Effetti.attivo == null:
		return
	_acc_spruzzi += dt * 35.0 * _forza * _q
	while _acc_spruzzi >= 1.0:
		_acc_spruzzi -= 1.0
		var a := _caso.randf() * TAU
		var v := _caso.randf_range(0.2, 0.5)
		Effetti.attivo.particelle.nasci(Famiglie.di(&"goccia"), arrivo + Vector3(cos(a) * 0.015, 0.008, sin(a) * 0.015),
			Vector3(cos(a) * v, _caso.randf_range(0.6, 1.3), sin(a) * v), arrivo.y - 0.004, _caso.randf_range(0.35, 0.55))


## Il secchio pieno che sale (o sta sulla cimasa) gocciola dal fondo, e ancora un po' dopo aver versato
func _gocce_del_secchio(dt: float, secchio: Vector3) -> void:
	var salita := 0.0 if is_nan(_prima_y) else (secchio.y - _prima_y) / maxf(dt, 0.001)
	_prima_y = secchio.y
	if _forza > 0.05:
		_ha_versato = true
	elif _ha_versato:
		_ha_versato = false
		_sgocciola = 4.0
	_sgocciola = maxf(0.0, _sgocciola - dt)
	if Effetti.attivo == null or _secchio_s <= 0.0:
		return
	var ritmo := 5.0 * _sgocciola / 4.0
	if _secchio_acqua.scale.y > 0.5 and secchio.y > _gruppo.global_position.y + _cimasa - 0.25:
		ritmo += 11.0 if salita > 0.05 else 6.0
	_acc_gocce += dt * ritmo * _q
	while _acc_gocce >= 1.0:
		_acc_gocce -= 1.0
		var a := _caso.randf() * TAU
		var r := _fondo * _caso.randf_range(0.6, 1.0)
		Effetti.attivo.particelle.nasci(Famiglie.di(&"goccia"), secchio + Vector3(cos(a) * r, 0.01, sin(a) * r),
			Vector3(0.0, -0.1, 0.0), _gruppo.global_position.y, _caso.randf_range(0.75, 1.0))


## Una maglia ferma: chiazza, cerchi e nastro. Lo shader la mette al suo posto
static func _crea_maglia(n: int) -> ArrayMesh:
	var punti := PackedVector3Array()
	var pezzo := PackedVector2Array()
	var indici := PackedInt32Array()
	for tipo: int in [2, 1]:
		var base := punti.size()
		for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			punti.append(Vector3(c.x, 0.0, c.y))
			pezzo.append(Vector2(tipo, 0.0))
		indici.append_array([base, base + 1, base + 2, base, base + 2, base + 3])
	var da := punti.size()
	for i in n + 1:
		for lato: float in [-1.0, 1.0]:
			punti.append(Vector3(lato, float(i) / n, 0.0))
			pezzo.append(Vector2.ZERO)
	for i in n:
		var a := da + i * 2
		indici.append_array([a, a + 1, a + 2, a + 1, a + 3, a + 2])
	var dati := []
	dati.resize(Mesh.ARRAY_MAX)
	dati[Mesh.ARRAY_VERTEX] = punti
	dati[Mesh.ARRAY_TEX_UV2] = pezzo
	dati[Mesh.ARRAY_INDEX] = indici
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dati)
	return m
