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

varying vec3 v_mondo;
varying vec3 v_nor;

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
	// segni del tempo, non un'alluvione: una velatura calda in basso e solo al piede la terra schizzata
	c = mix(c, c * vec3(0.9, 0.855, 0.76), umido * 0.45 * calce);
	c = mix(c, vec3(0.38, 0.3, 0.2) * (0.6 + 0.8 * d.r), zoccolo * 0.36 * max(calce, pietra));
	c = mix(c, c * vec3(0.78, 0.65, 0.52), (1.0 - smoothstep(0.02, 0.2, bordo_z)) * parete * 0.5);
	// scrostature: la calce caduta lascia vedere il tufo, soprattutto in basso
	// (in alto niente: macchie brune sparse sulla calce pulita sembravano adesivi)
	float scrosta = smoothstep(0.962, 0.985, texture(rumore, faccia / 5.2 + 0.13).g + (d.g - 0.5) * 0.3) * calce * parete * (1.0 - smoothstep(0.5, 1.5, alto));
	c = mix(c, vec3(0.5, 0.37, 0.22) * (0.7 + 0.6 * d.r), scrosta * 0.65);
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

	float ruvido = mix(0.93, 0.66, persiana);
	ruvido = mix(ruvido, 0.72, porta);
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
	// sulle pareti di taglio al sole (est e ovest a mezzogiorno) una normale mossa accendeva e spegneva a macchie:
	// il rilievo resta leggero, la grana la porta il colore
	NORMAL = normalize(NORMAL + mix(0.45, 0.2, tb.x * parete) * (VIEW_MATRIX * vec4(pw, 0.0)).xyz);
#endif
}
