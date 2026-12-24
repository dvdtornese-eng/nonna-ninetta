// Che cosa si vede da porta e finestre: il cortile, a piani veri lungo il raggio dell'occhio (spostandosi scorrono
// l'uno sull'altro). Vicino i vasi di coccio coi gerani, poi il basolato, il muretto a secco coi fichi d'India, due
// file di ulivi, la campagna rossa, il mare e il cielo. Più è lontano, più si perde nell'aria. Nessuna tessitura.
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;

global uniform float ora_giorno;
global uniform float ora_crepuscolo;
global uniform float ora_notte;
global uniform float tempo_mondo;

uniform vec3 sole_dir = vec3(0.3, 0.8, 0.5);
uniform float coperto = 0.0;      // 0 sereno, 1 pioggia
uniform float quota_terra = -200.0;
uniform float piove = 0.0;
uniform int stagione = 2;         // 0 inverno, 1 primavera, 2 estate, 3 autunno
uniform bool ricca = true;        // falso sui telefoni deboli: una fila di ulivi sola, niente fichi d'India

varying vec3 mondo;
void vertex() { mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

float h(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float n2(vec2 p) {
	vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { return n2(p) * 0.55 + n2(p * 2.3) * 0.3 + n2(p * 5.1) * 0.15; }

// Bordo morbido: 1 dove `d` < 0, sfumato su `m` metri
float dentro(float d, float m) { return 1.0 - smoothstep(-m, m, d); }

// Una cortina di gocce sul piano `p` (metri): quante colonne per metro, quanto corrono, quanto sono piene
float gocce(vec2 p, float fitte, float corsa, float pienezza) {
	vec2 q = vec2(p.x * fitte + p.y * 0.6, p.y * 2.6 + tempo_mondo * corsa);
	float col = floor(q.x);
	q.y += h(vec2(col, 3.0)) * 17.0;
	float c = step(1.0 - pienezza, h(vec2(col, floor(q.y))));
	float f = fract(q.y);
	return c * smoothstep(0.0, 0.5, f) * (1.0 - smoothstep(0.55, 0.62, f)) * (1.0 - smoothstep(0.06, 0.16, abs(fract(q.x) - 0.5)));
}

// La tinta dell'orizzonte: è anche l'aria che vela le cose lontane
vec3 orizzonte() {
	vec3 c = mix(vec3(0.13, 0.2, 0.36), vec3(0.72, 0.8, 0.86), ora_giorno);
	c = mix(c, vec3(1.0, 0.5, 0.24), ora_crepuscolo * 0.85);
	return mix(c, vec3(0.45, 0.48, 0.52) * (0.15 + 0.85 * ora_giorno), coperto * 0.55);
}

vec3 cielo(vec3 d) {
	float alt = clamp(d.y, 0.0, 1.0);
	vec3 zen = mix(vec3(0.03, 0.065, 0.17), vec3(0.15, 0.39, 0.78), ora_giorno);
	zen = mix(zen, vec3(0.25, 0.22, 0.45), ora_crepuscolo * 0.5);
	vec3 c = mix(orizzonte(), zen, pow(alt, 0.5));
	// nuvole
	vec2 uv = d.xz / (d.y + 0.18) * 1.6 + vec2(tempo_mondo * 0.006, 0.0);
	float forma = fbm(uv);
	float nu = smoothstep(mix(0.55, 0.25, coperto), 0.85, forma);
	vec3 nc = mix(vec3(0.12, 0.15, 0.25), vec3(0.97, 0.96, 0.94), ora_giorno);
	nc = mix(nc, vec3(1.0, 0.6, 0.42), ora_crepuscolo * 0.7);
	nc *= (1.0 - coperto * 0.35) * (0.82 + 0.25 * fbm(uv * 1.7 + 3.0));
	c = mix(c, nc, nu * (0.6 + 0.35 * coperto) * smoothstep(0.0, 0.12, d.y));
	c = mix(c, vec3(0.45, 0.48, 0.52) * (0.15 + 0.85 * ora_giorno), coperto * 0.55);
	// sole, luna e stelle
	float s = max(dot(d, normalize(sole_dir)), 0.0);
	c += (vec3(1.0, 0.85, 0.55) * (pow(s, 900.0) * 2.0 + pow(s, 12.0) * 0.18)) * max(ora_giorno, ora_crepuscolo) * (1.0 - coperto);
	float l = distance(d, normalize(vec3(-0.06, 0.2, 1.0)));
	c += vec3(0.75, 0.82, 0.95) * (dentro(l - 0.028, 0.004) * (0.75 + 0.35 * n2(d.xy * 90.0)) + 0.12 * dentro(l - 0.09, 0.09)) * ora_notte * (1.0 - coperto);
	vec2 sp = vec2(atan(d.x, d.z), d.y) * 55.0;
	sp.y += h(vec2(floor(sp.x), 5.0));   // colonne sfalsate: niente griglia
	vec2 cella = floor(sp);
	float punto = smoothstep(0.16, 0.02, length(fract(sp) - 0.15 - 0.7 * vec2(h(cella + 3.0), h(cella + 11.0))));
	c += vec3(0.9, 0.95, 1.1) * step(0.92, h(cella)) * punto * ora_notte * (1.0 - nu) * (1.0 - coperto) * (0.5 + h(cella + 1.0));
	return c;
}

// Uno strato di foglioline d'ulivo: celle in griglia storta, in ognuna una lancetta girata a caso.
// Torna (copertura, caso della foglia)
vec2 foglioline(vec2 q, float fitte, float caso, float m) {
	vec2 g = q * fitte + vec2(caso * 7.3, caso * 3.1) + (vec2(n2(q * 3.0), n2(q * 3.0 + 4.0)) - 0.5) * 1.2;
	vec2 c = floor(g);
	float a = h(c + caso) * 3.14159;
	vec2 v = fract(g) - 0.5 - (vec2(h(c + 2.0), h(c + 9.0)) - 0.5) * 0.3;
	v = vec2(v.x * cos(a) + v.y * sin(a), v.y * cos(a) - v.x * sin(a));
	float d = length(v * vec2(1.0, 2.7)) - 0.62;
	return vec2(dentro(d, 0.08 + m * fitte), h(c + 17.0));
}

// Una fila di ulivi sul piano: `p` = (x, altezza) in metri. Torna il colore e quanto copre.
// Il tronco è di tre fusti attorcigliati con la scorza solcata e i buchi; la chioma è a ciuffi, ariosa, di foglie
// verdi sopra e d'argento sotto, chiara dove batte il sole
vec4 ulivi(vec2 p, float passo, float caso, float grande, vec3 luce, float m) {
	float cella = floor(p.x / passo + caso);
	float xc = (cella - caso + 0.3 + 0.4 * h(vec2(cella, 7.0 + caso))) * passo;
	float misura = grande * (0.8 + 0.4 * h(vec2(cella, 3.0 + caso)));
	vec2 q = vec2(p.x - xc, p.y) / misura;
	if (abs(q.x) > 2.7 || q.y > 4.6 || q.y < 0.0) return vec4(0.0);
	float mq = m / misura;

	// --- i fusti e i rami grossi
	float legno_k = 0.0;
	vec3 legno = vec3(0.0);
	float contorto = (n2(q * vec2(2.0, 2.6) + cella) - 0.5) * 0.22;
	for (int i = 0; i < 5; i++) {
		if (abs(q.x) > 1.6) break;
		float k = float(i);
		float fase = h(vec2(cella, 30.0 + k)) * 6.28;
		float x0, mezzo, da = 0.0, fino = 2.5;
		if (i < 3) {          // i tre fusti che si avvitano e si aprono in alto
			x0 = (k - 1.0) * (0.13 + 0.2 * smoothstep(1.1, 2.5, q.y) * 1.6) + sin(q.y * 2.6 + fase) * 0.11;
			mezzo = 0.2 - 0.045 * q.y + 0.2 * (1.0 - smoothstep(0.0, 0.5, q.y));
		} else {              // due rami alti, di traverso
			float lato = i == 3 ? -1.0 : 1.0;
			da = 1.45 + 0.25 * k - 0.75; fino = 3.3;
			x0 = lato * (0.2 + (q.y - da) * (0.75 + 0.3 * h(vec2(cella, k)))) + sin(q.y * 5.0 + fase) * 0.08;
			mezzo = 0.11 - (q.y - da) * 0.035;
		}
		if (q.y < da || q.y > fino || mezzo <= 0.0) continue;
		float u = (q.x - x0 - contorto) / mezzo;
		float a = dentro((abs(u) - 1.0 - (n2(vec2(u * 2.0 + k, q.y * 9.0)) - 0.5) * 0.35) * mezzo, mq + 0.008);
		if (a > 0.01) {
			float solchi = n2(vec2(u * 4.5 + k * 3.0 + sin(q.y * 4.0 + fase) * 1.3, q.y * 3.2));
			vec3 c = mix(vec3(0.075, 0.058, 0.045), vec3(0.36, 0.31, 0.24), smoothstep(0.32, 0.72, solchi));
			c = mix(c, vec3(0.45, 0.44, 0.36), smoothstep(0.66, 0.85, n2(q * 9.0 + k)) * 0.5);   // il lichene
			c *= 0.45 + 0.85 * clamp(0.55 + u * 0.55 - u * u * 0.25, 0.0, 1.0);                  // tondo, luce da destra
			float buco = length((q - vec2(x0 + contorto, 0.55 + 0.5 * h(vec2(cella, k + 50.0)))) / vec2(0.07, 0.16)) - 1.0;
			c = mix(c, vec3(0.025, 0.018, 0.012), dentro(buco * 0.1, mq + 0.01) * step(float(i), 1.5));
			legno = mix(legno, c, a);
			legno_k = max(legno_k, a);
		}
	}

	// --- la chioma: ciuffi dal fondo al davanti, i primi più scuri e azzurrini
	float ruvido = n2(q * 4.3 + cella) * 0.55 + n2(q * 10.0) * 0.45;
	float copre = 0.0;
	float chiaro = 0.0;
	int ciuffi = q.y < 1.4 ? 0 : (ricca ? 11 : 8);   // sotto la chioma non si cerca
	for (int i = 0; i < ciuffi; i++) {
		float k = float(i);
		float t = fract(k * 0.618 + h(vec2(cella, 5.0)));
		vec2 centro = vec2((t - 0.5) * 3.3 + (h(vec2(cella + k, 1.0)) - 0.5) * 0.5,
			2.5 + h(vec2(cella + k, 2.0 + caso)) * 1.25 - abs(t - 0.5) * 0.9);
		float r = 0.4 + 0.32 * h(vec2(cella + k, 4.0));
		vec2 v = (q - centro) / r;
		float a = dentro((length(v * vec2(0.9, 1.25)) - 0.55 - ruvido * 0.85) * r, 0.02 + mq);
		if (a <= 0.0) continue;
		float sole = clamp(0.42 + v.y * 0.62 + v.x * 0.3 + (ruvido - 0.5) * 0.7, 0.0, 1.0) * (0.6 + 0.4 * k / 10.0);
		chiaro = mix(chiaro, sole, a);
		copre = max(copre, a);
	}
	vec3 col = vec3(0.0);
	float foglia_k = 0.0;
	if (copre > 0.0) {
		vec2 f1 = foglioline(q, 13.0, caso, mq);
		vec2 f2 = ricca ? foglioline(q, 19.0, caso + 2.0, mq) : vec2(0.0);   // sui telefoni deboli uno strato solo
		vec3 ombra = vec3(0.035, 0.055, 0.04);
		vec3 verde = mix(ombra, vec3(0.24, 0.31, 0.17), chiaro);
		col = verde * (0.75 + 0.5 * n2(q * 7.0));
		col = mix(col, mix(verde * 1.25, vec3(0.52, 0.6, 0.47), step(0.62, f2.y)) * (0.7 + 0.5 * chiaro), f2.x);
		col = mix(col, mix(verde * 1.5, vec3(0.7, 0.76, 0.6), step(0.55, f1.y) * chiaro) * (0.75 + 0.45 * f1.y), f1.x);
		if (stagione == 3) col = mix(col, vec3(0.05, 0.03, 0.06), step(0.86, n2(q * 23.0)));
		if (stagione == 1) col = mix(col, vec3(0.5, 0.6, 0.26), smoothstep(0.66, 0.86, n2(q * 17.0)) * 0.55);
		// ariosa: dentro la chioma restano spiragli di cielo, di più verso l'orlo
		float spiraglio = smoothstep(0.56, 0.72, n2(q * 6.5 + cella * 3.0) * 0.7 + n2(q * 15.0) * 0.3);
		foglia_k = copre * (1.0 - spiraglio * (1.0 - max(f1.x, f2.x * 0.6)) * 0.95);
		foglia_k = max(foglia_k, f1.x * smoothstep(0.0, 0.3, copre));
	}
	float tutto = max(legno_k, foglia_k);
	if (tutto <= 0.0) return vec4(0.0);
	vec3 c = mix(legno * (1.0 - 0.45 * smoothstep(1.7, 2.6, q.y)), col, foglia_k);
	return vec4(c * luce, tutto);
}

// Il muretto a secco: pietre di forme storte (celle di Voronoi), bombate, con la fuga buia, il lichene e il muschio,
// e in cima le pietre per ritto. `p` = (x, altezza) in metri
vec4 muretto(vec2 p, vec3 luce, float m) {
	float passo_c = 0.21;
	float xs = p.x / passo_c + (n2(vec2(p.x * 2.0, 1.0)) - 0.5) * 0.5;
	float idc = floor(xs);
	float u = fract(xs) - 0.5;
	float alto_c = 0.93 + 0.13 * h(vec2(idc, 61.0));
	float tondo = sqrt(max(1.0 - pow(abs(u) * 1.85, 3.0), 0.0));
	float orlo = alto_c - 0.09 * (1.0 - tondo) + (n2(vec2(p.x * 17.0, 3.0)) - 0.5) * 0.04;
	float copre = dentro(p.y - orlo, m + 0.004);
	if (copre <= 0.0) return vec4(0.0);
	vec3 sasso;
	float pietra;
	vec2 rel;
	float tono;
	if (p.y > 0.76 + (n2(vec2(p.x * 3.0, 8.0)) - 0.5) * 0.06) {
		// le pietre di copertina, per ritto
		rel = vec2(u * 2.0, (p.y - 0.86) / 0.13);
		tono = h(vec2(idc, 62.0));
		pietra = dentro((abs(u) - 0.43 + (n2(p * 14.0) - 0.5) * 0.14) * passo_c, m + 0.004);
	} else {
		vec2 g = vec2(p.x / 0.25, p.y / 0.165) + (vec2(n2(p * 7.0), n2(p * 7.0 + 9.0)) - 0.5) * 0.35;
		vec2 gi = floor(g);
		float d1 = 9.0, d2 = 9.0;
		vec2 id = gi;
		rel = vec2(0.0);
		for (int j = -1; j <= 1; j++) {
			for (int i = -1; i <= 1; i++) {
				vec2 c = gi + vec2(float(i), float(j));
				vec2 centro = c + 0.5 + (vec2(h(c + 11.0), h(c + 23.0)) - 0.5) * 0.75;
				vec2 v = g - centro;
				float d = length(v * vec2(0.85, 1.05));
				if (d < d1) { d2 = d1; d1 = d; id = c; rel = v * 1.6; }
				else if (d < d2) { d2 = d; }
			}
		}
		tono = h(id + 5.0);
		pietra = smoothstep(0.035, 0.1 + m * 8.0, d2 - d1);
		rel *= mix(1.25, 0.75, smoothstep(0.0, 0.45, d2 - d1));
	}
	sasso = mix(vec3(0.46, 0.42, 0.33), vec3(0.76, 0.67, 0.5), smoothstep(0.15, 0.6, tono));
	sasso = mix(sasso, vec3(0.83, 0.8, 0.7), smoothstep(0.7, 0.9, tono));
	float grana = fbm(p * 19.0);
	sasso *= 0.72 + 0.56 * grana;
	// bombata: chiara in alto a destra, in ombra sotto
	vec3 n = normalize(vec3(rel * 0.8 + (vec2(n2(p * 23.0), n2(p * 23.0 + 5.0)) - 0.5) * 0.9, 0.75));
	sasso *= 0.42 + 0.78 * max(dot(n, normalize(vec3(0.35, 0.75, 0.55))), 0.0);
	sasso = mix(sasso, vec3(0.3, 0.26, 0.19), step(0.79, n2(p * 57.0)) * 0.6);                              // i pori
	sasso = mix(sasso, vec3(0.72, 0.56, 0.16), smoothstep(0.66, 0.74, fbm(p * 8.0 + 31.0)) * 0.6);          // il lichene giallo
	sasso = mix(sasso, vec3(0.74, 0.76, 0.68), smoothstep(0.68, 0.76, fbm(p * 11.0 + 7.0)) * 0.6);          // e quello grigio
	vec3 fuga = vec3(0.1, 0.075, 0.05) * (0.6 + 0.9 * n2(p * 31.0));
	vec3 c = mix(fuga, sasso, pietra);
	float muschio = (stagione == 2 ? 0.0 : 1.0) * smoothstep(0.55, 0.72, fbm(p * 6.0 + 3.0)) * (1.0 - smoothstep(0.05, 0.45, p.y) * 0.75);
	c = mix(c, vec3(0.16, 0.25, 0.07) * (0.6 + 1.1 * n2(p * 67.0)), muschio * 0.75);
	c *= 0.55 + 0.45 * smoothstep(0.0, 0.32, p.y);
	return vec4(c * luce, copre);
}

// La terra del cortile e, oltre il muretto, la campagna e il mare. `p` = punto a terra, `lontano` = metri dalla porta
vec3 terra(vec3 p, float lontano, vec3 luce, float m) {
	vec2 w = p.xz;
	float fino = 1.0 - smoothstep(0.012, 0.06, m);
	vec3 c = mix(vec3(0.47, 0.3, 0.17), vec3(0.64, 0.5, 0.32), fbm(w * 0.8));
	c *= 0.86 + 0.28 * fbm(w * 4.0);
	c *= 1.0 + (n2(w * 31.0) - 0.5) * 0.45 * fino;                       // la grana
	c = mix(c, vec3(0.74, 0.66, 0.5), step(0.83, n2(w * 17.0)) * 0.55 * fino);  // i sassolini
	float ciuffi = smoothstep(0.55, 0.74, fbm(w * 1.3 + 4.0));
	if (stagione == 1) {
		c = mix(c, vec3(0.22, 0.36, 0.11) * (0.7 + 0.7 * n2(w * 23.0)), smoothstep(0.4, 0.64, fbm(w * 0.9)));
		float fiore = step(0.8, n2(floor(w * 11.0) * 7.31)) * dentro(length(fract(w * 11.0) - 0.5) - 0.22, 0.1) * ciuffi;
		c = mix(c, h(floor(w * 11.0)) > 0.45 ? vec3(0.85, 0.1, 0.06) : vec3(0.96, 0.92, 0.7), fiore);
	} else if (stagione == 0) {
		c = mix(c * vec3(0.74, 0.74, 0.8), vec3(0.2, 0.28, 0.13) * (0.7 + 0.7 * n2(w * 27.0)), ciuffi * 0.75);
	} else if (stagione == 3) {
		vec2 fg = w * 9.0 + vec2(n2(w * 3.0), n2(w * 3.0 + 9.0)) * 1.5;
		float foglia = step(0.66, h(floor(fg))) * dentro(length((fract(fg) - 0.5) * vec2(1.0, 1.7)) - 0.35, 0.1) * (0.4 + ciuffi);
		c = mix(c * vec3(0.86, 0.84, 0.82), mix(vec3(0.45, 0.19, 0.08), vec3(0.72, 0.55, 0.2), h(floor(fg) + 3.0)), min(foglia, 1.0));
	} else {
		c = mix(c, vec3(0.68, 0.56, 0.24) * (0.75 + 0.5 * n2(w * 27.0)), ciuffi * 0.7);   // stoppie
	}
	// le chianche davanti alla soglia: file storte, pietre di misure diverse, fughe di terra
	float davanti = dentro(lontano - 1.9 + (n2(w * 1.6) - 0.5) * 1.6 + abs(w.x) * 0.12, 0.12);
	if (davanti > 0.0) {
		vec2 q = w * vec2(1.35, 1.9) + (vec2(n2(w * 2.1), n2(w * 2.1 + 5.0)) - 0.5) * 0.28;
		q.x += h(vec2(floor(q.y), 1.0)) * 1.7;
		vec2 f = fract(q);
		float bordo = min(min(f.x, 1.0 - f.x) / 1.35, min(f.y, 1.0 - f.y) / 1.9);
		float pietra = smoothstep(0.008, 0.018 + m, bordo);
		vec3 chianca = mix(vec3(0.6, 0.53, 0.41), vec3(0.79, 0.72, 0.58), h(floor(q)));
		chianca *= (0.8 + 0.34 * fbm(w * 5.0)) * (1.0 + (n2(w * 40.0) - 0.5) * 0.22 * fino);
		chianca *= 0.84 + 0.16 * smoothstep(0.0, 0.07, bordo);    // l'orlo consumato
		c = mix(c, mix(vec3(0.32, 0.26, 0.17), chianca, pietra), davanti);
	}
	// oltre il muretto: filari, ulivi visti dall'alto, poi la scogliera e il mare
	float campi = smoothstep(7.5, 9.5, lontano);
	if (campi > 0.0) {
		float filari = smoothstep(0.35, 0.65, abs(fract((w.x + w.y * 0.35) * 0.32 + 0.3 * n2(w * 0.08)) - 0.5) * 2.0);
		vec3 campo = mix(vec3(0.43, 0.24, 0.13), vec3(0.64, 0.52, 0.27), step(0.45, n2(w * vec2(0.09, 0.14))));
		campo = mix(campo, vec3(0.19, 0.27, 0.13), filari * 0.5);
		vec2 g = w * 0.23;
		float macchie = dentro(length(fract(g) - 0.3 - 0.4 * vec2(h(floor(g)), h(floor(g) + 7.0))) - 0.24, 0.08);
		campo = mix(campo, vec3(0.13, 0.2, 0.11), macchie);
		c = mix(c, campo * (0.85 + 0.3 * n2(w * 0.6)), campi);
		float riva = 27.0 + 5.0 * n2(vec2(w.x * 0.08, 2.0));
		c = mix(c, vec3(0.82, 0.75, 0.6), smoothstep(riva - 4.0, riva - 1.0, lontano));
		if (lontano > riva) {
			vec3 mare = mix(vec3(0.05, 0.52, 0.55), vec3(0.04, 0.24, 0.48), smoothstep(riva, riva + 45.0, lontano));
			mare += vec3(0.9, 0.95, 1.0) * step(0.84, n2(w * vec2(1.3, 0.45) + tempo_mondo * 0.5)) * 0.22 * (1.0 - coperto);
			mare = mix(mare, vec3(0.93, 0.96, 0.97), dentro(lontano - riva - 0.9 - n2(vec2(w.x * 0.7, tempo_mondo * 0.3)), 0.4) * 0.8);
			c = mare;
		}
	}
	return c * luce;
}

void fragment() {
	vec3 cam = INV_VIEW_MATRIX[3].xyz;
	if (cam.z > mondo.z - 0.3) discard;   // camera fuori dal muro sud: il finto cortile non deve coprire la stanza
	vec3 d = normalize(mondo - cam);
	float dz = max(d.z, 0.02);
	// il sole di giorno è più forte di quanto si veda in casa: fuori è tutto un po' abbagliante
	vec3 luce = mix(vec3(0.15, 0.27, 0.52), vec3(1.08, 1.0, 0.86), ora_giorno);
	luce = mix(luce, vec3(1.0, 0.55, 0.3) * 0.8, ora_crepuscolo * 0.7);
	luce *= 1.0 - coperto * 0.3;
	luce *= stagione == 0 ? vec3(0.92, 0.96, 1.05) : (stagione == 3 ? vec3(1.07, 0.95, 0.84) : vec3(1.0));
	vec3 aria = orizzonte();
	float muro_a = 6.8;                 // metri dalla porta al muretto
	float tm = muro_a / dz;
	float tg = d.y < -0.001 ? (quota_terra - mondo.y) / d.y : 1e5;   // dove il raggio tocca terra
	vec3 c = cielo(normalize(vec3(d.x, max(d.y, 0.0) + 0.001, max(d.z, 0.05))));
	float px = max(fwidth(mondo.x), fwidth(mondo.y)) / max(distance(cam, mondo), 0.3);   // apertura di un pixel

	// --- il lontano: campagna e mare, velati dall'aria
	if (tg > tm && tg < 1e4) {
		vec3 p = mondo + d * tg;
		float lontano = p.z - mondo.z;
		vec3 t = terra(p, lontano, luce, px * tg / max(-d.y * 6.0, 0.2));
		c = mix(t, aria, clamp(1.0 - exp(-lontano * 0.014), 0.0, 0.8));
	}
	// --- due file di ulivi, la seconda più sbiadita
	float t2 = 17.0 / dz;
	vec3 p2 = mondo + d * t2;
	if (ricca && t2 < tg) {
		vec4 u = ulivi(p2.xz.x * vec2(1.0, 0.0) + vec2(0.0, p2.y - quota_terra), 5.1, 0.37, 0.9, luce, px * t2);
		c = mix(c, mix(u.rgb, aria, 0.38), u.a);
	}
	float t1 = 10.5 / dz;
	vec3 p1 = mondo + d * t1;
	if (t1 < tg) {
		vec4 u = ulivi(vec2(p1.x + 1.3, p1.y - quota_terra), 6.4, 0.0, 1.05, luce, px * t1);
		c = mix(c, mix(u.rgb, aria, 0.12), u.a);
	}

	// --- il muretto a secco: corsi di pietre tonde, luce dall'alto, ombra nelle fughe, copertina irregolare
	vec3 pm = mondo + d * tm;
	float ym = pm.y - quota_terra;
	float mm = px * tm;
	// i fichi d'India spuntano da dietro
	if (ricca && tm < tg && ym > 0.6 && ym < 2.1) {
		float cella = floor(pm.x / 4.7 + 0.2);
		float x0 = (cella + 0.3) * 4.7 + (h(vec2(cella, 21.0)) - 0.5) * 1.5;
		if (h(vec2(cella, 22.0)) > 0.3) {
			for (int i = 0; i < 6; i++) {
				float k = float(i);
				vec2 centro = vec2(x0 + (h(vec2(cella + k, 23.0)) - 0.5) * 1.2, 0.95 + 0.14 * k + 0.12 * h(vec2(k, cella)));
				float a = (h(vec2(cella + k, 24.0)) - 0.5) * 1.6;
				vec2 v = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * (vec2(pm.x, ym) - centro);
				float pala = length(v / vec2(0.17, 0.25)) - 1.0;
				vec3 verde = mix(vec3(0.1, 0.22, 0.09), vec3(0.42, 0.56, 0.25), clamp(0.5 - v.x * 2.4 + v.y * 1.2, 0.0, 1.0));
				verde = mix(verde, vec3(0.72, 0.72, 0.5), step(0.82, n2(v * 45.0 + k)) * 0.5);
				verde *= 1.0 - 0.35 * smoothstep(-0.25, 0.0, pala);
				c = mix(c, verde * luce, dentro(pala * 0.17, mm));
				if (i > 3) c = mix(c, vec3(0.7, 0.16, 0.12) * luce, dentro(length(v - vec2(0.04, 0.26)) - 0.045, mm));
			}
		}
	}
	if (tm < tg && ym < 1.14 && ym > -0.05) {
		vec4 mr = muretto(vec2(pm.x, ym), luce, mm);
		c = mix(c, mr.rgb, mr.a);
	}

	// --- la terra del cortile, davanti al muretto
	if (tg < tm) {
		vec3 p = mondo + d * tg;
		float lontano = p.z - mondo.z;
		float mt = px * tg / max(-d.y * 3.0, 0.25);
		vec3 t = terra(p, lontano, luce, mt);
		// l'ombra a chiazze di un ulivo, l'ombra al piede del muretto
		float chioma = smoothstep(0.5, 0.62, fbm(p.xz * 2.2 + 13.0)) * dentro(length((p.xz - vec2(2.3, mondo.z + 3.6)) * vec2(0.6, 0.8)) - 1.1, 0.5);
		t *= 1.0 - 0.45 * chioma * ora_giorno * (1.0 - coperto);
		t *= 1.0 - 0.45 * smoothstep(muro_a - 0.5, muro_a, lontano);
		if (piove > 0.0) {
			t *= 0.75;
			float pozza = smoothstep(0.52, 0.6, fbm(p.xz * 0.8 + 11.0));
			t = mix(t, cielo(normalize(vec3(d.x, -d.y, d.z))) * 0.7, pozza * 0.45 * piove);
			vec2 g = p.xz * 4.0;
			vec2 cg = floor(g);
			float fase = fract(tempo_mondo * 1.4 + h(cg));
			float raggio = length(fract(g) - 0.3 - 0.4 * vec2(h(cg + 2.0), h(cg + 8.0)));
			float cerchio = (1.0 - smoothstep(0.015, 0.05, abs(raggio - fase * 0.3))) * (1.0 - fase) * step(0.45, h(cg + 4.0));
			t += vec3(0.4, 0.45, 0.52) * cerchio * luce * piove * (1.0 - smoothstep(4.0, 9.0, tg));
		}
		c = mix(t, aria, clamp(lontano * 0.012, 0.0, 0.2));
	}

	// --- ciuffi d'erba al piede del muretto
	float te = (muro_a - 0.18) / dz;
	vec3 pe = mondo + d * te;
	float ye = pe.y - quota_terra;
	if (te < tg && ye < 0.34) {
		float filo = pe.x * 38.0 + ye * (h(vec2(floor(pe.x * 7.0), 31.0)) - 0.5) * 60.0;
		float alto = (0.05 + 0.27 * h(vec2(floor(filo), 33.0))) * smoothstep(0.42, 0.7, n2(vec2(pe.x * 1.7, 8.0)));
		float erba = step(ye, alto) * step(abs(fract(filo) - 0.5), 0.34 * (1.0 - ye / max(alto, 0.01)) + 0.08);
		vec3 verde = stagione == 2 ? vec3(0.66, 0.55, 0.26) : vec3(0.3, 0.42, 0.16);
		c = mix(c, verde * luce * (0.55 + 1.6 * ye), erba);
	}

	// --- i vasi di coccio coi gerani, ai lati della porta: il primo piano che dà la profondità
	for (int i = 0; i < 3; i++) {
		vec3 vaso = i == 0 ? vec3(-1.0, 1.7, 1.0) : (i == 1 ? vec3(1.12, 2.5, 1.25) : vec3(-2.75, 3.4, 0.9));   // x, metri dalla porta, grandezza
		float tv = vaso.y / dz;
		vec3 pv = mondo + d * tv;
		vec2 v = vec2(pv.x - vaso.x, pv.y - quota_terra) / vaso.z;
		float m = px * tv;
		// l'ombra sotto
		if (tg < 1e4) {
			vec3 pt = mondo + d * tg;
			float o = length(vec2(pt.x - vaso.x, (pt.z - mondo.z - vaso.y) * 1.3) / vaso.z) - 0.24;
			c *= 1.0 - 0.5 * dentro(o, 0.12) * step(tg, tm);
		}
		if (tv > tg || abs(v.x) > 0.5 || v.y > 0.95 || v.y < 0.0) continue;
		float fuoriv = abs(v.x) - (0.115 + 0.085 * v.y / 0.34);
		float corpo = dentro(max(fuoriv, v.y - 0.34), m);
		float labbro = dentro(max(abs(v.x) - 0.225, abs(v.y - 0.35) - 0.035), m);
		vec3 coccio = vec3(0.66, 0.29, 0.14) * (0.82 + 0.3 * n2(v * 31.0));
		coccio *= 0.5 + 0.68 * clamp(0.62 - v.x * 2.4, 0.0, 1.0);
		coccio *= 1.0 - 0.3 * dentro(abs(v.y - 0.29) - 0.022, 0.01);
		c = mix(c, coccio * luce, corpo);
		c = mix(c, coccio * 1.2 * luce, labbro);
		// le foglie tonde del geranio, una sull'altra, con l'alone bruno
		for (int k = 0; k < 22; k++) {
			float j = float(k) + float(i) * 22.0;
			vec2 centro = vec2((h(vec2(j, 51.0)) - 0.5) * 0.46, 0.43 + 0.24 * h(vec2(j, 52.0)));
			vec2 f = v - centro;
			float r = 0.042 + 0.026 * h(vec2(j, 53.0));
			float d = length(f * vec2(1.0, 1.35)) - r - (n2(f * 48.0 + j) - 0.5) * 0.034 - (n2(f * 110.0) - 0.5) * 0.014;
			float a = dentro(d, m);
			if (a <= 0.0) continue;
			float giro = length(f * vec2(1.0, 1.25)) / r;
			vec3 verde = mix(vec3(0.1, 0.24, 0.07), vec3(0.34, 0.52, 0.19), h(vec2(j, 54.0)));
			verde *= (0.62 + 0.55 * clamp(0.5 + (f.y - f.x * 0.4) / r * 0.6, 0.0, 1.0)) * (0.65 + 1.0 * (centro.y - 0.4));
			verde = mix(verde, verde * vec3(0.75, 0.5, 0.4), smoothstep(0.16, 0.0, abs(giro - 0.55)) * 0.45);
			verde *= 0.8 + 0.4 * n2(f * 90.0 + j);
			c = mix(c, verde * luce, a);
		}
		// le ombrelle rosse: tanti fiorellini
		int ombrelle = stagione == 0 ? 2 : 5;
		for (int k = 0; k < ombrelle; k++) {
			float j = float(k) + float(i) * 6.0;
			vec2 centro = vec2((h(vec2(j, 41.0)) - 0.5) * 0.42, 0.64 + 0.2 * h(vec2(j, 42.0)));
			c = mix(c, vec3(0.2, 0.3, 0.1) * luce, dentro(abs(v.x - centro.x * 0.9) - 0.006, m) * step(0.45, v.y) * step(v.y, centro.y));
			vec2 f = v - centro;
			if (dot(f, f) > 0.012) continue;
			vec2 g = f * 34.0 + j;
			vec2 gi = floor(g);
			float petalo = dentro(length(fract(g) - 0.5 - (vec2(h(gi), h(gi + 3.0)) - 0.5) * 0.35) - 0.52, 0.1 + m * 34.0);
			float palla = dentro(length(f * vec2(1.0, 1.2)) - 0.07 - (n2(f * 60.0) - 0.5) * 0.03, m);
			vec3 rosso = mix(vec3(0.52, 0.02, 0.02), vec3(0.98, 0.18, 0.1), h(gi + 7.0)) * (0.75 + 0.45 * clamp(0.5 + f.y * 9.0, 0.0, 1.0));
			c = mix(c, rosso * luce, palla * (0.35 + 0.65 * petalo));
		}
	}

	// il velo di luce nel vano della porta
	c = mix(c, vec3(1.0, 0.93, 0.78), 0.07 * ora_giorno * (1.0 - coperto));
	// di sera la luce di casa esce dalla porta e scalda le chianche davanti
	if (tg < tm) {
		vec3 p = mondo + d * tg;
		c += vec3(0.2, 0.11, 0.035) * max(ora_notte, ora_crepuscolo * 0.4) * (1.0 - smoothstep(0.3, 3.2, length(vec2(p.x, (p.z - mondo.z) * 0.8))));
	}
	// pioggia: tre cortine a distanze diverse (spostandosi scorrono l'una sull'altra) e le gocce dall'architrave
	if (piove > 0.0) {
		vec3 q1 = mondo + d * (1.2 / dz), q2 = mondo + d * (4.0 / dz), q3 = mondo + d * (9.0 / dz);
		float acqua = gocce(q1.xy, 16.0, 11.0, 0.2) + gocce(q2.xy + 3.1, 10.0, 8.0, 0.3) * 0.6 + gocce(q3.xy + 7.7, 6.0, 6.0, 0.4) * 0.35;
		c += vec3(0.55, 0.62, 0.72) * acqua * (luce * 0.8 + 0.04) * piove;
		vec3 p0 = mondo + d * (0.12 / dz);
		float colonna = floor(p0.x * 9.0);
		float cade = fract(tempo_mondo * (0.7 + 0.5 * h(vec2(colonna, 1.0))) + h(vec2(colonna, 2.0)));
		float alto = p0.y - quota_terra;
		float y_goccia = 2.45 - cade * cade * 2.4;
		float goccia = (1.0 - smoothstep(0.008, 0.02, abs(fract(p0.x * 9.0) - 0.5) / 9.0)) * (1.0 - smoothstep(0.02, 0.07, abs(alto - y_goccia)));
		c += vec3(0.7, 0.8, 0.95) * goccia * step(0.55, h(vec2(colonna, 5.0))) * (luce * 0.8 + 0.06) * piove;
	}
	ALBEDO = c;
}
