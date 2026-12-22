// I granelli di polvere che galleggiano nei fasci di luce: un MultiMesh di quadratini, mossi nello shader.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
global uniform float tempo_mondo;
uniform float forza = 0.6;
uniform vec3 colore : source_color = vec3(1.0, 0.92, 0.75);
void vertex() {
	float s = float(INSTANCE_ID);
	vec3 centro = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	centro += vec3(sin(tempo_mondo * 0.21 + s * 1.7), sin(tempo_mondo * 0.13 + s * 2.9), cos(tempo_mondo * 0.17 + s)) * 0.07;
	vec3 dx = INV_VIEW_MATRIX[0].xyz, dy = INV_VIEW_MATRIX[1].xyz;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(centro + (dx * VERTEX.x + dy * VERTEX.y), 1.0);
	COLOR.a = 0.5 + 0.5 * sin(tempo_mondo * 0.9 + s * 12.3);
}
void fragment() {
	float a = clamp(1.0 - length(UV - 0.5) * 2.0, 0.0, 1.0);
	ALBEDO = colore * a * a * forza * COLOR.a * smoothstep(0.3, 1.0, -VERTEX.z);
}
