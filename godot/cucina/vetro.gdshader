// Vetro di bicchieri, vasi e bottiglie: trasparente in mezzo, scuro sui bordi e con due riflessi in piedi,
// perché sul legno chiaro si veda bene la forma.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back;

uniform vec3 colore : source_color = vec3(0.55, 0.74, 0.70);

varying vec3 locale;

void vertex() {
	locale = VERTEX;
}

void fragment() {
	float bordo = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 1.4);
	float a = atan(locale.x, locale.z);
	float riflesso = smoothstep(0.2, 0.02, abs(a + 0.75)) + 0.5 * smoothstep(0.1, 0.02, abs(a - 1.0));
	ALBEDO = mix(mix(colore, colore * 0.3, smoothstep(0.35, 0.9, bordo)), vec3(1.0), clamp(riflesso, 0.0, 1.0));
	ALPHA = clamp(0.24 + bordo * 0.7 + riflesso * 0.55, 0.0, 0.93);
	ROUGHNESS = 0.06;
	EMISSION = vec3(riflesso * 0.22);
}
