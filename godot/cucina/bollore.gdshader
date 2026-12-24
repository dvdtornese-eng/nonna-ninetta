// L'acqua che bolle: chiara e mossa sul ferro della pentola, con le bolle che salgono a cupola, gonfiano e
// scoppiano in un anello bianco; la schiumetta lungo la parete e attorno a ciò che si cala.
shader_type spatial;
render_mode cull_back;

uniform float raggio = 0.15;
uniform vec4 pezzi[12]; // x, z, forza della schiuma, 0
uniform int quanti = 0;
uniform float mosso = 1.0; // 0 col movimento ridotto: le bolle stanno ferme
uniform vec3 fondo = vec3(0.075, 0.175, 0.2);
uniform vec3 orlo = vec3(0.24, 0.41, 0.45);

varying vec2 q;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float rumore(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

// Una bolla per casella, ognuna col suo tempo e ogni volta in un punto un poco diverso.
// x = altezza della cupola (0..1), yz = dove si è dentro la bolla, w = l'anello dello scoppio
vec4 bolle(vec2 p, float passo, float t) {
	vec2 g = p / passo;
	vec2 i = floor(g - 0.5);
	vec4 esito = vec4(0.0);
	for (int y = 0; y <= 1; y++) {
		for (int x = 0; x <= 1; x++) {
			vec2 c = i + vec2(float(x), float(y));
			float caso = hash(c);
			float giro = t * (0.65 + caso * 0.8) + caso * 7.0;
			float eta = fract(giro);
			float n = mod(floor(giro), 17.0);
			vec2 centro = c + 0.3 + 0.4 * vec2(hash(c + n * 0.37 + 3.1), hash(c + n * 0.71 + 8.7));
			float largo = (0.2 + 0.25 * hash(c + n * 1.3)) * smoothstep(0.0, 0.6, eta);
			vec2 d = (g - centro) / max(largo, 0.001);
			float l = length(d);
			if (eta < 0.78) {
				float h = sqrt(max(1.0 - l * l, 0.0));
				if (h > esito.x) {
					esito.xyz = vec3(h, d);
				}
			} else {
				float s = (eta - 0.78) / 0.22;
				esito.w = max(esito.w, (1.0 - smoothstep(0.0, 0.22, abs(l - 1.0 - s * 0.45))) * (1.0 - s));
			}
		}
	}
	return esito;
}

void vertex() {
	q = VERTEX.xz;
	// le bolle grosse gonfiano davvero il pelo dell'acqua
	float dentro = 1.0 - smoothstep(0.7, 0.9, length(q) / raggio);
	vec2 lento = q * 34.0 + vec2(TIME * mosso * 1.3, -TIME * mosso * 1.1);
	VERTEX.y += (bolle(q, 0.046, TIME * mosso * 1.3).x * 0.007 + (rumore(lento) - 0.5) * 0.004) * dentro;
}

void fragment() {
	float t = TIME * mosso;
	float r = length(q) / raggio;
	// le correnti storcono tutto quel che si vede
	vec2 corrente = vec2(rumore(q * 26.0 + vec2(t * 0.7, 0.0)), rumore(q * 26.0 + vec2(4.0, -t * 0.6))) - 0.5;
	vec2 w = q + corrente * 0.008;
	vec3 c = mix(fondo, orlo, smoothstep(0.1, 1.0, r));
	// vene di luce che corrono, come sull'acqua mossa
	float vena = 1.0 - abs(rumore((q + corrente * 0.05) * 40.0 + vec2(-t * 0.9, t * 0.6)) * 2.0 - 1.0);
	c += vec3(0.11, 0.14, 0.15) * smoothstep(0.84, 1.0, vena);

	vec4 grande = bolle(w, 0.046, t * 1.3);
	vec4 piccola = bolle(w + vec2(0.0113), 0.018, t * 2.2);
	float al_centro = 1.0 - smoothstep(0.7, 0.9, r);
	float presso_orlo = mix(0.4, 1.0, smoothstep(0.35, 0.85, r));
	float h1 = grande.x * al_centro;
	float h2 = piccola.x * presso_orlo * 0.8;
	float cupola = max(h1, h2);
	vec2 d = h1 >= h2 ? grande.yz : piccola.yz;
	float l = length(d);
	if (cupola > 0.0) {
		// la bolla: un velo chiaro, l'orlo netto e il puntino di luce in alto a sinistra
		// il bordo sfuma nell'acqua: netto pareva una goccia posata sopra
		float dentro = 1.0 - smoothstep(0.82, 1.0, l);
		c = mix(c, vec3(0.44, 0.63, 0.67), (0.18 + 0.36 * cupola) * dentro);
		c = mix(c, vec3(0.8, 0.89, 0.9), smoothstep(0.55, 0.85, l) * dentro * (h1 >= h2 ? 0.55 : 0.4));
		c = mix(c, vec3(1.0), (1.0 - smoothstep(0.08, 0.3, length(d - vec2(-0.3, -0.36)))) * 0.85);
	}
	float bianco = max(grande.w * al_centro, piccola.w * presso_orlo * 0.6) * 0.75;
	// due grane storte fra loro: una sola mostrava i suoi quadretti
	mat2 storta = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	float grana = 0.55 * rumore(storta * q * 115.0 + vec2(t * 1.6, -t)) + 0.45 * rumore(q * 176.0 - vec2(t, t * 1.3));
	// il ribollio: chiazze di schiuma che salgono dal mezzo, si gonfiano e si rompono
	float monta = rumore((q + corrente * 0.03) * 34.0 + vec2(t * 1.3, -t * 1.1));
	bianco = max(bianco, smoothstep(0.58, 0.95, monta) * smoothstep(0.36, 0.72, grana) * al_centro * 0.5);
	bianco = max(bianco, smoothstep(0.84, 1.0, r) * smoothstep(0.32, 0.68, grana) * 0.8);
	for (int i = 0; i < quanti; i++) {
		float via = distance(q, pezzi[i].xy) + (grana - 0.5) * 0.014;
		float forza = pezzi[i].z;
		bianco = max(bianco, (1.0 - smoothstep(0.02, 0.046 + forza * 0.012, via)) * forza * (0.2 + 0.7 * max(piccola.x, grana - 0.3)));
	}
	bianco = clamp(bianco, 0.0, 1.0);
	ALBEDO = mix(c, vec3(0.86, 0.92, 0.92), bianco);
	ROUGHNESS = mix(0.05, 0.5, bianco);
	SPECULAR = 0.65;
	EMISSION = ALBEDO * 0.12;
	vec2 piega = corrente * 0.45 + (cupola > 0.0 ? d * 0.55 : vec2(0.0));
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(piega.x, 0.0, piega.y, 0.0)).xyz);
}
