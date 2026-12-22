class_name OmbraContatto
extends MeshInstance3D
## L'ombra morbida ai piedi di chi sta in casa: le lampade non fanno ombre (costano troppo in WebGL2),
## così nonna e gatto non sembrano sospesi. Segue un nodo restando sul pavimento.

const CODICE := "shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
void fragment() {
	float d = length(UV - 0.5) * 2.0;
	ALBEDO = vec3(0.05, 0.03, 0.02);
	// un nucleo scuro sotto i piedi e un alone che sfuma: si vede anche sul pavimento chiaro a mezzogiorno
	ALPHA = clamp(0.52 * (1.0 - smoothstep(0.15, 1.0, d)) + 0.3 * (1.0 - smoothstep(0.0, 0.5, d)), 0.0, 1.0);
}"

static var _materiale: ShaderMaterial

var chi: Node3D
var pavimento := 0.0  ## quota globale del pavimento


func _init(segui: Node3D, raggio: float, quota: float) -> void:
	chi = segui
	pavimento = quota
	if _materiale == null:
		var s := Shader.new()
		s.code = CODICE
		_materiale = ShaderMaterial.new()
		_materiale.shader = s
	var p := PlaneMesh.new()
	p.size = Vector2.ONE * raggio * 2.0
	mesh = p
	material_override = _materiale
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	top_level = true


func _process(_delta: float) -> void:
	var si := is_instance_valid(chi) and chi.is_visible_in_tree() and absf(chi.global_position.y - pavimento) < 1.0
	visible = si
	if si:
		global_position = Vector3(chi.global_position.x, pavimento + 0.008, chi.global_position.z)
