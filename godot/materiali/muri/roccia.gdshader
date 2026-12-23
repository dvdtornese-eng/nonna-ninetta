shader_type spatial;
render_mode cull_disabled;
// La scogliera del Salento: calcare ocra e grigio a strati, buchi del carsismo, il ciglio con la terra e i ciuffi,
// in basso la fascia bagnata e scura con le alghe. Dettagli in coordinate del mondo: nessuna cucitura.
#include "res://materiali/comune-terra/terra_comune.gdshaderinc"

uniform sampler2D pietre : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pietre_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

global uniform float tempo_mondo;

varying vec3 v_mondo;
varying vec3 v_nor;

void vertex() {
	v_mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_nor = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 n = normalize(v_nor) * (FRONT_FACING ? 1.0 : -1.0);
	vec3 tb = n * n * n * n;
	tb = abs(tb) / (abs(tb.x) + abs(tb.y) + abs(tb.z));
	vec2 tx = v_mondo.zy, ty = v_mondo.xz, tz = v_mondo.xy;
	// la grana dalla fotografia della roccia, solo come chiaroscuro
	float grana = lumin(texture(pietre, tx / 2.6).rgb) * tb.x + lumin(texture(pietre, ty / 2.6).rgb) * tb.y + lumin(texture(pietre, tz / 2.6).rgb) * tb.z;
	vec4 r = texture(rumore, vec2(v_mondo.x + v_mondo.z, v_mondo.y * 2.0) / 11.0);
	vec4 f = texture(rumore, tx / 2.3) * tb.x + texture(rumore, ty / 2.3) * tb.y + texture(rumore, tz / 2.3) * tb.z;

	// gli strati: ocra del tufo e grigio del calcare, a fasce appena ondulate
	float quota = v_mondo.y + (texture(rumore, vec2(v_mondo.x / 31.0, v_mondo.z / 23.0)).g - 0.5) * 0.9;
	float fascia = texture(rumore, vec2(quota * 0.43, 0.37)).r;
	vec3 c = mix(vec3(0.35, 0.28, 0.175), vec3(0.39, 0.35, 0.265), smoothstep(0.3, 0.7, fascia));
	c = mix(c, vec3(0.22, 0.2, 0.165), smoothstep(0.55, 0.85, texture(rumore, vec2(quota * 0.9, 0.8)).a) * 0.45);
	// il tempo non dipinge a righe: chiazze grigie e ruggine che scavalcano gli strati
	c = mix(c, vec3(0.2, 0.19, 0.16), smoothstep(0.52, 0.78, r.a) * 0.55);
	c = mix(c, vec3(0.3, 0.16, 0.07), smoothstep(0.66, 0.84, f.a * 0.5 + r.b * 0.5) * 0.35);
	c *= 0.62 + 2.1 * grana * 0.55 + 0.16 * (r.r - 0.5);
	// giunti fra gli strati e spaccature verticali
	float giunto = 1.0 - smoothstep(0.03, 0.16, abs(fract(quota * 1.25 + (f.r - 0.5) * 0.25) - 0.5));
	float spacco = 1.0 - smoothstep(0.0, 0.035, abs(texture(rumore, vec2((v_mondo.x + v_mondo.z * 0.6) / 6.5, v_mondo.y / 17.0)).g - 0.5));
	c *= 1.0 - 0.18 * giunto * (1.0 - tb.y) * smoothstep(0.25, 0.6, r.g) - 0.35 * spacco * (1.0 - tb.y) * r.a;
	// gli alveoli scavati dal mare e dal vento
	float buco = smoothstep(0.74, 0.86, texture(rumore, vec2(v_mondo.x + v_mondo.z, v_mondo.y * 1.4) / 1.6).b) * smoothstep(0.45, 0.75, r.g);
	c *= 1.0 - 0.55 * buco;
	// sopra: la roccia grigia dal sole, terra rossa nelle tasche e ciuffi bassi vicino al ciglio
	float sopra = smoothstep(0.55, 0.85, n.y);
	c = mix(c, vec3(0.3, 0.28, 0.215) * (0.6 + 1.6 * grana), sopra * 0.65);
	float ciglio = smoothstep(-1.7, -0.9, v_mondo.y);
	c = mix(c, vec3(0.22, 0.085, 0.03) * (0.7 + 0.6 * f.g), sopra * ciglio * smoothstep(0.5, 0.72, f.a));
	c = mix(c, vec3(0.055, 0.095, 0.02) * (0.6 + 1.4 * f.b), ciglio * smoothstep(0.72, 0.86, f.g * 0.6 + r.b * 0.4) * (0.15 + 0.85 * sopra));
	// la riga del mare (−2,85): scura e lucida dove arriva l'onda, sopra la fascia verde delle alghe
	float h = v_mondo.y + 2.85 + (f.r - 0.5) * 0.35;
	c *= mix(0.66, 1.0, smoothstep(0.0, 0.36, h));
	c = mix(c, vec3(0.06, 0.075, 0.022), (1.0 - smoothstep(0.06, 0.18, abs(h - 0.2))) * 0.6);
	// incrostazioni chiare appena sopra
	c = mix(c, vec3(0.42, 0.4, 0.33), (1.0 - smoothstep(0.08, 0.22, abs(h - 0.52))) * smoothstep(0.55, 0.8, f.b) * 0.5);
	c *= 1.0 - 0.3 * bagnato;
	// la schiuma dove l'onda batte la roccia: un filo bianco che va e viene, sennò massi e parete sembrano sospesi
	float linea = v_mondo.y + 2.9 - 0.04 * sin(tempo_mondo * 1.3 + v_mondo.x * 0.9 + v_mondo.z * 0.7);
	float ricciolo = texture(rumore, (v_mondo.xz + v_mondo.y * vec2(3.1, -2.3)) / 1.9 + vec2(tempo_mondo * 0.02, -tempo_mondo * 0.03)).b;
	float schiuma = (1.0 - smoothstep(0.05, 0.11 + 0.14 * ricciolo, abs(linea))) * smoothstep(0.2, 0.55, ricciolo + 0.25);
	c = mix(c, vec3(0.72, 0.84, 0.85), schiuma * 0.9);
	// calata la sera il calcare chiaro non resta color sabbia: si spegne col giorno, e di notte è una sagoma scura
	c *= mix(0.68, 1.0, ora_giorno) * (1.0 - 0.3 * ora_notte);
	ALBEDO = notturno(c);
	ROUGHNESS = mix(0.35, 0.93, smoothstep(0.05, 0.45, h));
	SPECULAR = 0.3;
	AO = 1.0 - 0.4 * max(buco, giunto * 0.6);
	AO_LIGHT_AFFECT = 0.3;
	EMISSION = c * (vec3(0.085, 0.07, 0.05) * ora_giorno * (1.0 - sopra) + vec3(0.004, 0.008, 0.018) * ora_notte);
	// la superficie scabra: la normale si muove con la grana (le maglie generate non hanno tangenti)
	vec3 mossa = vec3(f.r - 0.5, f.g - 0.5, f.a - 0.5) + (vec3(texture(rumore, tz / 0.8).b, f.b, texture(rumore, tx / 0.8).b) - 0.5) * 0.6;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(n + mossa * 0.55), 0.0)).xyz);
}
