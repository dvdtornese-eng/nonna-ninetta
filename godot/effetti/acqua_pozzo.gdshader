shader_type spatial;
// L'acqua del pozzo in un disegno solo: la chiazza bagnata a terra, i cerchi sulla conca e il nastro del getto
// (in quest'ordine nella maglia, così il getto sta sopra i cerchi). UV2.x dice il pezzo: 0 nastro, 1 cerchi, 2 chiazza.
// Il nastro è una curva becco → guida → arrivo, sempre di faccia a chi guarda: la maglia è ferma, la muovono i parametri.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, world_vertex_coords, fog_disabled, shadows_disabled;

global uniform float tempo_mondo;

uniform vec3 becco;
uniform vec3 guida;
uniform vec3 arrivo;
uniform vec4 conca;    // centro del pelo dell'acqua, raggio
uniform vec4 chiazza;  // centro a terra, raggio
uniform vec2 impatto;  // dove cade il getto, in raggi della conca
uniform float forza;   // quanto versa, 0…1
uniform float cerchi;
uniform float bagnato; // 1 appena bagnato, 0 asciutto
uniform vec3 luce = vec3(1.0);
uniform int onde = 3;
uniform bool fine = true; // due grane di strisce (qualità piena)

varying flat float pezzo;
varying vec2 q;

void vertex() {
	pezzo = UV2.x;
	if (pezzo < 0.5) {
		float u = VERTEX.y;
		float w = 1.0 - u;
		float lato = VERTEX.x;
		vec3 p = w * w * becco + 2.0 * w * u * guida + u * u * arrivo;
		vec3 t = 2.0 * w * (guida - becco) + 2.0 * u * (arrivo - guida);
		vec3 s = cross(t, CAMERA_POSITION_WORLD - p);
		float larga = (0.027 - 0.010 * u) * (0.35 + 0.65 * forza) * step(0.02, forza);
		VERTEX = p + s / max(length(s), 0.00001) * lato * larga;
		q = vec2(lato * 0.5 + 0.5, u);
	} else {
		vec4 d = pezzo < 1.5 ? conca : chiazza;
		q = VERTEX.xz;
		VERTEX = d.xyz + vec3(VERTEX.x, 0.0, VERTEX.z) * d.w;
	}
}

float caso(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1137));
	p += dot(p, p.yx + 19.19);
	return fract((p.x + p.y) * p.x);
}

float grana(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(caso(i), caso(i + vec2(1.0, 0.0)), f.x), mix(caso(i + vec2(0.0, 1.0)), caso(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec3 colore;
	float a;
	float t = mod(tempo_mondo, 64.0);
	if (pezzo < 0.5) {
		// strisce che scorrono giù; in cima esce pieno, in fondo si sfilaccia; il bordo è morbido
		float x = abs(q.x * 2.0 - 1.0);
		float s = grana(vec2(q.x * 5.0, q.y * 9.0 - t * 7.0));
		if (fine) {
			s = s * 0.6 + grana(vec2(q.x * 11.0, q.y * 23.0 - t * 13.0)) * 0.4;
		}
		float anima = 1.0 - smoothstep(0.0, 0.5, x);
		a = (1.0 - smoothstep(0.45, 1.0, x)) * (0.5 + 0.42 * s + 0.2 * anima) * min(1.0, forza * 1.4) * (1.0 - 0.3 * smoothstep(0.65, 1.0, q.y));
		colore = mix(vec3(0.42, 0.57, 0.66), vec3(0.94, 0.98, 1.0), clamp(s * 0.8 + anima * 0.3, 0.0, 1.0)) * luce;
	} else {
		float r = length(q);
		if (r > 1.0) {
			discard;
		}
		if (pezzo < 1.5) {
			// onde che partono da dove cade il getto e si allargano fino al bordo della conca
			float d = length(q - impatto);
			float o = 0.0;
			for (int k = 0; k < onde; k++) {
				float f = fract(t * 0.9 + float(k) / float(onde));
				o += (1.0 - f) * (1.0 - smoothstep(0.0, 0.09, abs(d - f * 1.3)));
			}
			a = min(o * 0.7, 0.75) * cerchi * (1.0 - smoothstep(0.85, 1.0, r));
			colore = vec3(0.92, 0.96, 1.0) * luce;
		} else {
			// il bordo frastagliato si ritira verso il centro mentre asciuga
			float b = grana(q * 3.5 + 7.0) * 0.55 + grana(q * 9.0) * 0.45;
			float lim = (0.6 + 0.4 * bagnato) * (0.72 + 0.28 * b);
			a = 0.5 * (1.0 - smoothstep(lim - 0.14, lim, r)) * smoothstep(0.0, 0.5, bagnato);
			colore = vec3(0.16, 0.12, 0.09) * luce;
		}
	}
	if (a < 0.004) {
		discard;
	}
	ALBEDO = colore;
	ALPHA = a;
}
