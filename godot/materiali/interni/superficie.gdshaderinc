// La superficie di casa: tessiture del modello (colore, rilievo, ruvidezza) e in più ciò che la rende viva:
// il «taglio» a retino davanti alla camera, la fuliggine del focolare, il riverbero caldo dal pavimento,
// il riflesso finto di rame e maioliche, la brace che pulsa. I riflessi sono finti (nessuna cubemap da scaricare).

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform vec4 albedo_col : source_color = vec4(1.0);
uniform sampler2D normali_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float normali_k = 0.0;
uniform sampler2D orm_tex : filter_linear_mipmap, repeat_enable, hint_default_white;
uniform float ruvido = 0.9;
uniform float metallo = 0.0;
uniform float speculare = 0.5;
uniform sampler2D emis_tex : source_color, filter_linear_mipmap, hint_default_white;
uniform vec3 emis_col : source_color = vec3(0.0);
uniform float emis_k = 1.0;
uniform float alfa_taglio = 0.0;
uniform bool colore_vertice = false;

uniform float gonfia = 0.0;          // metri lungo la normale (le etichette sulle bottiglie, che sennò sfarfallano)
uniform float riflesso = 0.0;        // 0 opaco, 1 lucido
uniform float rimbalzo = 0.6;        // la luce che risale dal pavimento sulle facce che guardano giù
uniform bool fuliggine = false;
uniform bool brace = false;
uniform bool solo_grana = false;      // albedo_tex è la grana a tre canali: si usa solo il blu (pietra, calce)
uniform float bagliore = 0.0;         // il colore dei vertici fa luce col fuoco (la camera del forno)
uniform bool calce_forno = false;    // la cupola del forno: calce a mano, mattoni che affiorano, fumo sopra la bocca
uniform bool calce_rilievo = true;   // falso sui telefoni deboli: la calce senza bozze
// la grana che si vede da vicino, stesa in metri sulle facce in piano: R venature e tagli, G farina, B pietra
uniform sampler2D grana_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float grana_k = 0.0;
uniform float grana_pietra = 0.0;     // 0 legno, 1 pietra (e allora solo sul pavimento)
uniform float grana_passo = 0.8;
uniform float farina_k = 0.0;

// valori che cambiano (messi dalla casa a ogni fotogramma)
uniform vec3 fuoco_pos = vec3(0.0, -199.5, -2.25);  // cima della brace, nel mondo
uniform float fuoco_k = 1.0;
uniform vec3 aria_col : source_color = vec3(0.5, 0.4, 0.3);   // la luce diffusa della stanza
uniform float taglio_k = 0.0;
uniform vec4 pareti_k = vec4(0.0);     // muri aperti: est, ovest, sud, nord (la casa li muove in 0,2 s)
uniform float volte_k = 0.0;
uniform vec3 taglio_punto = vec3(0.0, -199.0, 0.0);
uniform vec3 stanza_min = vec3(-100.0);
uniform vec3 stanza_max = vec3(100.0);
uniform float pavimento_y = -200.0;
uniform float tempo = 0.0;

// le ombre di contatto sotto e sopra i mobili (le disegna casa/contatto.gd): R pavimento, G ripiani, B la loro quota/2
uniform sampler2D contatto_tex : filter_linear, repeat_disable, hint_default_black;
uniform vec3 casa_origine = vec3(0.0, -200.0, 0.0);

varying vec3 mondo;
varying vec3 normale_mondo;
#ifdef MURATURA
varying float tipo_muro;
#include "muratura.gdshaderinc"
#endif

void vertex() {
#ifdef MURATURA
	tipo_muro = UV2.x;
#endif
	VERTEX += NORMAL * gonfia;
	mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normale_mondo = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

float bayer2(vec2 a) { a = floor(a); return fract(a.x / 2.0 + a.y * a.y * 0.75); }
float bayer4(vec2 a) { return bayer2(0.5 * a) * 0.25 + bayer2(a); }

float h3(vec3 p) { p = fract(p * 0.3183 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float rumore3(vec3 x) {
	vec3 i = floor(x), f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

// Il forno (`l` = punto in casa): calce chiara sulla cupola e sul muretto della bocca, con qualche mattone dove è
// caduta e il fumo che sfuma sopra l'arco; i conci dell'arco diventano mattoni di cotto. Il resto non si tocca.
// Le misure sono quelle di casa/strumenti/forno.py.
vec3 cupola(vec3 col, vec3 l, float grana, inout float r, inout vec3 piega) {
	vec2 verso = vec2(0.54, 0.84);                 // dal centro della cupola alla bocca
	vec2 q = l.xz - vec2(-2.7, -1.84);
	float u = dot(q, verso);                       // in avanti, verso la bocca
	float v = dot(q, vec2(verso.y, -verso.x));     // di lato
	float guscio = length(vec2(length(q) / 0.74, (l.y - 0.9) / 0.77));
	bool muretto = u > 0.52 && u < 0.815 && abs(v) < 0.37 && l.y < 1.52;
	float arco = l.y > 1.1 ? length(vec2(v, l.y - 1.1)) : abs(v);
	float minuto = rumore3(l * 14.0);
	if (u > 0.795 && u < 0.9 && arco > 0.165 && arco < 0.3 && l.y > 0.96) {
		float concio = l.y > 1.1 ? floor(atan(l.y - 1.1, v) / 0.349) : floor(l.y / 0.075) + 20.0 * sign(v);
		vec3 cotto = mix(vec3(0.36, 0.17, 0.08), vec3(0.55, 0.31, 0.15), h3(vec3(concio, 3.0, 1.0)));
		// la malta fra un mattone e l'altro, coi bordi consumati
		float passo = l.y > 1.1 ? fract(atan(l.y - 1.1, v) / 0.349) : fract(l.y / 0.075);
		float bordo = min(passo, 1.0 - passo);
		cotto = mix(vec3(0.42, 0.34, 0.23), cotto * (0.75 + 0.35 * smoothstep(0.06, 0.24, bordo)), smoothstep(0.035, 0.085, bordo + (minuto - 0.5) * 0.06));
		cotto *= 1.0 - 0.3 * (1.0 - smoothstep(0.165, 0.19, arco));
		return cotto * (0.78 + 0.3 * minuto + 0.2 * grana) * (1.0 - 0.45 * smoothstep(1.26, 1.36, l.y) * smoothstep(0.55, 0.8, rumore3(l * 17.0)));
	}
	if (!muretto && abs(guscio - 1.0) > 0.09) {
		// il basamento e le mensole di pietra: patina, grana e bozze, sennò erano blocchi lisci tutti uguali
		float nuvole = rumore3(l * 5.0 + 3.0);
		float grigio = dot(col, vec3(0.3, 0.55, 0.15));
		col = mix(col, vec3(grigio), 0.25 * rumore3(l * 2.6 + 11.0));
		col *= (0.62 + 0.76 * nuvole) * (0.82 + 0.36 * minuto) * (0.84 + 0.32 * grana);
		piega += vec3(rumore3(l * 9.0 + 5.0) - 0.5, rumore3(l * 9.0 + 17.0) - 0.5, rumore3(l * 9.0 + 29.0) - 0.5) * 0.55;
		return col;
	}
	float grosso = rumore3(l * 4.3);
	vec3 c = vec3(0.66, 0.6, 0.48) * (0.78 + 0.26 * grosso + 0.12 * minuto) * (0.72 + 0.56 * grana);
	c *= 0.66 + 0.34 * smoothstep(0.93, 1.12, l.y);   // l'ombra al piede
	// un paio di toppe dove si vedono i mattoni, a file sfalsate: incassati sotto lo spessore della calce
	float fila = floor(l.y / 0.055);
	float lungo = atan(q.y, q.x) * 6.0 + 0.5 * mod(fila, 2.0);
	float dove = rumore3(l * 2.3 + 19.0) + 0.1 * minuto;
	float caduta = smoothstep(0.835, 0.845, dove) * (muretto ? 0.0 : 1.0);
	// dentro il mattone: 0 sul giunto, 1 sulla faccia; di là da quale lato sta lo spigolo
	float fy = fract(l.y / 0.055), fx = fract(lungo);
	float faccia = smoothstep(0.08, 0.26, fy) * smoothstep(0.0, 0.07, fx) * (1.0 - smoothstep(0.93, 1.0, fy)) * (1.0 - smoothstep(0.93, 1.0, fx));
	float caso = h3(vec3(floor(lungo), fila, 2.0));
	vec3 mattone = mix(vec3(0.36, 0.19, 0.1), vec3(0.55, 0.33, 0.16), caso);
	mattone = mix(mattone, vec3(0.27, 0.13, 0.08), step(0.8, caso));
	mattone *= 0.72 + 0.5 * minuto + 0.2 * rumore3(l * 47.0);
	mattone = mix(vec3(0.46, 0.4, 0.29) * (0.8 + 0.4 * rumore3(l * 33.0)), mattone, faccia);
	mattone *= 1.0 + 0.22 * smoothstep(0.62, 0.9, fy) * faccia - 0.28 * (1.0 - smoothstep(0.2, 0.42, fy)) * faccia;
	// l'ombra del labbro di calce sopra la toppa, e il labbro di sotto che prende luce
	float sopra = rumore3((l + vec3(0.0, 0.016, 0.0)) * 2.3 + 19.0) + 0.1 * minuto;
	float ombra = caduta * (1.0 - smoothstep(0.835, 0.85, sopra));
	c = mix(c, mattone * (1.0 - 0.55 * ombra), caduta);
	float sotto = rumore3((l - vec3(0.0, 0.012, 0.0)) * 2.3 + 19.0) + 0.1 * minuto;
	float orlo = muretto ? 0.0 : (1.0 - caduta) * smoothstep(0.8, 0.835, dove);
	c *= 1.0 + orlo * (0.32 * (1.0 - step(0.835, sotto)) * step(0.835, sopra) - 0.2 * step(0.835, sotto));
	// l'intonaco gonfio e screpolato
	float crepa = (1.0 - smoothstep(0.0, 0.012, abs(rumore3(l * 5.0 + 7.0) + (rumore3(l * 31.0) - 0.5) * 0.12 - 0.5))) * smoothstep(0.55, 0.75, grosso);
	c *= 1.0 - 0.3 * crepa * (1.0 - caduta);
	piega.y += caduta * (smoothstep(0.62, 0.95, fy) - (1.0 - smoothstep(0.05, 0.35, fy))) * 0.45;
	// il fumo: nero sopra la chiave dell'arco, poi bruno, poi niente, a lingue
	float lingue = rumore3(l * vec3(13.0, 4.0, 13.0)) - 0.5;
	float fumo = (1.0 - smoothstep(0.3, 1.25, length(vec2(v / 0.27, (l.y - 1.36) / 0.3)) + lingue * 0.9)) * smoothstep(0.2, 0.55, u);
	c = mix(c, c * vec3(0.48, 0.39, 0.3), smoothstep(0.0, 0.6, fumo));
	c = mix(c, vec3(0.07, 0.05, 0.036), smoothstep(0.55, 1.2, fumo) * 0.7);
	r = 0.95;
	if (calce_rilievo) {
		vec3 passo = vec3(0.02, 0.0, 0.0);
		piega += vec3(rumore3((l + passo.xyy) * 9.0), rumore3((l + passo.yxy) * 9.0), rumore3((l + passo.yyx) * 9.0))
			- vec3(rumore3(l * 9.0));
	}
	return c;
}

// il punto appartiene al muro di quel lato? (`d` = dove sta rispetto al filo del muro)
float muro(float d) {
	return (d > -0.03 && d < 0.6) ? 1.0 : 0.0;
}

void fragment() {
	// --- il taglio: ciò che sta fra la camera e la nonna sparisce del tutto, a bordo netto;
	// il retino si vede solo mentre un muro si apre o si chiude (taglio_k, pareti_k, volte_k fra 0 e 1)
	float alto = mondo.y - pavimento_y;
	if (taglio_k > 0.001 && alto > 0.06) {
		vec3 t = (VIEW_MATRIX * vec4(taglio_punto, 1.0)).xyz;
		float dt = max(-t.z, 0.1);
		float df = max(-VERTEX.z, 0.02);
		float a = 0.0;
		if (df < dt - 0.6) {
			vec2 p = VERTEX.xy * (dt / df) - t.xy;   // sul piano della nonna
			// verso il basso l'apertura è più corta: tavoli e ripiani bassi non si bucano
			a = step(length(p / vec2(0.52, p.y > 0.0 ? 0.62 : 0.38)), 1.0);
		}
		a = max(a, pareti_k.x * muro(mondo.x - stanza_max.x));
		a = max(a, pareti_k.y * muro(stanza_min.x - mondo.x));
		a = max(a, pareti_k.z * muro(mondo.z - stanza_max.z));
		a = max(a, pareti_k.w * muro(stanza_min.z - mondo.z));
		if (alto > 2.5) a = max(a, volte_k);
		a = max(a, step(df, 0.22));
		if (a * taglio_k > bayer4(FRAGCOORD.xy) + 0.001) discard;
	}

	vec4 c = texture(albedo_tex, UV) * albedo_col;
	if (solo_grana) c = vec4(albedo_col.rgb * (0.68 + 0.64 * c.b), 1.0);
	if (colore_vertice) c *= COLOR;
	if (alfa_taglio > 0.0 && c.a < alfa_taglio) discard;
	vec3 col = c.rgb;
	if (grana_k > 0.001 && normale_mondo.y > 0.6 && (grana_pietra < 0.5 || alto < 0.06)) {
		float vicino = 1.0 - smoothstep(3.0, 5.0, -VERTEX.z);   // lontano non serve e sfarfallerebbe
		vec3 g = texture(grana_tex, mondo.xz / grana_passo).rgb;
		float v = mix(g.r, g.b, grana_pietra);
		col *= 1.0 + (v - 0.5) * 2.0 * grana_k * vicino;
		col = mix(col, vec3(0.72, 0.66, 0.54), g.g * farina_k * vicino);
	}
	vec3 orm = texture(orm_tex, UV).rgb;
	float r = clamp(max(ruvido * orm.g, ruvido - 0.7), 0.04, 1.0);
	float m = metallo * orm.b;
	vec3 emis = emis_col * texture(emis_tex, UV).rgb * emis_k;
	vec3 l = mondo - casa_origine;
	float chiusa = 1.0;   // quanta luce arriva: meno negli angoli e sotto i mobili
	vec3 piega = vec3(0.0);
#ifdef MURATURA
	if (tipo_muro > 0.5) {
		float cotta = dot(textureLod(albedo_tex, UV, 2.0).rgb, vec3(0.299, 0.587, 0.114));
		muratura(tipo_muro, l, normale_mondo, alto, cotta, max(fwidth(mondo.x) + fwidth(mondo.y), fwidth(mondo.z)) * 0.7, col, r, piega);
		chiusa = ombra_angoli(l, normale_mondo, alto);
	}
#endif
	if (normale_mondo.y > 0.7 && alto < 1.15) {
		vec3 k = texture(contatto_tex, (l.xz - vec2(-8.8, -2.9)) / vec2(18.4, 5.8)).rgb;
		float giu_k = alto < 0.045 ? k.r : (abs(alto - k.b * 2.0) < 0.03 ? k.g : 0.0);
		chiusa *= 1.0 - giu_k * 0.8;
	}
	if (calce_forno && alto > 0.96 && alto < 1.8 && l.x < -1.9) col = cupola(col, l, texture(albedo_tex, UV).b, r, piega);
	if (calce_forno && alto <= 0.96 && l.x < -1.9) {
		// i conci del basamento: a chiazze, coi fori, sporchi di cenere al piede
		float nuvole = rumore3(l * 4.7);
		col *= mix(vec3(0.74, 0.72, 0.68), vec3(1.16, 1.12, 1.04), nuvole) * (1.0 - 0.3 * smoothstep(0.68, 0.9, rumore3(l * 43.0)));
		col *= mix(vec3(0.6, 0.53, 0.44), vec3(1.0), smoothstep(0.0, 0.24, alto + (rumore3(l * 11.0) - 0.5) * 0.14));
		if (calce_rilievo) piega += (vec3(nuvole, rumore3(l * 4.7 + 5.0), rumore3(l * 4.7 + 11.0)) - 0.5) * 0.35;
	}
	col *= mix(1.0, chiusa, 0.85);

	if (fuliggine) {
		vec3 d = mondo - fuoco_pos;
		float ax = abs(d.x);
		float boc = (1.0 - smoothstep(0.85, 1.2, ax)) * (1.0 - smoothstep(0.05, 0.4, d.z)) * smoothstep(-0.12, 0.45, d.y)
			* (1.0 - smoothstep(1.1, 1.45, d.y)) * (1.0 - 0.45 * smoothstep(-0.6, -0.3, d.z));
		// (il fumo sulla cappa è già nella tessitura cotta: qui solo la bocca, a chiazze)
		float f = boc * (0.45 + 0.3 * smoothstep(0.1, 0.75, d.y)) * (0.75 + 0.6 * rumore3(mondo * 3.1) * rumore3(mondo * 9.0));
		float cen = (1.0 - smoothstep(0.15, 0.75, length(d.xz))) * (1.0 - smoothstep(0.04, 0.14, abs(d.y + 0.03)));
		col = mix(col, vec3(0.028, 0.022, 0.018), clamp(f, 0.0, 0.95));
		col = mix(col, vec3(0.2, 0.18, 0.16), cen * 0.55);
		r = mix(r, 0.97, f);
	}

	if (brace) {
		// carboni uno per uno (celle di un paio di centimetri): neri o di cenere, alcuni accesi, il rosso fra l'uno e
		// l'altro; l'orlo è sfrangiato e spento, sennò era un disco piatto che abbagliava
		float fuori = length(mondo.xz - fuoco_pos.xz) + (rumore3(mondo * 31.0) - 0.5) * 0.09;
		if (fuori > 0.2) discard;
		vec2 q = mondo.xz * 34.0 + (rumore3(mondo * 57.0) - 0.5) * 0.5;
		vec2 cella = floor(q);
		float d1 = 8.0;
		float d2 = 8.0;
		float quale = 0.0;
		vec2 verso = vec2(0.0);
		for (int y = -1; y <= 1; y++) {
			for (int x = -1; x <= 1; x++) {
				vec2 c_k = cella + vec2(float(x), float(y));
				vec2 da = q - c_k - vec2(h3(vec3(c_k, 1.0)), h3(vec3(c_k, 2.0)));
				float d = length(da);
				if (d < d1) {
					d2 = d1;
					d1 = d;
					quale = h3(vec3(c_k, 3.0));
					verso = da;
				} else if (d < d2) {
					d2 = d;
				}
			}
		}
		float fessura = 1.0 - smoothstep(0.03, 0.24, d2 - d1);
		float fiato = 0.65 + 0.35 * sin(tempo * (1.3 + quale * 2.0) + quale * 40.0);
		float grana = rumore3(mondo * 130.0);
		float orlo = smoothstep(0.11, 0.19, fuori);
		col = mix(vec3(0.03, 0.017, 0.012), vec3(0.3, 0.26, 0.23), smoothstep(0.55, 0.95, quale) * grana);
		col = mix(col, vec3(0.2, 0.18, 0.16) * (0.5 + grana), orlo);
		float acceso = (1.0 - smoothstep(0.25, 0.42, quale)) * (1.0 - d1 * 0.7) * (0.55 + 0.9 * grana);
		emis = (vec3(1.0, 0.29, 0.03) * fessura * 2.1 + vec3(1.0, 0.4, 0.05) * acceso * 1.9) * fiato * (1.0 - orlo) * fuoco_k;
		piega += vec3(verso.x, 0.0, verso.y) * 0.6;
	}
	if (bagliore > 0.0) emis += COLOR.rgb * vec3(1.0, 0.75, 0.5) * bagliore * fuoco_k;

	// --- le facce che guardano in giù (mensole, sotto i ripiani) non restano nere: risale la luce del pavimento
	float giu = clamp(-normale_mondo.y, 0.0, 1.0);
	emis += col * aria_col * (rimbalzo * giu * giu * (1.0 - smoothstep(2.15, 2.45, alto)));

	// --- riflesso finto: pavimento caldo scuro, muri chiari, la finestra a sud e il fuoco
	if (riflesso > 0.0) {
		vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
		vec3 R = reflect(-v, n);
		vec3 amb = mix(aria_col * 0.18, aria_col * 1.15, smoothstep(-0.5, 0.6, R.y));
		float fin = pow(max(dot(R, normalize(vec3(-0.25, 0.22, 1.0))), 0.0), mix(12.0, 90.0, 1.0 - r));
		float fin2 = pow(max(dot(R, normalize(vec3(0.0, 0.85, 0.3))), 0.0), 30.0);
		vec3 verso_fuoco = normalize(fuoco_pos + vec3(0.0, 0.15, 0.0) - mondo);
		float fu = pow(max(dot(R, verso_fuoco), 0.0), mix(8.0, 50.0, 1.0 - r));
		vec3 luce_fin = mix(vec3(0.07, 0.1, 0.2), vec3(1.6, 1.55, 1.4), ora_giorno) + vec3(0.9, 0.35, 0.1) * ora_crepuscolo;
		vec3 env = amb + luce_fin * (fin * 1.4 + fin2 * 0.25) + vec3(1.8, 0.7, 0.2) * fu * fuoco_k;
		float fres = 0.04 + 0.96 * pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 5.0);
		vec3 f0 = mix(vec3(fres), col * 1.1, m);
		emis += env * f0 * riflesso * (1.0 - r * 0.65);
	}

	ALBEDO = col;
	ROUGHNESS = r;
	METALLIC = m * (1.0 - riflesso * 0.55);   // senza cubemap il metallo pieno sarebbe nero
	SPECULAR = speculare;
	AO = mix(1.0, orm.r, 0.85) * mix(1.0, chiusa, 0.5);
	if (dot(piega, piega) > 0.0) NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(piega, 0.0)).xyz);
	if (normali_k > 0.0) {
		NORMAL_MAP = texture(normali_tex, UV).rgb;
		NORMAL_MAP_DEPTH = normali_k;
	}
	EMISSION = emis;
}
