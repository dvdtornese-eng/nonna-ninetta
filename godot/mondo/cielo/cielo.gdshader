// Il cielo della masseria: gradiente per ora, sole, luna con fase, stelle, Via Lattea, nuvole mosse dal vento.
// Non usa TIME né le luci: la luce riflessa dal cielo si rifà solo quando cambiano i parametri (poche volte al secondo).
shader_type sky;

#include "res://mondo/cielo/cielo_colori.gdshaderinc"

uniform sampler2D rumore : repeat_enable, filter_linear_mipmap;
uniform vec3 nube_luce : source_color;
uniform vec3 nube_ombra : source_color;
uniform vec3 terra : source_color = vec3(0.45, 0.33, 0.22);  // luce rimandata dal suolo, solo per l'ambiente
uniform vec3 luna_dir = vec3(0.0, -1.0, 0.0);
uniform float fase_luna = 0.5;  // 0 nuova, 0.5 piena
uniform float notte = 0.0;
uniform float copertura = 0.3;
uniform float pioggia = 0.0;
uniform vec2 deriva = vec2(0.0);
uniform float squarcio = 0.0;  // buchi di sereno nella coltre del maltempo

global uniform float tempo_mondo;

float h13(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

float stelle(vec3 d, float scala, float soglia) {
	vec3 p = d * scala;
	vec3 i = floor(p);
	float h = h13(i);
	if (h < soglia) {
		return 0.0;
	}
	vec3 f = fract(p) - 0.5 - (vec3(h13(i + 7.0), h13(i + 13.0), h13(i + 23.0)) - 0.5) * 0.55;
	float grande = (h - soglia) / (1.0 - soglia);
	float raggio = 0.07 + 0.11 * grande * grande;
	float brillio = 0.8 + 0.2 * sin(tempo_mondo * (1.5 + 3.0 * h13(i + 3.0)) + h * 90.0);
	return smoothstep(raggio, raggio * 0.25, length(f)) * (0.25 + 1.1 * grande * grande * grande) * brillio;
}

float densita(vec2 q) {
	float grandi = texture(rumore, q * 0.085).r;
	// le trame piccole, storte da quella grande, sfrangiano gli orli: senza, le nuvole sembrano macchie
	vec2 torto = q + (grandi - 0.5) * (1.5 - 1.1 * velatura);
	float medie = texture(rumore, torto * 0.27 + vec2(0.37, 0.11)).r;
	float fini = texture(rumore, torto * 0.83 + vec2(0.71, 0.53)).r;
	return grandi * 0.64 + medie * 0.25 + fini * 0.11;
}

void sky() {
	vec3 d = EYEDIR;
	vec3 c = colore_cielo(d);
	float chiaro = 0.0;  // quanta nuvola copre questa direzione

	// --- nuvole 
	vec4 nubi = vec4(0.0);
	if (d.y > 0.006) {
		vec2 q = d.xz / (d.y + 0.12) * 1.25 + deriva;
		float n = densita(q);
		float soglia = mix(0.78, 0.2, copertura);
		float cop = smoothstep(soglia, soglia + 0.2, n) * smoothstep(0.006, 0.13, d.y);
		if (cop > 0.0) {
			// il lato verso il sole (o la luna) è chiaro, il ventre scuro
			vec3 astro = sole_vis > 0.5 ? sole_dir : luna_dir;
			float n2 = densita(q + normalize(astro.xz + vec2(1e-4)) * 0.22);
			float lato = clamp((n - n2) * 4.5 + 0.55, 0.0, 1.0);
			float ventre = smoothstep(soglia + 0.08, soglia + 0.42, n);
			vec3 nc = mix(nube_ombra, nube_luce, lato * (1.0 - 0.55 * ventre));
			float s = max(dot(d, sole_dir), 0.0);
			// orlo acceso in controluce
			nc += sole_colore * (pow(s, 12.0) * 0.55 + pow(s, 3.0) * 0.08) * sole_vis * (1.0 - cop * 0.7) * (1.0 - velatura);
			float m = max(dot(d, luna_dir), 0.0);
			nc += vec3(0.25, 0.3, 0.42) * pow(m, 20.0) * notte * (1.0 - velatura);
			// col brutto tempo la coltre ha chiazze più scure
			nc *= 1.0 - pioggia * 0.35 * smoothstep(0.35, 0.75, texture(rumore, q * 0.06 + 0.5).r);
			// squarci: la coltre si apre a chiazze larghe, con gli orli accesi
			float buco = squarcio * smoothstep(0.5, 0.68, texture(rumore, q * 0.045 + 0.19).r + (n - 0.5) * 0.35);
			float orlo_buco = buco * (1.0 - buco) * 4.0;
			nc += sole_colore * orlo_buco * sole_vis * 0.22;
			cop *= 1.0 - buco * 0.92;
			nubi = vec4(nc, cop * mix(0.92, 1.0, velatura * (1.0 - buco)));
		}
	}

	if (squarcio > 0.0 && sole_vis > 0.0 && d.y > 0.05) {
		c = mix(c, vec3(0.16, 0.34, 0.62), squarcio * sole_vis * 0.55 * smoothstep(0.05, 0.3, d.y) * (1.0 - nubi.a));
	}

	if (AT_CUBEMAP_PASS) {
		c = mix(c, nubi.rgb, nubi.a);
		// sotto l'orizzonte, per la luce d'ambiente, c'è la terra illuminata
		c = mix(c, terra, smoothstep(0.02, -0.2, d.y));
	} else {
		chiaro = nubi.a;
		// --- stelle e Via Lattea
		if (notte > 0.01 && d.y > 0.0) {
			vec3 polo = normalize(vec3(0.62, 0.45, 0.64));
			float b = dot(d, polo);
			float banda = exp(-b * b * 14.0);
			// coordinate lungo la fascia: proiettato sulle direzioni del mondo il rumore si stirava in strisce.
			// Tre giri interi di tessitura e livello fisso, così dove l'angolo ricomincia non resta la cucitura
			vec3 e1 = normalize(cross(polo, vec3(0.0, 1.0, 0.0)));
			vec2 lungo = vec2(atan(dot(d, cross(polo, e1)), dot(d, e1)) / TAU * 3.0, b * 0.75);
			float grana = textureLod(rumore, lungo, 0.0).r * 0.7 + textureLod(rumore, lungo * 3.0 + 0.4, 0.0).r * 0.3;
			float polvere = textureLod(rumore, lungo * 2.0 + vec2(0.3, 0.55), 0.0).r;
			float via = banda * smoothstep(0.25, 0.85, grana) * (1.0 - 0.75 * smoothstep(0.5, 0.75, polvere) * exp(-b * b * 90.0));
			float vis = notte * (1.0 - chiaro) * (1.0 - velatura) * smoothstep(0.0, 0.22, d.y);
			// chiazze chiare dentro la fascia: è lì che si riconosce
			float nodi = smoothstep(0.45, 0.8, textureLod(rumore, lungo * 5.0 + 0.6, 0.0).r);
			c += mix(vec3(0.09, 0.12, 0.2), vec3(0.22, 0.18, 0.15), polvere) * via * (1.0 + 1.3 * nodi) * vis * 2.4;
			float s = stelle(d, 95.0, 0.955) + stelle(d, 210.0, 0.965 - 0.06 * banda) * (0.5 + 0.3 * banda);
			c += vec3(0.85, 0.9, 1.0) * s * vis;
		}
		// --- sole
		float cs = dot(d, sole_dir);
		float disco = smoothstep(0.99983, 0.99991, cs);
		c += sole_colore * (disco * 9.0 + pow(max(cs, 0.0), 1400.0) * 1.2) * sole_vis * (1.0 - chiaro * 0.93) * (1.0 - velatura) * smoothstep(-0.004, 0.002, d.y);
		// --- luna, con la sua fase
		float cm = dot(d, luna_dir);
		if (notte > 0.0 && cm > 0.9) {
			float raggio = 0.03;
			vec3 dx = normalize(cross(vec3(0.0, 1.0, 0.0), luna_dir));
			vec3 dy = cross(luna_dir, dx);
			vec2 uv = vec2(dot(d, dx), dot(d, dy)) / raggio;
			float r2 = dot(uv, uv);
			float alone = pow(max(cm, 0.0), 900.0) * 0.22 + pow(max(cm, 0.0), 60.0) * 0.05;
			float illuminata = 0.5 - 0.5 * cos(fase_luna * TAU);
			c += vec3(0.55, 0.65, 0.9) * alone * notte * (0.35 + 0.65 * illuminata) * (1.0 - velatura);
			if (r2 < 1.1) {
				vec3 nm = vec3(uv, sqrt(max(0.0, 1.0 - r2)));
				float a = fase_luna * TAU;
				float luce = smoothstep(-0.08, 0.2, dot(nm, vec3(sin(a), 0.0, -cos(a))));
				float mari = smoothstep(0.42, 0.68, texture(rumore, uv * 0.23 + 0.21).r);
				vec3 faccia = vec3(1.0, 0.97, 0.9) * (1.15 - 0.45 * mari) * (0.75 + 0.25 * nm.z);
				vec3 luna = faccia * luce + vec3(0.03, 0.04, 0.07);
				float bordo = smoothstep(1.04, 0.9, r2);
				c = mix(c, luna, bordo * notte * (1.0 - chiaro * 0.9) * (1.0 - velatura));
			}
		}
		c = mix(c, nubi.rgb, chiaro);
		// --- veli di pioggia lontana: strisce verticali sfocate verso l'orizzonte
		if (pioggia > 0.0) {
			float giro = atan(d.x, d.z);
			float v = texture(rumore, vec2(giro * 0.9 + deriva.x * 0.3, d.y * 0.22 + tempo_mondo * 0.012)).r;
			float velo = smoothstep(0.45, 0.8, v) * smoothstep(0.34, 0.03, d.y) * smoothstep(-0.02, 0.05, d.y);
			c = mix(c, orizzonte * 0.72, velo * pioggia * 0.75);
		}
		// un filo di grana toglie le bande nei gradienti scuri
		c += (h13(d * 913.0) - 0.5) * 0.006;
	}
	COLOR = max(c, vec3(0.0));
}
