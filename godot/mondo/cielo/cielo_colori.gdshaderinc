// Il colore del cielo senza astri né nuvole, uguale per il cielo e per il mare (riflesso e foschia all'orizzonte).
uniform vec3 zenit : source_color;
uniform vec3 orizzonte : source_color;
uniform vec3 orizzonte_sole : source_color;
uniform vec3 antisole : source_color;
uniform vec3 sole_colore : source_color;
uniform vec3 sole_dir = vec3(0.0, 1.0, 0.0);
uniform float sole_vis = 1.0;
uniform float velatura = 0.0;

vec3 colore_cielo(vec3 d) {
	float h = clamp(d.y, 0.0, 1.0);
	// verso il sole (in pianta) l'orizzonte si scalda, dalla parte opposta resta la cintura rosa-viola
	vec2 p = normalize(d.xz + vec2(1e-5));
	float verso = dot(p, normalize(sole_dir.xz + vec2(1e-5)));
	float caldo = pow(max(verso * 0.5 + 0.5, 0.0), 3.0);
	float fredda = smoothstep(0.1, -1.0, verso);
	vec3 base = mix(orizzonte, antisole, fredda);
	base = mix(base, orizzonte_sole, caldo);
	// salendo, il colore dell'orizzonte lascia il posto allo zenit: in fretta all'inizio, poi piano
	float k = 1.0 - pow(1.0 - h, 2.6 + 1.5 * caldo);
	vec3 c = mix(base, zenit, k);
	// foschia chiara appena sopra l'orizzonte
	c = mix(c, base * 1.06, exp(-h * 22.0) * 0.6);
	// alone del sole (Mie): largo e morbido
	float s = max(dot(d, sole_dir), 0.0);
	c += sole_colore * (pow(s, 90.0) * 0.35 + pow(s, 9.0) * 0.16) * sole_vis * (1.0 - velatura);
	return c;
}
