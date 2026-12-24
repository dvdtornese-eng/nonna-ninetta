// Una lingua di fuoco sotto la pentola: carta rivolta alla camera sull'asse verticale, con la sagoma a goccia che si
// muove, l'anima chiara, la punta rossa e un filo d'azzurro alla radice.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

uniform float seme = 0.0;
uniform float mosso = 1.0;

varying float tempo;

void vertex() {
	tempo = TIME * mosso + seme * 7.3;
	vec3 centro = MODEL_MATRIX[3].xyz;
	vec3 alla = INV_VIEW_MATRIX[3].xyz - centro;
	alla.y = 0.0;
	vec3 f = normalize(alla + vec3(0.0001, 0.0, 0.0));
	vec3 dx = normalize(cross(vec3(0.0, 1.0, 0.0), f));
	float h = 1.0 - UV.y;
	// guizza: più alta e più bassa, e la punta va di lato
	float su = 1.0 + 0.16 * sin(tempo * 9.1) * sin(tempo * 4.3 + 1.0);
	vec3 w = centro + dx * (VERTEX.x + sin(tempo * 6.0 + h * 3.0) * 0.012 * h * h) + vec3(0.0, VERTEX.y * su, 0.0);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
}

float hash(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float rumore(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	float h = 1.0 - UV.y;
	float n = rumore(vec2(UV.x * 3.0 + seme * 11.0, h * 3.2 - tempo * 2.6)) * 0.65 + rumore(vec2(UV.x * 7.0, h * 7.0 - tempo * 4.4)) * 0.35;
	float x = abs((UV.x - 0.5) * 2.0 + (n - 0.5) * 0.9 * h);
	// larga in basso, a punta in cima
	float largo = 0.82 * pow(max(0.0, 1.0 - h), 0.8) * smoothstep(0.0, 0.16, h) + 0.04;
	// col rumore forte le punte si staccavano e parevano fiammelle sull'olio
	float cima = 1.0 - smoothstep(0.45, 0.9, h + (n - 0.5) * 0.22);
	float corpo = (1.0 - smoothstep(largo * 0.55, largo, x)) * cima * smoothstep(0.0, 0.14, h);
	float anima = (1.0 - smoothstep(0.0, largo * 0.55, x)) * (1.0 - smoothstep(0.12, 0.5, h)) * smoothstep(0.04, 0.2, h);
	vec3 c = mix(vec3(0.62, 0.08, 0.01), vec3(1.0, 0.42, 0.04), smoothstep(0.75, 0.2, h));
	c = mix(c, vec3(1.0, 0.82, 0.4), anima);
	c += vec3(0.05, 0.12, 0.45) * (1.0 - smoothstep(0.06, 0.24, h));
	ALBEDO = c * corpo * 0.92;
	ALPHA = 1.0;
}
