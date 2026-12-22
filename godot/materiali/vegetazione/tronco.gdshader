shader_type spatial;
// Corteccia (e pale dei fichi d'India): ferma, con il rilievo, un poco di cielo sotto la chioma, bagnata con la pioggia.
render_mode cull_disabled;
#include "comune.gdshaderinc"

uniform sampler2D colore : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rilievo : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec3 tinta : source_color = vec3(1.0);
uniform float forza_rilievo = 1.0;
uniform float ruvido = 0.93;
uniform float cielo = 0.10;
uniform vec2 lod_entra = vec2(-2.0, -1.0);
uniform vec2 lod_esce = vec2(100000.0, 100001.0);
uniform vec3 occhio = vec3(0.0);

varying float v_in;
varying float v_out;

void vertex() {
	float d = distance(occhio, MODEL_MATRIX[3].xyz + vec3(0.0, 1.5, 0.0));
	v_in = lod_entra.y > lod_entra.x && lod_entra.x >= 0.0 ? smoothstep(lod_entra.x, lod_entra.y, d) : 1.01;
	v_out = smoothstep(lod_esce.x, lod_esce.y, d);
}

void fragment() {
	float r = ign(FRAGCOORD.xy);
	if (r >= v_in || r < v_out) {
		discard;
	}
	vec3 c = texture(colore, UV).rgb * tinta;
	ALBEDO = bagna_colore(c);
	NORMAL_MAP = texture(rilievo, UV).rgb;
	NORMAL_MAP_DEPTH = forza_rilievo;
	ROUGHNESS = mix(ruvido, 0.3, bagnato);
	SPECULAR = mix(0.2, 0.5, bagnato);
	EMISSION = ALBEDO * cielo * ora_giorno;
}
