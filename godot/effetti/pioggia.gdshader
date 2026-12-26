shader_type spatial;
// La pioggia in un disegno solo. Che cosa è ogni istanza lo dice il rosso del suo colore:
//   0    a terra: anelli che si allargano, ogni volta in un posto nuovo vicino a chi guarda, e qualche spruzzo
//   0,5  dai cornicioni: la goccia si gonfia sul bordo, cade e fa un piccolo schizzo. L'istanza sta sul bordo
//   1    in aria: strisce in un cubo che segue la camera ma resta ferma nel mondo; il vento le inclina
// INSTANCE_CUSTOM: a terra (fase, ritmo); dai cornicioni (fase, ritmo, quota del suolo); in aria (x, y, z 0…1, velocità)
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

global uniform float tempo_mondo;
global uniform vec3 vento;

uniform sampler2D atlante : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D quote : filter_linear, repeat_disable;  // altezze del terreno (m) sul plastico
uniform vec4 plastico;  // x, z, larghezza, lunghezza
uniform vec3 colore : source_color = vec3(0.82, 0.87, 0.95);

const float LATO_ARIA = 17.0;   // m: arriva oltre il pozzo, così ci sono gocce vicine e lontane
const float ALTO_ARIA = 10.0;   // m
const float LATO_TERRA = 12.0;  // m
const vec3 CONTRO_CIELO = vec3(0.86, 0.88, 0.94);  // in aria un filo più scura: sul cielo coperto si stacca
const float ALFA_ARIA = 0.55;    // tenue: la pioggia la fa il numero, non la singola goccia
const float ALFA_TERRA = 0.65;

varying flat float che;
varying vec2 cella;
varying float a_;

float h(float n) {
	return fract(sin(n) * 43758.5453);
}

void vertex() {
	vec4 d = INSTANCE_CUSTOM;
	che = COLOR.r;
	vec3 p = MODEL_MATRIX[3].xyz;
	vec3 cam = CAMERA_POSITION_WORLD;
	float n = 0.0;  // cella dell'atlante
	if (che > 0.75) {
		float v = 8.0 + d.w * 3.0;
		vec3 vel = vec3(vento.x * 3.2, -v, vento.z * 3.2);
		vec3 cubo = vec3(LATO_ARIA, ALTO_ARIA, LATO_ARIA);
		vec3 base = d.xyz * cubo + vel * mod(tempo_mondo, 300.0);
		p = cam + mod(base - cam, cubo) - cubo * 0.5;
		vec3 asse = normalize(vel);
		vec3 verso = p - cam;
		float dist = length(verso);
		vec3 fianco = normalize(cross(asse, verso));
		// mai più sottile di circa un punto dello schermo
		float largo = max(0.014, dist * 0.0031);
		// corte: lunghe e nette parevano graffi. Le veloci, più lunghe e chiare, paiono vicine; le lente, lontane
		p += asse * VERTEX.y * mix(0.14, 0.4, d.w) + fianco * VERTEX.x * largo;
		// a un passo dall'occhio si spengono: lì anche una goccia corta attraversa mezzo schermo
		a_ = smoothstep(1.4, 4.0, dist) * (1.0 - smoothstep(LATO_ARIA * 0.38, LATO_ARIA * 0.5, length(verso.xz))) * mix(0.45, 1.0, d.w);
		POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
	} else if (che > 0.25) {
		float alto = p.y - d.z;
		float cade = sqrt(2.0 * alto / 9.8);
		float giro = cade + 0.18 + 0.4 + d.y * 1.6;  // cade, schizzo, attesa sul bordo
		float t = fract(tempo_mondo / giro + d.x) * giro;
		if (t < cade) {
			p.y -= 4.9 * t * t;
			vec2 q = VERTEX.xy * vec2(0.032, 0.05 + 9.8 * t * 0.028);
			n = 8.0;
			a_ = 1.0;
			vec4 vista = VIEW_MATRIX * vec4(p, 1.0);
			POSITION = PROJECTION_MATRIX * vec4(vista.xyz + vec3(q, 0.0), 1.0);
		} else if (t < cade + 0.18) {
			float s = (t - cade) / 0.18;
			float m = 0.08 + s * 0.28;
			POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p.x + VERTEX.x * m, d.z + 0.012, p.z - VERTEX.y * m, 1.0);
			n = 14.0;
			a_ = (1.0 - s) * 0.85;
		} else {
			float s = smoothstep(giro - 0.6, giro, t);
			vec4 vista = VIEW_MATRIX * vec4(p, 1.0);
			POSITION = PROJECTION_MATRIX * vec4(vista.xyz + vec3(VERTEX.xy * 0.045 * s, 0.0), 1.0);
			n = 8.0;
			a_ = s * 0.8;
		}
	} else {
		float c = tempo_mondo * (1.8 + d.y) + d.x * 20.0;
		float t = fract(c);
		float giro = floor(c) * 13.37 + float(INSTANCE_ID) * 7.13;
		vec3 avanti = -INV_VIEW_MATRIX[2].xyz;
		vec2 centro = cam.xz + normalize(avanti.xz + vec2(0.0001)) * LATO_TERRA * 0.35;
		vec2 xz = centro + (vec2(h(giro), h(giro + 1.7)) - 0.5) * LATO_TERRA;
		float y = texture(quote, (xz - plastico.xy) / plastico.zw).r + 0.012;
		if (INSTANCE_ID % 3 == 0) {
			// la corona: una goccia che rimbalza subito dopo il colpo, rivolta a chi guarda
			float s = min(t / 0.35, 1.0);
			vec4 vista = VIEW_MATRIX * vec4(xz.x, y + 0.09 * sin(s * 3.14159), xz.y, 1.0);
			POSITION = PROJECTION_MATRIX * vec4(vista.xyz + vec3(VERTEX.xy * vec2(0.055, 0.085), 0.0), 1.0);
			n = 8.0;
			a_ = t < 0.35 ? ALFA_TERRA : 0.0;
		} else {
			float m = mix(0.06, 0.27, t);
			vec3 q = vec3(xz.x + VERTEX.x * m, y, xz.y - VERTEX.y * m);
			POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(q, 1.0);
			n = 14.0;
			a_ = (1.0 - t * t) * ALFA_TERRA;
		}
	}
	cella = (vec2(mod(n, 4.0), floor(n / 4.0)) + UV) / 4.0;
}

void fragment() {
	if (che > 0.75) {
		ALBEDO = colore * CONTRO_CIELO;
		ALPHA = ALFA_ARIA * a_ * sin(UV.y * 3.14159) * min(1.0, (1.0 - abs(UV.x - 0.5) * 2.0) * 1.8);
	} else {
		ALBEDO = colore;
		ALPHA = texture(atlante, cella).a * a_;
	}
}
