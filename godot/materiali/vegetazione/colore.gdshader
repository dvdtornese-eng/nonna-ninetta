shader_type spatial;
// Frutti, ortaggi, fiori e terra smossa: il colore sta nel vertice (sRGB) e l'alfa dice quanto è ruvido (lucidi i
// pomodori e le melanzane, opaca la terra). Fermi, più scuri e lucidi con la pioggia.
render_mode cull_disabled;
#include "comune.gdshaderinc"

uniform float cielo = 0.08;

varying vec3 v_p;

void vertex() {
	v_p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float h31(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

// rumore morbido: le chiazze di terra più umida e più secca, che restano anche da lontano
float rumore(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec2 a = vec2(h31(vec3(i, 1.0)), h31(vec3(i + vec2(1.0, 0.0), 1.0)));
	vec2 b = vec2(h31(vec3(i + vec2(0.0, 1.0), 1.0)), h31(vec3(i + vec2(1.0), 1.0)));
	return mix(mix(a.x, a.y, f.x), mix(b.x, b.y, f.x), f.y);
}

void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	// la terra (alfa 1) ha le zolle: chiazze morbide di pochi centimetri, che si spengono con la distanza (a celle
	// nette, da vicino, pareva un mosaico di quadretti)
	if (COLOR.a > 0.97) {
		vec3 q = v_p * 38.0;
		float lontano = clamp(length(fwidth(q)) * 0.6, 0.0, 1.0);
		float zolla = rumore(q.xz + q.y * 0.6) * 0.65 + rumore(q.xz * 2.7 + 17.0) * 0.35;
		c *= mix(0.3 + 1.45 * zolla, 1.03, lontano) * (0.72 + 0.56 * rumore(v_p.xz * 7.0));
	}
	ALBEDO = bagna_colore(c);
	ROUGHNESS = mix(clamp(COLOR.a, 0.15, 0.95), 0.2, bagnato);
	SPECULAR = 0.25;
	EMISSION = ALBEDO * cielo * ora_giorno;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
