// La macchia di sole (o di luna) sul pavimento, col profilo della finestra e la crociera del telaio.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
uniform vec3 colore : source_color = vec3(1.0, 0.85, 0.6);
uniform float forza = 0.3;
void fragment() {
	vec2 p = UV;
	float a = smoothstep(0.0, 0.12, p.x) * smoothstep(1.0, 0.88, p.x) * smoothstep(0.0, 0.14, p.y) * smoothstep(1.0, 0.86, p.y);
	// COLOR.g: la crociera del telaio (1 alle finestre, 0 alla porta)
	float telaio = 1.0 - COLOR.g * max(1.0 - smoothstep(0.015, 0.05, abs(p.x - 0.5)), 1.0 - smoothstep(0.015, 0.05, abs(p.y - 0.5))) * 0.75;
	ALBEDO = colore * a * telaio * forza;
}
