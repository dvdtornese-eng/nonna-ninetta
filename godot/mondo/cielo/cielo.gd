class_name CieloMasseria
extends Node3D
## Cielo, luce e aria della masseria: sole o luna (una sola luce direzionale), ambiente preso dal cielo, tonemap,
## bagliore, nebbia leggera. Legge `Ambiente` a ogni fotogramma; il cielo a shader si aggiorna quattro volte al secondo.

const PASSO_CIELO := 0.25  ## secondi fra due aggiornamenti del cielo (e della luce che riflette)
const SALTO_ORA := 0.003  ## oltre questo salto di ora si aggiorna subito
const MESE_LUNARE := 29.530589  ## giorni
const LUNA_NUOVA := 947182440.0  ## 6 gennaio 2000, secondi Unix
const ALTEZZA_MINIMA_LUCE := 0.22  ## sotto, le ombre diventano lunghissime e sgranate

@onready var _mondo: WorldEnvironment = %Aria
@onready var _luce: DirectionalLight3D = %Sole
@onready var _feste: LuciFesta = %Feste
@onready var _cielo: ShaderMaterial = _mondo.environment.sky.sky_material

var _attesa := 0.0
var _ora_vista := -1.0
var _deriva := Vector2.ZERO
var _dentro := false
var _ombre_fino := 36.0  ## m, fin dove arrivano le ombre del sole con la camera larga


func _ready() -> void:
	add_to_group(&"cielo")
	_cielo.set_shader_parameter(&"rumore", RumoreCielo.nubi())
	_cielo.set_shader_parameter(&"fase_luna", _fase_luna())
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
	for nome: String in ["zenit", "orizzonte", "orizzonte_sole", "antisole", "nube_luce", "nube_ombra", "sole_dir", "luna_dir", "sole_vis", "notte", "copertura", "velatura", "squarcio"]:
		_cielo.set_shader_parameter(nome, t[nome])
	# il disco e l'alone hanno il colore del sole, anche quando la luce accesa è la luna
	var basso := smoothstep(0.0, 0.35, Ambiente.alto)
	_cielo.set_shader_parameter(&"sole_colore", Color("ff7a30").lerp(Color("fff0d0"), basso))
	_cielo.set_shader_parameter(&"deriva", _deriva)
	_cielo.set_shader_parameter(&"pioggia", 1.0 if Ambiente.tempo == &"pioggia" else 0.0)
	_cielo.set_shader_parameter(&"terra", Color("17181f").lerp(Color("8c7254"), Ambiente.giorno_k).lerp(Color("8a5c48"), Ambiente.crepuscolo_k * 0.5))
	_aggiorna_luce(t)
	_aggiorna_aria(t)


func _aggiorna_luce(t: Dictionary) -> void:
	var di_giorno := Ambiente.alto > -0.04
	var dir := Ambiente.sole_dir if di_giorno else Ambiente.luna_dir
	# la luna bassa dà solo ombre a scalini: la si tiene più alta
	dir.y = maxf(dir.y, ALTEZZA_MINIMA_LUCE if di_giorno else 0.45)
	_luce.basis = Basis.looking_at(-dir.normalized())
	_luce.light_color = t.luce
	var energia: float = t.energia
	# al passaggio fra sole e luna la luce passa per lo zero, così il cambio di direzione non si vede
	energia *= smoothstep(0.0, 0.05, absf(Ambiente.alto + 0.04))
	_luce.light_energy = energia
	_luce.visible = energia > 0.01
	_luce.shadow_opacity = 0.86 - 0.55 * float(t.velatura)


func _aggiorna_aria(t: Dictionary) -> void:
	var e := _mondo.environment
	# l'ambiente è per la maggior parte il cielo, con un riempimento chiaro e azzurrino perché le ombre non si chiudano
	# al crepuscolo il riempimento si scalda di più: la calce in ombra prende il color pesca, non il grigio
	var dorata := Ambiente.crepuscolo_k * (1.0 - float(t.velatura))
	e.ambient_light_color = (t.zenit as Color).lerp(t.orizzonte, 0.5).lerp(Color("fff1dc").lerp(Color("ffb47a"), dorata), 0.35 + 0.3 * dorata)
	# di notte il riempimento è freddo ma poco saturo (la calce resta calce, non blu elettrico); al crepuscolo
	# tiene il viola del cielo, poi si spegne piano fino alla notte fonda
	var notturno := Color("6a5e86").lerp(Color("58627c"), smoothstep(0.25, 0.65, -Ambiente.alto))
	e.ambient_light_color = e.ambient_light_color.lerp(notturno, Ambiente.notte_k)
	e.ambient_light_sky_contribution = lerpf(0.55 - 0.25 * dorata, 0.3, Ambiente.notte_k)
	# di giorno meno riempimento, così la calce tiene la grana; di notte di più, o fuori non si vede la nonna
	e.ambient_light_energy = t.ambiente * lerpf(lerpf(0.6, 0.8, Ambiente.crepuscolo_k), 1.0 + 1.3 * float(t.velatura), Ambiente.notte_k)
	e.tonemap_exposure = t.esposizione
	var velo: float = t.velatura
	var nebbia: Color = (t.orizzonte as Color).lerp(t.orizzonte_sole, 0.3 * Ambiente.crepuscolo_k)
	e.fog_light_color = nebbia
	# estate afosa e lontano chiaro, inverno e primavera tersi
	var afa: float = {&"estate": 0.75, &"autunno": 0.7, &"inverno": 1.2}.get(Ambiente.stagione, 1.0)
	e.fog_depth_begin = lerpf(28.0, 10.0, velo) * afa
	e.fog_depth_end = lerpf(520.0, 260.0, velo) * afa
	e.fog_sun_scatter = 0.25 * Ambiente.crepuscolo_k * (1.0 - velo)
	e.adjustment_saturation = 1.14 - 0.16 * velo - 0.24 * Ambiente.notte_k - 0.05 * Ambiente.crepuscolo_k
	e.glow_intensity = lerpf(0.35, 0.7, Ambiente.lampade_k)


func _qualita() -> void:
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
