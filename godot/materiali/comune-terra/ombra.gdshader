shader_type spatial;
render_mode unshaded, depth_draw_never, blend_mix, cull_back, shadows_disabled;
// L'ombra di contatto: scura al centro, sfuma ai bordi; un poco squadrata, come il piede delle cose.

void fragment() {
	vec2 p = abs(UV - 0.5) * 2.0;
	float d = pow(pow(p.x, 3.0) + pow(p.y, 3.0), 1.0 / 3.0);
	ALBEDO = vec3(0.045, 0.028, 0.016);
	ALPHA = 0.72 * (1.0 - smoothstep(0.35, 1.0, d));
}
