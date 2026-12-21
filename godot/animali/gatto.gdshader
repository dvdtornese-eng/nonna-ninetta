shader_type spatial;
// Il gatto tigrato: nei vertici il rosso dice «riga», il verde «chiaro», il blu «rosa»; i colori veri sono qui,
// così gatto nero e gatto rosso usano la stessa maglia.
render_mode cull_back, diffuse_lambert_wrap;

uniform vec3 fondo : source_color = vec3(0.86, 0.55, 0.24);
uniform vec3 riga : source_color = vec3(0.55, 0.27, 0.08);
uniform vec3 chiaro : source_color = vec3(0.93, 0.85, 0.72);
uniform vec3 rosa : source_color = vec3(0.78, 0.45, 0.45);
uniform float bordo = 0.3;

varying vec3 pos_modello;

void vertex() {
	pos_modello = VERTEX;
}

void fragment() {
	vec3 q = floor(pos_modello * vec3(420.0, 420.0, 200.0));
	float n = fract(sin(dot(q, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
	vec3 c = mix(fondo, riga, clamp(COLOR.r + (n - 0.5) * 0.3 * COLOR.r, 0.0, 1.0));
	c = mix(c, chiaro, COLOR.g);
	c = mix(c, rosa, COLOR.b);
	c *= 0.9 + n * 0.2;
	float radente = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = c * (1.0 + radente * bordo * 2.0) + vec3(radente * 0.015);
	ROUGHNESS = 0.85;
	SPECULAR = 0.2;
}
