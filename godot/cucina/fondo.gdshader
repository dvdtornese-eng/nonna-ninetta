shader_type spatial;
// La masseria fuori fuoco dietro il lavoro. Sta in scena (non sopra il disegno): così mani e braccia le passano
// davanti invece di sbiadire. La foto è stesa sullo schermo, in alto, come una quinta.
render_mode unshaded, depth_draw_never, fog_disabled, shadows_disabled, cull_disabled;

uniform sampler2D foto : source_color, filter_linear, repeat_disable;
uniform float quanto = 0.36;  // quanta altezza dello schermo prende
uniform float velo = 1.0;     // entra piano

void fragment() {
	vec2 sta = vec2(VIEWPORT_SIZE.x, VIEWPORT_SIZE.y * quanto);
	vec2 misura = vec2(textureSize(foto, 0));
	// riempie il suo riquadro tagliando ciò che avanza
	vec2 vede = sta / (misura * max(sta.x / misura.x, sta.y / misura.y));
	vec4 c = texture(foto, (vec2(SCREEN_UV.x, SCREEN_UV.y / quanto) - 0.5) * vede + 0.5);
	ALBEDO = c.rgb;
	ALPHA = c.a * velo * (1.0 - step(quanto, SCREEN_UV.y));
}
