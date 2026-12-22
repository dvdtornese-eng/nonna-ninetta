shader_type spatial;
render_mode cull_disabled;
// La scogliera: calcare chiaro in alto, scuro e con le alghe dove batte il mare.
#include "res://materiali/comune-terra/terra_comune.gdshaderinc"

uniform sampler2D pietre : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pietre_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

varying vec3 v_mondo;
varying vec3 v_nor;

void vertex() {
	v_mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_nor = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 n = abs(normalize(v_nor));
	vec3 tb = n * n * n;
	tb /= tb.x + tb.y + tb.z;
	vec2 tx = v_mondo.zy / 3.0, ty = v_mondo.xz / 3.0, tz = v_mondo.xy / 3.0;
	vec3 c = texture(pietre, tx).rgb * tb.x + texture(pietre, ty).rgb * tb.y + texture(pietre, tz).rgb * tb.z;
	vec4 r = texture(rumore, vec2(v_mondo.x + v_mondo.z, v_mondo.y * 2.0) / 13.0);
	// strati di calcare: fasce orizzontali appena diverse
	float strato = texture(rumore, vec2(v_mondo.x / 60.0, v_mondo.y / 1.9)).a;
	c = c * (0.85 + 0.3 * r.r) * (0.9 + 0.2 * strato) * vec3(1.6, 1.42, 1.12) + vec3(0.06, 0.047, 0.028);
	// la riga del mare (−2,85): fascia scura bagnata, sopra un bordo verde di alghe
	float h = v_mondo.y + 2.85 + (r.g - 0.5) * 0.5;
	c *= mix(0.45, 1.0, smoothstep(0.25, 0.7, h));
	c = mix(c, vec3(0.04, 0.06, 0.02), (1.0 - smoothstep(0.15, 0.5, abs(h - 0.42))) * 0.55);
	c *= 1.0 - 0.3 * bagnato;
	ALBEDO = c;
	ROUGHNESS = mix(0.45, 0.95, smoothstep(0.3, 0.9, h));
	SPECULAR = 0.3;
	EMISSION = c * vec3(0.004, 0.008, 0.018) * ora_notte;
	NORMAL_MAP = (texture(pietre_n, ty).rgb * tb.y + texture(pietre_n, tz).rgb * (tb.x + tb.z));
}
