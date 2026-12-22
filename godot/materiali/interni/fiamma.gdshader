// Una lingua di fuoco: carta sempre rivolta alla camera (sull'asse verticale), disegnata da rumore che sale.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
uniform float tempo = 0.0;
uniform float forza = 1.0;
uniform float seme = 0.0;
void vertex() {
	vec3 centro = MODEL_MATRIX[3].xyz;
	vec3 alla = INV_VIEW_MATRIX[3].xyz - centro;
	alla.y = 0.0;
	vec3 f = normalize(alla + vec3(0.0001, 0.0, 0.0));
	vec3 dx = normalize(cross(vec3(0.0, 1.0, 0.0), f));
	float sx = length(MODEL_MATRIX[0].xyz), sy = length(MODEL_MATRIX[1].xyz);
	vec3 w = centro + dx * VERTEX.x * sx + vec3(0.0, VERTEX.y * sy, 0.0);
	// la punta ondeggia
	w += dx * sin(tempo * 5.3 + seme * 9.0) * 0.025 * (1.0 - UV.y);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
}
float h(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float n(vec2 p) {
	vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	vec2 p = vec2(UV.x, 1.0 - UV.y);
	float t = tempo + seme * 7.3;
	float d = n(vec2(p.x * 4.0 + seme * 5.0, p.y * 3.5 - t * 2.4)) * 0.6 + n(vec2(p.x * 9.0 - seme * 3.0, p.y * 7.0 - t * 3.9)) * 0.4;
	float x = abs((p.x - 0.5) * 2.0 + (d - 0.5) * 0.9 * p.y);
	float w = mix(0.8, 0.06, pow(p.y, 0.8)) * (0.7 + 0.4 * forza);
	float a = (1.0 - smoothstep(w * 0.35, w, x)) * smoothstep(0.0, 0.12, p.y) * (1.0 - smoothstep(0.2 + d * 0.55, 0.98, p.y / (0.7 + 0.3 * forza)));
	vec3 c = mix(vec3(0.9, 0.2, 0.02), vec3(1.0, 0.72, 0.28), smoothstep(0.45, 1.0, a) * (1.0 - p.y));
	ALBEDO = c * a * min(forza, 1.3);
	ALPHA = 1.0;
}
