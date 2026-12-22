shader_type spatial;
render_mode cull_disabled;
// Le pietre di copertura dei muretti (istanze): ognuna un po' diversa dall'altra, con licheni gialli sopra.
#include "res://materiali/comune-terra/terra_comune.gdshaderinc"

uniform sampler2D pietre : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pietre_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

varying vec3 v_mondo;
varying vec3 v_nor;
varying float v_caso;

void vertex() {
	v_mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_nor = normalize(mat3(MODEL_MATRIX) * NORMAL);
	v_caso = UV2.x;  // un numero per pietra (lo scrive terra.gd)
}

void fragment() {
	vec3 c = texture(pietre, UV + v_caso).rgb;
	vec4 r = texture(rumore, v_mondo.xz / 1.9 + v_mondo.y);
	c *= mix(vec3(1.05, 0.94, 0.74), vec3(1.3, 1.22, 1.04), v_caso) * (0.85 + 0.3 * r.g);
	c *= mix(vec3(1.0), COLOR.rgb, 0.45);
	float sopra = smoothstep(0.4, 0.9, normalize(v_nor).y);
	float licheni = smoothstep(0.86, 0.96, r.b) * (0.35 + 0.65 * sopra);
	c = mix(c, mix(vec3(0.38, 0.4, 0.29), vec3(0.54, 0.31, 0.05), step(0.6, r.a)), licheni * 0.6);
	c = mix(c, vec3(0.06, 0.085, 0.015), smoothstep(0.82, 0.95, r.r) * (1.0 - sopra) * 0.5);
	c *= 1.0 - 0.35 * bagnato;
	// di notte come il muro che le porta: restando chiare parevano una fila di sassi per aria
	ALBEDO = notturno(c * mix(1.0, 0.7, ora_notte));
	ROUGHNESS = mix(0.93, 0.5, bagnato * sopra);
	SPECULAR = 0.2;
	EMISSION = c * (vec3(0.07, 0.05, 0.035) * ora_giorno * (1.0 - sopra) + vec3(0.004, 0.008, 0.018) * ora_notte);
	NORMAL_MAP = texture(pietre_n, UV + v_caso).rgb;
}
