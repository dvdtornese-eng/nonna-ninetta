shader_type spatial;
// Le lucciole: un quadratino che guarda la camera, vaga piano attorno al suo posto e si accende a impulsi
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;

global uniform float tempo_mondo;

uniform float forza = 1.0;

varying float luce;

void vertex() {
	vec4 d = INSTANCE_CUSTOM;
	float t = tempo_mondo;
	vec3 p = vec3(
		sin(t * (0.23 + d.y * 0.2) + d.x * 30.0) * 0.9 + sin(t * 0.61 + d.z * 20.0) * 0.3,
		sin(t * (0.37 + d.z * 0.2) + d.x * 12.0) * 0.35,
		cos(t * (0.19 + d.x * 0.2) + d.y * 25.0) * 0.9 + cos(t * 0.53 + d.x * 7.0) * 0.3);
	// lampo: acceso per poco, spento a lungo
	float ciclo = fract(t * (0.22 + d.w * 0.2) + d.x * 7.0);
	luce = smoothstep(0.0, 0.12, ciclo) * (1.0 - smoothstep(0.2, 0.55, ciclo));
	vec3 centro = (MODEL_MATRIX * vec4(p, 1.0)).xyz;
	vec3 occhio = (VIEW_MATRIX * vec4(centro, 1.0)).xyz;
	// mai più piccola di un punto e mezzo, anche da lontano
	float misura = clamp(-occhio.z * 0.016, 0.07, 0.42);
	// una che passa davanti al naso non diventa un faro
	luce *= smoothstep(0.8, 3.0, -occhio.z);
	POSITION = PROJECTION_MATRIX * vec4(occhio + vec3(VERTEX.xy * misura, 0.0), 1.0);
}

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float a = exp(-r * r * 12.0) * 1.6 + max(0.0, 1.0 - r) * 0.25;
	ALBEDO = vec3(0.75, 1.0, 0.3) * a * luce * forza;
}
