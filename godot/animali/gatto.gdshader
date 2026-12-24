shader_type spatial;
// Il gatto tigrato: nei vertici il rosso dice «riga», il verde «chiaro», il blu «rosa»; i colori veri sono qui,
// così gatto nero e gatto rosso usano la stessa maglia. Alfa: pelo, pelle nuda (naso, bocca, baffi) o occhio.
render_mode cull_back, diffuse_lambert_wrap;

#include "res://animali/mantello.gdshaderinc"

uniform vec3 fondo : source_color = vec3(0.86, 0.55, 0.24);
uniform vec3 riga : source_color = vec3(0.55, 0.27, 0.08);
uniform vec3 chiaro : source_color = vec3(0.93, 0.85, 0.72);
uniform vec3 rosa : source_color = vec3(0.72, 0.42, 0.42);
uniform vec3 iride : source_color = vec3(0.74, 0.66, 0.2);
// quanto l'iride si vede di suo anche in ombra (il gatto nero: di sera restavano solo due buchi scuri)
uniform float acceso = 0.0;
uniform float bordo = 0.3;
uniform float grana = 0.17;
// al sole il rosso pieno si bruciava: il colore chiesto si scurisce un filo
uniform float smorza = 0.86;

varying vec3 riposo;

void vertex() {
	riposo = vec3(UV, UV2.x);
}

void fragment() {
	if (COLOR.a < 0.16) {
		float luce;
		ALBEDO = occhio(UV, UV2.x, iride, NORMAL, luce);
		ROUGHNESS = 0.12;
		SPECULAR = 0.5;
		EMISSION = vec3(luce * 0.75) + ALBEDO * (0.07 + acceso);
	} else {
		float n = liscio(riposo * 260.0);
		vec3 c = mix(fondo, riga, clamp(COLOR.r + (n - 0.5) * 0.7 * COLOR.r, 0.0, 1.0));
		c = mix(c, chiaro, COLOR.g) * smorza;
		// il rosa si smorza nel colore del mantello: sul gatto nero le orecchie non sono confetti
		c = mix(c, mix(fondo, rosa, 0.45 + 0.5 * dot(fondo, vec3(0.33))), COLOR.b);
		if (COLOR.a < 0.5) {
			ALBEDO = c;
			ROUGHNESS = 0.45;
			SPECULAR = 0.3;
		} else {
			c *= peli(riposo, UV2.y, grana);
			float radente = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
			ALBEDO = c * (1.0 + radente * bordo * 1.8) + vec3(radente * 0.012);
			ROUGHNESS = 0.82;
			SPECULAR = 0.22;
		}
	}
}
