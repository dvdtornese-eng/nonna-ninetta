// La pelle delle case: il colore cotto in Blender (calce, pietra leccese, persiane, porte, con l'ombra di contatto)
// più, in coordinate del mondo, la grana della calce, lo zoccolo sporco, l'umido che sale, crepe, colature e la
// pioggia. Nessuna coordinata UV per i dettagli: nessuna cucitura.
#include "res://materiali/comune-terra/terra_comune.gdshaderinc"

uniform sampler2D atlante : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grana : filter_linear_mipmap_anisotropic, repeat_enable;     // R grana, G macchie
#ifndef LEGGERA
uniform sampler2D grana_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
#endif
uniform float polvere = 0.0;            // estate 1 (lo scrive terra.gd)
uniform float lampade = 0.0;            // Ambiente.lampade_k (lo scrive terra.gd)
uniform vec4 finestre[16];              // centro di ogni finestra, w = quanto è accesa
uniform vec3 finestre_n[16];            // da che parte guarda
uniform vec4 porte[7];                  // piede di ogni porta sul suo piano, w = mezza larghezza
uniform vec4 porte_n[7];                // xyz da che parte guarda, w = altezza

varying vec3 v_mondo;
varying vec3 v_nor;

// dove sporgono cornici e copertine (case.py): x0, x1, z0, z1 del corpo e la quota sotto la pietra. Sotto ci va
// l'ombra che il sole non riesce a disegnare (sporgono 9 cm, meno di un punto dell'ombra vera)
const vec4 CORPI[8] = { vec4(-9.75, 0.2, -38.0, -9.65), vec4(0.2, 21.4, -38.0, -27.2), vec4(21.4, 31.6, -38.1, -2.8),
	vec4(27.3, 32.2, -22.4, -11.9), vec4(10.2, 19.4, -38.0, -35.8), vec4(3.25, 7.85, -8.0, -7.5),
	vec4(18.15, 21.4, -8.0, -7.5), vec4(7.85, 18.15, -8.45, -7.05) };
const float SOTTO_CORNICE[8] = { 5.13, 7.23, 5.68, 6.88, 8.18, 3.0, 3.0, 5.3 };

// Una riga di fuga antialiasata: 1 sulla fuga, 0 fuori (d = distanza in metri dalla mezzeria, l = mezza larghezza,
// px = quanto è largo un punto dello schermo, in metri: si misura fuori dai rami, sennò ai bordi sfarfalla)
float fessura(float d, float l, float px) {
	return (1.0 - smoothstep(l - px, l + px, d)) * min(1.0, l * 1.6 / max(px, 0.0001));
}

// Distanza dal bordo di un riquadro (negativa dentro), in metri
float riquadro(vec2 p, vec2 basso, vec2 alto) {
	vec2 d = max(basso - p, p - alto);
	return max(d.x, d.y);
}

// Il legno della porta in (u dal centro, v da terra): a due ante, tavole in piedi, specchiature che coincidono con i
// riquadri in rilievo del modello (case.py), chiodi, toppa e anello di ferro, il piede consumato dall'acqua.
// Torna il colore (lineare) e in a la ruvidità.
vec4 legno_porta(vec2 p, float mezza, float alta, float seme) {
	float anta = p.x < 0.0 ? -1.0 : 1.0;
	vec2 q = vec2(abs(p.x), p.y);
	float tavola = floor((p.x + mezza) / 0.165);
	float tono = fract(sin(tavola * 17.3 + seme * 5.1) * 437.58);
	float vena = texture(rumore, vec2(p.x * 3.1 + tono, p.y * 0.16)).b;
	float nodi = texture(rumore, vec2(p.x * 1.7 + seme, p.y * 0.9)).g;
	vec3 c = mix(vec3(0.15, 0.078, 0.034), vec3(0.28, 0.16, 0.072), clamp(vena * 1.1 - 0.05 + (tono - 0.5) * 0.5, 0.0, 1.0));
	c *= 1.0 - 0.35 * smoothstep(0.72, 0.9, nodi);
	float px = max(fwidth(p.x), 0.0015);
	// le fughe fra le tavole
	float fuga = abs(fract((p.x + mezza) / 0.165) - 0.5) * 0.165;
	c *= 1.0 - 0.4 * smoothstep(0.0775 - px, 0.0825, fuga);
	// specchiature: ombra tutto intorno, un filo di luce sul bordo alto
	for (int i = 0; i < 2; i++) {
		vec2 basso = vec2(0.04, i == 0 ? 0.25 : alta * 0.52);
		vec2 su = vec2(mezza - 0.08, i == 0 ? alta * 0.45 : alta - 0.2);
		float d = riquadro(q, basso, su);
		c *= 1.0 - 0.55 * (1.0 - smoothstep(0.0, 0.035 + px, abs(d - 0.012)));
		c *= 1.0 + 0.22 * step(d, 0.0);
		c += vec3(0.07, 0.042, 0.02) * (1.0 - smoothstep(0.006, 0.016 + px, abs(q.y - su.y + 0.02))) * step(d, -0.004);
	}
	// lo spacco fra le due ante e il battente
	c *= 1.0 - 0.75 * (1.0 - smoothstep(0.006, 0.01 + px, q.x));
	// il legno esposto ingrigisce in basso, dove schizza la pioggia
	float consumo = 1.0 - smoothstep(0.1, 0.75, p.y + (vena - 0.5) * 0.45);
	c = mix(c, vec3(lumin(c)) * vec3(1.25, 1.15, 1.0) + 0.015, consumo * 0.7);
	float ruvido = 0.62;
	// chiodi a testa tonda sulle due traverse
	vec2 g = vec2(q.x - mezza * 0.5, p.y - (p.y < alta * 0.3 ? 0.14 : (p.y < alta * 0.75 ? alta * 0.485 : alta - 0.1)));
	g.x = abs(fract(g.x / 0.17 + 0.5) - 0.5) * 0.17;
	float chiodo = (1.0 - smoothstep(0.016, 0.02 + px, length(g))) * step(q.x, mezza - 0.07) * step(0.07, q.x);
	// l'anello sull'anta destra e la toppa sotto
	vec2 a = p - vec2(0.13, 1.08);
	float anello = 1.0 - smoothstep(0.009, 0.013 + px, abs(length(a) - 0.055));
	float toppa = step(riquadro(a, vec2(-0.028, -0.17), vec2(0.028, -0.09)), 0.0) * step(0.0, anta);
	float ferro = clamp(chiodo + anello + toppa, 0.0, 1.0);
	c = mix(c, vec3(0.02, 0.018, 0.017) + vec3(0.09, 0.08, 0.07) * chiodo * smoothstep(0.0, 0.014, g.y), ferro);
	ruvido = mix(ruvido, 0.4, ferro);
	return vec4(c, ruvido);
}

void vertex() {
	v_mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_nor = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 base = texture(atlante, UV).rgb;
	float l = lumin(base);
	float massimo = max(base.r, max(base.g, base.b));
	float sat = (massimo - min(base.r, min(base.g, base.b))) / max(massimo, 0.001);
	// che cosa è, letto dal colore cotto
	float persiana = smoothstep(1.08, 1.25, base.g / max(base.r, 0.001)) * step(l, 0.25);
	float porta = smoothstep(0.3, 0.45, sat) * smoothstep(0.14, 0.07, l);
	float pietra = smoothstep(0.26, 0.4, sat) * smoothstep(0.1, 0.2, l) * (1.0 - persiana);
	float calce = smoothstep(0.1, 0.22, l) * (1.0 - smoothstep(0.24, 0.36, sat)) * (1.0 - persiana);

	vec3 ng = normalize(v_nor) * (FRONT_FACING ? 1.0 : -1.0);
	vec3 tb = pow(abs(ng), vec3(4.0));
	tb /= tb.x + tb.y + tb.z;
	vec2 tx = v_mondo.zy * 0.62, ty = v_mondo.xz * 0.62, tz = v_mondo.xy * 0.62;
	vec3 d = texture(grana, tx).rgb * tb.x + texture(grana, ty).rgb * tb.y + texture(grana, tz).rgb * tb.z;
	vec3 dl = texture(grana, tx * 0.21).rgb * tb.x + texture(grana, ty * 0.21).rgb * tb.y + texture(grana, tz * 0.21).rgb * tb.z;
	float u_muro = tb.x > tb.z ? v_mondo.z : v_mondo.x;
	float n_muro = tb.x > tb.z ? v_mondo.x : v_mondo.z;
	vec2 faccia = vec2(u_muro + n_muro * 0.37, v_mondo.y);
	vec4 r_largo = texture(rumore, faccia / 11.0);
	vec4 r_medio = texture(rumore, faccia / 3.3 + 0.41);
	float parete = 1.0 - tb.y;
	float alto = v_mondo.y - quota_suolo(v_mondo.xz);

	vec3 c = base;
	// calce: mai bianco pieno (brucerebbe al sole), appena calda; macchie larghe di riprese di pittura
	c = mix(c, c * vec3(0.92, 0.885, 0.82) + vec3(0.025, 0.02, 0.012), calce);
	c = mix(c, c * mix(vec3(0.97, 0.94, 0.88), vec3(1.07, 1.045, 1.0), smoothstep(0.1, 0.9, r_largo.r)), calce);
	c *= mix(1.0, (0.62 + 0.76 * d.r) * (0.9 + 0.2 * dl.g), (0.35 + 0.55 * max(calce, pietra)) * (1.0 - 0.7 * smoothstep(0.7, 0.9, ng.y) * step(2.0, alto)));
	// pietra leccese: miele chiaro, a grana e a filari appena diversi
	c = mix(c, c * vec3(1.06, 0.98, 0.84) * (0.86 + 0.28 * r_medio.b), pietra);
	// persiane verniciate (un po' scolorite dal sole) e portoni di legno con le venature
	c = mix(c, c * (0.85 + 0.35 * r_medio.g) * vec3(0.95, 1.08, 1.04), persiana);
	float vena = texture(rumore, vec2(u_muro * 2.6, v_mondo.y * 0.12)).b;
	c = mix(c, c * (0.65 + 0.8 * vena) * vec3(1.15, 1.0, 0.85), porta);

	// lo zoccolo sporco di terra e l'umido che sale, a bordo irregolare
	float bordo_z = alto - (r_medio.r - 0.5) * 0.3 - (dl.g - 0.5) * 0.16 - (d.r - 0.5) * 0.22;
	float zoccolo = (1.0 - smoothstep(0.38, 0.62, bordo_z)) * parete;
	float umido = (1.0 - smoothstep(0.5, 1.6, bordo_z + (r_largo.g - 0.5) * 1.0)) * parete;
	// segni del tempo, non un'alluvione: una velatura calda appena accennata e solo al piede un po' di terra schizzata
	c = mix(c, c * vec3(0.94, 0.91, 0.84), umido * 0.35 * calce);
	c = mix(c, vec3(0.46, 0.39, 0.29) * (0.7 + 0.6 * d.r), zoccolo * 0.12 * max(calce, pietra));
	c = mix(c, c * vec3(0.84, 0.76, 0.64), (1.0 - smoothstep(0.02, 0.14, bordo_z)) * parete * 0.35);
	// scrostature: la calce caduta lascia vedere il tufo, soprattutto in basso
	// (in alto niente: macchie brune sparse sulla calce pulita sembravano adesivi)
	float scrosta = smoothstep(0.962, 0.985, texture(rumore, faccia / 5.2 + 0.13).g + (d.g - 0.5) * 0.3) * calce * parete * (1.0 - smoothstep(0.5, 1.5, alto));
	c = mix(c, vec3(0.5, 0.4, 0.26) * (0.7 + 0.6 * d.r), scrosta * 0.45);
	// crepe sottili: le curve di livello del rumore, solo a tratti
	float n_crepa = texture(rumore, faccia / 6.5 + vec2(0.7, 0.2)).a + (d.g - 0.5) * 0.09;
	float spess = max(0.006, fwidth(n_crepa) * 0.7);
	float crepa = (1.0 - smoothstep(0.0, spess, abs(n_crepa - 0.5))) * smoothstep(0.82, 0.92, r_largo.b) * calce * parete;
	c = mix(c, c * 0.62, crepa * 0.6);
	// colature di pioggia: righe verticali, a chiazze
	float riga = texture(rumore, vec2(u_muro * 0.33, v_mondo.y * 0.014 + 0.3)).g * 0.7 + texture(rumore, vec2(u_muro * 1.1, v_mondo.y * 0.03)).a * 0.3;
	float colatura = smoothstep(0.66, 0.92, riga) * parete * smoothstep(0.4, 0.8, r_largo.r) * calce;
	c = mix(c, c * vec3(0.8, 0.77, 0.69), colatura * (0.45 + 0.15 * bagnato));
	// a nord il piede resta in ombra e prende il verde delle alghe
	float nord = smoothstep(0.2, 0.8, -ng.z);
	c = mix(c, c * vec3(0.66, 0.8, 0.55), umido * nord * smoothstep(0.35, 0.65, r_medio.g) * calce);
	// lastrico dei terrazzi: chiazze di licheni scuri
	float sopra = smoothstep(0.7, 0.9, ng.y) * step(2.0, alto);
	// larghi e leggeri: fitti e scuri, dall'alto facevano un disegno ripetuto
	c = mix(c, c * vec3(0.82, 0.8, 0.72), sopra * smoothstep(0.6, 0.95, texture(rumore, v_mondo.xz / 17.0).r + (d.r - 0.5) * 0.12));
	// il terrazzo di coccio e calce è caldo, non grigio
	c = mix(c, c * vec3(1.05, 0.96, 0.84), sopra);

	// d'estate a mezzogiorno la calce e i terrazzi bruciavano: un tono sotto, con ombre di polvere a chiazze
	c *= mix(1.0, 0.8 + 0.12 * r_largo.g, polvere * ora_giorno * max(calce, sopra));

	float muratura = calce * parete;
	float rilievo_y = 0.0;  // smusso delle fughe per la normale
	float px_su = fwidth(v_mondo.y), px_lungo = fwidth(v_mondo.x + v_mondo.z);
	if (muratura > 0.3) {
		// i conci di tufo si indovinano sotto la calce: filari di 27 cm, di più dove l'intonaco è magro
		float fila = floor(v_mondo.y / 0.27);
		float lungo = u_muro + n_muro + fila * 0.381 + 0.11 * sin(fila * 7.1);
		float da_fila = (0.5 - abs(fract(v_mondo.y / 0.27) - 0.5)) * 0.27;
		float da_testa = (0.5 - abs(fract(lungo / 0.68) - 0.5)) * 0.68;
		float magro = smoothstep(0.3, 0.75, r_largo.g + (r_medio.r - 0.5) * 0.5);
		float giunto = max(fessura(da_fila, 0.008, px_su), fessura(da_testa, 0.006, px_lungo)) * (0.1 + 0.9 * magro) * muratura;
		c *= 1.0 - 0.09 * giunto;
		// ogni concio beve la calce a modo suo
		float suo = fract(sin(fila * 12.9898 + floor(lungo / 0.68) * 78.233) * 43758.5453);
		c *= 1.0 + (suo - 0.5) * 0.065 * magro * muratura;
		rilievo_y = (fract(v_mondo.y / 0.27) - 0.5 > 0.0 ? 1.0 : -1.0) * fessura(da_fila, 0.02, px_su) * magro;
	}
	// lo zoccolo di conci sotto la calce data e ridata: un gradino basso e chiaro che stacca la casa dalla terra
	if (muratura > 0.3 && alto < 0.4) {
		float alt_z = 0.32;
		float fila = step(0.16, alto);
		float lungo = u_muro + n_muro + fila * 0.37;
		float concio = floor(lungo / 0.74);
		float suo = fract(sin(concio * 41.3 + fila * 9.7) * 43758.5453);
		// (tufo pieno e scuro pareva la riga di fango di un'alluvione: traspare appena dalla calce, concio per concio)
		vec3 tufo = mix(c * vec3(0.9, 0.85, 0.74), vec3(0.5, 0.41, 0.27) * (0.6 + 0.8 * d.r), 0.18 + 0.22 * suo) * (0.92 + 0.16 * dl.g);
		float giunti = max(fessura((0.5 - abs(fract(lungo / 0.74) - 0.5)) * 0.74, 0.008, px_lungo), fessura(abs(alto - 0.16), 0.007, px_su));
		tufo *= 1.0 - 0.22 * giunti;
		tufo *= mix(0.78, 1.0, smoothstep(0.0, 0.12, alto + (d.g - 0.5) * 0.1));  // schizzi al piede
		tufo *= 1.0 + 0.12 * smoothstep(alt_z - 0.035, alt_z - 0.02, alto);       // il filo di luce sullo spigolo
		float px = max(px_su, 0.002);
		c = mix(c, tufo, (1.0 - smoothstep(alt_z - px, alt_z + px, alto)) * muratura);
		// il gradino fa un filo d'ombra sopra, dove la calce gli si appoggia
		c *= 1.0 - 0.13 * (1.0 - smoothstep(0.0, 0.03, abs(alto - alt_z - 0.02))) * muratura;
		rilievo_y *= step(alt_z, alto);
	}
	// l'ombra sotto cornici e copertine
	if (parete > 0.3) {
		for (int i = 0; i < 8; i++) {
			vec4 b = CORPI[i];
			float giu = SOTTO_CORNICE[i] - v_mondo.y;
			if (giu > 0.0 && giu < 0.55 && v_mondo.x > b.x - 0.04 && v_mondo.x < b.y + 0.04 && v_mondo.z > b.z - 0.04 && v_mondo.z < b.w + 0.04) {
				float k = 1.0 - smoothstep(0.0, 0.55, giu + (d.g - 0.5) * 0.08);
				c *= 1.0 - (0.34 * k * k + 0.12 * (1.0 - smoothstep(0.05, 0.08, giu))) * parete;
			}
		}
#ifndef LEGGERA
		// sotto i davanzali: l'ombra della pietra e le lacrime di pioggia
		for (int i = 0; i < 16; i++) {
			vec3 dv = v_mondo - finestre[i].xyz;
			if (dv.y > -0.45 || dv.y < -2.2 || abs(dot(dv, finestre_n[i]) + 0.054) > 0.07) continue;
			float lato = abs(dv.x * finestre_n[i].z - dv.z * finestre_n[i].x);
			if (lato > 0.75) continue;
			float giu = -dv.y - 0.6;
			c *= 1.0 - 0.24 * (1.0 - smoothstep(0.0, 0.2, giu)) * step(0.0, giu) * (1.0 - smoothstep(0.52, 0.72, lato));
			float lacrima = smoothstep(0.42, 0.72, textureLod(rumore, vec2(u_muro * 0.9, v_mondo.y * 0.045), 0.0).a);
			float ai_lati = smoothstep(0.2, 0.55, lato) * (1.0 - smoothstep(0.55, 0.75, lato + (d.g - 0.5) * 0.25));  // dalle punte del davanzale
			c *= mix(vec3(1.0), vec3(0.82, 0.78, 0.68), lacrima * ai_lati * step(0.0, giu) * (1.0 - smoothstep(0.05, 0.9, giu + (d.r - 0.5) * 0.4)) * calce);
		}
#endif
	}

	float ruvido = mix(0.93, 0.66, persiana);
	ruvido = mix(ruvido, 0.72, porta);
	// le porte di legno: dentro il loro vano, sopra la soglia
	if (v_mondo.y < 2.9) {
		for (int i = 0; i < 7; i++) {
			vec3 dv = v_mondo - porte[i].xyz;
			vec3 n = porte_n[i].xyz;
			vec2 p = vec2(dv.x * n.z - dv.z * n.x, dv.y);
			if (abs(p.x) < porte[i].w - 0.004 && p.y > 0.105 && p.y < porte_n[i].w - 0.002 && abs(dot(dv, n)) < 0.065) {
				vec4 legno = legno_porta(p, porte[i].w, porte_n[i].w, float(i));
				// ai lati e in alto il vano fa ombra
				c = legno.rgb * mix(0.55, 1.0, smoothstep(0.0, 0.1, porte[i].w - abs(p.x))) * mix(0.5, 1.0, smoothstep(0.0, 0.28, porte_n[i].w - p.y));
				ruvido = legno.a;
			}
		}
	}
	if (bagnato > 0.01) {
		// la calce beve: si scurisce, di più in basso e lungo le colature
		float beve = bagnato * clamp(0.45 + umido * 0.5 + colatura * 0.15 + sopra, 0.0, 1.0);
		c *= mix(1.0, 0.68, beve);
		ruvido = mix(ruvido, 0.55, bagnato * (0.4 + sopra * 0.6));
	}
	ALBEDO = notturno(c);
	ROUGHNESS = ruvido;
	SPECULAR = 0.25;

	// di notte: un filo di chiaro di luna perché i muri restino leggibili, e la luce calda delle finestre sul muro
	vec3 luce = vec3(0.0);
	if (lampade > 0.01) {
		float somma = 0.0;
		for (int i = 0; i < 16; i++) {
			vec3 dv = v_mondo - finestre[i].xyz;
			dv.y *= dv.y < 0.0 ? 0.75 : 1.35;
			float r2 = dot(dv, dv);
			if (r2 < 7.0 && dot(v_mondo - finestre[i].xyz, finestre_n[i]) > -0.4) {
				float k = 1.0 - r2 / 7.0;
				somma += k * k * k * finestre[i].w;
			}
		}
		luce = vec3(1.0, 0.56, 0.22) * somma * lampade * 0.85;
	}
	// il riverbero dell'aia chiara e della terra, che scalda le ombre in basso sui muri
	vec3 riverbero = vec3(0.075, 0.052, 0.034) * ora_giorno * parete * (1.0 - 0.6 * smoothstep(0.3, 5.0, alto));
	EMISSION = c * (luce + riverbero) + notturno(c) * vec3(0.003, 0.006, 0.016) * ora_notte;

#ifndef LEGGERA
	vec3 nx = texture(grana_n, tx).xyz * 2.0 - 1.0, ny = texture(grana_n, ty).xyz * 2.0 - 1.0, nz = texture(grana_n, tz).xyz * 2.0 - 1.0;
	vec3 pw = tb.x * vec3(0.0, nx.y, nx.x) + tb.y * vec3(ny.x, 0.0, ny.y) + tb.z * vec3(nz.x, nz.y, 0.0);
	// l'ondulazione dell'intonaco steso a mano, visibile nella luce radente
	float e = 0.5;
	float o0 = texture(rumore, faccia / 4.0).g;
	vec2 onda = vec2(texture(rumore, (faccia + vec2(e, 0.0)) / 4.0).g - o0, texture(rumore, (faccia + vec2(0.0, e)) / 4.0).g - o0);
	pw -= (tb.x > tb.z ? vec3(0.0, onda.y, onda.x) : vec3(onda.x, onda.y, 0.0)) * 0.1 * calce * parete;
	pw.y += rilievo_y * 0.55 * muratura;
	// sulle pareti di taglio al sole (est e ovest a mezzogiorno) una normale mossa accendeva e spegneva a macchie:
	// il rilievo resta leggero, la grana la porta il colore
	NORMAL = normalize(NORMAL + mix(0.45, 0.2, tb.x * parete) * (VIEW_MATRIX * vec4(pw, 0.0)).xyz);
#endif
}
