// Colore dell'erba: parte da quello del suolo disegnato nello stesso punto (stesse tessiture e stesse regole di
// materiali/terreno/suolo.gdshaderinc), così il piede si confonde con la terra e le stagioni vanno insieme.
global uniform float ora_notte;
uniform sampler2D s_prato : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D s_terra : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D rumore : filter_linear_mipmap, repeat_enable;
uniform float secco = 0.0; // estate 0,8 · autunno 0,4
uniform float fresco = 0.0; // primavera 1 · inverno 0,6

float chiaro_di(vec3 c) {
	return dot(c, vec3(0.3, 0.55, 0.15));
}

// il suolo sotto il piede (`prato` 0 terra … 1 prato) e la punta del filo, scelti una volta per ciuffo
void colori_erba(vec2 xz, float prato, float caso, out vec3 suolo, out vec3 punta) {
	vec4 medio = textureLod(rumore, xz / 37.0, 0.0);
	float largo = textureLod(rumore, xz / 190.0, 0.0).r;
	vec3 p = textureLod(s_prato, xz / 2.2, 7.0).rgb;
	float l = chiaro_di(p);
	p = mix(p, vec3(l) * vec3(2.0, 1.55, 0.8) + vec3(0.012, 0.01, 0.002), clamp(secco * (0.25 + medio.r * 1.1), 0.0, 1.0));
	p = mix(p, vec3(l) * vec3(0.98, 1.36, 0.55), min(fresco, 1.0) * (0.35 + 0.4 * medio.g) * step(0.8, fresco));
	vec3 t = textureLod(s_terra, xz / 2.5, 7.0).rgb * 0.85;
	suolo = mix(t, p, clamp(prato * 1.2, 0.0, 1.0)) * (0.9 + 0.22 * largo);
	// la punta: oro secco d'estate, verde tenero d'inverno e in primavera, mista d'autunno
	float s = chiaro_di(suolo);
	vec3 verde = mix(vec3(0.11, 0.18, 0.04), vec3(0.22, 0.3, 0.08), fract(caso * 5.3));
	verde = mix(verde, vec3(0.27, 0.26, 0.11), step(0.72, fract(caso * 7.7))); // qualche ciuffo olivastro: erba mista
	vec3 oro = mix(vec3(0.5, 0.34, 0.1), vec3(0.7, 0.55, 0.22), fract(caso * 3.7));
	float secchi = step(fract(caso * 11.0), secco * 1.08); // d'autunno metà ciuffi secchi e metà verdi
	punta = mix(verde, oro, secchi);
	punta = mix(punta, punta * (0.5 + 2.2 * s), 0.25);
}

vec3 notte_bagnato(vec3 c, float b) {
	c *= mix(1.0, 0.72, b);
	c = mix(c, vec3(chiaro_di(c)) * vec3(0.82, 0.92, 1.10), ora_notte * 0.75);
	// i fili stanno ritti e prendono tutta la luna: smorzati quanto il suolo sotto, sennò l'erba secca pare brina
	return c * mix(1.0, 0.52, ora_notte);
}
