shader_type spatial;
// Macchia morbida a terra sotto gli alberi: allungata dalla parte opposta al sole, rotta da piccoli buchi di luce.
// Con la scala Y quasi nulla (vasi, agavi) è invece un'ombra di contatto: tonda, piena, ferma sotto il piede.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
global uniform float tempo_mondo;
global uniform vec3 vento;

uniform vec2 allunga = vec2(0.0); // dove cade l'ombra, in metri per metro d'altezza
uniform float quanto = 0.4;
uniform vec2 sfuma = vec2(-1.0, 0.0); // da che distanza comincia (vicino c'è l'ombra vera)

varying vec2 v_q;
varying vec3 v_w;
varying float v_k;
varying flat float v_contatto;

void vertex() {
	vec3 base = MODEL_MATRIX[3].xyz;
	vec2 sc = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[2].xyz));
	v_q = VERTEX.xz * 2.0;
	v_contatto = 1.0 - step(0.05, length(MODEL_MATRIX[1].xyz));
	vec2 cade = allunga * (1.0 - v_contatto);
	float l = length(cade);
	vec2 d = l > 0.001 ? cade / l : vec2(1.0, 0.0);
	vec2 lato = vec2(-d.y, d.x);
	vec2 p = d * VERTEX.x * 2.0 * (1.0 + l * 0.45) + lato * VERTEX.z * 2.0;
	vec3 w = base + vec3(p.x * sc.x + cade.x * 1.3, 0.0, p.y * sc.x + cade.y * 1.3);
	v_w = w;
	float dist = distance(CAMERA_POSITION_WORLD, base);
	// da vicino c'è anche l'ombra vera: la macchia resta leggera, per il contatto del tronco
	v_k = (sfuma.x < 0.0 ? 1.0 : mix(0.5, 1.0, smoothstep(sfuma.x, sfuma.y, dist))) * (1.0 - 0.75 * smoothstep(50.0, 140.0, dist));
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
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
	float r = length(v_q);
	vec2 m = v_w.xz * 1.9 + vento.xz * sin(tempo_mondo * 1.1) * 0.22;
	float n = rumore(m) * 0.65 + rumore(m * 2.7) * 0.35;
	float a = (1.0 - smoothstep(0.35, 1.0, r + (n - 0.5) * 0.55)) * (0.7 + 0.5 * n);
	ALBEDO = vec3(0.012, 0.016, 0.035);
	ALPHA = clamp(a, 0.0, 1.0) * quanto * v_k;
	if (v_contatto > 0.5) {
		ALPHA = 0.66 * (1.0 - smoothstep(0.3, 1.0, r));
	}
}
