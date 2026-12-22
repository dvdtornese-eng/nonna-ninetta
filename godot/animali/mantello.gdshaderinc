// Ciò che hanno in comune i mantelli delle bestie. L'alfa del colore dei vertici dice che cosa è il punto (vedi
// strumenti/forme.py): 1 pelo, 0,67 piume, 0,33 pelle nuda (tartufo, becco, cresta, zampe), 0 occhio.

global uniform float ora_notte;

float caso(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.1, 0.2, 0.3));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

// rumore morbido: niente quadretti, neanche a un palmo
float liscio(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(caso(i), caso(i + vec3(1, 0, 0)), f.x), mix(caso(i + vec3(0, 1, 0)), caso(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(caso(i + vec3(0, 0, 1)), caso(i + vec3(1, 0, 1)), f.x), mix(caso(i + vec3(0, 1, 1)), caso(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

// i peli: macchie allungate nel verso del pelo (flusso 0 lungo il corpo, 1 lungo le gambe), che svaniscono da
// lontano invece di sfarfallare. Torna un fattore attorno a 1.
float peli(vec3 p, float flusso, float grana) {
	vec3 q = p * mix(vec3(330.0, 330.0, 75.0), vec3(330.0, 75.0, 330.0), step(0.5, flusso));
	float passo = max(max(fwidth(q.x), fwidth(q.y)), fwidth(q.z));
	float visibile = clamp(1.6 - passo, 0.0, 1.0);
	float fini = (liscio(q) - 0.5) * 2.0 * visibile;
	float ciocche = (liscio(p * vec3(38.0, 38.0, 22.0)) - 0.5) * 1.1;
	return 1.0 + (fini + ciocche) * grana;
}

// l'occhio: iride con la pupilla (0 tonda, 1 fessura del gatto, 2 orizzontale dell'asino), bordo scuro e un punto di
// luce fermo in alto, che è ciò che fa sembrare vivo lo sguardo
vec3 occhio(vec2 uv, float pupilla, vec3 iride, vec3 normale, out float luce) {
	float r = length(uv);
	vec2 forma = pupilla < 0.5 ? vec2(2.1, 2.1) : (pupilla < 1.5 ? vec2(5.5, 1.3) : vec2(1.35, 3.6));
	float dentro = smoothstep(0.88, 1.06, length(uv * forma));
	vec3 c = iride * (1.25 - 0.55 * r) * (0.88 + 0.24 * caso(floor(vec3(atan(uv.y, uv.x) * 14.0, 0.0, 0.0))));
	c = mix(vec3(0.006), c, dentro);
	c = mix(c, iride * 0.14, smoothstep(0.82, 0.98, r));
	float grande = smoothstep(0.962, 0.978, dot(normale, normalize(vec3(-0.3, 0.42, 0.85))));
	float piccola = smoothstep(0.986, 0.994, dot(normale, normalize(vec3(0.28, -0.2, 0.94)))) * 0.35;
	// di notte il riflesso si spegne quasi: due puntini accesi al buio farebbero paura
	luce = (grande + piccola) * (1.0 - 0.8 * ora_notte);
	return c;
}
