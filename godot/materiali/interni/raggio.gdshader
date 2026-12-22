// Il fascio di sole (o di luna) che entra da una finestra: un volume leggero sommato alla luce.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
global uniform float tempo_mondo;
uniform vec3 colore : source_color = vec3(1.0, 0.9, 0.7);
uniform float forza = 0.2;
varying vec3 mondo;
void vertex() { mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float h(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float n(vec2 p) {
	vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	// UV.x attorno alla finestra (bordi morbidi ai lati di ogni faccia), UV.y lungo il fascio
	float bordo = smoothstep(0.0, 0.5, UV.x) * smoothstep(1.0, 0.5, UV.x);
	float lungo = smoothstep(0.0, 0.1, UV.y) * (1.0 - smoothstep(0.15, 1.0, UV.y));
	float venature = 0.65 + 0.7 * n(vec2(mondo.x * 6.0 + mondo.y * 2.0, tempo_mondo * 0.08));
	// vicino alla camera sparisce (niente «lastra» che taglia lo schermo)
	float vicino = smoothstep(0.4, 1.6, -VERTEX.z);
	// le facce viste di taglio non devono diventare righe
	vec3 n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	float taglio = smoothstep(0.08, 0.45, abs(dot(n, VIEW)));
	// COLOR.r: quanto è forte il fascio di questa apertura (stanno tutte in una maglia sola)
	ALBEDO = colore * forza * COLOR.r * bordo * lungo * venature * vicino * taglio;
}
