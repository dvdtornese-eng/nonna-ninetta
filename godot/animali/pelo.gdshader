shader_type spatial;
// Il mantello di asino, cane, gallina e pulcino, occhi compresi (un disegno solo per animale): colore nei vertici,
// venature del pelo o squame di piume sulla posizione di riposo (UV e UV2: seguono lo scheletro) e un bordo di luce
// radente come sul pelo vero.
render_mode cull_back, diffuse_lambert_wrap, specular_schlick_ggx;

#include "res://animali/mantello.gdshaderinc"

uniform vec3 tinta : source_color = vec3(1.0);
uniform float bordo = 0.25;
uniform float grana = 0.12;
uniform float ruvido = 0.85;
// solo le galline: nel loro piumaggio il rosso del vertice è la luce e il verde quanto è coda
uniform bool a_manto = false;
uniform vec3 manto : source_color = vec3(0.9);
uniform vec3 coda : source_color = vec3(0.5);

varying vec3 riposo;

void vertex() {
	riposo = vec3(UV, UV2.x);
}

void fragment() {
	float radente = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	if (COLOR.a < 0.16) {
		float luce;
		ALBEDO = occhio(UV, UV2.x, COLOR.rgb, NORMAL, luce);
		ROUGHNESS = 0.12;
		SPECULAR = 0.5;
		EMISSION = vec3(luce * 0.75) + ALBEDO * 0.05;
	} else if (COLOR.a < 0.5) {
		// pelle nuda: liscia e un po' lucida, con la grana fine
		ALBEDO = COLOR.rgb * (0.94 + 0.12 * liscio(riposo * 420.0));
		ROUGHNESS = 0.45;
		SPECULAR = 0.35;
	} else {
		vec3 c = COLOR.rgb * tinta;
		if (COLOR.a < 0.84) {
			if (a_manto) {
				// un filo più scuro del manto chiesto: al sole la gallina bianca non si brucia
				c = mix(manto, coda, clamp(COLOR.g, 0.0, 1.0)) * COLOR.r * 0.84 * tinta;
			}
			// le squame delle piume: file sfalsate, orlo più scuro e rachide più chiaro
			vec2 s = vec2((riposo.z + riposo.y * 0.75) * 48.0, (riposo.x + riposo.y * 0.25) * 52.0);
			s.y += 0.5 * mod(floor(s.x), 2.0) + (liscio(riposo * 60.0) - 0.5) * 0.5;
			vec2 f = fract(s) - vec2(0.0, 0.5);
			float visibile = clamp(1.5 - max(fwidth(s.x), fwidth(s.y)) * 2.0, 0.0, 1.0);
			float orlo = smoothstep(0.55, 0.95, length(vec2(f.x, f.y * 1.7)));
			float rachide = 1.0 - smoothstep(0.02, 0.1, abs(f.y));
			c *= 1.0 + (rachide * 0.07 - orlo * 0.13 + 0.03) * visibile;
			c *= peli(riposo, 0.0, grana * 0.35);
			ROUGHNESS = 0.6;
			SPECULAR = 0.25;
		} else {
			c *= peli(riposo, UV2.y, grana);
			ROUGHNESS = ruvido;
			SPECULAR = 0.18;
		}
		ALBEDO = c * (1.0 + radente * bordo * 1.6) + vec3(radente * bordo * 0.03);
	}
}
