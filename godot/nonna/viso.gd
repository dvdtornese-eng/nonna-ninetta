extends RefCounted
## Il viso vivo: batte le palpebre ogni tanto e muove la bocca quando la voce si sente. Senza voce (o col movimento
## ridotto) la bocca resta ferma. Il disegno è di `viso.gdshader`.

const SHADER := preload("res://nonna/viso.gdshader")
const MAPPA := "res://nonna/viso_uv.png"  ## si apre con load: arriva col pacco della nonna
const CHIUDE_S := 0.07
const RESTA_S := 0.04
const APRE_S := 0.11

var palpebre := 0.0
var bocca := 0.0

var _materiali: Array[ShaderMaterial] = []
var _prossimo := 2.0  ## s al prossimo battito
var _battito := -1.0  ## s dentro il battito, −1 = occhi aperti
var _fisso := false  ## le prove lo tengono fermo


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
			m.set_surface_override_material(i, nuovo)
			_materiali.append(nuovo)


## Ferma il viso su due valori (prove e foto); con un numero negativo torna a muoversi
func forza(occhi: float, labbra: float = 0.0) -> void:
	_fisso = occhi >= 0.0
	if _fisso:
		palpebre = occhi
		bocca = labbra
		_scrivi()


## voce: volume 0..1 di quello che si sta sentendo (0 = nessuna voce)
func avanza(dt: float, voce: float, calmo: bool) -> void:
	if _fisso:
		return
	var prima := Vector2(palpebre, bocca)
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
	var meta := 0.0 if calmo else clampf(voce * 1.25, 0.0, 1.0)
	bocca = lerpf(bocca, meta, 1.0 - exp(-dt * 22.0))
	if bocca < 0.02 and meta == 0.0:
		bocca = 0.0
	if Vector2(palpebre, bocca) != prima:
		_scrivi()


static func _quanto_chiusi(t: float) -> float:
	if t < 0.0:
		return 0.0
	if t < CHIUDE_S:
		return smoothstep(0.0, CHIUDE_S, t)
	return 1.0 - smoothstep(CHIUDE_S + RESTA_S, CHIUDE_S + RESTA_S + APRE_S, t)


func _scrivi() -> void:
	for m in _materiali:
		m.set_shader_parameter(&"palpebre", palpebre)
		m.set_shader_parameter(&"bocca", bocca)
