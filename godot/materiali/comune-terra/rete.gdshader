shader_type spatial;
render_mode cull_disabled, depth_draw_never, blend_mix, specular_disabled;
// La rete stesa sotto gli ulivi per la raccolta: maglie fitte verdi, un orlo più pieno. UV in metri dal centro,
// UV2.x = quanto si è vicini al bordo. Da lontano le maglie si fondono in un velo (niente sfarfallio).
#include "res://materiali/comune-terra/terra_comune.gdshaderinc"

void fragment() {
	vec2 p = UV * 9.0 + 0.35 * sin(UV.yx * 3.1);
	vec2 d = abs(fract(p) - 0.5);
	float passo = max(fwidth(p.x), fwidth(p.y));
	float filo = smoothstep(0.38 - passo, 0.38 + passo, max(d.x, d.y));
	filo = mix(filo, 0.4, smoothstep(0.25, 0.7, passo));
	float orlo = smoothstep(0.9, 0.95, UV2.x);
	float pieghe = texture(rumore, UV / 2.7).g;
	vec3 c = vec3(0.095, 0.175, 0.11) * (0.5 + 1.0 * pieghe);  // verde spento, non un tappeto
	ALBEDO = notturno(c);
	ROUGHNESS = 1.0;
	ALPHA = clamp(0.12 + 0.6 * filo + orlo * 0.45 + (pieghe - 0.5) * 0.35, 0.0, 0.9);
}
