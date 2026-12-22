shader_type spatial;
// Il pozzo e la pila: pietra leccese con l'ombra nei vertici, il piede con la terra e il muschio, scura se piove.
#include "res://materiali/comune-terra/terra_comune.gdshaderinc"

uniform sampler2D pietra : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pietra_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

varying vec3 v_mondo;
varying vec3 v_nor;

void vertex() {
	v_mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_nor = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 c = texture(pietra, UV).rgb * COLOR.rgb;
	vec3 nn = abs(normalize(v_nor));
	// proiettato sui due lati verticali: di sbieco il rumore faceva fasce diagonali sulla vera
	vec4 r = mix(texture(rumore, v_mondo.xy / 2.3), texture(rumore, v_mondo.zy / 2.3 + 0.5), nn.x / max(nn.x + nn.z, 0.001));
	c *= (0.86 + 0.28 * r.g) * vec3(0.97, 0.93, 0.84);
	float h = v_mondo.y - quota_suolo(v_mondo.xz) + (r.b - 0.5) * 0.1;
	float piede = 1.0 - smoothstep(0.04, 0.45, h);
	c = mix(c, c * vec3(0.62, 0.47, 0.33), piede * 0.7);
	float nord = smoothstep(-0.1, 0.8, -normalize(v_nor).z);
	c = mix(c, vec3(0.05, 0.075, 0.012), nord * (0.35 + 0.65 * piede) * smoothstep(0.55, 0.75, r.r) * 0.6);
	c *= 1.0 - 0.3 * bagnato;
	ALBEDO = notturno(c);
	ROUGHNESS = mix(0.88, 0.4, bagnato * 0.8);
	SPECULAR = 0.25;
	EMISSION = notturno(c) * vec3(0.004, 0.008, 0.018) * ora_notte;
	NORMAL_MAP = texture(pietra_n, UV).rgb;
}
