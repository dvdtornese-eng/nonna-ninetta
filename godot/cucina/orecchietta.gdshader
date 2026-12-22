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
	p.xz *= 1.0 + k * 0.16 + sin(a * 3.0 + s) * 0.05;
	p.y *= mix(1.0, mix(0.3, 0.75, bordo), k);
	p.y += k * 0.012 * bordo * bordo;
	p.xz += verso * 0.35 * (1.0 - r) * step(0.004, p.y);
	// finita, si rovescia sul pollice: cupoletta con la schiena rugosa
	float cupola = smoothstep(0.85, 1.0, k);
	float colmo = max(0.0, 1.0 - r * r);
	p.y += cupola * 0.018 * colmo;
	p.y += cupola * 0.0016 * sin(p.x * 900.0 + s) * sin(p.z * 1100.0 - s) * step(0.004, p.y);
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
	float centro = smoothstep(0.022, 0.006, length(posto.xz)) * incavo;
	float ruga = smoothstep(0.85, 1.0, incavo) * hash(floor(posto.xz * 420.0 + seme));
	float grana = hash(floor(posto.xz * 900.0 + seme));
	// dentro resta ruvida (il pollice la tira), fuori liscia
	ALBEDO = pow(vec3(0.90, 0.83, 0.63), vec3(2.2)) * (1.0 + (grana - 0.5) * (0.12 + centro * 0.5)) * (1.0 - centro * 0.12) * (1.0 - ruga * 0.14);
	ROUGHNESS = 0.78;
	SPECULAR = 0.2;
}
