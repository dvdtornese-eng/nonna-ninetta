// L'olio che frigge: ambrato e profondo nel mezzo, chiaro all'orlo, lustro; attorno a ogni pezzo la schiuma di
// bollicine che nascono, crescono e scoppiano (più fitta appena il pezzo cade).
shader_type spatial;
render_mode cull_back;

uniform float raggio = 0.15;
uniform vec4 pezzi[12]; // x, z, forza della schiuma, 0
uniform int quanti = 0;
uniform float mosso = 1.0;
// i colori: di partenza l'olio; per l'acqua che bolle li cambia lessa.gd
uniform vec3 fondo = vec3(0.26, 0.14, 0.01);
uniform vec3 orlo = vec3(0.6, 0.39, 0.03);
uniform vec3 schiuma_colore = vec3(0.98, 0.85, 0.52);
uniform vec3 schiuma_luce = vec3(0.25, 0.17, 0.04);
uniform float bollore = 0.0; // bolle grosse dappertutto

varying vec2 q;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float rumore(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

// una griglia di bollicine, ognuna col suo tempo: anellini che si allargano e spariscono
float bollicine(vec2 p, float passo, float t) {
	vec2 g = p / passo;
	vec2 i = floor(g);
	float tutte = 0.0;
	for (int y = 0; y <= 1; y++) {
		for (int x = 0; x <= 1; x++) {
			vec2 c = i + vec2(float(x), float(y));
			float caso = hash(c);
			float eta = fract(t * (0.8 + caso * 1.4) + caso * 7.0);
			vec2 centro = c - vec2(0.5) + vec2(hash(c + 3.1), hash(c + 8.7)) * 0.9;
			float d = distance(g, centro);
			float r = 0.12 + eta * 0.45;
			tutte = max(tutte, (1.0 - smoothstep(0.0, 0.16, abs(d - r))) * (1.0 - eta * eta));
		}
	}
	return tutte;
}

// bollicine ferme qua e là: piene e tutte intere (ogni cella decide per la sua, non per il punto che si disegna)
float puntini(vec2 p, float passo, float t) {
	vec2 g = p / passo;
	vec2 i = floor(g);
	float tutti = 0.0;
	for (int y = 0; y <= 1; y++) {
		for (int x = 0; x <= 1; x++) {
			vec2 c = i + vec2(float(x), float(y));
			float caso = hash(c);
			float eta = fract(t * (0.8 + caso * 1.4) + caso * 7.0);
			vec2 centro = c - vec2(0.5) + vec2(hash(c + 3.1), hash(c + 8.7)) * 0.6;
			float r = 0.05 + eta * 0.09;
			tutti = max(tutti, (1.0 - smoothstep(r * 0.55, r, distance(g, centro))) * (1.0 - eta) * step(0.55, hash(c + 1.3)));
		}
	}
	return tutti;
}

void vertex() {
	q = VERTEX.xz;
}

void fragment() {
	float t = TIME * mosso;
	float r = length(q) / raggio;
	vec3 c = mix(fondo, orlo, smoothstep(0.15, 1.0, r));
	c *= 0.93 + 0.14 * rumore(q * 38.0 + vec2(t * 0.35, -t * 0.22));
	float schiuma = 0.0;
	float alone = 0.0;
	for (int i = 0; i < quanti; i++) {
		float d = distance(q, pezzi[i].xy) + (rumore(q * 130.0 + vec2(t * 1.7)) - 0.5) * 0.012;
		float forza = pezzi[i].z;
		alone = max(alone, (1.0 - smoothstep(0.022, 0.048 + forza * 0.012, d)) * forza);
	}
	if (alone > 0.01) {
		float b = max(bollicine(q, 0.0085, t * 1.6), bollicine(q + vec2(0.37), 0.0055, t * 2.3) * 0.8);
		schiuma = clamp(alone * (0.08 + b * 0.78), 0.0, 1.0);
	} else {
		// qualche bollicina sola anche dove non c'è niente
		schiuma = puntini(q, 0.026, t * 0.6) * 0.45;
	}
	if (bollore > 0.0) {
		schiuma = max(schiuma, max(bollicine(q, 0.03, t * 1.7), bollicine(q + vec2(0.21), 0.019, t * 2.6)) * bollore * (1.0 - r * 0.4));
	}
	ALBEDO = mix(c, schiuma_colore, schiuma);
	ROUGHNESS = mix(0.07, 0.45, schiuma);
	SPECULAR = 0.6;
	EMISSION = c * 0.05 + schiuma_luce * schiuma * 0.35;
	// l'olio trema piano
	vec2 onda = vec2(rumore(q * 46.0 + vec2(t * 0.9, 0.0)), rumore(q * 46.0 + vec2(5.0, t * 0.8))) - 0.5;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(onda.x, 0.0, onda.y, 0.0)).xyz * 0.11);
}
