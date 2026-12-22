shader_type spatial;
// Il vetro della lanterna: di giorno un velo chiaro, acceso diventa ambra che supera il bianco
render_mode unshaded, blend_mix, depth_draw_never, cull_back;

uniform float accesa = 0.0;

void fragment() {
	float orlo = 1.0 - abs(dot(NORMAL, VIEW));
	ALBEDO = mix(vec3(0.5, 0.55, 0.55), vec3(1.5, 0.78, 0.28), accesa);
	ALPHA = mix(0.18 + orlo * 0.3, 0.42 + orlo * 0.25, accesa);
}
