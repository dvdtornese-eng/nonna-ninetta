// Il mare: fondale visto attraverso l'acqua (sabbia, scogli, posidonia, rifrazione e luce che balla), colore per
// profondità, riflesso del cielo e della costa, scia di sole, luna e lampara, schiuma sulla roccia, gocce di pioggia.
// Non usa le luci della scena né legge lo schermo: fa i suoi conti con gli stessi colori del cielo, così
// all'orizzonte i due si fondono. Con LEGGERA legge meno immagini per pixel.
render_mode unshaded, fog_disabled, cull_back;

#include "res://mondo/cielo/cielo_colori.gdshaderinc"

uniform sampler2D riva : filter_linear, repeat_disable;  // distanza dalla roccia, cotta (riva.res)
uniform sampler2D grana : repeat_enable, filter_linear_mipmap;  // RGB rumori morbidi, A rete di celle
uniform sampler2D increspature : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 riva_rett;
uniform vec2 scorri = vec2(0.0);
uniform vec3 luna_dir = vec3(0.0, -1.0, 0.0);
uniform float notte = 0.0;
uniform vec3 luce_acqua : source_color = vec3(1.0);
uniform vec3 acqua_chiara : source_color = vec3(0.07, 0.72, 0.68);  // il turchese del basso fondale
uniform vec3 acqua_fonda : source_color = vec3(0.02, 0.27, 0.5);
uniform float forza = 0.4;  // quanto è mosso: 0 olio, 1 burrasca (lisciata in mare.gd)
uniform float pioggia = 0.0;
uniform vec4 lampara = vec4(0.0);  // dove sta la lanterna del gozzo e quanto è accesa
uniform vec4 barche[3];  // x, z, seno e coseno della prua: l'ombra che le tiene sull'acqua

global uniform float tempo_mondo;

varying vec3 mondo;
varying vec2 pendenza;

// distanza dalla roccia in metri (fino a 32); fuori dalla mappa la riva della costa lontana, in formula
float da_riva(vec2 p) {
	vec2 uv = (p - riva_rett.xy) * riva_rett.zw;
	if (uv.x < 0.0 || uv.x > 1.0 || uv.y > 1.0) {
		return clamp(p.y - (37.15 + sin(p.x * 0.045) * 1.6 + sin(p.x * 0.013 + 1.0) * 2.4), 0.0, 32.0);
	}
	return textureLod(riva, uv, 0.0).r * 32.0;
}

// una sinusoide: somma l'altezza e la pendenza
float onda(vec2 p, vec2 dir, float lunga, float alta, float passo, inout vec2 pend) {
	float k = TAU / lunga;
	float a = dot(p, dir) * k - tempo_mondo * passo;
	pend += dir * (cos(a) * alta * k);
	return sin(a) * alta;
}

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float d = da_riva(w.xz);
	// al largo la griglia è troppo rada per le onde: le si spegne e restano le normali
	float k = smoothstep(0.5, 9.0, d) * (1.0 - smoothstep(40.0, 150.0, w.z - 35.0 + abs(w.x - 4.0) * 0.5)) * (0.35 + forza);
	vec2 pend = vec2(0.0);
	float y = 0.0;
	y += onda(w.xz, normalize(vec2(0.15, -1.0)), 17.0, 0.13, 1.25, pend);
	y += onda(w.xz, normalize(vec2(-0.55, -0.83)), 9.5, 0.07, 1.7, pend);
	y += onda(w.xz, normalize(vec2(0.8, -0.6)), 5.5, 0.03, 2.3, pend);
	y *= k;
	// contro la roccia l'acqua sale e scende
	y += sin(tempo_mondo * 1.35 + w.x * 0.45) * (0.025 + 0.06 * forza) * (1.0 - smoothstep(0.5, 5.0, d));
	VERTEX.y += y;
	pendenza = pend * k;
	mondo = w + vec3(0.0, y, 0.0);
}

float caso(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

// i cerchi delle gocce: una goccia per cella, ognuna col suo momento
vec2 gocce(vec2 p, float t) {
	vec2 i = floor(p);
	float h = caso(i);
	float fase = fract(t * 1.3 + h * 7.0);
	vec2 v = fract(p) - 0.5 - (vec2(h, fract(h * 17.3)) - 0.5) * 0.5;
	float r = length(v);
	float scarto = r - fase * 0.42;
	return v / max(r, 0.001) * sin(scarto * 55.0) * (1.0 - smoothstep(0.02, 0.09, abs(scarto))) * (1.0 - fase);
}

void fragment() {
	vec3 verso = CAMERA_POSITION_WORLD - mondo;
	float lontano = length(verso);
	vec3 V = verso / lontano;
	float t = tempo_mondo;
	float d = da_riva(mondo.xz);

	// --- increspature: trame che scorrono; lontano si spianano per non scintillare
	vec2 n1 = texture(increspature, (mondo.xz - scorri * 1.3) * 0.13 + vec2(0.0, -t * 0.026)).rg * 2.0 - 1.0;
	vec2 g = n1;
#ifndef LEGGERA
	vec2 n2 = texture(increspature, mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * (mondo.xz - scorri * 0.7) * 0.34 + vec2(t * 0.036, 0.0)).rg * 2.0 - 1.0;
	g = n1 * 0.65 + n2 * 0.45;
#endif
	g *= (0.16 + 0.42 * forza) / (1.0 + lontano * 0.016);
	// il moto lungo del largo, che dà il disegno alla superficie
	vec2 n3 = texture(increspature, mondo.xz * 0.024 + vec2(t * 0.005, -t * 0.008)).rg * 2.0 - 1.0;
	g += n3 * (0.09 + 0.2 * forza) / (1.0 + lontano * 0.0025);
	if (pioggia > 0.0 && lontano < 45.0) {
		vec2 c = gocce(mondo.xz * 1.7, t) + gocce(mondo.xz * 1.15 + 4.7, t + 0.43);
		g += c * 0.55 * pioggia * (1.0 - smoothstep(14.0, 45.0, lontano));
	}
	vec3 N = normalize(vec3(-pendenza.x - g.x, 1.0, -pendenza.y - g.y));

	vec4 largo = texture(grana, mondo.xz * 0.014 + vec2(t * 0.0016, t * 0.0011));
	vec4 vicino = texture(grana, mondo.xz * 0.11 - vec2(t * 0.009, t * 0.006));

	// --- il fondale: si guarda dentro l'acqua lungo il raggio rifratto. Al largo e da lontano non si vede: non si conta
	float prof = max(0.3 + d * 0.27 + (largo.r - 0.5) * 3.2 * smoothstep(1.0, 8.0, d), 0.2);
	vec3 massa = mix(acqua_chiara, acqua_fonda, smoothstep(1.8, 8.5, prof));
	vec3 corpo = massa;
	float si_vede = (1.0 - smoothstep(23.0, 31.0, d)) * (1.0 - smoothstep(140.0, 230.0, lontano));
	if (si_vede > 0.0) {
		vec3 T = refract(-V, N, 0.752);
		float cammino = prof / max(-T.y, 0.3);
		vec2 pf = mondo.xz + T.xz * min(cammino, 14.0);
		vec4 f1 = texture(grana, pf * 0.047);
#ifdef LEGGERA
		vec4 f2 = vicino;
#else
		vec4 f2 = texture(grana, pf * 0.19);
#endif
		vec3 fondo = vec3(0.62, 0.55, 0.37) * (0.82 + 0.36 * f2.g);  // la sabbia
		// scogli sommersi: più fitti sotto la scogliera; a tratti la cala è tutta sabbia, a tratti tutta roccia
		float scogli = smoothstep(0.47, 0.66, f1.g + (f2.r - 0.5) * 0.45 + 0.11 * (1.0 - smoothstep(0.5, 5.0, d)) + (largo.b - 0.55) * 0.55);
		scogli *= 1.0 - smoothstep(9.0, 18.0, d);
		vec3 roccia = mix(vec3(0.07, 0.065, 0.035), vec3(0.34, 0.29, 0.16), smoothstep(0.3, 0.72, f2.b));
		fondo = mix(fondo, roccia, scogli);
		// praterie di posidonia, scure, a chiazze con la sabbia in mezzo
		float prato = smoothstep(0.48, 0.68, f1.b + (f2.g - 0.5) * 0.35 + (largo.r - 0.5) * 0.4) * smoothstep(3.0, 8.0, d);
		fondo = mix(fondo, vec3(0.035, 0.14, 0.08) * (0.6 + 1.0 * f2.r), prato * 0.65);
#ifndef LEGGERA
		// la luce che il pelo dell'acqua concentra in una rete che balla
		if (d < 16.0 && sole_vis > 0.0) {
			float c1 = texture(grana, pf * 0.21 + vec2(t * 0.021, t * 0.013)).a;
			float c2 = texture(grana, pf * 0.17 - vec2(t * 0.017, -t * 0.019)).a;
			float rete = pow(clamp(1.0 - min(c1, c2) * 1.9, 0.0, 1.0), 3.0);
			fondo *= 1.0 + rete * 1.9 * (1.0 - smoothstep(0.7, 4.5, prof)) * sole_vis * (1.0 - velatura) * (1.0 - notte);
		}
#endif
		// l'acqua si mangia prima il rosso: in riva si vede il fondo, al largo resta il suo colore
		vec3 trasparenza = exp(-(cammino + prof * 0.6) * vec3(0.42, 0.085, 0.082)) * si_vede;
		corpo = fondo * trasparenza + massa * (1.0 - trasparenza);
	}
	// correnti e fondali lontani: il blu non è mai tutto uguale
	corpo *= 1.0 + (largo.g - 0.5) * 0.45 * smoothstep(8.0, 30.0, d);
	float onda_luce = 0.86 + 0.3 * clamp(dot(N, normalize(sole_dir + vec3(0.0, 0.5, 0.0))), 0.0, 1.0);
	corpo *= max(luce_acqua, vec3(0.07, 0.13, 0.22)) * onda_luce;  // di notte non diventa un buco nero

	// --- riflesso: il cielo, e sotto la scogliera la roccia chiara
	float nv = clamp(dot(N, V), 0.0, 1.0);
	float fresnel = 0.02 + 0.98 * pow(1.0 - nv, 5.0);
	vec3 R = reflect(-V, N);
	R.y = abs(R.y);
	R = normalize(R);
	vec3 specchio = colore_cielo(R);
#ifndef LEGGERA
	float costa_sp = (1.0 - smoothstep(0.5, 8.0, d)) * smoothstep(0.0, 0.35, -R.z) * (1.0 - smoothstep(0.08, 0.45, R.y));
	specchio = mix(specchio, vec3(0.3, 0.22, 0.12) * luce_acqua, costa_sp * 0.75);
	fresnel = max(fresnel, costa_sp * 0.3);
#endif
	vec3 c = mix(corpo, specchio * 0.9, min(fresnel, 0.68));

	// --- sole, luna e lampara sull'acqua: un colpo stretto e scintille nella scia
	float brilla = smoothstep(0.52, 0.72, vicino.b);
	float s = max(dot(R, sole_dir), 0.0);
	c += sole_colore * (pow(s, 600.0) * 4.0 + pow(s, 90.0) * brilla * 1.6 + pow(s, 22.0) * 0.12) * sole_vis * (1.0 - velatura);
	float m = max(dot(R, luna_dir), 0.0);
	c += vec3(0.55, 0.66, 0.95) * (pow(m, 500.0) * 2.2 + pow(m, 60.0) * brilla * 0.7 + pow(m, 14.0) * 0.06) * notte * (1.0 - velatura);
	// la strada d'argento sotto la luna: la luna è alta, lo specchio vero non si vedrebbe; si allunga sulla sua direzione
	float scia = max(dot(normalize(R.xz + vec2(1e-5)), normalize(luna_dir.xz + vec2(1e-5))), 0.0);
	c += vec3(0.4, 0.52, 0.8) * pow(scia, 60.0) * (0.09 + 1.1 * brilla * smoothstep(0.0, 0.35, g.y + 0.12)) * notte * (1.0 - velatura);
#ifndef LEGGERA
	// col sole alto lo specchio vero cade sotto la scogliera: il mare mosso lo sparge in scintille dalla sua parte
	float alto_sole = smoothstep(0.3, 0.65, sole_dir.y) * sole_vis * (1.0 - velatura) * (1.0 - notte);
	if (alto_sole > 0.0 && lontano < 220.0) {
		float strada = max(dot(normalize(R.xz + vec2(1e-5)), normalize(sole_dir.xz + vec2(1e-5))), 0.0);
		float s1 = texture(grana, mondo.xz * 0.53 + vec2(t * 0.055, t * 0.035)).g;
		float s2 = texture(grana, mondo.xz * 0.71 - vec2(t * 0.045, -t * 0.03)).b;
		float scintilla = smoothstep(0.54, 0.68, s1) * smoothstep(0.54, 0.68, s2);
		float dove = pow(strada, 5.0) * (1.0 - smoothstep(60.0, 220.0, lontano)) * smoothstep(3.0, 14.0, d);
		c += sole_colore * (scintilla * 2.6 + 0.05) * dove * alto_sole;
	}
#endif
	if (lampara.w > 0.0) {
		vec3 L = lampara.xyz - mondo;
		float dl = length(L);
		L /= dl;
		float sl = max(dot(R, L), 0.0);
		// la striscia rotta verso chi guarda e la pozza di luce sotto la barca
		float striscia = max(dot(normalize(R.xz + vec2(1e-5)), normalize(L.xz + vec2(1e-5))), 0.0);
		float lungo = pow(striscia, 900.0) * smoothstep(0.0, 0.3, g.y + 0.1) * (1.0 - smoothstep(20.0, 70.0, dl));
		c += vec3(1.0, 0.6, 0.22) * (pow(sl, 160.0) * 1.6 + lungo * 0.9 + 0.55 * exp(-dl * dl * 0.11)) * lampara.w;
	}

	// ombra e riflesso scuro sotto i gozzi
	for (int i = 0; i < 3; i++) {
		vec2 q = mondo.xz - barche[i].xy + n1 * 0.22;
		vec2 l = vec2(q.x * barche[i].w - q.y * barche[i].z, q.x * barche[i].z + q.y * barche[i].w) / vec2(1.25, 2.9);
		c *= 1.0 - 0.55 * (1.0 - smoothstep(0.35, 1.0, length(l)));
	}

	// --- schiuma: merletto contro la roccia, linee d'onda che arrivano, creste col mare mosso
	// la trina minuta: rumore per le chiazze, la rete di celle solo a bucarle (da sola pareva disegnata col compasso)
	vec4 trina = vec4(vicino.g, vicino.b, vicino.r, vicino.a);
	float bolle = 0.5;
#ifndef LEGGERA
	if (d < 7.0) {
		trina = texture(grana, mondo.xz * 0.37 + (vicino.rg - 0.5) * 0.22 + vec2(t * 0.021, -t * 0.017));
		bolle = texture(grana, mondo.xz * 0.9 - (trina.rg - 0.5) * 0.3 + vec2(-t * 0.035, t * 0.028)).g;
	}
#endif
	float merletto = smoothstep(0.34, 0.1, vicino.a + (vicino.g - 0.5) * 0.3);
	float dc = d + (vicino.r - 0.5) * 1.8 + (largo.g - 0.5) * 1.3;
	float respiro = 0.5 + 0.5 * sin(t * 1.35 + mondo.x * 0.45 + largo.r * 6.0);
	float orlo = 1.0 - smoothstep(0.05, 0.3 + respiro * 0.3 + forza * 0.7, dc);
	float alone = 1.0 - smoothstep(0.1, 0.5 + respiro * 0.55 + forza * 1.8, dc);
	float chiazze = smoothstep(0.56, 0.74, trina.r * 0.55 + vicino.g * 0.45 + alone * 0.26) * (1.0 - 0.55 * smoothstep(0.3, 0.75, trina.a));
	float fase = fract(dc * 0.3 + t * 0.19 + largo.b * 2.0);
	float linea = smoothstep(0.7, 0.9, fase) * (1.0 - smoothstep(0.9, 0.98, fase)) * (1.0 - smoothstep(1.0, 3.0 + forza * 5.0, dc));
	float schiuma = max(orlo * (0.65 + 0.35 * smoothstep(0.3, 0.7, trina.g)), min(alone * 2.0, 1.0) * chiazze * 0.85);
	schiuma = max(schiuma, linea * (0.15 + 0.85 * merletto) * (0.4 + forza));
	schiuma = max(schiuma, smoothstep(0.66, 0.76, vicino.g) * smoothstep(0.5, 0.68, largo.r) * smoothstep(0.55, 0.85, forza) * (0.3 + 0.7 * merletto) / (1.0 + lontano * 0.006));
	// vicino si sfalda in bolle
	schiuma = clamp(schiuma * (0.68 + 0.64 * smoothstep(0.25, 0.75, bolle)), 0.0, 1.0);
	c = mix(c, vec3(0.92, 0.95, 0.96) * max(luce_acqua, vec3(0.05, 0.07, 0.11)) * (0.9 + 0.3 * vicino.b), schiuma * 0.94);

	// --- foschia: in fondo il mare prende il colore dell'orizzonte in quella direzione
	vec3 basso = normalize(vec3(-V.x, 0.004, -V.z));
	float foschia = smoothstep(40.0, 900.0, lontano);
	foschia = max(pow(foschia, 0.8), smoothstep(700.0, 2200.0, lontano));
	foschia = max(foschia, velatura * smoothstep(8.0, 260.0, lontano) * 0.85);
	c = mix(c, colore_cielo(basso), foschia);
	ALBEDO = c;
}
