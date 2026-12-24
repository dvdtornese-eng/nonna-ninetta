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

// Lastre o conci a file: torna la distanza dal giunto (m); `tono` è il caso della lastra, `bordo` i versi dei due giunti
// più vicini (uno in piedi, uno per lungo), `lati` le loro distanze (spigoli tondi). `alzate`: quanto sono disuguali le file
float lastre(vec2 p, vec2 misura, float gioco, float alzate, out float tono, out vec2 bordo, out vec2 lati) {
	float riga = floor(p.y / misura.y);
	float sotto = (riga + (h21(vec2(13.0, riga)) - 0.5) * alzate) * misura.y;
	if (p.y < sotto) {
		riga -= 1.0;
		sotto = (riga + (h21(vec2(13.0, riga)) - 0.5) * alzate) * misura.y;
	}
	float sopra = (riga + 1.0 + (h21(vec2(13.0, riga + 1.0)) - 0.5) * alzate) * misura.y;
	if (p.y > sopra) {
		riga += 1.0;
		sotto = sopra;
		sopra = (riga + 1.0 + (h21(vec2(13.0, riga + 1.0)) - 0.5) * alzate) * misura.y;
	}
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
	float fy = p.y - sotto;
	float dy = min(fy, sopra - p.y);
	tono = h21(vec2(k * 3.7 + 1.0, riga * 1.3));
	bordo = vec2(x - da < a - x ? -1.0 : 1.0, fy < sopra - p.y ? -1.0 : 1.0);
	lati = vec2(dx, dy);
	return min(dx, dy);
}

// I fori tondi della pietra tenera (uno per casella, quanti lo dice `quanti` 0…1): da vicino restano forellini
float fori(vec2 p, float passo, float quanti) {
	vec2 t = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p / passo;
	vec2 c = floor(t);
	vec2 f = fract(t) - 0.5 - (vec2(h21(c), h21(c + 19.0)) - 0.5) * 0.5;
	float raggio = 0.08 + 0.2 * h21(c + 3.0);
	return step(1.0 - quanti, h21(c + 9.0)) * (1.0 - smoothstep(raggio * 0.5, raggio, length(f * vec2(1.0, 1.5))));
}

// il giunto con lo spigolo consumato: tondo di raggio `raggio`
float spigolo_tondo(vec2 lati, float raggio) { return raggio - length(max(raggio - lati, vec2(0.0))); }

// L'intonaco tirato a mano, in metri di spessore: bozze larghe, bozze piccole e passate di cazzuola a due versi
float intonaco(vec2 p) {
	float verso = smoothstep(0.42, 0.58, macchia(p * 1.6 + 8.0));
	// (si mescolano le due passate, non le coordinate: sennò escono righe a ricciolo)
	float passate = mix(macchia(mat2(vec2(0.87, 0.5), vec2(-0.5, 0.87)) * p * vec2(3.0, 13.0)),
		macchia(mat2(vec2(0.62, -0.78), vec2(0.78, 0.62)) * p * vec2(3.0, 13.0)), verso);
	return macchia(p * 2.3) * 0.022 + macchia(p * 6.5 + 7.0) * 0.007 + passate * 0.0022;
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
			vec2 lati;
			float d = lastre(l.xz + vec2(0.0, 2.8), cantina ? vec2(0.74, 0.56) : vec2(0.66, 0.47), cantina ? 0.55 : 0.4, 0.0, tono, bordo, lati);
			vec3 base = cantina ? mix(lin(vec3(0.64, 0.59, 0.50)), lin(vec3(0.72, 0.66, 0.56)), tono)
				: mix(lin(vec3(0.78, 0.72, 0.63)), lin(vec3(0.86, 0.81, 0.72)), tono);
			if (tono > 0.88) base *= vec3(1.0, 0.9, 0.82);
			float chiazze = macchia(l.xz * 3.1 + tono * 17.0) * 0.6 + macchia(l.xz * 13.0) * 0.4;
			base *= 0.87 + 0.26 * chiazze;
			if (fine > 0.0) base *= 1.0 - 0.15 * smoothstep(0.74, 0.95, macchia(l.xz * 57.0)) * fine;
			float giunto = 1.0 - smoothstep(0.003, 0.004 + aa, d);
			float smusso = 1.0 - smoothstep(0.0, 0.028, d);
			col = mix(base * (1.0 - 0.14 * smusso), lin(vec3(0.46, 0.39, 0.30)), giunto);
			vec2 verso = lati.x < lati.y ? vec2(bordo.x, 0.0) : vec2(0.0, bordo.y);
			piega = vec3(verso.x, 0.0, verso.y) * smusso * 0.3 + vec3(tono - 0.5, 0.0, h21(vec2(tono, 3.0)) - 0.5) * 0.09;
			r = mix(0.52 + 0.3 * chiazze, 0.97, giunto);
			if (cantina) {
				float umido = smoothstep(0.55, 0.75, rum2(l.xz * 0.85 + 4.0));
				col *= 1.0 - 0.28 * umido;
				r = mix(r, 0.3, umido * (1.0 - giunto));
			}
		}
		col *= ombra;
	} else if (tipo > 2.5) {
		// il camino di pietra leccese: conci di misure e colori diversi, con la faccia a bozze, spigoli consumati,
		// i colpi dello scalpello, i fori della pietra tenera, il fumo che ha tinto dentro e sopra la bocca
		bool piano = abs(n.y) > 0.7;
		bool di_fianco = abs(n.x) > abs(n.z);
		vec2 p = piano ? l.xz : vec2(di_fianco ? l.z : l.x, alto);
		vec3 lungo = di_fianco ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0);
		vec2 lati;
		vec2 storto = vec2(macchia(p * 9.0), macchia(p * 9.0 + 31.0)) - 0.5;
		float d = lastre(p + storto * 0.016 + (di_fianco ? vec2(0.19, 0.0) : vec2(0.0)), vec2(0.4, 0.25), 0.7, 0.5, tono, bordo, lati);
		d = spigolo_tondo(lati, 0.012 + 0.04 * h21(vec2(tono, 9.0)) * macchia(p * 9.0));
		// il piano è una pietra sola: senza giunti, i toni diversi dei conci facevano riquadri a macchie
		if (piano) tono = 0.31;
		float caso = h21(vec2(tono, 5.0));
		vec3 base = mix(lin(vec3(0.85, 0.77, 0.62)), lin(vec3(0.75, 0.65, 0.49)), smoothstep(0.2, 0.45, caso));
		base = mix(base, lin(vec3(0.89, 0.85, 0.74)), step(0.6, caso));
		base = mix(base, lin(vec3(0.69, 0.62, 0.51)), step(0.83, caso));
		float nuvole = macchia(p * 4.3 + tono * 23.0);
		base *= 0.7 + 0.2 * macchia(p * vec2(2.5, 15.0) + tono * 9.0) + 0.4 * nuvole;
		// la patina del tempo: aloni scuri che passano da un concio all'altro
		base *= 1.0 - 0.22 * smoothstep(0.5, 0.8, macchia(p * 1.9 + 7.0));
		float su = step(0.6, h21(vec2(tono, 17.0)));
		float scalpello = macchia(mat2(vec2(0.77, mix(0.64, -0.64, su)), vec2(mix(-0.64, 0.64, su), 0.77)) * p * vec2(5.0, 46.0));
		base *= 1.0 + (scalpello - 0.5) * 0.24 * grana_muri * (1.0 - smoothstep(0.004, 0.012, aa));
		if (fine > 0.0) {
			base *= 1.0 - (0.34 * fori(p, 0.017, 0.55 - 0.35 * caso) + 0.26 * fori(p + 0.31, 0.047, 0.2)) * fine;
			base *= 1.0 + (macchia(p * 26.0) - macchia((p + vec2(0.0, 0.009)) * 26.0)) * 0.4 * fine;
		}
		float largo = 0.004 + 0.007 * macchia(p * 12.0);
		float giunto = piano ? 0.0 : 1.0 - smoothstep(largo, largo + 0.002 + aa, d);
		vec2 smusso = piano ? vec2(0.0) : vec2(1.0) - smoothstep(vec2(0.0), vec2(0.036), lati);
		base *= 1.0 + 0.16 * smusso.y * bordo.y - 0.08 * smusso.x;
		col = mix(base, lin(vec3(0.72, 0.68, 0.58)) * (0.7 + 0.6 * macchia(p * 33.0)), giunto * 0.9);
		if (!piano) {
			// ogni concio sporge a modo suo, con la faccia a bozze: piatti e uguali parevano di cartone
			piega = (lungo * bordo.x * smusso.x + vec3(0.0, bordo.y * smusso.y, 0.0)) * (1.0 - giunto) * 0.45
				+ lungo * (h21(vec2(tono, 19.0)) - 0.5) * 0.14 + vec3(0.0, (h21(vec2(tono, 23.0)) - 0.5) * 0.14, 0.0)
				+ (lungo * (macchia(p * 7.0 + vec2(0.14, 0.0)) - macchia(p * 7.0)) + vec3(0.0, macchia(p * 7.0 + vec2(0.0, 0.14)) - macchia(p * 7.0), 0.0)) * -0.55 * grana_muri;
		}
		// il fumo: dentro la bocca (i fianchi che guardano il fuoco) sale e annerisce, al piede resta la cenere
		vec3 fuoco = fuoco_pos - casa_origine;
		float lingue = macchia(vec2(p.x * 7.0, p.y * 2.3)) * 0.65 + macchia(p * 15.0) * 0.35;
		float dentro = di_fianco && n.x * (fuoco.x - l.x) > 0.0 ? 1.0 - smoothstep(0.8, 1.0, abs(l.x - fuoco.x)) : 0.0;
		float fumo = dentro * smoothstep(0.55, 1.45, alto + (lingue - 0.5) * 0.9 - (l.z - fuoco.z) * 0.5);
		float sopra_bocca = (1.0 - smoothstep(0.3, 0.95, abs(l.x - fuoco.x) + (lingue - 0.5) * 0.7))
			* smoothstep(1.3, 1.52, alto) * (1.0 - smoothstep(1.6, 2.15, alto + (lingue - 0.5) * 0.6));
		fumo = max(fumo, sopra_bocca * 0.75);
		col *= mix(vec3(1.0), vec3(0.26, 0.19, 0.13), clamp(fumo, 0.0, 0.92));
		col *= mix(vec3(0.62, 0.53, 0.42), vec3(1.0), smoothstep(0.0, 0.2, alto + (lingue - 0.5) * 0.14));
		// cenere e nerofumo sul piano attorno alla brace
		if (piano && n.y > 0.0 && alto < 0.8) {
			float attorno = 1.0 - smoothstep(0.17, 0.5, length(l.xz - fuoco.xz) + (lingue - 0.5) * 0.3);
			col = mix(col, lin(vec3(0.27, 0.23, 0.2)) * (0.6 + 0.9 * macchia(l.xz * 41.0)), attorno * 0.85);
		}
		col *= clamp(cotta / 0.34, 0.6, 1.12);
		r = mix(0.74 + 0.2 * nuvole, 0.97, giunto);
	} else if (tipo > 1.5) {
		bool volta = n.y < -0.3;
		vec2 p = volta ? l.xz : vec2(abs(n.x) > abs(n.z) ? l.z : l.x, alto);
		if (cantina) {
			// conci di tufo cavati a mano: file di alte diverse, orli mossi, ognuno il suo colore, la sua pelle e il suo verso
			vec3 lungo = abs(n.x) > abs(n.z) && !volta ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0);
			vec3 ritto = volta ? vec3(0.0, 0.0, 1.0) : vec3(0.0, 1.0, 0.0);
			vec2 lati;
			vec2 mosso = vec2(macchia(p * 8.0), macchia(p * 8.0 + 31.0)) - 0.5;
			float d = lastre(p + mosso * 0.022, vec2(0.46, 0.27), 0.6, 0.45, tono, bordo, lati);
			d = spigolo_tondo(lati, 0.008 + 0.03 * h21(vec2(tono, 9.0)) * h21(vec2(tono, 9.5)));
			float caso = h21(vec2(tono, 5.0));
			vec3 base = mix(lin(vec3(0.83, 0.755, 0.61)), lin(vec3(0.79, 0.69, 0.51)), smoothstep(0.3, 0.42, caso));
			base = mix(base, lin(vec3(0.86, 0.815, 0.70)), step(0.6, caso));
			base = mix(base, lin(vec3(0.81, 0.70, 0.565)), step(0.78, caso));
			base = mix(base, lin(vec3(0.73, 0.68, 0.56)), step(0.9, caso));
			float nuvole = macchia(p * 5.0 + tono * 41.0);
			base *= 0.88 + 0.15 * nuvole + 0.1 * macchia(vec2(p.x * 2.0, p.y * 19.0) + tono * 7.0);
			float an = (h21(vec2(tono, 17.0)) - 0.5) * 2.4;
			float taglio = macchia(mat2(vec2(cos(an), sin(an)), vec2(-sin(an), cos(an))) * p * vec2(4.0, 34.0));
			base *= 1.0 + (taglio - 0.5) * 0.2 * h21(vec2(tono, 29.0)) * grana_muri * (1.0 - smoothstep(0.004, 0.012, aa));
			if (fine > 0.0) {
				float porosa = h21(vec2(tono, 11.0));
				base *= 1.0 - (0.32 * fori(p + tono, 0.019, 0.1 + 0.6 * porosa * porosa) + 0.22 * fori(p + 0.31, 0.051, 0.18)) * fine;
				base *= 1.0 + (macchia(p * 27.0) - macchia((p + vec2(0.0, 0.009)) * 27.0)) * 0.22 * fine;
			}
			float largo = 0.0025 + 0.007 * macchia(p * 12.0);
			float giunto = 1.0 - smoothstep(largo, largo + 0.002 + aa, d);
			vec2 smusso = vec2(1.0) - smoothstep(vec2(0.0), vec2(0.032), lati);
			base *= 1.0 + 0.14 * smusso.y * bordo.y - 0.05 * smusso.x;
			col = mix(base, lin(vec3(0.70, 0.65, 0.53)) * (0.85 + 0.3 * macchia(p * 27.0)), giunto);
			// ogni concio sporge a modo suo, con la faccia a bozze
			piega = (lungo * bordo.x * smusso.x + ritto * bordo.y * smusso.y) * (1.0 - giunto) * 0.38
				+ (lungo * (h21(vec2(tono, 19.0)) - 0.5) + ritto * (h21(vec2(tono, 23.0)) - 0.5)) * 0.13
				+ (lungo * (macchia(p * 7.0 + vec2(0.14, 0.0)) - macchia(p * 7.0)) + ritto * (macchia(p * 7.0 + vec2(0.0, 0.14)) - macchia(p * 7.0))) * -0.45 * grana_muri;
			r = 0.95;
			// l'umido che risale dal pavimento, con l'orlo di salnitro, e la terra al piede
			float su = alto + (rum2(p * 2.6) - 0.5) * 0.55;
			col *= mix(vec3(0.6, 0.62, 0.52), vec3(1.0), smoothstep(0.2, 0.62, su));
			col = mix(col, lin(vec3(0.80, 0.77, 0.68)), (1.0 - smoothstep(0.02, 0.09, abs(su - 0.62))) * rum2(p * 9.0) * 0.55);
			col *= mix(vec3(0.55, 0.47, 0.36), vec3(1.0), smoothstep(0.0, 0.2, alto + (macchia(p * 6.0) - 0.5) * 0.2));
			col *= clamp(cotta / 0.42, 0.5, 1.15);
		} else {
			// la calce: tinta calda, mani date a pezze, il rilievo tirato a mano, qualche crepa, la terra e le
			// sbucciature al piede
			col *= vec3(1.0, 0.95, 0.87);
			float m = macchia(p * 1.3) * 0.45 + macchia(p.yx * 3.7 + 11.0) * 0.35 + macchia(p * 11.0) * 0.2;
			col *= 0.89 + 0.21 * m;
			float pezza = smoothstep(0.6, 0.63, macchia(p * 1.15 + 60.0) * 0.82 + macchia(p * 6.0) * 0.18);
			col *= mix(vec3(1.0), vec3(1.06, 1.065, 1.06), pezza);
			if (grana_muri > 0.0) {
				float h0 = intonaco(p);
				vec2 pendio = (vec2(intonaco(p + vec2(0.018, 0.0)), intonaco(p + vec2(0.0, 0.018))) - h0) / 0.018;
				vec3 lungo = abs(n.x) > abs(n.z) && !volta ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0);
				piega = -(lungo * pendio.x + (volta ? vec3(0.0, 0.0, 1.0) : vec3(0.0, 1.0, 0.0)) * pendio.y) * 0.8;
				col *= 1.0 - clamp(pendio.y * 0.5 + pendio.x * 0.2, -0.08, 0.08);
			}
			if (fine > 0.0) {
				col *= 1.0 + (macchia(p * 14.0) - macchia((p + vec2(0.0, 0.012)) * 14.0)) * 0.26 * fine;
				// crepe sottili e frastagliate, a tratti corti
				float crepa = (1.0 - smoothstep(0.0, 0.0025 + aa, abs(macchia(p * 1.7 + 40.0) + (macchia(p * 19.0) - 0.5) * 0.09 - 0.5)))
					* smoothstep(0.76, 0.86, macchia(p * 2.4 + 3.0));
				col *= 1.0 - 0.16 * crepa * fine;
			}
			if (!volta && alto < 0.62) {
				float orlo = macchia(p * vec2(4.0, 6.0));
				float terra = 1.0 - smoothstep(0.03, 0.4, alto + (orlo - 0.5) * 0.3);
				col *= mix(vec3(1.0), vec3(0.66, 0.57, 0.44), terra * 0.65);
				col *= 1.0 - 0.18 * fori(p, 0.03, 0.22) * (1.0 - smoothstep(0.08, 0.36, alto)) * grana_muri;
				// dove l'intonaco è saltato si vede il tufo, con l'ombra sotto il labbro di sopra
				float basso = 1.0 - smoothstep(0.2, 0.46, alto);
				float qui = macchia(p * 3.3 + 5.0) * 0.72 + macchia(p * 13.0) * 0.28;
				float via = smoothstep(0.735, 0.75, qui * (0.55 + 0.45 * basso));
				if (basso > 0.0) {
					vec2 q = p + vec2(0.0, 0.014);
					float labbro = smoothstep(0.735, 0.75, (macchia(q * 3.3 + 5.0) * 0.72 + macchia(q * 13.0) * 0.28) * (0.55 + 0.45 * basso));
					col = mix(col, lin(vec3(0.66, 0.53, 0.36)) * (0.75 + 0.5 * macchia(p * 31.0)), via);
					col *= 1.0 - 0.45 * via * (1.0 - labbro);
					col *= 1.0 + 0.2 * (1.0 - via) * labbro;
				}
			}
			r = 0.9;
		}
	}
}
