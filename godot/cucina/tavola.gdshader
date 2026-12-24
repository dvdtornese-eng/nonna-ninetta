// La tavola della fine ricetta sullo schermo: angoli tondi e l'ombra in cima (tiene l'occhio sul piatto e fa leggere
// il titolo). Tutto nello stesso disegno: ritagliare con un riquadro costava un buffer in più e due chiamate.
shader_type canvas_item;

uniform vec2 lato = vec2(360.0, 324.0);
uniform float raggio = 18.0;
uniform vec3 notte : source_color = vec3(0.11, 0.05, 0.02);

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float d = distance(UV, vec2(0.5, 0.67)) / 0.74;
	float ombra = d < 0.74 ? 0.55 * clamp((d - 0.46) / 0.28, 0.0, 1.0) : mix(0.55, 0.88, clamp((d - 0.74) / 0.26, 0.0, 1.0));
	c.rgb = mix(c.rgb, notte, ombra);
	vec2 p = abs(UV * lato - lato * 0.5) - (lato * 0.5 - raggio);
	c.a = clamp(0.5 - (length(max(p, vec2(0.0))) - raggio), 0.0, 1.0);
	COLOR = c;
}
