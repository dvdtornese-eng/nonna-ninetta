class_name CieloMasseria
extends Node3D
## Cielo, luce e aria della masseria: sole o luna (una sola luce direzionale), ambiente preso dal cielo, tonemap,
## bagliore, nebbia leggera. Legge `Ambiente` a ogni fotogramma; il cielo a shader si aggiorna quattro volte al secondo.

const PASSO_CIELO := 0.25  ## secondi fra due aggiornamenti del cielo (e della luce che riflette)
const SALTO_ORA := 0.003  ## oltre questo salto di ora si aggiorna subito
const MESE_LUNARE := 29.530589  ## giorni
const LUNA_NUOVA := 947182440.0  ## 6 gennaio 2000, secondi Unix

@onready var _mondo: WorldEnvironment = %Aria
@onready var _luce: DirectionalLight3D = %Sole
@onready var _feste: LuciFesta = %Feste
@onready var _cielo: ShaderMaterial = _mondo.environment.sky.sky_material

var _attesa := 0.0
var _ora_vista := -1.0
var _deriva := Vector2.ZERO
var _dentro := false
var _calmo := false  ## in cache: sul web `calmo()` chiede al browser
var _ombre_fino := 36.0  ## m, fin dove arrivano le ombre del sole con la camera larga
var _gradazione := Gradient.new()  ## la curva della correzione colore, i colori li dà la tavolozza


func _ready() -> void:
	add_to_group(&"cielo")
	_cielo.set_shader_parameter(&"rumore", RumoreCielo.nubi())
	_cielo.set_shader_parameter(&"cumuli", RumoreCielo.cumuli())
	_cielo.set_shader_parameter(&"fase_luna", _fase_luna())
	_gradazione.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75, 1.0])
	_gradazione.colors = PackedColorArray([Color.BLACK, Color(0.25, 0.25, 0.25), Color(0.5, 0.5, 0.5), Color(0.75, 0.75, 0.75), Color.WHITE])
	var curva := GradientTexture1D.new()
	curva.gradient = _gradazione
	curva.width = 64
	_mondo.environment.adjustment_color_correction = curva
	Preferenze.cambiate.connect(_qualita)
	Eventi.ambiente_cambiato.connect(func() -> void: _ora_vista = -1.0)
	Eventi.dentro_fuori.connect(_dentro_fuori)
	_qualita()
	_process(0.0)


func _process(delta: float) -> void:
	if _dentro:
		return
	_deriva += Vector2(Ambiente.vento.x, Ambiente.vento.z) * delta * 0.012
	_ombre_vicine()
	_attesa -= delta
	var salto := absf(Ambiente.ora - _ora_vista) > SALTO_ORA
	if _attesa <= 0.0 or salto:
		_attesa = PASSO_CIELO
		_ora_vista = Ambiente.ora
		_aggiorna_cielo(TavolozzaCielo.calcola())


## Le ombre coprono solo quanto serve: con la camera vicina alla nonna si stringono, così sul viso non fanno scalini
func _ombre_vicine() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or Gioco.nonna == null:
		return
	var fino := minf(_ombre_fino, camera.global_position.distance_to(Gioco.nonna.global_position + Vector3.UP * 1.4) * 5.0 + 5.0)
	if absf(fino - _luce.directional_shadow_max_distance) > 0.04 * fino:
		_luce.directional_shadow_max_distance = fino


func _aggiorna_cielo(t: Dictionary) -> void:
	for nome: String in ["zenit", "orizzonte", "orizzonte_sole", "antisole", "nube_luce", "nube_ombra", "sole_dir", "luna_dir", "sole_vis", "notte", "copertura", "coltre", "velatura", "squarcio", "sole_colore", "terra"]:
		_cielo.set_shader_parameter(nome, t[nome])
	_cielo.set_shader_parameter(&"deriva", _deriva)
	_cielo.set_shader_parameter(&"pioggia", 1.0 if Ambiente.tempo == &"pioggia" else 0.0)
	_cielo.set_shader_parameter(&"brillare", 0.0 if _calmo else 1.0)
	_aggiorna_luce(t)
	_aggiorna_aria(t)


func _aggiorna_luce(t: Dictionary) -> void:
	_luce.basis = Basis.looking_at(-(t.luce_dir as Vector3))
	_luce.light_color = t.luce
	_luce.light_energy = t.luce_energia
	_luce.visible = float(t.luce_energia) > 0.01
	_luce.shadow_opacity = t.ombra_opacita


func _aggiorna_aria(t: Dictionary) -> void:
	var e := _mondo.environment
	e.ambient_light_color = t.amb_colore
	e.ambient_light_sky_contribution = t.amb_cielo
	e.ambient_light_energy = t.amb_energia
	e.tonemap_exposure = t.esposizione
	e.fog_light_color = t.nebbia_colore
	e.fog_depth_begin = t.nebbia_inizio
	e.fog_depth_end = t.nebbia_fine
	e.fog_sun_scatter = t.nebbia_sole
	e.adjustment_saturation = t.saturazione
	e.glow_intensity = t.bagliore
	e.fog_depth_curve = t.nebbia_curva
	if _gradazione.colors != t.gradazione:
		_gradazione.colors = t.gradazione


func _qualita() -> void:
	_calmo = Preferenze.calmo()
	_ora_vista = -1.0
	var leggera := Preferenze.leggera()
	var e := _mondo.environment
	e.glow_enabled = not leggera
	e.sky.radiance_size = Sky.RADIANCE_SIZE_32 if leggera else Sky.RADIANCE_SIZE_64
	RenderingServer.directional_shadow_atlas_set_size(1024 if leggera else 2048, true)
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW if leggera else RenderingServer.SHADOW_QUALITY_SOFT_LOW)
	_ombre_fino = 28.0 if leggera else 36.0
	_luce.directional_shadow_max_distance = _ombre_fino


## La fase di oggi: 0 nuova, 0.5 piena
func _fase_luna() -> float:
	var d := Ambiente.data.duplicate()
	d.erase("weekday")
	d.erase("dst")
	var giorni := (Time.get_unix_time_from_datetime_dict(d) - LUNA_NUOVA) / 86400.0
	return fposmod(giorni, MESE_LUNARE) / MESE_LUNARE


## In casa il sole non c'è (ci pensa la casa) e il cielo smette di aggiornarsi
func _dentro_fuori(dentro: bool) -> void:
	_dentro = dentro
	_feste.visible = not dentro
	# la casa mette il suo ambiente sulla camera; intanto qui cielo e nebbia si spengono da sé
	_mondo.environment.background_mode = Environment.BG_COLOR if dentro else Environment.BG_SKY
	_mondo.environment.fog_enabled = not dentro
	if dentro:
		_luce.visible = false
	else:
		_ora_vista = -1.0
