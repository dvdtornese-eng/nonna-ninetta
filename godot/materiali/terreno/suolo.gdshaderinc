// Il suolo della masseria e della campagna (portato da mondo.js e arricchito). Un solo materiale in coordinate
// del mondo: nessuna cucitura fra terreno, campagna e orizzonte. Con #define LEGGERA: niente normali, rilievo
// né seconda lettura contro la ripetizione.
#include "res://materiali/comune-terra/terra_comune.gdshaderinc"

// quattro suoli: colore in RGB, altezza in A (dove due si incontrano vince il più alto)
uniform sampler2D s_terra : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D s_prato : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D s_chianche : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D s_sterrato : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
#ifndef LEGGERA
uniform sampler2D n_01 : filter_linear_mipmap_anisotropic, repeat_enable;  // normali terra (rg) e prato (ba)
uniform sampler2D n_23 : filter_linear_mipmap_anisotropic, repeat_enable;  // normali chianche (rg) e sterrato (ba)
#endif
uniform sampler2D miscela : filter_linear_mipmap, repeat_disable;           // R terra, G prato, B chianche
uniform sampler2D colore_alto : source_color, filter_linear_mipmap, repeat_disable;

// stagione (scritti da terra.gd)
uniform float erba_secca = 0.75;     // estate 0,75 · autunno 0,35 · inverno e primavera 0
uniform float erba_fresca = 0.0;     // primavera 1
uniform float foglie_cadute = 0.0;   // autunno 1
uniform float terra_umida = 0.0;     // inverno 1, autunno 0,5: terra scura e muschio
uniform float fiori = 0.0;           // primavera 1: papaveri, margherite e ginestrini nei prati
uniform float polvere = 0.0;         // estate 1: la terra sbiancata dalla polvere

// il chiarore caldo che le finestre accese buttano a terra: xz del centro, raggio, forza (lo scrive finestre.gd)
uniform vec4 chiarori[12];
uniform int chiarori_n = 0;
uniform float lampade = 0.0;

// il cielo che le pozze rispecchiano: orizzonte e zenit di adesso (li scrive terra.gd quando piove)
uniform vec3 cielo_basso : source_color = vec3(0.68, 0.72, 0.77);
uniform vec3 cielo_alto : source_color = vec3(0.42, 0.5, 0.62);

const vec2 RETT_O = vec2(-31.75, -50.5);
const vec2 RETT_L = vec2(71.5, 96.0);

varying vec3 v_mondo;
varying vec3 v_nor;

void vertex() {
	v_mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_nor = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

// due letture della stessa immagine, la seconda girata, scelte a chiazze: la ripetizione non si vede più
vec4 suolo_vario(sampler2D s, vec2 uv, float scelta) {
	vec4 a = texture(s, uv);
#ifndef LEGGERA
	vec4 b = texture(s, mat2(vec2(0.8253, 0.5646), vec2(-0.5646, 0.8253)) * uv * 0.83 + vec2(0.37, 0.61));
	// dove si passa dall'una all'altra vince la più alta, così il confine non è una sfumatura
	float k = clamp((scelta - 0.5) * 3.0 + (b.a - a.a) * 0.8 + 0.5, 0.0, 1.0);
	return mix(a, b, smoothstep(0.3, 0.7, k));
#else
	return a;
#endif
}

void fragment() {
	vec2 xz = v_mondo.xz;
	float dist = length(CAMERA_POSITION_WORLD - v_mondo);
	// rumori: larghi (decine di metri), medi (metri), fini (decine di centimetri)
	float n_largo = texture(rumore, xz / 190.0).r;
	vec4 n_medio = texture(rumore, xz / 37.0);
	vec4 n_fine = texture(rumore, xz / 9.0);
	float n_vicino = n_fine.g;
	vec4 n_paese = texture(rumore, xz / 143.0);  // chiazze di un centinaio di metri, per la campagna lontana
	float n1 = n_largo * 0.6 + n_medio.g * 0.4;
	float n2 = n_medio.a * 0.55 + n_vicino * 0.45;

	// dentro il plastico comanda la miscela disegnata; verso i bordi sfuma nella campagna (6 m)
	vec2 p = (xz - RETT_O) / RETT_L;
	float bordo = min(min(p.x, 1.0 - p.x) * RETT_L.x, min(p.y, 1.0 - p.y) * RETT_L.y);
	float kp = smoothstep(0.0, 6.0, bordo);

	// la campagna intorno: appezzamenti di 26 × 18 m girati appena, con i bordi mossi; arato, prato o uliveto.
	// La formula del tipo è la stessa di mondo.js: il reparto verde la usa per piantare gli ulivi.
	vec2 q = mat2(vec2(0.98, -0.2), vec2(0.2, 0.98)) * xz;
	// oltre i muretti veri (90 m) i confini serpeggiano: a righe diritte, dall'alto, la campagna era una scacchiera
	q += (n_paese.gb - 0.5) * 30.0 * smoothstep(95.0, 175.0, length(xz));
	vec2 q_dritto = q;  // senza i bordi mossi: è la linea su cui il reparto verde mette i muretti veri
	q += vec2(n_medio.r, n_medio.g) * 1.4 - 0.7;
	float riga = floor(q.y / 18.0);
	q.x += mod(riga, 2.0) * 11.0 + riga * 3.7;
	vec2 ci = floor(q / vec2(26.0, 18.0));
	vec2 cf = fract(q / vec2(26.0, 18.0));
	float tipo = fract(fract(ci.x * 0.1234 + ci.y * 0.3871 + 0.17) * (37.7 + ci.x * 1.3 - ci.y * 0.7));
	vec2 dm = min(cf, 1.0 - cf) * vec2(26.0, 18.0);
	float d_bordo = min(dm.x, dm.y);
	vec2 qd = q_dritto + vec2(mod(floor(q_dritto.y / 18.0), 2.0) * 11.0 + floor(q_dritto.y / 18.0) * 3.7, 0.0);
	vec2 dd = min(fract(qd / vec2(26.0, 18.0)), 1.0 - fract(qd / vec2(26.0, 18.0))) * vec2(26.0, 18.0);
	float d_dritto = min(dd.x, dd.y);
	// entro questa distanza dal pozzo i muretti sono di pietra (campagna.gd: 90 m, 62 in leggera)
#ifdef LEGGERA
	float con_muri = 1.0 - smoothstep(58.0, 63.0, length(xz));
#else
	float con_muri = 1.0 - smoothstep(85.0, 91.0, length(xz));
#endif
	// muretti di campagna e solchi: si allargano e si attenuano con la distanza invece di spezzarsi a trattini
	float fw = max(0.1, fwidth(d_dritto));
	float fq = fwidth(q.y) * 2.4;
	float fuori = 1.0 - kp;
	// le righe dipinte lontane sbiadiscono e a tratti mancano (come i muretti veri, che non chiudono ogni campo)
	float resta = (1.0 - smoothstep(130.0, 330.0, dist)) * smoothstep(0.3, 0.55, n_paese.r);
	float muro = (1.0 - smoothstep(0.34 - fw, 0.34 + fw, d_dritto + 0.14 * (n2 - 0.5))) * min(1.0, 0.34 / fw) * fuori * (1.0 - con_muri) * resta;
	float ombra_muro = (1.0 - smoothstep(0.3, 1.3 + fw, d_dritto)) * (1.0 - muro) * fuori * max(resta, con_muri * 0.6);
	float arato = step(tipo, 0.38) * fuori;
	// i solchi: nelle vigne (tipo < 0,21, i filari del verde) lungo x; negli altri arati metà per traverso
	float traverso = step(0.21, tipo) * step(0.5, fract(tipo * 29.0));
	float fitti = step(0.21, tipo);  // nelle vigne un solco per filare (2,6 m), negli altri un passo e mezzo metro
	float passo_s = mix(2.4, 4.3, fitti);
	float asse = mix(q.y, q.x, traverso) + (n_vicino - 0.5) * 0.45;  // l'aratro non va col righello
	fq = mix(fwidth(q.y), fwidth(q.x), traverso) * passo_s;
	float solchi = sin(asse * passo_s + tipo * 40.0) * (1.0 - smoothstep(0.6, 1.9, fq)) * arato;
	vec3 campagna = tipo < 0.38 ? vec3(1.0, 0.0, 0.0) : (tipo < 0.72 ? vec3(0.12, 0.88, 0.0) : mix(vec3(0.6, 0.4, 0.0), vec3(0.85, 0.15, 0.0), smoothstep(0.35, 0.75, n1)));
	// capezzagna: fra i campi e il muretto una striscia di terra chiara battuta
	float capezzagna = (1.0 - smoothstep(0.7, 1.7, d_bordo)) * step(0.55, fract(tipo * 7.3)) * fuori;
	campagna = mix(campagna, vec3(0.0), capezzagna);
	// sul confine le erbacce, a orlo sfrangiato: due campi non si toccano a filo
	float ciglione = (1.0 - smoothstep(0.3, 2.1, d_bordo + (n_vicino - 0.5) * 2.6)) * fuori * (1.0 - capezzagna);
	campagna = mix(campagna, vec3(0.1, 0.82, 0.0), ciglione * 0.85);

	// i prati e la terra del plastico hanno l'orlo sfrangiato; l'aia no: le lastre si aprivano a pozzanghere
	vec3 disegnata = texture(miscela, clamp(p + (n_fine.rb - 0.5) * 1.3 / RETT_L, 0.0, 1.0)).rgb;
	disegnata.b = texture(miscela, clamp(p, 0.0, 1.0)).b;
	vec3 m = mix(campagna, disegnata, kp);
	vec4 w = vec4(m, max(0.0, 1.0 - m.r - m.g - m.b));
	vec4 mappe = texture(mappa, clamp(uv_mappa(xz), 0.0, 1.0));
	// sentieri battuti verso i luoghi: l'erba e la zolla lasciano il posto allo sterrato
	float via = mappe.b * (1.0 - w.z);
	w = mix(w, vec4(0.0, 0.0, 0.0, 1.0), via * 0.92);
	// pietrisco: chiazze di sassi nella campagna e ai margini dell'aia
	float pietrisco = smoothstep(0.88, 0.98, n_medio.r + (n_vicino - 0.5) * 0.5) * (1.0 - w.z);
	w.w += pietrisco * 0.55;
	// in riva: sabbia chiara e scoglio affiorante, anche lungo la costa fuori dal plastico
	float riva = smoothstep(28.5, 33.0, v_mondo.z + (n_medio.r - 0.5) * 7.0);
	riva = max(riva, 1.0 - smoothstep(-0.55, -0.15, v_mondo.y));
	w = mix(w, vec4(0.0, 0.0, 0.0, 1.0), riva);
	w /= max(w.x + w.y + w.z + w.w, 0.001);

	vec2 uv0 = xz / 2.5;
	vec2 uv1 = xz / 2.2;
	vec2 uv2 = xz / 4.0;  // un giro di chianche: lastre fra mezzo metro e un metro e mezzo
	vec2 uv3 = xz / 2.2;
#ifndef LEGGERA
	// chianche in rilievo: il raggio della vista scende nell'altezza delle lastre, così le fughe stanno più in basso
	{
		vec3 vd = (CAMERA_POSITION_WORLD - v_mondo) / dist;
		float k = (1.0 - smoothstep(6.0, 13.0, dist)) * smoothstep(0.05, 0.2, w.z);
		if (k > 0.001) {
			vec2 g1 = dFdx(uv2), g2 = dFdy(uv2);
			float passo = 1.0 / floor(mix(12.0, 6.0, clamp(vd.y, 0.0, 1.0)));
			vec2 dp = -vd.xz / max(vd.y, 0.4) * (0.022 / 4.0 * k * passo);
			vec2 u = uv2, ua = uv2;
			float h_l = 1.0, h = textureGrad(s_chianche, u, g1, g2).a, ha = h, la = 1.0;
			for (int i = 0; i < 12; i++) {
				if (h >= h_l) break;
				ua = u; ha = h; la = h_l;
				h_l -= passo;
				u += dp;
				h = textureGrad(s_chianche, u, g1, g2).a;
			}
			float d1 = h - h_l, d0 = ha - la;
			uv2 = mix(u, ua, clamp(d1 / (d1 - d0 + 0.0001), 0.0, 1.0));
		}
	}
#endif
	float scelta = texture(rumore, xz / 23.0 + 0.3).a;
	vec4 c0 = suolo_vario(s_terra, uv0, scelta);
	vec4 c1 = suolo_vario(s_prato, uv1, 1.0 - scelta);
	vec4 c2 = texture(s_chianche, uv2);
	vec4 c3 = suolo_vario(s_sterrato, uv3, scelta);

	// l'erba secondo la stagione, a chiazze: secca e bionda d'estate, verde tenera in primavera
	{
		float l = lumin(c1.rgb);
		float macchie = clamp(erba_secca * (0.25 + n_medio.r * 1.1 + (n_vicino - 0.5) * 0.7), 0.0, 1.0);
		c1.rgb = mix(c1.rgb, vec3(l) * vec3(1.78, 1.5, 0.92) + vec3(0.012, 0.01, 0.004), macchie);
		c1.rgb = mix(c1.rgb, vec3(l) * vec3(0.98, 1.36, 0.55), erba_fresca * (0.35 + 0.4 * n_medio.g));
	}
	// la terra rossa salentina: calda e mai nera; le pietre bianche un filo meno sparate
	c0.rgb = mix(c0.rgb * vec3(0.9, 0.9, 0.95), c0.rgb * 0.6, smoothstep(0.3, 0.8, c0.a));
	c0.rgb = mix(vec3(lumin(c0.rgb)), c0.rgb, 0.7) * 0.93;
	// zolle: il colore gira dal bruno al rosso a chiazze di pochi metri
	c0.rgb *= mix(vec3(0.85, 0.86, 0.89), vec3(1.1, 1.05, 0.98), smoothstep(0.2, 0.8, n_vicino * 0.55 + n_medio.g * 0.45));
	c3.rgb = mix(c3.rgb, c3.rgb * vec3(1.12, 1.1, 1.0), riva);
	// lastre di calcare: chiare e calde, non grigio ardesia
	c2.rgb *= vec3(0.9, 0.855, 0.76);

	vec4 a = w * (1.0 + 2.0 * vec4(c0.a, c1.a, c2.a, c3.a));
	float ma = max(max(a.x, a.y), max(a.z, a.w)) - 0.28;
	vec4 b = max(a - ma, vec4(0.0));
	b /= max(b.x + b.y + b.z + b.w, 0.0001);
	vec3 c = c0.rgb * b.x + c1.rgb * b.y + c2.rgb * b.z + c3.rgb * b.w;

	// l'aia: ogni zona di chianche ha il suo tono, le fughe sono piene di terra e con le scarpe se ne porta in giro.
	// D'estate il sole le sbiancava: si abbassano solo allora (l'inverno resta com'è)
	if (b.z > 0.01) {
		float fuga = 1.0 - smoothstep(0.3, 0.65, c2.a);
		float portata = smoothstep(0.45, 0.8, texture(rumore, xz / 6.5 + 0.55).r * 0.7 + n_vicino * 0.3);
		c *= mix(1.0, 0.82 + 0.36 * texture(rumore, xz / 5.7 + 0.21).g, b.z);
		c = mix(c, vec3(0.23, 0.155, 0.09) * (0.7 + 0.6 * n2), b.z * clamp(fuga * 0.16 + portata * 0.22, 0.0, 0.34));
		c *= mix(1.0, 0.82, polvere * b.z);
	}

	// macchie larghe: dentro il plastico le dà il colore del plastico di Davide, fuori il rumore
	float lm = lumin(texture(colore_alto, clamp(p, 0.0, 1.0)).rgb);
	c *= mix(0.8 + 0.42 * n2, clamp(lm / 0.2, 0.8, 1.2), kp * 0.55);
	c *= 0.9 + 0.22 * n_largo;
	c = mix(c, c * vec3(1.12, 1.0, 0.82), smoothstep(0.55, 0.85, n_medio.g) * 0.5);
	c *= 1.0 - fuori * (0.2 * solchi + 0.2 * ombra_muro);
	// ogni campo il suo tono: chi appena zappato, chi stinto dal sole
	float suo = fract(tipo * 17.13 + 0.31);
	c *= mix(vec3(1.0), mix(vec3(0.84, 0.9, 0.93), vec3(1.2, 1.1, 0.96), suo), fuori);
	c = mix(c, vec3(0.3, 0.26, 0.19) * (0.6 + 0.8 * n2), muro * 0.9);

	// le stagioni a colpo d'occhio: polvere chiara d'estate, terra scura e muschio d'inverno, fiori in primavera
	c = mix(c, vec3(lumin(c)) * vec3(1.26, 1.05, 0.72), polvere * 0.3 * (b.x + b.w) * smoothstep(0.25, 0.8, n_medio.r));
	// terra bagnata d'inverno: rosso bruno pieno (virata al grigio spegneva tutta la campagna)
	c *= mix(vec3(1.0), vec3(0.88, 0.73, 0.62), terra_umida * (b.x + 0.6 * b.w));
	c *= mix(vec3(1.0), vec3(0.84, 0.8, 0.74), terra_umida * b.z);
	// lontano i campi d'inverno sono seminati: un velo di verde fresco sull'arato
	c = mix(c, vec3(0.07, 0.13, 0.022) * (0.7 + 0.7 * n2), terra_umida * fuori * smoothstep(0.3, 0.75, n_medio.g) * b.x * 0.65);
	c = mix(c, vec3(0.05, 0.085, 0.018) * (0.6 + 1.2 * n2), terra_umida * smoothstep(0.56, 0.8, n_vicino) * (b.x + 0.5 * b.w) * 0.42);
	// le vigne della masseria (i filari di mondo/verde corrono lungo x): terra smossa sotto le viti, fra un filare
	// e l'altro l'erba d'inverno. Senza, erano due rettangoli rossi tutti uguali.
	float vigna_o = step(-29.4, xz.x) * step(xz.x, -4.1) * step(6.2, xz.y) * step(xz.y, 22.4);
	float vigna_e = step(17.2, xz.x) * step(xz.x, 36.2) * step(5.2, xz.y) * step(xz.y, 22.8);
	if (vigna_o + vigna_e > 0.5) {
		float passo_v = mix(1.6, 1.611, vigna_o);
		float dal_filare = abs(fract((xz.y - mix(6.0, 7.0, vigna_o)) / passo_v + 0.5) - 0.5) * passo_v;
		float fv = fwidth(xz.y);
		float erboso = smoothstep(0.32 - fv, 0.52 + fv, dal_filare + (n_fine.r - 0.5) * 0.65) * smoothstep(0.32, 0.66, n_medio.g + (n_vicino - 0.5) * 0.9);
		vec3 cover = mix(vec3(0.075, 0.14, 0.022), vec3(0.19, 0.2, 0.05), n_vicino) * (0.75 + 0.5 * n2);
		cover = mix(cover, vec3(lumin(cover)) * vec3(1.8, 1.45, 0.75), erba_secca);
		float quanto = b.x + b.w * 0.6;
		c = mix(c, c * vec3(1.32, 1.18, 1.02), quanto * 0.6);
		c = mix(c, cover, erboso * quanto * 0.92);
		// il rilievo della porca: un fianco al sole, l'altro in ombra, e la riga scura ai piedi delle viti
		c *= 1.0 + quanto * (0.14 * sin((xz.y - mix(6.0, 7.0, vigna_o)) / passo_v * TAU) - 0.3 * (1.0 - smoothstep(0.04, 0.3 + fv, dal_filare)));
	}

	// la campagna d'inverno: ogni appezzamento ha due colture (grano appena nato a righe, terra rossa arata,
	// stoppie, maggese, prati di acetosella gialla), sennò erano rettangoli rossi tutti uguali
	if (fuori > 0.001) {
		float h1 = fract(tipo * 57.31 + 0.13);
		float h2 = fract(tipo * 131.7 + 0.57);
		float di_qua = step(0.5, h2);
		float lungo = mix(cf.y, cf.x, di_qua) + (n_fine.r - 0.5) * 0.06 + (n_medio.g - 0.5) * 0.12;
		float taglio = 0.3 + 0.4 * h1;
		float due = step(fract(tipo * 23.9), 0.85);
		float parte = step(taglio, lungo) * due;
		float sorte = fract(tipo * 93.17 + parte * 0.43);
		float confine = mix(1.0, smoothstep(0.25, 1.3, abs(lungo - taglio) * mix(18.0, 26.0, di_qua) + (n_vicino - 0.5) * 1.4), due);
		// righe: larghe quanto si vede; dove il passo scende sotto il pixel si fondono nella media
		float verso = step(0.5, fract(sorte * 7.7));
		float asse_r = mix(q.y, q.x, verso) + (n_vicino - 0.5) * 0.5;
		float fr = fwidth(mix(q.y, q.x, verso));
		float passo_r = 1.7 + 1.5 * fract(sorte * 13.3);
		float righe = mix(smoothstep(-0.4, 0.4, sin(asse_r * TAU / passo_r)), 0.5, smoothstep(0.22, 0.55, fr / passo_r));
		float secco = clamp(erba_secca * 1.2, 0.0, 1.0);
		vec3 paglia = vec3(0.42, 0.29, 0.085);
		vec3 grano = mix(vec3(0.11, 0.235, 0.028), paglia, secco);
		vec3 erbetta = mix(vec3(0.19, 0.27, 0.042), paglia * 0.8, secco);
		vec3 rossa = vec3(0.28, 0.115, 0.036);
		vec3 bruna = vec3(0.155, 0.085, 0.042);
		vec3 coltura;
		float quanto = 0.9;
		float giallo = 0.0;
		if (tipo < 0.38) {
			if (sorte < 0.26) {
				coltura = mix(bruna, rossa * 1.15, righe);
			} else if (sorte < 0.6) {
				coltura = mix(rossa * 0.85, grano * 1.1, righe * 0.85 + 0.1);
			} else if (sorte < 0.74) {
				coltura = mix(grano, erbetta, smoothstep(0.3, 0.7, n_medio.r));
			} else if (sorte < 0.87) {
				coltura = mix(paglia * 0.55, paglia * 0.95, righe);
			} else {
				coltura = mix(bruna * 0.8, bruna * 1.3, righe);
			}
		} else if (tipo < 0.72) {
			if (sorte < 0.22) {
				coltura = erbetta;
				quanto = 0.45;
			} else if (sorte < 0.6) {
				coltura = erbetta;
				quanto = 0.55;
				giallo = 1.0;
			} else if (sorte < 0.8) {
				coltura = mix(vec3(0.15, 0.14, 0.06), vec3(0.23, 0.17, 0.07), n_medio.a);
				quanto = 0.75;
			} else {
				coltura = mix(rossa * 0.9, grano, righe * 0.8 + 0.1);
			}
		} else {
			coltura = c;
			quanto = 0.0;
			giallo = step(0.5, sorte) * 0.7;
		}
		float campo = fuori * (1.0 - capezzagna) * (1.0 - riva) * (1.0 - muro) * smoothstep(0.3, 1.9, d_bordo + (n_vicino - 0.5) * 2.2);
		float grana = clamp(0.55 + lumin(c) * 4.5, 0.7, 1.3);
		c = mix(c, coltura * (0.9 + 0.4 * n2) * grana, quanto * campo * confine);
		// fra le due colture un filo d'erbacce
		c = mix(c, erbetta * 0.8, (1.0 - confine) * campo * 0.7);
		// l'acetosella fiorita (gennaio-marzo) e la ruchetta: chiazze gialle
		giallo *= campo * confine * max(smoothstep(0.7, 1.0, terra_umida), fiori);
		if (giallo > 0.01) {
			float chiazza = smoothstep(0.32, 0.56, texture(rumore, xz / 17.0 + 0.41).b);
			float punti = mix(smoothstep(0.5, 0.72, texture(rumore, xz / 3.1).r), 0.7, smoothstep(30.0, 70.0, dist));
			c = mix(c, vec3(0.66, 0.52, 0.015), chiazza * punti * giallo);
		}
		// il terreno non è un biliardo: dossi appena accennati, con la luce da una parte
		float dosso = texture(rumore, (xz + vec2(6.0, 4.0)) / 75.0).g - texture(rumore, (xz - vec2(6.0, 4.0)) / 75.0).g;
		c *= 1.0 + clamp(dosso * 1.5, -0.3, 0.3) * fuori;
	}
	if (fiori > 0.01) {
		vec4 f = texture(rumore, xz / 2.3 + 0.19);
		float prato = smoothstep(0.25, 0.7, b.y) * fiori * smoothstep(0.42, 0.66, n_medio.r);
		float punto = smoothstep(0.76, 0.82, f.b) * prato;
		vec3 petalo = f.g < 0.45 ? vec3(0.6, 0.03, 0.012) : (f.g < 0.6 ? vec3(0.75, 0.72, 0.6) : vec3(0.75, 0.48, 0.015));
		// lontano i punti si fondono in una velatura, senza scintillare
		c = mix(c, petalo, mix(punto, prato * 0.14, smoothstep(14.0, 40.0, dist)));
	}

	// scoglio: placche di calcare chiaro che affiorano in riva
	float scoglio = riva * smoothstep(0.68, 0.9, texture(rumore, xz / 14.0).g + (n_vicino - 0.5) * 0.6);
	c = mix(c, vec3(0.27, 0.23, 0.165) * (0.8 + 0.4 * texture(rumore, xz / 3.1).b), scoglio * 0.35);

	// foglie d'autunno sotto gli alberi (e qualcuna portata dal vento)
	if (foglie_cadute > 0.01) {
		float quante = clamp(mappe.g * 1.25 + smoothstep(0.7, 0.9, n_medio.g) * 0.3 * kp, 0.0, 1.0) * foglie_cadute;
		if (quante > 0.01) {
			vec4 f1 = texture(rumore, xz / 2.9);
			vec4 f2 = texture(rumore, xz.yx / 2.1 + 0.5);
			float f = max(smoothstep(0.86 - quante * 0.2, 0.9 - quante * 0.2, f1.b), smoothstep(0.88 - quante * 0.18, 0.92 - quante * 0.18, f2.b));
			// secche di ulivo, fico e vite: paglierine e brune (arancio vivo su terra bagnata parevano coriandoli)
			vec3 cf_col = mix(vec3(0.21, 0.105, 0.03), vec3(0.3, 0.235, 0.085), smoothstep(0.3, 0.7, f1.g));
			cf_col = mix(cf_col, vec3(0.13, 0.135, 0.06), smoothstep(0.6, 0.8, f2.g));
			c = mix(c, cf_col, f * step(0.02, quante) * 0.8);
		}
	}

	// lontano i campi si fondono in chiazze larghe (oliveti, stoppie, terra): niente tasselli fino all'orizzonte
	float lontananza = smoothstep(75.0, 380.0, dist) * fuori * (1.0 - riva);
	vec3 paese = mix(vec3(0.16, 0.135, 0.058), vec3(0.17, 0.082, 0.04), smoothstep(0.42, 0.66, n_medio.b * 0.4 + n_largo * 0.6));
	paese = mix(paese, vec3(0.085, 0.1, 0.045), smoothstep(0.55, 0.75, n_paese.a));
	paese *= mix(vec3(1.0), vec3(0.8, 0.68, 0.6), terra_umida * 0.6);
	c = mix(c, paese * (0.75 + 0.5 * n2), lontananza * 0.42);

	// piede scuro sotto edifici, muretti e pozzo (solo dentro la mappa)
	vec2 um = uv_mappa(xz);
	float dentro_mappa = step(0.0, um.x) * step(um.x, 1.0) * step(0.0, um.y) * step(um.y, 1.0);
	float ao = mix(1.0, mappe.r, dentro_mappa);
	c *= mix(0.45, 1.0, ao);

	// pioggia: tutto si scurisce (restando caldo) e si lucida; nelle conche di lastre e sterrato restano le pozze,
	// con l'orlo di terra fradicia. Nei campi poche: la terra beve.
	float pozza = 0.0;
	float ruvido = 0.96;
	if (bagnato > 0.01) {
		float conca = texture(rumore, xz / 8.0 + 0.7).r * 0.82 + n_vicino * 0.18;
		conca += (b.z * (1.0 - c2.a) + b.w * 0.12) * 0.22 - fuori * 0.1;
		float quanto = bagnato * (1.0 - b.y * 0.8) * (1.0 - riva);
		pozza = smoothstep(0.762, 0.792, conca) * quanto;
		float orlo = smoothstep(0.685, 0.768, conca) * (1.0 - pozza) * quanto * (1.0 - 0.6 * fuori);
		c *= mix(vec3(1.0), vec3(0.74, 0.68, 0.64) + 0.12 * b.y, bagnato);
		c *= 1.0 - 0.22 * orlo;
		// sott'acqua si vede il fondo, più scuro: il chiaro lo fa il cielo riflesso (in fondo)
		c = mix(c, c * 0.68 + vec3(0.012, 0.016, 0.022), pozza);
		ruvido = mix(ruvido, mix(0.66, 0.5, b.z), bagnato);
		ruvido = mix(ruvido, 0.28, orlo);
		ruvido = mix(ruvido, 0.07, pozza);
	}

	// di notte la ghiaia chiara, scolorita, sembrava neve: i sassi chiari si smorzano, la terra resta appena bruna
	// e il cielo la riempie di meno (le lampade no: AO_LIGHT_AFFECT è basso)
	vec3 buia = c * mix(1.0, min(1.0, 0.11 / max(lumin(c), 0.001)), 0.6);
	buia = mix(buia, vec3(lumin(buia)) * vec3(0.92, 0.94, 1.08), 0.55);
	ALBEDO = mix(c, buia, ora_notte);
	ROUGHNESS = ruvido;
	SPECULAR = mix(0.18, 0.34, max(pozza, bagnato * 0.6)) * (1.0 - 0.4 * ora_notte);
	AO = ao * mix(1.0, 0.94, ora_notte);
	if (lampade > 0.01) {
		float chiaro = 0.0;
		for (int i = 0; i < chiarori_n; i++) {
			float d = length(xz - chiarori[i].xy) / chiarori[i].z;
			chiaro += chiarori[i].w * max(0.0, 1.0 - d * d) * max(0.0, 1.0 - d * d);
		}
		EMISSION = c * vec3(1.9, 0.95, 0.32) * min(chiaro, 1.2) * lampade;
	}
	AO_LIGHT_AFFECT = 0.25;

	vec3 ng = normalize(v_nor);
	vec3 nw = ng;
#ifndef LEGGERA
	{
		vec2 nx = vec2(0.0);
		nx += b.x * (texture(n_01, uv0).rg * 2.0 - 1.0);
		nx += b.y * (texture(n_01, uv1).ba * 2.0 - 1.0);
		nx += b.z * (texture(n_23, uv2).rg * 2.0 - 1.0);
		nx += b.w * (texture(n_23, uv3).ba * 2.0 - 1.0);
		// solchi dell'arato anche nella luce
		float onda_solco = cos(asse * passo_s + tipo * 40.0) * 0.22 * arato * (1.0 - smoothstep(0.4, 1.4, fq));
		nx += onda_solco * vec2(traverso, 1.0 - traverso);
		nx *= (1.0 - pozza) * (1.0 - scoglio * 0.5);
		vec3 tg = normalize(vec3(1.0, 0.0, 0.0) - ng * ng.x);
		vec3 bt = normalize(vec3(0.0, 0.0, 1.0) - ng * ng.z);
		nw = normalize(tg * nx.x * 1.25 + bt * nx.y * 1.25 + ng * sqrt(max(0.05, 1.0 - dot(nx, nx))));
		if (pozza > 0.3 && dist < 25.0) {
			// cerchi delle gocce che si allargano
			vec2 cella = floor(xz * 1.7);
			vec2 dentro = fract(xz * 1.7) - 0.5;
			float caso = fract(sin(dot(cella, vec2(127.1, 311.7))) * 43758.5453);
			float t = fract(TIME * 0.9 + caso);
			float r = length(dentro - (vec2(caso, fract(caso * 17.3)) - 0.5) * 0.5);
			float onda = sin((r - t * 0.42) * 60.0) * smoothstep(0.06, 0.0, abs(r - t * 0.42)) * (1.0 - t);
			nw = normalize(nw + vec3(dentro.x, 0.0, dentro.y) * onda * 0.8);
		}
	}
#endif
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
	if (pozza > 0.01) {
		// lo specchio dell'acqua: dall'alto si vede il fondo, di taglio il cielo (Schlick), con le nuvole e, basso
		// sull'orizzonte, il profilo scuro di ciò che sta intorno. Il grigio tutto uguale pareva vernice.
		vec3 occhio = normalize(CAMERA_POSITION_WORLD - v_mondo);
		vec3 r = reflect(-occhio, nw);
		float su = clamp(r.y, 0.0, 1.0);
		float f = 0.3 + 0.62 * pow(1.0 - clamp(dot(occhio, nw), 0.0, 1.0), 2.0);
		float nube = textureLod(rumore, r.xz / (su + 0.2) * 0.21 + xz / 23.0 + TIME * 0.004, 0.0).r;
		vec3 cielo = mix(cielo_basso, cielo_alto, su) * (0.62 + 0.8 * smoothstep(0.32, 0.72, nube));
		float profilo = 0.04 + 0.22 * smoothstep(0.35, 0.7, textureLod(rumore, vec2(atan(r.z, r.x) * 0.477, 0.31), 0.0).r);
		cielo *= mix(0.68, 1.0, smoothstep(profilo - 0.05, profilo + 0.05, su));
		ALBEDO *= 1.0 - pozza * f;
		SPECULAR = mix(SPECULAR, 0.1, pozza);
		EMISSION = mix(EMISSION, EMISSION + cielo * f, pozza);
	}
}
