extends RefCounted
## Il viso vivo: batte le palpebre, segue con gli occhi chi gioca, muove la bocca a forme diverse quando la voce si
## sente e fa piccole espressioni (sorriso, concentrazione, sorpresa). Col movimento ridotto bocca e occhi stanno fermi.
## Il disegno è di `viso.gdshader`.

const SHADER := preload("res://nonna/viso.gdshader")
const MAPPA := "res://nonna/viso_uv.png"  ## si aprono con load: arrivano col pacco della nonna
const FRONTE := "res://nonna/viso_fronte.png"
const CHIUDE_S := 0.07
const RESTA_S := 0.04
const APRE_S := 0.11
## umore o espressione → [sorriso, sopracciglia, stupore]
const ESPRESSIONI := {
	&"": [0.0, 0.0, 0.0],
	&"cordiale": [0.45, 0.14, 0.0],
	&"sorriso": [1.0, 0.25, 0.0],
	&"concentrata": [0.0, -0.6, 0.0],
	&"sorpresa": [0.1, 0.9, 0.65],
}
const FORME: Array[float] = [-0.9, 0.0, 0.85]  ## o, a, e
const SILLABA_MAX_S := 0.26  ## la bocca cambia forma almeno così spesso, anche se la voce non si ferma
const IN_MEZZO := Vector3(-0.0014, 1.5704, 0.075)  ## fra i due occhi, nel modello non scalato
const IRIDE_MAX := Vector2(0.0042, 0.0016)  ## m di lato e in giù, oltre l'iride finirebbe sotto le palpebre
## m in su: di più restava il bianco sotto l'iride, occhi rivoltati (collaudo, giro 19). Il resto lo fa la testa
const IRIDE_SU := 0.0006
## rad: da quanto chi guarda sta sopra dove punta il viso la testa conta come china, e da quanto lo è del tutto
const CHINA_DA := 0.22
const CHINA_PIENA := 0.45

var palpebre := 0.0
var bocca := 0.0
var forma := 0.0  ## −1 tonda, 0 aperta, 1 stirata
var sorriso := 0.0
var sopracciglia := 0.0
var stupore := 0.0
var occhi := Vector2.ZERO  ## spostamento dell'iride (m)
## 0 di faccia, 1 a testa china: da sotto in su, con gli occhi alzati e il sorriso, faceva paura (collaudo, giro 13)
var china := 0.0
var _china_meta := 0.0

var _materiali: Array[ShaderMaterial] = []
var _corpo: MeshInstance3D
var _prossimo := 2.0  ## s al prossimo battito
var _battito := -1.0  ## s dentro il battito, −1 = occhi aperti
var _fisso := false  ## le prove lo tengono fermo
var _umore := &""
var _lampo := &""
var _lampo_s := 0.0
var _mira := Vector2.ZERO  ## dove vorrebbero andare gli occhi
var _guizzo := Vector2.ZERO  ## i piccoli scatti: occhi mai di vetro
var _guizzo_s := 1.0
var _forma_meta := 0.0
var _sillaba_s := 0.0
var _in_valle := true
var _scritto: Array = []


## Sostituisce il materiale del corpo con quello che sa muovere il viso (stesse immagini)
func prepara(scheletro: Skeleton3D) -> void:
	for m: MeshInstance3D in scheletro.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			var suo := m.get_active_material(i) as BaseMaterial3D
			if not suo or not suo.albedo_texture or suo.resource_name != "Material_0":
				continue
			var nuovo := ShaderMaterial.new()
			nuovo.shader = SHADER
			nuovo.set_shader_parameter(&"colore", suo.albedo_texture)
			nuovo.set_shader_parameter(&"normali", suo.normal_texture)
			nuovo.set_shader_parameter(&"orm", suo.roughness_texture)
			nuovo.set_shader_parameter(&"forza_normali", suo.normal_scale)
			nuovo.set_shader_parameter(&"mappa", load(MAPPA))
			nuovo.set_shader_parameter(&"fronte", load(FRONTE))
			m.set_surface_override_material(i, nuovo)
			_materiali.append(nuovo)
			_corpo = m


## Cambia le immagini del corpo con altre dello stesso disegno (quelle grandi della qualità piena)
func immagini(colore: Texture2D, normali: Texture2D) -> void:
	for m: ShaderMaterial in _materiali:
		m.set_shader_parameter(&"colore", colore)
		m.set_shader_parameter(&"normali", normali)


## Ferma il viso (prove e foto); con un numero negativo per gli occhi torna a muoversi
func forza(chiusi: float, labbra: float = 0.0, forma_labbra: float = 0.0, ride: float = 0.0, ciglia: float = 0.0,
		spalanca: float = 0.0, iride: Vector2 = Vector2.ZERO) -> void:
	_fisso = chiusi >= 0.0
	if _fisso:
		palpebre = chiusi
		bocca = labbra
		forma = forma_labbra
		sorriso = ride
		sopracciglia = ciglia
		stupore = spalanca
		occhi = iride
		china = 0.0
		_scrivi()


## L'espressione di fondo, che dura finché non cambia: vedi ESPRESSIONI
func umore(nome: StringName) -> void:
	_umore = nome


## Un'espressione per qualche secondo, sopra quella di fondo
func espressione(nome: StringName, secondi: float) -> void:
	_lampo = nome
	_lampo_s = secondi


## L'espressione che il viso sta facendo adesso
func espressione_corrente() -> StringName:
	return _lampo if _lampo_s > 0.0 else _umore


## Gli occhi verso «punto» (nel mondo), rispetto a come è girata la testa in questo momento
func segui(scheletro: Skeleton3D, testa: int, punto: Vector3) -> void:
	if not _corpo or not _corpo.is_inside_tree():
		return
	var mondo := scheletro.global_transform
	var nel_modello := _corpo.global_transform.affine_inverse() * (mondo * scheletro.get_bone_global_rest(testa)
			* (mondo * scheletro.get_bone_global_pose(testa)).affine_inverse() * punto)
	_mira = verso_occhi(nel_modello - IN_MEZZO)
	_china_meta = quanto_china(nel_modello - IN_MEZZO)


## Quanto il viso è chino rispetto a «dir», la direzione di chi guarda nel riferimento della testa
static func quanto_china(dir: Vector3) -> float:
	return 0.0 if dir.z <= 0.0 else smoothstep(CHINA_DA, CHINA_PIENA, atan2(dir.y, Vector2(dir.x, dir.z).length()))


## Dove va l'iride per guardare in «dir» (riferimento della testa a riposo: +Z avanti, +X alla sua sinistra).
## Troppo di lato o alle spalle: gli occhi restano dritti, non si storcono.
static func verso_occhi(dir: Vector3) -> Vector2:
	var lato := atan2(dir.x, dir.z)
	var su := atan2(dir.y, Vector2(dir.x, dir.z).length())
	if absf(lato) > 1.2 or absf(su) > 0.9:
		return Vector2.ZERO
	# a testa china non alza gli occhi da sotto le sopracciglia: li tiene sul lavoro
	var c := quanto_china(dir)
	return _nell_occhio(Vector2(sin(lato) * 0.0085 * (1.0 - c), lerpf(sin(su) * 0.005, -0.001, c)))


static func _nell_occhio(iride: Vector2) -> Vector2:
	return iride.clamp(-IRIDE_MAX, Vector2(IRIDE_MAX.x, IRIDE_SU))


## voce: volume 0..1 di quello che si sta sentendo (0 = nessuna voce)
func avanza(dt: float, voce: float, calmo: bool) -> void:
	if _fisso:
		return
	_batti(dt)
	_parla(dt, 0.0 if calmo else clampf(voce * 1.25, 0.0, 1.0))
	_lampo_s = maxf(0.0, _lampo_s - dt)
	var meta: Array = ESPRESSIONI.get(espressione_corrente(), ESPRESSIONI[&""])
	# la sorpresa scatta, le altre arrivano piano
	var k := 1.0 - exp(-dt * (16.0 if _lampo == &"sorpresa" and _lampo_s > 0.0 else 4.5))
	china = lerpf(china, _china_meta, k)
	sorriso = lerpf(sorriso, meta[0] * (1.0 - china), k)
	sopracciglia = lerpf(sopracciglia, meta[1] * (1.0 - china), k)
	stupore = lerpf(stupore, meta[2], k)
	_guizzo_s -= dt
	if _guizzo_s <= 0.0:
		_guizzo_s = randf_range(0.6, 2.4)
		_guizzo = Vector2(randf_range(-0.0009, 0.0009), randf_range(-0.0004, 0.0004))
	var dove := Vector2.ZERO if calmo else _nell_occhio(_mira + _guizzo)
	occhi = occhi.lerp(dove, 1.0 - exp(-dt * 28.0))  # gli occhi vanno a scatti, non scivolano
	_scrivi()


func _batti(dt: float) -> void:
	if _battito < 0.0:
		_prossimo -= dt
		if _prossimo <= 0.0:
			_battito = 0.0
	else:
		_battito += dt
		if _battito >= CHIUDE_S + RESTA_S + APRE_S:
			_battito = -1.0
			# ogni tanto due di fila, come fanno tutti
			_prossimo = 0.12 if randf() < 0.15 else randf_range(2.2, 5.5)
	palpebre = _quanto_chiusi(_battito)


## La bocca segue il volume; a ogni sillaba (il volume che risale) prende un'altra forma
func _parla(dt: float, meta: float) -> void:
	_sillaba_s += dt
	if meta < 0.3:
		_in_valle = true
	elif _in_valle or _sillaba_s > SILLABA_MAX_S:
		_in_valle = false
		_sillaba_s = 0.0
		var altre := FORME.filter(func(f: float) -> bool: return f != _forma_meta)
		_forma_meta = altre[randi() % altre.size()]
	bocca = lerpf(bocca, meta, 1.0 - exp(-dt * 22.0))
	if bocca < 0.02 and meta == 0.0:
		bocca = 0.0
	forma = lerpf(forma, _forma_meta if bocca > 0.0 else 0.0, 1.0 - exp(-dt * 16.0))


static func _quanto_chiusi(t: float) -> float:
	if t < 0.0:
		return 0.0
	if t < CHIUDE_S:
		return smoothstep(0.0, CHIUDE_S, t)
	return 1.0 - smoothstep(CHIUDE_S + RESTA_S, CHIUDE_S + RESTA_S + APRE_S, t)


func _scrivi() -> void:
	var socchiuse := maxf(palpebre, 0.3 * china)  # guardando il lavoro le palpebre scendono un poco
	var valori := [socchiuse, bocca, forma, sorriso, sopracciglia, stupore, occhi]
	if valori == _scritto:
		return
	_scritto = valori
	for m in _materiali:
		m.set_shader_parameter(&"palpebre", socchiuse)
		m.set_shader_parameter(&"bocca", bocca)
		m.set_shader_parameter(&"forma", forma)
		m.set_shader_parameter(&"sorriso", sorriso)
		m.set_shader_parameter(&"sopracciglia", sopracciglia)
		m.set_shader_parameter(&"stupore", stupore)
		m.set_shader_parameter(&"occhi", occhi)
