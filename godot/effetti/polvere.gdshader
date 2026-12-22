shader_type spatial;
// Pulviscolo nell'aia: granelli che galleggiano piano e brillano quando il sole è basso. INSTANCE_CUSTOM a caso.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;

global uniform float tempo_mondo;
global uniform vec3 vento;
global uniform float ora_crepuscolo;

uniform float forza = 0.5;
uniform vec3 colore : source_color = vec3(1.0, 0.86, 0.6);

varying float a_;

void vertex() {
	vec4 d = INSTANCE_CUSTOM;
	float t = tempo_mondo;
	vec3 p = MODEL_MATRIX[3].xyz;
	p += vec3(sin(t * (0.11 + d.x * 0.12) + d.y * 30.0), sin(t * (0.17 + d.y * 0.13) + d.z * 30.0) * 0.5,
		cos(t * (0.09 + d.z * 0.12) + d.x * 30.0)) * 0.7 + vento * sin(t * 0.13 + d.w * 6.0) * 0.5;
	vec4 vista = VIEW_MATRIX * vec4(p, 1.0);
	float m = max(0.012 + d.w * 0.016, -vista.z * 0.0025);
	POSITION = PROJECTION_MATRIX * vec4(vista.xyz + vec3(VERTEX.xy * m, 0.0), 1.0);
	float luccica = 0.55 + 0.45 * sin(t * (0.7 + d.x) + d.w * 40.0);
	a_ = luccica * (0.6 + ora_crepuscolo) * smoothstep(0.5, 2.0, -vista.z) * (1.0 - smoothstep(12.0, 20.0, -vista.z));
}

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	ALBEDO = colore * max(0.0, 1.0 - r * r) * a_ * forza;
}
