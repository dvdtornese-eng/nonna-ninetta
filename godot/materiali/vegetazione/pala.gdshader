shader_type spatial;
// Le pale del fico d'India: verde cereo con macchie, le areole in fila (un batuffolo chiaro con tre spine) disegnate
// con la matematica (UV in metri), ferme, lucide con la pioggia. Il colore di ogni pala sta nel vertice (sRGB) e
// l'alfa dice quanto è fresca: dove scende, la pelle diventa legno (il piede, le giunture).
render_mode cull_disabled;
#include "comune.gdshaderinc"

uniform vec2 lod_entra = vec2(-2.0, -1.0);
uniform vec2 lod_esce = vec2(100000.0, 100001.0);
uniform vec3 occhio = vec3(0.0);

const vec2 PASSO = vec2(0.078, 0.064); // m fra un'areola e l'altra

varying float v_in;
varying float v_out;

void vertex() {
	float d = distance(occhio, MODEL_MATRIX[3].xyz + vec3(0.0, 1.5, 0.0));
	v_in = lod_entra.y > lod_entra.x && lod_entra.x >= 0.0 ? smoothstep(lod_entra.x, lod_entra.y, d) : 1.01;
	v_out = smoothstep(lod_esce.x, lod_esce.y, d);
}

float h21(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453);
}

float rumore(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0)), f.x), f.y);
}

void fragment() {
	float r = ign(FRAGCOORD.xy);
	if (r >= v_in || r < v_out) {
		discard;
	}
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	float macchie = rumore(UV * 11.0) * 0.65 + rumore(UV * 37.0) * 0.35;
	c *= 0.84 + 0.32 * macchie;
	// la patina cerosa: a chiazze più azzurra e chiara
	c = mix(c, vec3(dot(c, vec3(0.3, 0.55, 0.15))) * vec3(0.96, 1.1, 1.08), 0.18 + 0.45 * smoothstep(0.55, 0.85, rumore(UV * 5.0 + 7.0)));
	vec2 g = UV / PASSO;
	g.x += 0.5 * mod(floor(g.y), 2.0);
	vec2 f = (fract(g) - 0.5) * PASSO;
	float d = length(f);
	float px = max(fwidth(UV.x), fwidth(UV.y));
	float vicino = 1.0 - smoothstep(0.006, 0.02, px); // da lontano i punti si perdono nella tinta
	float alone = 1.0 - smoothstep(0.009, 0.016 + px, d);
	float punto = 1.0 - smoothstep(0.005, 0.005 + px, d);
	float ang = atan(f.y, f.x) * 1.5 + h21(floor(g)) * 6.0;
	float spina = (1.0 - smoothstep(0.011, 0.017, d)) * smoothstep(0.965, 0.995, abs(cos(ang))) * step(0.45, h21(floor(g) + 3.0));
	c = mix(c, c * 0.68, alone * vicino * 0.5);
	c = mix(c, vec3(0.42, 0.33, 0.15), punto * vicino * 0.9);
	c = mix(c, vec3(0.68, 0.63, 0.45), spina * vicino * 0.6);
	// il legno: screpolature lunghe grigio-brune, a macchie dove la pelle è ancora mezza verde
	float legno = smoothstep(0.1, 0.9, (1.0 - COLOR.a) * 1.25 - rumore(UV * 23.0) * 0.35);
	float fibre = rumore(UV * vec2(95.0, 17.0)) * 0.65 + rumore(UV * 41.0) * 0.35;
	c = mix(c, vec3(0.30, 0.25, 0.17) * (0.5 + 1.0 * fibre), legno);
	ALBEDO = bagna_colore(c);
	ROUGHNESS = mix(mix(0.74, 0.92, legno), 0.3, bagnato);
	SPECULAR = 0.18;
	BACKLIGHT = c * vec3(0.16, 0.2, 0.06) * (1.0 - legno);
	EMISSION = ALBEDO * 0.08 * ora_giorno;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
