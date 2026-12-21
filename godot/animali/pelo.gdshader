shader_type spatial;
// Il mantello degli animali: colore nei vertici (lineare), un po' di grana e un bordo di luce radente come sul pelo vero.
render_mode cull_back, diffuse_lambert_wrap, specular_schlick_ggx;

uniform vec3 tinta : source_color = vec3(1.0);
uniform float bordo = 0.25;
uniform float grana = 0.12;
uniform float ruvido = 0.85;

varying vec3 pos_modello;

float h(vec3 p) {
	return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
}

void vertex() {
	pos_modello = VERTEX;
}

void fragment() {
	// ciuffetti allungati lungo il corpo
	vec3 q = floor(pos_modello * vec3(140.0, 140.0, 60.0));
	float g = 1.0 + (h(q) - 0.5) * grana * 2.0;
	vec3 c = COLOR.rgb * tinta * g;
	float radente = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = c * (1.0 + radente * bordo * 2.0) + vec3(radente * bordo * 0.04);
	ROUGHNESS = ruvido;
	SPECULAR = 0.2;
}
