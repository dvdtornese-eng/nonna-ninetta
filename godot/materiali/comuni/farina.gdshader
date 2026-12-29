shader_type spatial;
// Il mucchio di farina (materiale `farina` del modello della nonna): liscio e bianco pareva un cono di carta. Ora è
// farina vera: la superficie franata a piccole gobbe, grana fitta, grumi più chiari e nessun lucido.
render_mode cull_back, specular_disabled;

varying vec3 v_qui;

float caso(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.1, 0.2, 0.3));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float rumore(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(caso(i), caso(i + vec3(1, 0, 0)), f.x), mix(caso(i + vec3(0, 1, 0)), caso(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(caso(i + vec3(0, 0, 1)), caso(i + vec3(1, 0, 1)), f.x), mix(caso(i + vec3(0, 1, 1)), caso(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	v_qui = VERTEX;
	// le gobbe: solo sopra il piede, che resta posato sul tavolo
	VERTEX += NORMAL * (rumore(VERTEX * 75.0) - 0.5) * 0.008 * smoothstep(0.002, 0.012, VERTEX.y);
}

void fragment() {
	float largo = rumore(v_qui * 70.0);
	float fino = rumore(v_qui * 380.0);
	float grumi = smoothstep(0.68, 0.85, rumore(v_qui * 160.0 + 4.0));
	ALBEDO = vec3(0.86, 0.8, 0.66) * (0.82 + 0.22 * largo + 0.16 * (fino - 0.5)) + vec3(0.07) * grumi;
	ROUGHNESS = 1.0;
	vec3 storta = vec3(rumore(v_qui * 130.0 + 3.1), rumore(v_qui * 130.0 + 7.7), rumore(v_qui * 130.0 + 1.3)) - 0.5;
	NORMAL = normalize(NORMAL + storta * 0.9);
}
