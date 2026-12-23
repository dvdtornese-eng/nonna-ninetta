// Il cielo della masseria: gradiente per ora, sole, luna con fase, stelle, Via Lattea, nuvole mosse dal vento
// (cumuli gonfi col sereno, coltre chiusa e veli d'acqua con la pioggia, qualche filo di cirro in alto).
// Non usa TIME né le luci: la luce riflessa dal cielo si rifà solo quando cambiano i parametri (poche volte al secondo).
shader_type sky;

#include "res://mondo/cielo/cielo_colori.gdshaderinc"

uniform sampler2D rumore : repeat_enable, filter_linear_mipmap;
uniform sampler2D cumuli : repeat_enable, filter_linear_mipmap;  // R forme larghe, G gobbe, B trama fine
uniform vec3 nube_luce : source_color;
uniform vec3 nube_ombra : source_color;
uniform vec3 terra : source_color = vec3(0.45, 0.33, 0.22);  // luce rimandata dal suolo, solo per l'ambiente
uniform vec3 luna_dir = vec3(0.0, -1.0, 0.0);
uniform float fase_luna = 0.5;  // 0 nuova, 0.5 piena
uniform float notte = 0.0;
uniform float copertura = 0.3;
uniform float coltre = 0.0;  // strato compatto del maltempo: 0 niente, 1 tutto il cielo
uniform float pioggia = 0.0;
uniform vec2 deriva = vec2(0.0);
uniform float squarcio = 0.0;  // buchi di sereno nella coltre del maltempo
uniform float brillare = 1.0;  // stelle che tremolano (0 con la calma)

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
	float raggio = 0.09 + 0.13 * grande * grande;
	float brillio = 1.0 - brillare * 0.22 * (0.5 - 0.5 * sin(tempo_mondo * (1.5 + 3.0 * h13(i + 3.0)) + h * 90.0));
	return smoothstep(raggio, raggio * 0.25, length(f)) * (0.35 + 1.5 * grande * grande * grande) * brillio;
}

// Quanta nuvola c'è in un punto del piano delle nuvole: forme larghe con sopra le gobbe, orli sfrangiati dalla trama fine
float densita(vec2 q) {
	vec3 g = texture(cumuli, q * 0.11).rgb;
	vec3 f = texture(cumuli, q * 0.34 + vec2(0.37, 0.11) + (g.br - 0.5) * 0.1).rgb;
	return g.r * 0.62 + g.g * 0.2 + f.g * 0.11 + f.b * 0.14 - 0.035;
}

void sky() {
	vec3 d = EYEDIR;
	vec3 c = colore_cielo(d);
	float chiaro = 0.0;  // quanta nuvola copre questa direzione

	// --- nuvole
	vec4 nubi = vec4(0.0);
	if (d.y > 0.004) {
		vec2 q = d.xz / (d.y + 0.14) * 1.25 + deriva;
		vec3 astro = sole_vis > 0.5 ? sole_dir : luna_dir;
		float verso_astro = max(dot(d, sole_dir), 0.0);
		float orizzontale = smoothstep(0.004, 0.11, d.y);

		// cirri: fili lunghi e sottili, alti, solo col cielo aperto
		if (coltre < 0.5) {
			vec2 qc = vec2(q.x * 0.8 + q.y * 0.6, q.y * 0.8 - q.x * 0.6);
			float fili = textureLod(rumore, qc * vec2(0.035, 0.21) + vec2(0.13, 0.71), 0.0).r * 0.75 + textureLod(rumore, qc * vec2(0.11, 0.6), 0.0).r * 0.25;
			float dove = textureLod(rumore, q * 0.028 + vec2(0.61, 0.27), 0.0).r;
			float ci = smoothstep(0.52, 0.86, fili) * smoothstep(0.35, 0.7, dove) * (1.0 - coltre * 2.0) * smoothstep(0.05, 0.3, d.y);
			vec3 col_ci = mix(nube_luce, sole_colore, 0.25 * pow(verso_astro, 3.0) * sole_vis);
			c = mix(c, col_ci, ci * mix(0.42, 0.14, notte));
		}

		// la coltre del maltempo: uno strato che chiude il cielo, a zone più chiare e più scure
		if (coltre > 0.001) {
			float s1 = texture(rumore, q * 0.045 + vec2(0.21, 0.43)).r;
			float s2 = texture(rumore, q * 0.16 + vec2(0.77, 0.05)).r;
			float zona = smoothstep(0.25, 0.75, s1 * 0.7 + s2 * 0.3);
			vec3 nc = mix(nube_ombra, nube_luce, 0.18 + 0.6 * zona);
			nc += sole_colore * pow(verso_astro, 5.0) * 0.12 * sole_vis;
			// squarci: la coltre si apre a chiazze larghe, con gli orli accesi
			float buco = squarcio * smoothstep(0.55, 0.72, s1 + (s2 - 0.5) * 0.3);
			nc += sole_colore * buco * (1.0 - buco) * 0.9 * sole_vis * 0.22;
			nubi = vec4(nc, coltre * (1.0 - buco * 0.9) * smoothstep(0.004, 0.05, d.y));
		}

		float n = densita(q);
		float soglia = mix(0.76, 0.38, copertura);
		float cop = smoothstep(soglia - 0.02, soglia + 0.11, n) * orizzontale;
		if (cop > 0.0) {
			// il lato verso il sole (o la luna) è chiaro, il ventre scuro
			float n2 = densita(q + normalize(astro.xz + vec2(1e-4)) * 0.16);
			float lato = clamp((n - n2) * 5.0 + 0.62, 0.0, 1.0);
			float ventre = smoothstep(soglia + 0.06, soglia + 0.3, n);
			vec3 nc = mix(nube_ombra, nube_luce, lato * (1.0 - 0.42 * ventre));
			// orlo acceso in controluce
			float orlo = 1.0 - smoothstep(soglia, soglia + 0.16, n);
			nc += sole_colore * (pow(verso_astro, 14.0) * 0.8 + pow(verso_astro, 3.0) * 0.1) * sole_vis * (0.35 + 0.65 * orlo) * (1.0 - velatura);
			float m = max(dot(d, luna_dir), 0.0);
			nc += vec3(0.25, 0.3, 0.42) * pow(m, 20.0) * notte * (1.0 - velatura) * (0.4 + orlo);
			// col brutto tempo le nuvole basse sono più scure della coltre, ma sfumate in essa (nette parrebbero fumo)
			nc = mix(nc * (1.0 - pioggia * 0.28), nubi.rgb, pioggia * 0.22);
			// lontano le nuvole si sciolgono nel colore dell'orizzonte
			nc = mix(c, nc, smoothstep(0.0, 0.16, d.y) * 0.8 + 0.2);
			float a = cop * mix(0.94, 1.0, velatura);
			nubi = vec4(mix(nubi.rgb, nc, a / max(a + nubi.a * (1.0 - a), 1e-4)), a + nubi.a * (1.0 - a));
		}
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
			float vis = notte * (1.0 - chiaro) * (1.0 - velatura) * smoothstep(0.0, 0.18, d.y);
			// chiazze chiare dentro la fascia: è lì che si riconosce
			float nodi = smoothstep(0.45, 0.8, textureLod(rumore, lungo * 5.0 + 0.6, 0.0).r);
			c += mix(vec3(0.09, 0.12, 0.2), vec3(0.2, 0.17, 0.15), polvere) * via * (1.0 + 0.5 * nodi) * vis * 0.75;
			float s = stelle(d, 70.0, 0.93) + stelle(d, 170.0, 0.958 - 0.06 * banda) * (0.55 + 0.35 * banda);
			c += mix(vec3(0.75, 0.84, 1.0), vec3(1.0, 0.92, 0.8), step(0.7, h13(floor(d * 70.0) + 41.0))) * s * vis;
		}
		// --- sole
		float cs = dot(d, sole_dir);
		float disco = smoothstep(0.99983, 0.99991, cs);
		c += sole_colore * (disco * 9.0 + pow(max(cs, 0.0), 1400.0) * 1.2) * sole_vis * (1.0 - chiaro * 0.93) * (1.0 - velatura) * smoothstep(-0.004, 0.002, d.y);
		// --- luna, con la sua fase
		float cm = dot(d, luna_dir);
		if (notte > 0.0 && cm > 0.9) {
			float raggio = 0.032;
			vec3 dx = normalize(cross(vec3(0.0, 1.0, 0.0), luna_dir));
			vec3 dy = cross(luna_dir, dx);
			vec2 uv = vec2(dot(d, dx), dot(d, dy)) / raggio;
			float r2 = dot(uv, uv);
			float alone = pow(max(cm, 0.0), 900.0) * 0.26 + pow(max(cm, 0.0), 60.0) * 0.07;
			float illuminata = 0.5 - 0.5 * cos(fase_luna * TAU);
			c += vec3(0.55, 0.65, 0.9) * alone * notte * (0.35 + 0.65 * illuminata) * (1.0 - velatura * 0.7);
			if (r2 < 1.1) {
				vec3 nm = vec3(uv, sqrt(max(0.0, 1.0 - r2)));
				float a = fase_luna * TAU;
				float luce = smoothstep(-0.08, 0.2, dot(nm, vec3(sin(a), 0.0, -cos(a))));
				float mari = smoothstep(0.42, 0.68, texture(rumore, uv * 0.23 + 0.21).r);
				vec3 faccia = vec3(1.0, 0.97, 0.9) * (1.35 - 0.55 * mari) * (0.75 + 0.25 * nm.z);
				vec3 luna = faccia * luce + vec3(0.03, 0.04, 0.07);
				float bordo = smoothstep(1.04, 0.9, r2);
				c = mix(c, luna, bordo * notte * (1.0 - chiaro * 0.9) * (1.0 - velatura));
			}
		}
		c = mix(c, nubi.rgb, chiaro);
		// --- veli di pioggia lontana: rovesci obliqui sotto le nuvole, fatti di fili. L'angolo gira un numero intero
		// di volte nella tessitura e il livello è fisso: dove ricomincia non resta la cucitura
		if (pioggia > 0.0 && d.y > -0.02 && d.y < 0.34) {
			float giro = atan(d.x, d.z) / TAU;
			float obliquo = giro + d.y * 0.055;
			float dove = smoothstep(0.5, 0.74, textureLod(rumore, vec2(obliquo * 6.0 + deriva.x * 0.11, 0.31), 0.0).r);
			float fili = textureLod(rumore, vec2(obliquo * 44.0, d.y * 0.55 + tempo_mondo * 0.04), 0.0).r;
			float velo = dove * (0.55 + 0.45 * smoothstep(0.3, 0.7, fili)) * smoothstep(0.3, 0.07, d.y) * smoothstep(-0.02, 0.04, d.y);
			c = mix(c, mix(orizzonte, nube_ombra, 0.55), velo * pioggia * 0.6);
		}
		// un filo di grana toglie le bande nei gradienti scuri
		c += (h13(d * 913.0) - 0.5) * 0.006;
	}
	COLOR = max(c, vec3(0.0));
}
