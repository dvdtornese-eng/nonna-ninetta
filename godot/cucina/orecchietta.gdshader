// Un pezzetto di pasta che diventa orecchietta: il centro si assottiglia, il bordo si alza e si arriccia.
shader_type spatial;
render_mode cull_disabled;

uniform float incavo = 0.0;
uniform vec2 verso = vec2(0.0);
uniform float seme = 0.0;

varying vec3 posto;

vec3 forma(vec3 p) {
	float r = length(p.xz) / 0.031;
	float a = atan(p.z, p.x);
	// all'inizio un cuscinetto tondo
	p.y *= 1.0 - 0.45 * r * r * r * (1.0 - incavo);
	float bordo = smoothstep(0.45, 1.0, r);
	p.xz *= 1.0 + incavo * 0.16 + sin(a * 3.0 + seme) * 0.05;
	p.y *= mix(1.0, mix(0.3, 0.75, bordo), incavo);
	p.y += incavo * 0.012 * bordo * bordo;
	p.xz += verso * 0.35 * (1.0 - r) * step(0.004, p.y);
	return p;
}

void vertex() {
	vec3 p = forma(VERTEX);
	vec3 n = NORMAL;
	vec3 t = normalize(cross(n, abs(n.x) > 0.9 ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0)));
	vec3 b = cross(n, t);
	vec3 nn = normalize(cross(forma(VERTEX + t * 0.002) - p, forma(VERTEX + b * 0.002) - p));
	NORMAL = dot(nn, n) < 0.0 ? -nn : nn;
	VERTEX = p;
	posto = p;
}

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void fragment() {
	float centro = smoothstep(0.022, 0.006, length(posto.xz)) * incavo;
	float grana = hash(floor(posto.xz * 900.0 + seme));
	// dentro resta ruvida (il pollice la tira), fuori liscia
	ALBEDO = pow(vec3(0.93, 0.80, 0.52), vec3(2.2)) * (1.0 + (grana - 0.5) * (0.12 + centro * 0.5)) * (1.0 - centro * 0.12);
	ROUGHNESS = 0.78;
	SPECULAR = 0.2;
}
