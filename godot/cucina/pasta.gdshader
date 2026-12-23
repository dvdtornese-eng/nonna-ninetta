// La pasta: una sfera appoggiata che si schiaccia sotto il dito e si allunga nel verso della spinta.
// La normale si ricalcola deformando due punti vicini; la grana sparisce man mano che si impasta.
shader_type spatial;
render_mode cull_back;

uniform float raggio = 0.1;
uniform float premi = 0.0;
uniform vec2 dito = vec2(0.0);
uniform vec2 spinta = vec2(0.0);
uniform float liscio = 0.0;
uniform vec3 colore_ruvido : source_color = vec3(0.85, 0.78, 0.63);
uniform vec3 colore_liscio : source_color = vec3(0.87, 0.74, 0.50);

varying vec3 posto;
varying float incavato;

float hash(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float rumore(vec3 p) {
	vec3 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1,0,0)), f.x), mix(hash(i + vec3(0,1,0)), hash(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(hash(i + vec3(0,0,1)), hash(i + vec3(1,0,1)), f.x), mix(hash(i + vec3(0,1,1)), hash(i + vec3(1,1,1)), f.x), f.y), f.z);
}

vec3 deforma(vec3 n) {
	vec3 p = n * raggio;
	// appoggiata: sotto è piatta e larga, sopra bombata
	float su = n.y > 0.0 ? 0.78 : 0.3;
	p.y = p.y * su + raggio * 0.3;
	p.xz *= 1.06 + 0.12 * (1.0 - abs(n.y));
	// bozzi dell'impasto crudo
	p += n * raggio * (rumore(n * 3.3) - 0.5) * mix(0.26, 0.06, liscio);
	p += n * raggio * (rumore(n * 9.0) - 0.5) * mix(0.09, 0.0, liscio);
	// spinta: si allunga e una piega si solleva dietro
	float solco = 0.0;
	float lungo = length(spinta);
	if (lungo > 0.001) {
		vec2 v = spinta / lungo;
		float a = dot(p.xz, v) / raggio;
		p.xz += v * a * lungo * raggio * 0.72;
		p.y += lungo * raggio * 0.72 * smoothstep(0.1, 1.0, -a) * step(0.0, n.y);
		p.y *= 1.0 - lungo * 0.34;
		// il solco dove la pasta si ripiega su se stessa
		solco = lungo * 0.3 * exp(-pow((a + 0.15) * 6.0, 2.0));
	}
	// impronta del dito: un incavo con il bordo che rigonfia. Incavo e solco schiacciano l'altezza in proporzione,
	// uguale sopra e sotto: togliendo metri il sopra passava sotto la pancia e la pasta si bucava
	float d = distance(p.xz, dito) / raggio;
	p.y *= 1.0 - min(premi * 0.5 * exp(-d * d * 2.4) + solco, 0.62);
	p.y *= 1.0 + premi * 0.2 * exp(-pow(d - 0.8, 2.0) * 10.0);
	p.xz *= 1.0 + premi * 0.18;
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
	incavato = clamp(1.0 - p.y / max(0.001, n.y * raggio * 0.78 + raggio * 0.3), 0.0, 1.0) * step(0.0, n.y);
}

void fragment() {
	float grana = rumore(posto * 38.0);
	float chiazze = rumore(posto * 7.0 + 4.0);
	vec3 c = mix(colore_ruvido, colore_liscio, liscio);
	c *= 1.0 + (grana - 0.5) * mix(0.22, 0.04, liscio);
	// farina ancora da assorbire
	c = mix(c, vec3(0.86, 0.82, 0.73), smoothstep(0.55, 0.8, chiazze) * (1.0 - liscio) * 0.85);
	c *= 1.0 - incavato * 0.35;
	ALBEDO = c;
	// liscia sì, ma è pasta: mai lucida come vetro
	ROUGHNESS = mix(0.98, 0.78, liscio);
	SPECULAR = 0.14;
	RIM = 0.08;
	RIM_TINT = 0.8;
}
