// Il sugo nel tegame: vortice che segue il mestolo, onda attorno, scia dietro, colore che si addensa.
shader_type spatial;
render_mode cull_back;

uniform float raggio = 0.14;
uniform vec2 mestolo = vec2(0.0);
uniform float gira = 0.0;
uniform float mosso = 0.0;
uniform float verso = 1.0;
uniform float addensato = 0.0;
uniform float vellutato = 0.0; // creme e puree: coprenti e lisce, con le volute
uniform float scurisce = 1.0; // 0 per il latte, che scaldandosi non cambia colore
uniform vec3 chiaro : source_color;
uniform vec3 denso : source_color;

varying vec2 q;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float rumore(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

// le volute che il mestolo lascia in una crema
float voluta(vec2 p) {
	float r = length(p) + rumore(p * 30.0) * 0.012;
	return sin(r * 210.0 - atan(p.y, p.x) * 2.0 - gira * 0.6) * smoothstep(0.012, 0.04, r);
}

float quota(vec2 p) {
	float d = distance(p, mestolo);
	float onda = sin(d * 190.0 - TIME * 9.0) * exp(-d * 30.0) * 0.006 * mosso;
	// scia: un solco dietro il mestolo lungo il cerchio
	float am = atan(mestolo.y, mestolo.x);
	float dietro = mod((am - atan(p.y, p.x)) * verso, TAU);
	float anello = exp(-pow((length(p) - length(mestolo)) * 42.0, 2.0));
	float scia = -mix(0.006, 0.014, addensato) * anello * exp(-dietro * 0.9) * mosso;
	float bordo = smoothstep(raggio, raggio * 0.4, length(p));
	float pieghe = voluta(p) * 0.0017 * vellutato * (0.25 + 0.75 * addensato);
	return (onda + scia * (1.0 + vellutato) + pieghe + sin(p.x * 70.0 + TIME * 2.0) * sin(p.y * 80.0 - TIME * 1.6) * 0.0008 * (1.0 - vellutato)) * bordo;
}

void vertex() {
	q = VERTEX.xz;
	float e = 0.004;
	float h = quota(q);
	VERTEX.y += h;
	NORMAL = normalize(vec3(h - quota(q + vec2(e, 0.0)), e, h - quota(q + vec2(0.0, e))));
}

void fragment() {
	float r = length(q) / raggio;
	if (r > 1.0) discard;
	// poca differenza fra centro e bordo: con tanta, dopo qualche giro venivano gli anelli di un disco
	float a = gira * (1.0 - r * 0.18) + (1.0 - r) * 1.1;
	vec2 g = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * q;
	float n = rumore(g * 42.0) * 0.65 + rumore(g * 110.0) * 0.35;
	vec3 c = mix(chiaro, denso, clamp(addensato * 0.85 + (n - 0.5) * (1.1 - addensato * 0.6) * (1.0 - vellutato * 0.8), 0.0, 1.0));
	// pezzetti che girano col sugo
	c = mix(c, chiaro * 1.2, smoothstep(0.82, 0.9, rumore(g * 55.0 + 9.0)) * (1.0 - vellutato));
	c *= mix(1.0, 0.62, smoothstep(0.82, 1.0, r) * (1.0 - vellutato * 0.6));
	c *= mix(1.0, 0.7, addensato * (1.0 - vellutato) * scurisce);
	// la crema non scurisce: le volute la segnano appena
	c *= 1.0 + voluta(q) * 0.06 * vellutato * (0.3 + 0.7 * addensato);
	ALBEDO = c;
	ROUGHNESS = mix(mix(0.14, 0.34, addensato), 0.27, vellutato);
	SPECULAR = 0.45;
}
