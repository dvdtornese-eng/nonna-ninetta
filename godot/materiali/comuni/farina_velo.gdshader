shader_type spatial;
// Il velo di farina sulla spianatoia (materiale `farina_velo` del modello della nonna): era una chiazza chiara dal
// contorno netto, come un foglio di carta. Ora è spolverata: grana fitta, qualche grumo e il bordo che si perde.
// Il disco è un ventaglio irregolare col centro nell'origine: le misure sono in raggi (0 al centro, 1 al bordo).
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform sampler2D rumore : filter_linear_mipmap, repeat_enable;  // R largo, G medio, B fine, A altro

varying float v_raggio;
varying vec2 v_qui;

void vertex() {
	v_raggio = step(0.001, length(VERTEX.xz));
	v_qui = VERTEX.xz;
}

void fragment() {
	float grana = texture(rumore, v_qui * 3.1).b;
	float chiazze = texture(rumore, v_qui * 1.3 + 0.4).g;
	float bordo = smoothstep(1.0, 0.35, v_raggio + (chiazze - 0.5) * 0.7);
	float grumi = smoothstep(0.6, 0.78, texture(rumore, v_qui * 6.7 + 0.13).b);
	ALBEDO = vec3(0.86, 0.84, 0.78);
	ROUGHNESS = 0.95;
	SPECULAR = 0.05;
	ALPHA = bordo * clamp(0.04 + 0.75 * smoothstep(0.35, 0.72, grana) * (0.4 + chiazze) + 0.5 * grumi, 0.0, 0.85);
}
