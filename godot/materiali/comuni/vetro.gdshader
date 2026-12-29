shader_type spatial;
// I bicchieri (materiale `vetro` del modello della nonna): di un grigio lattiginoso parevano di carta. Ora il vetro
// si legge dall'orlo: in mezzo quasi niente, ai fianchi e sul bordo un riflesso netto, appena verde.
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

void fragment() {
	float fianco = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.0);
	ALBEDO = mix(vec3(0.5, 0.68, 0.62), vec3(0.9, 0.97, 0.95), fianco);
	ROUGHNESS = 0.06;
	SPECULAR = 0.5;
	ALPHA = clamp(0.07 + 0.6 * fianco, 0.0, 0.7);
}
