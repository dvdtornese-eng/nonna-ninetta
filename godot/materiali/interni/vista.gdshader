// Che cosa si vede da porta e finestre: un cortile finto con profondità (terra, muretto, ulivi, cielo)
// calcolato dal raggio dell'occhio, così spostandosi si ha la parallasse vera. Nessuna tessitura.
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;

global uniform float ora_giorno;
global uniform float ora_crepuscolo;
global uniform float ora_notte;
global uniform float tempo_mondo;

uniform vec3 sole_dir = vec3(0.3, 0.8, 0.5);
uniform float coperto = 0.0;      // 0 sereno, 1 pioggia
uniform float quota_terra = -200.0;
uniform float piove = 0.0;

varying vec3 mondo;
void vertex() { mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

float h(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float n2(vec2 p) {
	vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { return n2(p) * 0.55 + n2(p * 2.3) * 0.3 + n2(p * 5.1) * 0.15; }

vec3 cielo(vec3 d) {
	float alt = clamp(d.y, 0.0, 1.0);
	vec3 zen = mix(vec3(0.045, 0.085, 0.2), vec3(0.16, 0.42, 0.82), ora_giorno);
	vec3 orz = mix(vec3(0.13, 0.2, 0.36), vec3(0.66, 0.78, 0.9), ora_giorno);
	orz = mix(orz, vec3(1.0, 0.46, 0.2), ora_crepuscolo * 0.85);
	zen = mix(zen, vec3(0.25, 0.22, 0.45), ora_crepuscolo * 0.5);
	vec3 c = mix(orz, zen, pow(alt, 0.55));
	// nuvole
	vec2 uv = d.xz / (d.y + 0.18) * 1.6 + vec2(tempo_mondo * 0.006, 0.0);
	float nu = smoothstep(mix(0.58, 0.25, coperto), 0.85, fbm(uv));
	vec3 nc = mix(vec3(0.14, 0.17, 0.27), vec3(0.95, 0.95, 0.96), ora_giorno);
	nc = mix(nc, vec3(1.0, 0.6, 0.42), ora_crepuscolo * 0.7);
	nc *= 1.0 - coperto * 0.35;
	c = mix(c, nc, nu * (0.6 + 0.35 * coperto) * smoothstep(0.0, 0.18, d.y));
	c = mix(c, vec3(0.45, 0.48, 0.52) * (0.15 + 0.85 * ora_giorno), coperto * 0.55);
	// sole e stelle
	float s = max(dot(d, normalize(sole_dir)), 0.0);
	c += (vec3(1.0, 0.85, 0.55) * (pow(s, 900.0) * 2.0 + pow(s, 12.0) * 0.18)) * max(ora_giorno, ora_crepuscolo) * (1.0 - coperto);
	vec2 sp = vec2(atan(d.x, d.z), d.y) * 55.0;
	sp.y += h(vec2(floor(sp.x), 5.0));   // colonne sfalsate: niente griglia
	vec2 cella = floor(sp);
	float punto = smoothstep(0.16, 0.02, length(fract(sp) - 0.15 - 0.7 * vec2(h(cella + 3.0), h(cella + 11.0))));
	c += vec3(0.9, 0.95, 1.1) * step(0.92, h(cella)) * punto * ora_notte * (1.0 - nu) * (1.0 - coperto) * (0.5 + h(cella + 1.0));
	return c;
}

void fragment() {
	vec3 cam = INV_VIEW_MATRIX[3].xyz;
	if (cam.z > mondo.z - 0.3) discard;   // camera fuori dal muro sud: il finto cortile non deve coprire la stanza
	vec3 d = normalize(mondo - cam);
	// il cortile si vede da dietro il pannello
	// di notte la luna: tutto azzurro, ma si distingue
	vec3 luce = mix(vec3(0.14, 0.22, 0.42), vec3(1.0, 0.93, 0.8), ora_giorno);
	luce = mix(luce, vec3(1.0, 0.55, 0.3) * 0.8, ora_crepuscolo * 0.7);
	luce *= 1.0 - coperto * 0.3;
	vec3 c = cielo(normalize(vec3(d.x, abs(d.y) * 1.0 + 0.001, max(d.z, 0.05))));
	float dz = max(d.z, 0.02);
	float zm = mondo.z + 7.0;   // muretto a secco
	float tm = (zm - mondo.z) / dz;
	vec3 pm = mondo + d * tm;
	// ulivi oltre il muretto: ognuno col suo tronco storto e la chioma d'argento
	float zo = mondo.z + 14.0;
	float to = (zo - mondo.z) / dz;
	vec3 po = mondo + d * to;
	float yo = po.y - quota_terra;
	float passo = 6.2;
	float cella = floor(po.x / passo);
	float xc = (cella + 0.3 + 0.4 * h(vec2(cella, 7.0))) * passo;
	float dx = po.x - xc;
	float foglie = fbm(po.xy * vec2(2.2, 2.6) + cella);
	float chioma = smoothstep(1.05, 0.85, length(vec2(dx / 2.3, (yo - 2.6) / 1.15)) + (fbm(po.xy * 1.3) - 0.5) * 0.9 + step(0.62, foglie) * 0.18);
	float storto = sin(yo * 3.1 + cella) * 0.12;
	float tronco = step(abs(dx + storto), 0.24 - yo * 0.06 + 0.1 * n2(po.xy * 4.0)) * step(yo, 2.3) * step(0.0, yo);
	vec3 ulivo = mix(vec3(0.07, 0.11, 0.06), vec3(0.4, 0.46, 0.33), smoothstep(0.3, 0.75, foglie)) * luce;
	c = mix(c, vec3(0.14, 0.11, 0.08) * luce, tronco);
	c = mix(c, ulivo, chioma);
	// muretto a secco: pietre irregolari (celle di Voronoi schiacciate)
	float ym = pm.y - quota_terra;
	float cresta = 1.0 + 0.22 * n2(vec2(pm.x * 2.4, 0.0));
	if (ym < cresta) {
		vec2 uv = vec2(pm.x * 4.2, ym * 6.5);
		vec2 cl = floor(uv), fr = fract(uv);
		float d1 = 8.0, d2 = 8.0, id = 0.0;
		for (int j = -1; j <= 1; j++) {
			for (int i = -1; i <= 1; i++) {
				vec2 o = vec2(float(i), float(j));
				vec2 q = o + vec2(h(cl + o), h(cl + o + 17.0)) * 0.85 - fr;
				float dd = dot(q, q);
				if (dd < d1) { d2 = d1; d1 = dd; id = h(cl + o + 5.0); } else if (dd < d2) { d2 = dd; }
			}
		}
		float fuga = smoothstep(0.0, 0.12, d2 - d1);
		vec3 sasso = mix(vec3(0.46, 0.4, 0.3), vec3(0.72, 0.65, 0.52), id) * (0.8 + 0.35 * fbm(uv * 4.0));
		c = mix(sasso * 0.6, sasso * (1.0 - d1 * 0.28), fuga) * luce * (0.6 + 0.4 * smoothstep(0.0, 0.5, ym));
	}
	// terra del cortile
	if (d.y < -0.001) {
		float tg = (quota_terra - mondo.y) / d.y;
		if (tg > 0.0 && tg < tm) {
			vec3 p = mondo + d * tg;
			vec3 terra = mix(vec3(0.55, 0.32, 0.17), vec3(0.7, 0.55, 0.36), fbm(p.xz * 0.7));
			terra *= 0.8 + 0.4 * fbm(p.xz * 6.0);
			// chianche davanti alla soglia
			vec2 q = p.xz * 1.7; q.x += h(vec2(floor(q.y), 1.0));
			float ch = smoothstep(0.02, 0.07, min(min(fract(q.x), 1.0 - fract(q.x)), min(fract(q.y), 1.0 - fract(q.y))));
			float davanti = 1.0 - smoothstep(1.5, 2.6, p.z - mondo.z + abs(p.x) * 0.2);
			terra = mix(terra, mix(vec3(0.35, 0.3, 0.22), vec3(0.78, 0.71, 0.58) * (0.85 + 0.3 * h(floor(q))), ch), davanti);
			c = terra * luce;
			c = mix(c, c * 0.55, piove);
			c = mix(c, cielo(vec3(d.x, 0.02, dz)), smoothstep(6.0, 40.0, tg));
		}
	}
	// pioggia che riga
	if (piove > 0.0) {
		vec2 q = vec2((mondo.x + d.x * 2.0) * 22.0, (mondo.y + d.y * 2.0) * 2.5 + tempo_mondo * 9.0);
		float riga = step(0.94, h(vec2(floor(q.x), floor(q.y + h(vec2(floor(q.x), 0.0)) * 7.0)))) * smoothstep(0.3, 0.0, abs(fract(q.x) - 0.5) - 0.05);
		c += vec3(0.3, 0.35, 0.4) * riga * luce;
	}
	ALBEDO = c;
}
