shader_type spatial;
// Muretti a secco lontani: pietre suggerite da celle di rumore nel mondo, niente tessiture.
#include "comune.gdshaderinc"

varying vec3 v_p;
varying vec3 v_n;

void vertex() {
	v_p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_n = mat3(MODEL_MATRIX) * NORMAL;
}

float h31(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

void fragment() {
	vec3 q = v_p * vec3(3.6, 5.2, 3.6);
	q.x += floor(q.y) * 0.5;
	vec3 i = floor(q);
	vec3 f = fract(q) - 0.5;
	float fuga = smoothstep(0.34, 0.5, max(abs(f.y), max(abs(f.x), abs(f.z)) * 0.9));
	float lontano = clamp(length(fwidth(q)) * 0.8, 0.0, 1.0);
	float k = h31(i);
	vec3 c = mix(vec3(0.24, 0.18, 0.12), vec3(0.55, 0.46, 0.33), k);
	c *= 1.0 - 0.55 * fuga * (1.0 - lontano);
	c = mix(c, vec3(0.37, 0.3, 0.21), lontano * 0.8);
	c *= 0.7 + 0.45 * clamp(v_p.y * 1.2, 0.0, 1.0);
	ALBEDO = bagna_colore(c);
	ROUGHNESS = mix(0.95, 0.4, bagnato);
	SPECULAR = 0.15;
	EMISSION = ALBEDO * 0.08 * ora_giorno;
}
