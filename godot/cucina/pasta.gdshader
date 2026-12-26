// La pasta: una sfera appoggiata che si schiaccia sotto il dito e si allunga nel verso della spinta.
// La normale si ricalcola deformando due punti vicini; cruda è a brandelli e infarinata, lavorata è liscia ed
// elastica, con la piega di chi l'ha chiusa.
shader_type spatial;
render_mode cull_back;

uniform float raggio = 0.1;
uniform float premi = 0.0;
uniform vec2 dito = vec2(0.0);
uniform vec2 spinta = vec2(0.0);
uniform float liscio = 0.0;
uniform vec3 colore_ruvido : source_color = vec3(0.85, 0.78, 0.63);
uniform vec3 colore_liscio : source_color = vec3(0.87, 0.74, 0.50);
uniform vec3 colore_farina : source_color = vec3(0.93, 0.89, 0.79); // nella carne è il pangrattato
uniform float macinato = 0.0; // 1 = carne trita: grana grossa, poche briciole chiare
uniform float lavoro = 0.0; // quante volte è stata piegata: le pieghe si richiudono e ne nascono altre

varying vec3 posto;
varying float incavato;
varying float solco_piega;

float hash(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float rumore(vec3 p) {
	vec3 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1,0,0)), f.x), mix(hash(i + vec3(0,1,0)), hash(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(hash(i + vec3(0,0,1)), hash(i + vec3(1,0,1)), f.x), mix(hash(i + vec3(0,1,1)), hash(i + vec3(1,1,1)), f.x), f.y), f.z);
}

// una piega: una linea curva che attraversa il dorso, girata di un angolo
float piega_una(vec3 n, float giro, float avanti) {
	vec2 r = vec2(cos(giro) * n.x - sin(giro) * n.z, sin(giro) * n.x + cos(giro) * n.z);
	float d = r.y - avanti + 0.55 * r.x * r.x + 0.1 * r.x;
	return exp(-d * d * 190.0) * smoothstep(0.25, 0.8, n.y) * smoothstep(0.85, 0.35, abs(r.x));
}

// mentre una si richiude l'altra, da un altro verso, si forma; e resta il segno di quella di prima
float piega_a(vec3 n) {
	float k = floor(lavoro), f = fract(lavoro);
	float vecchia = piega_una(n, k * 2.4, 0.12) * (1.0 - 0.65 * smoothstep(0.4, 1.0, f));
	float nuova = piega_una(n, (k + 1.0) * 2.4, 0.12) * smoothstep(0.3, 0.9, f);
	float segno = piega_una(n, k * 2.4 - 1.9, -0.3) * 0.45 * step(1.0, lavoro);
	return max(max(vecchia, nuova), segno);
}

vec3 deforma(vec3 n) {
	vec3 p = n * raggio;
	// appoggiata: sotto è piatta e larga, sopra bassa e tonda
	float su = n.y > 0.0 ? 0.56 : 0.24;
	p.y = p.y * su + raggio * 0.23;
	p.xz *= 1.06 + 0.14 * (1.0 - abs(n.y));
	p.xz *= vec2(1.14, 0.93);  // l'impasto lavorato è un poco lungo, non un sasso tondo
	// cruda è fatta di pezzi che si stanno attaccando: bozzi, grumi e briciole; lavorata è tonda
	float crudo = 1.0 - liscio;
	// i bozzi larghi si spostano mentre si lavora: non è una palla di plastica sempre uguale
	p += n * raggio * (rumore(n * 2.3 + vec3(1.0, lavoro * 0.45, 0.0)) - 0.5) * mix(0.2, 0.11, liscio);
	p += n * raggio * (rumore(n * 9.0 + 7.0) - 0.5) * 0.025;
	p += n * raggio * (rumore(n * 6.0) - 0.5) * 0.12 * crudo;
	p += n * raggio * (rumore(n * 15.0) - 0.5) * 0.05 * crudo;
	p += n * raggio * (rumore(n * 14.0 + 2.0) - 0.5) * 0.09 * macinato;
	p.y *= 1.0 - piega_a(n) * 0.19 * (0.5 + 0.5 * liscio);  // in proporzione, vedi sotto
	// spinta: si allunga e una piega si solleva dietro
	float solco = 0.0;
	float lungo = length(spinta);
	if (lungo > 0.001) {
		vec2 v = spinta / lungo;
		float a = dot(p.xz, v) / raggio;
		p.xz += v * a * lungo * raggio * 0.34;
		p.y += lungo * raggio * 0.4 * smoothstep(0.1, 1.0, -a) * step(0.0, n.y);
		p.y *= 1.0 - lungo * 0.2;
		// il solco dove la pasta si ripiega su se stessa
		solco = lungo * 0.3 * exp(-pow((a + 0.15) * 6.0, 2.0));
	}
	// impronta del dito: un incavo con il bordo che rigonfia. Incavo e solco schiacciano l'altezza in proporzione,
	// uguale sopra e sotto: togliendo metri il sopra passava sotto la pancia e la pasta si bucava
	float d = distance(p.xz, dito) / raggio;
	p.y *= 1.0 - min(premi * 0.5 * exp(-d * d * 2.4) + solco, 0.62);
	p.y *= 1.0 + premi * 0.2 * exp(-pow(d - 0.8, 2.0) * 10.0);
	p.xz *= 1.0 + premi * 0.08;
	p.y = max(p.y, 0.001);
	return p;
}

void vertex() {
	vec3 n = normalize(VERTEX);
	vec3 t = normalize(cross(n, abs(n.y) > 0.99 ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 1.0, 0.0)));
	vec3 b = cross(n, t);
	vec3 p = deforma(n);
	vec3 pt = deforma(normalize(n + t * 0.03));
	vec3 pb = deforma(normalize(n + b * 0.03));
	vec3 nn = normalize(cross(pt - p, pb - p));
	NORMAL = dot(nn, n) < 0.0 ? -nn : nn;
	VERTEX = p;
	posto = n;
	// quanto la pasta è più bassa di com'era: là dentro va un filo d'ombra
	incavato = clamp(1.0 - p.y / max(0.001, n.y * raggio * 0.56 + raggio * 0.23), 0.0, 1.0) * step(0.0, n.y);
	solco_piega = piega_a(n);
}

void fragment() {
	float grana = rumore(posto * 46.0);
	float chiazze = rumore(posto * 6.0 + 4.0);
	float brandelli = rumore(posto * 15.0);
	float crudo = 1.0 - liscio;
	vec3 c = mix(colore_ruvido, colore_liscio, liscio);
	c *= 1.0 + (grana - 0.5) * mix(mix(0.2, 0.11, liscio), 0.5, macinato);
	c *= 1.0 + (rumore(posto * 19.0 + 3.0) - 0.5) * 0.55 * macinato;
	// fra un pezzo e l'altro l'impasto crudo ha ombre
	c *= 1.0 - smoothstep(0.45, 0.2, brandelli) * 0.14 * crudo;
	// le venature larghe che restano quando è liscia
	c *= 1.0 + (rumore(posto * vec3(3.0, 9.0, 5.0)) - 0.5) * 0.07;
	// farina ancora da assorbire
	float bianco = smoothstep(0.5, 0.75, chiazze) * crudo * 0.9 + smoothstep(0.72, 0.85, rumore(posto * 24.0 + 9.0)) * 0.3 * (1.0 - liscio * 0.7);
	c = mix(c, colore_farina, clamp(bianco * (1.0 - 0.75 * macinato), 0.0, 1.0));
	// la spolverata che resta anche sulla pasta finita, a chiazze, e i granelli della semola
	float spolvero = smoothstep(0.45, 0.75, rumore(posto * 5.0 + 11.0)) * smoothstep(0.4, 0.72, rumore(posto * 58.0)) * smoothstep(-0.1, 0.5, posto.y);
	c = mix(c, colore_farina, spolvero * 0.8 * (1.0 - macinato));
	float granello = rumore(posto * 80.0 + 5.0);
	c *= 1.0 + (smoothstep(0.74, 0.86, granello) * 0.16 - smoothstep(0.26, 0.14, granello) * 0.12) * (1.0 - macinato);
	c = mix(c, vec3(0.19, 0.33, 0.07), smoothstep(0.76, 0.82, rumore(posto * 27.0 + 17.0)) * macinato); // prezzemolo
	c *= 1.0 - incavato * 0.3 - solco_piega * 0.3;
	ALBEDO = c;
	// liscia sì, ma è pasta: un velo di lucido, mai vetro
	ROUGHNESS = mix(mix(0.95, 0.56, liscio), 1.0, spolvero) + (grana - 0.5) * 0.12;
	SPECULAR = mix(0.22, 0.34, liscio);
	// la luce che entra un poco nella pasta: il bordo si scalda invece di spegnersi
	float taglio = 1.0 - max(dot(NORMAL, VIEW), 0.0);
	EMISSION = colore_liscio * vec3(0.55, 0.3, 0.14) * pow(taglio, 2.0) * 0.12;
}
