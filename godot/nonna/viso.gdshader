shader_type spatial;
render_mode cull_disabled;
// Il materiale della nonna, come quello importato, più il viso vivo (nonna/viso.gd): occhi disegnati netti che guardano,
// palpebre, labbra con forme diverse, sorriso e sopracciglia. La luce è quella di tutti tranne che a filo di sole (vedi
// `light()`): una luce «avvolgente» (provata) illuminava anche le parti girate via, e lì affioravano le ombre a scalini.
// Il modello non ha forme né ossa del viso: «mappa» dice dove sta sulla testa ogni punto dell'immagine, «fronte» è il
// viso visto di fronte, da cui si ripesca la pelle quando si sposta (le immagini le cuoce mappa_viso.gd).

uniform sampler2D colore : source_color, filter_linear_mipmap;
uniform sampler2D normali : hint_normal, filter_linear_mipmap;
uniform sampler2D orm : hint_default_white, filter_linear_mipmap;
uniform sampler2D mappa : filter_linear, repeat_disable;
uniform sampler2D fronte : source_color, filter_linear_mipmap, repeat_disable;
uniform float forza_normali = 1.0;
uniform float avvolgi = 0.45;
uniform float palpebre : hint_range(0.0, 1.0) = 0.0;  // 0 aperte, 1 chiuse
uniform float bocca : hint_range(0.0, 1.0) = 0.0;
uniform float forma : hint_range(-1.0, 1.0) = 0.0;  // -1 tonda (o, u), 0 aperta (a), 1 stirata (e, i)
uniform float sorriso : hint_range(0.0, 1.0) = 0.0;
uniform float sopracciglia : hint_range(-1.0, 1.0) = 0.0;  // -1 aggrottate, 1 alzate
uniform float stupore : hint_range(0.0, 1.0) = 0.0;  // occhi spalancati
uniform vec2 occhi = vec2(0.0);  // m, di quanto l'iride è spostata
uniform float riempi = 0.26;  // all'aperto, la luce calda che torna da terra e muri sul lato senza sole (vedi light())
varying flat float all_aperto;

const vec2 ORIGINE = vec2(-0.06, 1.465);  // come in mappa_viso.gd
const vec2 AMPIEZZA = vec2(0.12, 0.14);
const vec2 OCCHIO_S = vec2(-0.0348, 1.5704);
const vec2 OCCHIO_D = vec2(0.0320, 1.5703);
const vec2 OCCHIO = vec2(0.0134, 0.0047);  // mezza larghezza e mezza altezza
const float MEZZO = -0.0014;  // m, la linea di mezzo del viso
const float BOCCA_X = -0.0005;
const float MEZZA_BOCCA = 0.0265;

void vertex() {
	all_aperto = step(-100.0, MODEL_MATRIX[3].y);  // le stanze stanno 200 m sotto
}

vec2 di_fronte(vec2 p) {
	return vec2(p.x - ORIGINE.x, ORIGINE.y + AMPIEZZA.y - p.y) / AMPIEZZA;
}

// l'altezza della linea fra le labbra: in mezzo è un poco più bassa che agli angoli
float linea_labbra(float x) {
	float a = (x - BOCCA_X) / MEZZA_BOCCA;
	return 1.4967 + 0.0022 * min(a * a, 1.0);
}

// quanto è aperta e di che forma, anche se non sta parlando: di stupore si schiude tonda, ridendo di gusto scopre i denti
float ride_aperta() {
	return max(sorriso - 0.5, 0.0) * 1.4;
}

float aperta() {
	return max(bocca, max(stupore * 0.5, ride_aperta()));
}

float sagoma() {
	if (stupore * 0.5 > max(bocca, ride_aperta())) {
		return -0.6;
	}
	return ride_aperta() > bocca ? 0.85 : forma;
}

// di quanto si è spostata la pelle in «p» (m): sorriso, sopracciglia, forma della bocca
vec2 spostamento(vec2 p) {
	vec2 s = vec2(0.0);
	if (sorriso > 0.001) {
		for (int i = 0; i < 2; i++) {
			float lato = i == 0 ? -1.0 : 1.0;
			vec2 d = (p - vec2(BOCCA_X + lato * MEZZA_BOCCA, 1.499)) / vec2(0.016, 0.013);
			s += sorriso * vec2(lato * 0.0042, 0.0078) * exp(-dot(d, d));
			// le guance salgono con gli angoli della bocca
			vec2 g = (p - vec2(BOCCA_X + lato * 0.038, 1.518)) / vec2(0.02, 0.017);
			s.y += sorriso * 0.0038 * exp(-dot(g, g));
		}
	}
	if (abs(sopracciglia) > 0.001) {
		float lato = p.x < MEZZO ? -1.0 : 1.0;
		float r = abs(p.x - MEZZO);
		float wy = (p.y - 1.585) / 0.011;
		// sotto il sopracciglio il peso si spegne prima dell'occhio, se no ne tira su il contorno come un alone
		float w = exp(-wy * wy) * smoothstep(1.575, 1.592, p.y) * smoothstep(0.0, 0.008, r) * (1.0 - smoothstep(0.05, 0.059, r));
		if (sopracciglia > 0.0) {
			s.y += sopracciglia * 0.0092 * w;
		} else {
			float dentro = 1.0 - smoothstep(0.012, 0.042, r);
			s += sopracciglia * w * vec2(lato * 0.0032 * dentro, 0.0058 * (0.2 + dentro));
		}
	}
	float forma_ora = sagoma();
	if (aperta() > 0.001 && abs(forma_ora) > 0.001) {
		float dx = (p.x - BOCCA_X) / 0.031;
		float dy = (p.y - 1.497) / 0.014;
		float w = exp(-dx * dx * dx * dx - dy * dy) * smoothstep(0.0, 0.35, aperta());
		s.x += (p.x - BOCCA_X) * w * (forma_ora < 0.0 ? 0.27 * forma_ora : 0.1 * forma_ora);
	}
	return s;
}

// I colori scritti qui sono come li vede l'occhio (sRGB): col renderer Compatibility ALBEDO li vuole così.
void fragment() {
	vec3 albedo = texture(colore, UV).rgb;
	vec3 m = texture(mappa, UV).rgb;
	vec3 r = texture(orm, UV).rgb;
	float ruvido = r.g;
	float liscia = 0.0;  // quanto sparisce il rilievo dell'immagine sotto ciò che si disegna
	vec3 brillio = vec3(0.0);
	if (m.b > 0.99) {
		vec2 p = ORIGINE + m.rg * AMPIEZZA;
		// m coperti da un punto dello schermo: per bordi netti senza seghettature, a ogni distanza
		float punto = length(fwidth(VERTEX)) * 0.7;
		float sfuma = clamp(punto, 0.00035, 0.003);
		float livello = clamp(log2(max(punto * 3000.0, 1.0)), 0.0, 5.0);

		// --- le parti che si muovono
		vec2 s = spostamento(p);
		vec2 q = p - s;
		float apre = 0.0;  // m, di quanto scende il labbro di sotto in mezzo
		float su = 0.0;
		float giu = 0.0;
		float bocca_ora = aperta();
		float forma_ora = sagoma();
		float largo = forma_ora < 0.0 ? mix(1.0, 0.6, -forma_ora) : mix(1.0, 1.06, forma_ora);
		float ax = (p.x - BOCCA_X) / (MEZZA_BOCCA * 0.9 * largo);
		float dy = p.y - linea_labbra(p.x - s.x);
		if (bocca_ora > 0.001 && abs(ax) < 1.4) {
			apre = bocca_ora * (forma_ora < 0.0 ? mix(0.009, 0.0105, -forma_ora) : mix(0.009, 0.0064, forma_ora));
			apre *= pow(max(1.0 - ax * ax, 0.0), 0.75);
			su = apre * 0.16;
			giu = -apre * 0.9;
			if (dy < giu) {
				q.y += -giu * (1.0 - smoothstep(0.006, 0.032, giu - dy));
			} else if (dy > su) {
				q.y -= su * (1.0 - smoothstep(0.001, 0.012, dy - su));
			}
		}
		float mosso = smoothstep(0.0, 0.0006, length(q - p));
		if (mosso > 0.0) {
			albedo = mix(albedo, textureLod(fronte, di_fronte(q), livello).rgb, mosso);
			liscia = mosso * 0.4;
		}
		if (apre > 0.0004) {
			float buco = smoothstep(giu - sfuma, giu + sfuma, dy) * (1.0 - smoothstep(su - sfuma, su + sfuma, dy)) * smoothstep(0.0004, 0.0016, apre);
			vec3 cavo = mix(vec3(0.13, 0.05, 0.045), vec3(0.42, 0.19, 0.17), 1.0 - smoothstep(giu, giu + 0.0028, dy));  // la lingua in basso
			float denti = smoothstep(su - 0.0027, su - 0.0021, dy) * smoothstep(0.002, 0.005, apre) * smoothstep(0.85, 0.5, abs(ax));
			cavo = mix(cavo, vec3(0.66, 0.60, 0.52), denti * (forma_ora < 0.0 ? 1.0 + forma_ora : 1.0));
			albedo = mix(albedo, cavo, buco);
			// l'orlo delle labbra intorno all'apertura
			float orlo = max(1.0 - smoothstep(0.0, 0.0022, abs(dy - giu + 0.0011)), (1.0 - smoothstep(0.0, 0.0014, abs(dy - su - 0.0007))) * 0.7);
			albedo = mix(albedo, vec3(0.56, 0.33, 0.32), orlo * (1.0 - buco) * smoothstep(0.001, 0.004, apre) * 0.55);
			liscia = max(liscia, buco);
		}
		// la piega fra gli occhi quando si concentra
		if (sopracciglia < -0.01) {
			float x = abs(p.x - MEZZO) - 0.0042;
			float piega = exp(-x * x / 0.0000022) * smoothstep(1.575, 1.582, p.y) * (1.0 - smoothstep(1.59, 1.598, p.y));
			albedo *= 1.0 + 0.2 * sopracciglia * piega;
		}

		// --- gli occhi
		bool destro = p.x > MEZZO;
		vec2 c = destro ? OCCHIO_D : OCCHIO_S;
		float x = p.x - c.x;
		float y = p.y - c.y - x * (destro ? -0.07 : 0.02);
		float hw = OCCHIO.x;
		float hh = OCCHIO.y;
		float dx = x / hw;
		float contorno = length(vec2(dx / 1.2, y / (OCCHIO.y * 1.95)));
		if (contorno < 1.0) {
			float arco = max(1.0 - dx * dx, 0.0);
			float alto_aperto = hh * pow(arco, 0.62) * (0.76 + 0.55 * stupore + 0.16 * min(sopracciglia, 0.0));  // concentrata li stringe un poco
			float basso_aperto = -OCCHIO.y * pow(arco, 0.75) * (0.86 + 0.2 * stupore) + sorriso * 0.0021 * arco;  // ridendo sale la palpebra di sotto
			float chiusa = -OCCHIO.y * 0.45 * arco;  // dove si incontrano le palpebre
			float alto = mix(alto_aperto, chiusa, palpebre);
			float basso = mix(basso_aperto, chiusa, smoothstep(0.55, 1.0, palpebre));

			// la pelle intorno: via l'occhio impastato dell'immagine, resta la carne presa sopra e sotto
			vec3 sotto_occhio = textureLod(fronte, di_fronte(vec2(c.x + x * 0.6, c.y - 0.0125)), 2.5).rgb;
			vec3 sopra_occhio = textureLod(fronte, di_fronte(vec2(c.x + x * 0.6, c.y + 0.0082)), 3.0).rgb;
			vec3 pelle = mix(sotto_occhio * 0.95, sopra_occhio * 1.02, smoothstep(-hh, hh, y));
			pelle = mix(pelle, sotto_occhio, smoothstep(0.55, 1.2, abs(dx)) * 0.5);
			float zona = 1.0 - smoothstep(0.7, 1.0, contorno);
			albedo = mix(albedo, pelle, zona * 0.93);
			liscia = max(liscia, zona * 0.75);
			// la piega della palpebra e il tondo dell'occhio sotto la pelle chiusa
			float piega = (1.0 - smoothstep(0.0002, 0.0013, abs(y - alto_aperto - 0.0024 - 0.0006 * arco))) * smoothstep(1.2, 0.7, abs(dx));
			albedo *= 1.0 - 0.17 * piega;
			float coperta = smoothstep(alto - sfuma, alto + sfuma, y) * (1.0 - smoothstep(alto_aperto, alto_aperto + 0.0016, y)) * arco;
			albedo *= 1.0 + 0.09 * coperta * palpebre * (1.0 - smoothstep(0.0, 0.004, abs(y - alto - 0.0028)));

			// il bulbo
			float dentro = smoothstep(basso - sfuma, basso + sfuma, y) * (1.0 - smoothstep(alto - sfuma, alto + sfuma, y))
					* (1.0 - smoothstep(0.93, 1.01, abs(dx))) * (1.0 - smoothstep(0.93, 1.0, palpebre));
			if (dentro > 0.0) {
				vec2 iride_in = vec2(x - occhi.x, y - occhi.y + 0.0003);
				float d = length(iride_in);
				vec3 bulbo = mix(vec3(0.79, 0.74, 0.70), vec3(0.58, 0.46, 0.41), smoothstep(0.4, 1.0, abs(dx)));
				vec3 iride = mix(vec3(0.37, 0.23, 0.12), vec3(0.28, 0.17, 0.09), smoothstep(0.0022, 0.0038, d));
				iride = mix(iride, vec3(0.48, 0.32, 0.17), (1.0 - smoothstep(0.0, 0.0022, abs(d - 0.0029))) * smoothstep(0.001, -0.002, iride_in.y) * 0.7);
				iride = mix(iride, vec3(0.16, 0.10, 0.07), smoothstep(0.0036, 0.0046, d));
				iride = mix(vec3(0.035, 0.022, 0.018), iride, smoothstep(0.0018 - sfuma, 0.0018 + sfuma, d));
				vec3 occhio = mix(iride, bulbo, smoothstep(0.0048 - sfuma, 0.0048 + sfuma, d));
				occhio *= mix(0.68, 1.0, smoothstep(0.0, 0.0024, alto - y));  // l'ombra della palpebra: di più, da lontano, era un buco nero
				occhio *= mix(0.85, 1.0, smoothstep(0.0, 0.0015, y - basso));
				// il riflesso: si sposta meno dell'iride, come su una superficie tonda
				float raggio = max(0.00095, punto * 0.8);
				float luce = 1.0 - smoothstep(raggio * 0.55, raggio + sfuma * 0.5, length(vec2(x - occhi.x * 0.55 - 0.0017, y - occhi.y * 0.55 - 0.0013)));
				float luce2 = 1.0 - smoothstep(0.0003, 0.0009, length(vec2(x - occhi.x + 0.0019, y - occhi.y + 0.0018)));
				// da lontano il punto si allarga per restare visibile: allora si attenua, sennò è un bottone bianco
				float forza = 0.00095 * 0.00095 / (raggio * raggio);
				occhio = mix(occhio, vec3(0.97, 0.96, 0.92), clamp(luce * forza + luce2 * 0.3, 0.0, 1.0));
				albedo = mix(albedo, occhio, dentro);
				brillio = vec3(0.38, 0.37, 0.35) * luce * forza * dentro;
				ruvido = mix(ruvido, 0.25, dentro);
				liscia = max(liscia, dentro);
			}
			// l'orlo delle palpebre: ciglia sopra (più folte verso fuori), un filo sotto
			float fuori = destro ? dx : -dx;
			float spesso = 0.00035 + 0.0004 * smoothstep(-0.6, 0.9, fuori) + 0.00015 * palpebre;
			float ciglia = (1.0 - smoothstep(spesso, spesso + sfuma * 1.6, abs(y - alto - 0.0002))) * smoothstep(1.13, 0.82, abs(dx));
			albedo = mix(albedo, vec3(0.18, 0.12, 0.095), ciglia * 0.82);
			float sotto_ciglia = (1.0 - smoothstep(0.0002, 0.0006 + sfuma, abs(y - basso + 0.0002))) * smoothstep(1.02, 0.7, abs(dx));
			albedo = mix(albedo, vec3(0.36, 0.24, 0.20), sotto_ciglia * 0.45 * (1.0 - palpebre));
			liscia = max(liscia, ciglia);
		}
	}
	// i capelli (quasi neri) dall'alto erano una macchia piatta, come un buco: un filo di colore fa leggere la forma
	if (m.b <= 0.99) {
		albedo += vec3(0.05, 0.038, 0.033) * (1.0 - smoothstep(0.05, 0.13, max(albedo.r, max(albedo.g, albedo.b))));
	}
	// il bianco del grembiule al sole saturava: senza pieghe pareva un cartone, e da seduta una bolla
	albedo *= mix(1.0, 0.86, smoothstep(0.7, 0.9, min(albedo.r, min(albedo.g, albedo.b))));
	ALBEDO = albedo;
	NORMAL_MAP = mix(texture(normali, UV).rgb, vec3(0.5, 0.5, 1.0), liscia);
	NORMAL_MAP_DEPTH = forza_normali;
	ROUGHNESS = ruvido;
	METALLIC = r.b;
	SPECULAR = 0.5;
	EMISSION = brillio;
}

// Con le ombre accese il renderer Compatibility somma la luce del sole già in sRGB: il passaggio dalla luce all'ombra
// diventava un taglio netto a schegge intorno a naso, occhi e guance. Qui è la stessa luce di serie (Burley e GGX), che
// però si spegne piano quando il sole arriva di striscio.
void light() {
	float nl = dot(NORMAL, LIGHT);
	// la luce gira un poco oltre il bordo: con pochi triangoli intorno a naso e bocca l'ombra di striscio faceva schegge
	float cnl = clamp((nl + avvolgi) / (1.0 + avvolgi), 0.0, 1.0);
	float cnl_netto = clamp(nl, 0.0, 1.0);  // il riflesso no: non ne nasce uno sul lato in ombra
	float nv = max(dot(NORMAL, VIEW), 0.0001);
	// controluce restava solo il cielo, e il viso veniva grigio-viola (collaudo iPhone): sul lato senza sole torna una
	// luce calda, più dove guarda chi gioca. Segue colore e forza del sole, e dentro casa non c'è
	if (LIGHT_IS_DIRECTIONAL) {
		float ombra = 1.0 - clamp(cnl_netto * ATTENUATION * 2.0, 0.0, 1.0);
		DIFFUSE_LIGHT += LIGHT_COLOR * vec3(1.0, 0.84, 0.68) * riempi / PI * ombra * all_aperto * (0.35 + 0.65 * nv);
	}
	vec3 h = normalize(VIEW + LIGHT);
	float nh = clamp(dot(NORMAL, h), 0.0, 1.0);
	float lh = clamp(dot(LIGHT, h), 0.0, 1.0);
	float piano = smoothstep(0.0, 0.6, cnl);
	float fd = 2.0 * lh * lh * ROUGHNESS - 0.5;
	float burley = (1.0 + fd * pow(1.0 - nv, 5.0)) * (1.0 + fd * pow(1.0 - cnl, 5.0)) * cnl / PI;
	DIFFUSE_LIGHT += LIGHT_COLOR * burley * piano * ATTENUATION;
	float a = ROUGHNESS * ROUGHNESS;
	float k = a / max(1.0 - nh * nh + nh * nh * a * a, 0.000001);
	float d = k * k / PI;
	float g = 0.5 / max(mix(2.0 * cnl_netto * nv, cnl_netto + nv, a), 0.0001);
	vec3 f0 = mix(vec3(0.16 * 0.25), ALBEDO, METALLIC);
	float f90 = clamp(dot(f0, vec3(50.0 * 0.33)), METALLIC, 1.0);
	vec3 f = f0 + (f90 - f0) * pow(1.0 - lh, 5.0);
	SPECULAR_LIGHT += LIGHT_COLOR * cnl_netto * d * g * f * smoothstep(0.0, 0.6, cnl_netto) * ATTENUATION * SPECULAR_AMOUNT;
	// e un riflesso largo e morbido sulle cose quasi nere (i capelli)
	float nero = 1.0 - smoothstep(0.1, 0.22, max(ALBEDO.r, max(ALBEDO.g, ALBEDO.b)));
	// (dalle lampade, vicine, diventava una chiazza chiara in testa: lì quasi niente)
	SPECULAR_LIGHT += LIGHT_COLOR * vec3(1.0, 0.9, 0.82) * (LIGHT_IS_DIRECTIONAL ? 0.07 : 0.015) * nero * pow(nh, 9.0) * cnl_netto * ATTENUATION;
}
