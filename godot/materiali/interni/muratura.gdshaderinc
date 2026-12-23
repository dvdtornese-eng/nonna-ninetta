// Il guscio della casa rifatto punto per punto, senza immagini: chianche in cucina, cementine in sala,
// basole in cantina, conci di tufo, calce tirata a mano e le ombre negli angoli. Dall'atlante si prende solo
// l'ombra cotta (livello sfocato): così può stare a 1024 pixel. UV2.x: 0 oggetto, 1 pavimento, 2 muro o volta, 3 camino.

uniform float grana_muri = 1.0;   // 0 sui telefoni deboli: niente pori né rilievo, meno conti per punto

vec3 lin(vec3 c) { return pow(c, vec3(2.2)); }
float h21(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}
float rum2(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}

// lo stesso rumore girato: la griglia non si vede
float macchia(vec2 p) { return rum2(mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p); }

// Lastre o conci a file: torna la distanza dal giunto (m); `tono` è il caso della lastra, `bordo` il verso del giunto vicino
float lastre(vec2 p, vec2 misura, float gioco, out float tono, out vec2 bordo) {
	float riga = floor(p.y / misura.y);
	float x = p.x / misura.x + h21(vec2(riga, 7.0));
	float k = floor(x);
	float da = k + (h21(vec2(k, riga)) - 0.5) * gioco;
	if (x < da) {
		k -= 1.0;
		da = k + (h21(vec2(k, riga)) - 0.5) * gioco;
	}
	float a = k + 1.0 + (h21(vec2(k + 1.0, riga)) - 0.5) * gioco;
	if (x > a) {
		k += 1.0;
		da = a;
		a = k + 1.0 + (h21(vec2(k + 1.0, riga)) - 0.5) * gioco;
	}
	float dx = min(x - da, a - x) * misura.x;
	float fy = p.y - riga * misura.y;
	float dy = min(fy, misura.y - fy);
	tono = h21(vec2(k * 3.7 + 1.0, riga * 1.3));
	bordo = dx < dy ? vec2(x - da < a - x ? -1.0 : 1.0, 0.0) : vec2(0.0, fy < misura.y - fy ? -1.0 : 1.0);
	return min(dx, dy);
}

// Le cementine salentine della sala: quattro piastrelle fanno un fiore. `aa` è quanto è largo un pixel (m)
vec3 cementina(vec2 p, float aa) {
	vec2 t = p / 0.2;
	vec2 cella = floor(t), f = fract(t);
	if (mod(cella.x, 2.0) > 0.5) f.x = 1.0 - f.x;
	if (mod(cella.y, 2.0) > 0.5) f.y = 1.0 - f.y;
	float a = aa * 5.0;
	vec3 crema = lin(vec3(0.85, 0.79, 0.66)), cotto = lin(vec3(0.64, 0.29, 0.19)), ocra = lin(vec3(0.76, 0.55, 0.25));
	vec3 col = crema;
	float r0 = length(f), r1 = length(1.0 - f);
	float d = (f.x + f.y) * 0.707, s = abs(f.x - f.y) * 0.707;
	float petalo = s - 0.17 * sin(3.14159 * clamp((d - 0.2) / 0.72, 0.0, 1.0));
	col = mix(col, lin(vec3(0.34, 0.46, 0.45)), (1.0 - smoothstep(-a, a, petalo)) * step(0.2, d) * step(d, 0.92));
	float foglia = min(length((f - vec2(0.64, 0.08)) * vec2(1.0, 2.3)), length((f - vec2(0.08, 0.64)) * vec2(2.3, 1.0)));
	col = mix(col, ocra, 1.0 - smoothstep(0.2 - a, 0.2 + a, foglia));
	col = mix(col, cotto, 1.0 - smoothstep(0.3 - a, 0.3 + a, r0));
	col = mix(col, crema, 1.0 - smoothstep(0.21 - a, 0.21 + a, r0));
	col = mix(col, ocra, 1.0 - smoothstep(0.11 - a, 0.11 + a, r0));
	col = mix(col, cotto, 1.0 - smoothstep(0.27 - a, 0.27 + a, r1));
	col = mix(col, lin(vec3(0.27, 0.32, 0.35)), 1.0 - smoothstep(0.025 - a, 0.025 + a, abs(r1 - 0.41)));
	float giunto = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y)) * 0.2;
	col *= 1.0 - 0.3 * (1.0 - smoothstep(0.001, 0.001 + aa, giunto));
	return mix(col, lin(vec3(0.70, 0.60, 0.47)), smoothstep(0.014, 0.04, aa));   // lontano: la tinta media
}

// l'ombra degli angoli: dove muri, pavimento e volta s'incontrano la luce entra meno
float ombra_angoli(vec3 l, vec3 n, float alto) {
	vec2 lati = l.x < -3.775 ? vec2(-8.6, -3.95) : (l.x > 3.775 ? vec2(3.95, 9.4) : vec2(-3.6, 3.6));
	float dx = max(min(l.x - lati.x, lati.y - l.x), 0.0);
	float dz = max(2.8 - abs(l.z), 0.0);
	vec3 an = abs(n);
	// davanti alla porta aperta non si scurisce: di lì entra la luce
	float porta = (l.z > 0.0 && abs(lati.y - 3.6) < 0.1) ? smoothstep(0.55, 1.0, abs(l.x)) : 1.0;
	float ao = 1.0 - 0.3 * exp(-dx * 4.0) * (1.0 - an.x) - 0.3 * exp(-dz * 4.0) * (1.0 - an.z) * porta
		- 0.28 * exp(-max(alto, 0.0) * 4.5) * (1.0 - an.y);
	return max(ao, 0.4) * (1.0 - 0.18 * smoothstep(2.3, 4.1, alto));
}

// Il guscio al punto `l` (locale della casa). Cambia colore, ruvidezza e il piegare della normale (nel mondo)
void muratura(float tipo, vec3 l, vec3 n, float alto, float cotta, float aa, inout vec3 col, inout float r, inout vec3 piega) {
	bool cantina = l.x < -3.775;
	bool sala = l.x > 3.775;
	float fine = (1.0 - smoothstep(0.008, 0.025, aa)) * grana_muri;   // da lontano sparisce, sennò sfarfalla
	float tono;
	vec2 bordo;
	if (tipo > 0.5 && tipo < 1.5 && n.y > 0.7) {
		float ombra = clamp(cotta / (cantina ? 0.42 : (sala ? 0.55 : 0.66)), 0.25, 1.08);
		if (sala) {
			col = cementina(l.xz - vec2(3.95, -2.8), aa);
			col *= 0.9 + 0.14 * macchia(l.xz * 1.7) + 0.06 * macchia(l.xz * 9.0) * fine;
			r = 0.55 + 0.3 * rum2(l.xz * 2.3);
		} else {
			float d = lastre(l.xz + vec2(0.0, 2.8), cantina ? vec2(0.74, 0.56) : vec2(0.66, 0.47), cantina ? 0.55 : 0.4, tono, bordo);
			vec3 base = cantina ? mix(lin(vec3(0.64, 0.59, 0.50)), lin(vec3(0.72, 0.66, 0.56)), tono)
				: mix(lin(vec3(0.80, 0.70, 0.56)), lin(vec3(0.88, 0.80, 0.66)), tono);
			if (tono > 0.88) base *= vec3(1.0, 0.9, 0.82);
			float chiazze = macchia(l.xz * 3.1 + tono * 17.0) * 0.6 + macchia(l.xz * 13.0) * 0.4;
			base *= 0.87 + 0.26 * chiazze;
			if (fine > 0.0) base *= 1.0 - 0.15 * smoothstep(0.74, 0.95, macchia(l.xz * 57.0)) * fine;
			float giunto = 1.0 - smoothstep(0.003, 0.004 + aa, d);
			float smusso = 1.0 - smoothstep(0.0, 0.028, d);
			col = mix(base * (1.0 - 0.14 * smusso), lin(vec3(0.46, 0.39, 0.30)), giunto);
			piega = vec3(bordo.x, 0.0, bordo.y) * smusso * 0.3 + vec3(tono - 0.5, 0.0, h21(vec2(tono, 3.0)) - 0.5) * 0.09;
			r = mix(0.52 + 0.3 * chiazze, 0.97, giunto);
			if (cantina) {
				float umido = smoothstep(0.55, 0.75, rum2(l.xz * 0.85 + 4.0));
				col *= 1.0 - 0.28 * umido;
				r = mix(r, 0.3, umido * (1.0 - giunto));
			}
		}
		col *= ombra;
	} else if (tipo > 2.5) {
		// il camino di pietra leccese: conci sovrapposti, venature, i fori della pietra tenera
		vec2 p = abs(n.y) > 0.7 ? l.xz : vec2(abs(n.x) > abs(n.z) ? l.z : l.x, alto);
		float y = fract(alto / 0.45) * 0.45;
		float giunto = 1.0 - smoothstep(0.002, 0.003 + aa, min(y, 0.45 - y));
		vec3 base = lin(vec3(0.88, 0.77, 0.56));
		base *= 0.86 + 0.16 * macchia(p * vec2(2.5, 15.0)) + 0.12 * macchia(p * 7.0);
		if (fine > 0.0) base *= 1.0 - 0.09 * smoothstep(0.72, 0.95, macchia(p * 61.0)) * fine;
		col = mix(base, lin(vec3(0.58, 0.49, 0.36)), giunto * 0.85 * (1.0 - step(0.7, abs(n.y))));
		col *= clamp(cotta / 0.34, 0.6, 1.12);
		r = 0.82;
	} else if (tipo > 1.5) {
		bool volta = n.y < -0.3;
		vec2 p = volta ? l.xz : vec2(abs(n.x) > abs(n.z) ? l.z : l.x, alto);
		if (cantina) {
			float d = lastre(p, vec2(0.5, 0.262), 0.2, tono, bordo);
			vec3 base = mix(lin(vec3(0.82, 0.75, 0.61)), lin(vec3(0.77, 0.69, 0.54)), smoothstep(0.15, 0.85, tono));
			if (tono > 0.93) base = lin(vec3(0.85, 0.79, 0.67));
			base *= 0.89 + 0.12 * macchia(vec2(p.x * 2.0, p.y * 17.0)) + 0.12 * macchia(p * 6.0);
			if (fine > 0.0) base *= 1.0 - 0.18 * smoothstep(0.72, 0.95, macchia(p * 63.0)) * fine;
			float giunto = 1.0 - smoothstep(0.004, 0.005 + aa, d);
			float smusso = 1.0 - smoothstep(0.0, 0.028, d);
			base *= 1.0 + 0.16 * smusso * bordo.y;
			col = mix(base, lin(vec3(0.72, 0.67, 0.55)), giunto);
			vec3 lungo = abs(n.x) > abs(n.z) && !volta ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0);
			piega = (lungo * bordo.x + (volta ? vec3(0.0, 0.0, 1.0) : vec3(0.0, 1.0, 0.0)) * bordo.y) * smusso * (1.0 - giunto) * 0.45;
			r = 0.95;
			// l'umido che risale dal pavimento, con l'orlo di salnitro
			float su = alto + (rum2(p * 2.6) - 0.5) * 0.55;
			col *= mix(vec3(0.6, 0.62, 0.52), vec3(1.0), smoothstep(0.2, 0.62, su));
			col = mix(col, lin(vec3(0.80, 0.77, 0.68)), (1.0 - smoothstep(0.02, 0.09, abs(su - 0.62))) * rum2(p * 9.0) * 0.55);
			col *= clamp(cotta / 0.42, 0.5, 1.15);
		} else {
			// la calce: tinta calda, pennellate disuguali, rilievo tirato a mano, zoccolo sbucciato
			col *= vec3(1.0, 0.95, 0.87);
			float m = macchia(p * 1.3) * 0.45 + macchia(p.yx * 3.7 + 11.0) * 0.35 + macchia(p * 11.0) * 0.2;
			col *= 0.91 + 0.17 * m;
			if (fine > 0.0) col *= 1.0 + (macchia(p * 14.0) - macchia((p + vec2(0.0, 0.012)) * 14.0)) * 0.3 * fine;
			float segni = (1.0 - smoothstep(0.05, 0.55, alto)) * smoothstep(0.35, 0.8, macchia(p * vec2(4.0, 6.0)));
			col = mix(col, col * vec3(0.66, 0.56, 0.45), segni * 0.8);
			r = 0.9;
		}
	}
}
