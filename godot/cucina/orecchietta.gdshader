// Un pezzetto di pasta che diventa orecchietta: il centro si assottiglia, il bordo si alza e si arriccia.
shader_type spatial;
render_mode cull_disabled;

// dati di ogni pezzo: x incavo, yz verso del pollice, w seme
varying float incavo;
varying float seme;

varying vec3 posto;

vec3 forma(vec3 p, float k, vec2 verso, float s) {
	float r = length(p.xz) / 0.031;
	float a = atan(p.z, p.x);
	// all'inizio un cuscinetto tondo
	p.y *= 1.0 - 0.45 * r * r * r * (1.0 - k);
	float bordo = smoothstep(0.45, 1.0, r);
	p.xz *= 1.0 + k * 0.16 + sin(a * 3.0 + s) * 0.05 + sin(a * 2.0 + s * 1.7) * 0.11 * (1.0 - k);
	p.y *= 1.0 + sin(a * 2.0 + s * 2.3) * 0.16 * (1.0 - k);  // il cuscinetto è storto: tagliato col coltello
	p.y *= mix(1.0, mix(0.32, 0.7, bordo), k);
	p.y += k * 0.008 * bordo * bordo;
	p.xz += verso * 0.35 * (1.0 - r) * step(0.004, p.y);
	// finita ha la forma a orecchio: un po' ovale, bordo grosso e tondo, conca ruvida
	float orlo = exp(-pow((r - 0.8) * 4.5, 2.0)) * step(0.004, p.y);
	p.y += k * 0.003 * orlo;
	p.x *= 1.0 + 0.14 * k;
	p.z *= 1.0 - 0.06 * k;
	return p;
}

void vertex() {
	incavo = INSTANCE_CUSTOM.x;
	seme = INSTANCE_CUSTOM.w;
	vec2 v = INSTANCE_CUSTOM.yz;
	vec3 p = forma(VERTEX, incavo, v, seme);
	vec3 n = NORMAL;
	vec3 t = normalize(cross(n, abs(n.x) > 0.9 ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0)));
	vec3 b = cross(n, t);
	vec3 nn = normalize(cross(forma(VERTEX + t * 0.002, incavo, v, seme) - p, forma(VERTEX + b * 0.002, incavo, v, seme) - p));
	NORMAL = dot(nn, n) < 0.0 ? -nn : nn;
	VERTEX = p;
	posto = p;
}

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void fragment() {
	float r = length(vec2(posto.x / (1.0 + 0.14 * incavo), posto.z)) / 0.031;
	float centro = smoothstep(0.85, 0.35, r) * incavo;
	// la conca è ruvida (il pollice la tira), a puntini larghi che si vedono anche da lontano
	float ruga = hash(floor(posto.xz * 340.0 + seme)) - 0.5;
	float grana = hash(floor(posto.xz * 700.0 + seme)) - 0.5;
	vec3 c = pow(vec3(0.95, 0.90, 0.72), vec3(2.2)) * (1.0 + grana * 0.07 + ruga * centro * 0.28);
	// ombra dentro la conca, luce sul bordo: si legge la forma anche dall'alto
	c *= 1.0 - centro * 0.2;
	c *= 1.0 + exp(-pow((r - 0.95) * 5.0, 2.0)) * incavo * 0.22;
	// ogni pezzo ha il suo colore di semola, e resta infarinato a chiazze
	c *= 1.0 + 0.11 * sin(seme * 1.9) * vec3(0.7, 0.85, 1.0);
	float farina = smoothstep(0.62, 0.95, hash(floor(posto.xz * 170.0 + seme * 3.0)));
	c = mix(c, vec3(0.93, 0.89, 0.8), farina * 0.55 * (1.0 - centro));
	ALBEDO = c;
	ROUGHNESS = 0.82;
	SPECULAR = 0.2;
}
