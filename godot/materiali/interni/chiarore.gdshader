// La luce sommata della porta vista da fuori (arco, vano e soglia in una maglia sola): come l'alone, ma la forza di
// ogni pezzo sta nel colore dei vertici (R) e `forza` segue l'accensione delle lampade.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
uniform vec3 colore : source_color = vec3(1.0, 0.55, 0.2);
uniform float forza = 1.0;
void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float a = pow(clamp(1.0 - r, 0.0, 1.0), 2.2);
	ALBEDO = colore * a * forza * COLOR.r;
}
