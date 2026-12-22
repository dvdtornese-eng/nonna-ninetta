shader_type spatial;
// Uccelli e farfalle: tutto il volo si calcola qui, senza un nodo per bestia. L'istanza sta nel centro del suo
// giro; INSTANCE_CUSTOM = (fase, raggio in m, velocità in m/s, semiasse verticale in m).
render_mode cull_disabled, diffuse_lambert_wrap;

global uniform float tempo_mondo;

uniform float battito = 14.0;    // rad/s delle ali
uniform float ampiezza = 0.9;    // rad
uniform float planata = 0.5;     // quanta parte del tempo plana
uniform float schiaccia = 0.6;   // quanto il giro è un'ellisse
uniform float zigzag = 0.2;      // quanto il percorso è tortuoso
uniform float scala = 1.0;

vec3 giro(float t, vec4 d) {
	float a = t * d.z / max(d.y, 0.1) + d.x * 6.2832;
	vec3 p = vec3(cos(a) * d.y, sin(a * 2.3 + d.x * 11.0) * d.w, sin(a) * d.y * schiaccia);
	p.x += sin(a * 3.7 + d.x * 5.0) * d.y * zigzag;
	p.z += sin(a * 2.9 + d.x * 9.0) * d.y * zigzag;
	p.y += sin(a * 7.0 + d.x * 3.0) * d.w * zigzag;
	return p;
}

void vertex() {
	vec4 d = INSTANCE_CUSTOM;
	vec3 p = giro(tempo_mondo, d);
	vec3 avanti = normalize(giro(tempo_mondo + 0.08, d) - p);
	vec3 lato = normalize(cross(vec3(0.0, 1.0, 0.0), avanti));
	// si inclina nelle curve
	vec3 dopo = normalize(giro(tempo_mondo + 0.4, d) - giro(tempo_mondo + 0.32, d));
	float piega = clamp(dot(dopo - avanti, lato) * 1.6, -0.9, 0.9);
	vec3 su = cross(avanti, lato);
	vec3 l = lato * cos(piega) - su * sin(piega);
	su = su * cos(piega) + lato * sin(piega);
	// le ali: ruotano attorno al corpo, a tratti si plana con le ali appena alzate
	vec3 v = VERTEX * scala;
	float batte = smoothstep(planata - 0.15, planata + 0.15, sin(tempo_mondo * 0.9 + d.x * 40.0) * 0.5 + 0.5);
	float ang = mix(0.14, sin(tempo_mondo * battito + d.x * 17.0) * ampiezza, batte);
	float ala = smoothstep(0.012, 0.02, abs(VERTEX.x));
	float fuori = abs(v.x);
	v = vec3(sign(v.x) * mix(fuori, fuori * cos(ang), ala), v.y + ala * fuori * sin(ang), v.z);
	vec3 n = NORMAL;
	VERTEX = p + l * v.x + su * v.y + avanti * v.z;
	NORMAL = normalize(l * n.x + su * n.y + avanti * n.z);
}

void fragment() {
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.8;
	BACKLIGHT = COLOR.rgb * 0.3;
}
