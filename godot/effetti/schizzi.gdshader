shader_type spatial;
// Dove la pioggia batte: anelli che si allargano a terra, ogni volta in un posto nuovo vicino a chi guarda.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

global uniform float tempo_mondo;

uniform sampler2D atlante : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D quote : filter_linear, repeat_disable;  // altezze del terreno (m) sul plastico
uniform vec4 plastico;  // x, z, larghezza, lunghezza
uniform float lato = 12.0;
uniform vec3 colore : source_color = vec3(0.82, 0.88, 0.95);
uniform float alfa = 0.85;

varying vec2 cella;
varying float a_vita;

float h(float n) {
	return fract(sin(n) * 43758.5453);
}

void vertex() {
	vec4 d = INSTANCE_CUSTOM;
	float c = tempo_mondo * (1.8 + d.y) + d.x * 20.0;
	float t = fract(c);
	float n = floor(c) * 13.37 + float(INSTANCE_ID) * 7.13;
	vec3 cam = CAMERA_POSITION_WORLD;
	vec3 avanti = -INV_VIEW_MATRIX[2].xyz;
	vec2 centro = cam.xz + normalize(avanti.xz + vec2(0.0001)) * lato * 0.35;
	vec2 xz = centro + (vec2(h(n), h(n + 1.7)) - 0.5) * lato;
	float y = texture(quote, (xz - plastico.xy) / plastico.zw).r + 0.012;
	if (INSTANCE_ID % 3 == 0) {
		// la corona: una goccia che rimbalza subito dopo il colpo, rivolta a chi guarda
		float s = min(t / 0.35, 1.0);
		vec4 vista = VIEW_MATRIX * vec4(xz.x, y + 0.09 * sin(s * 3.14159), xz.y, 1.0);
		POSITION = PROJECTION_MATRIX * vec4(vista.xyz + vec3(VERTEX.xy * vec2(0.035, 0.06), 0.0), 1.0);
		cella = (vec2(0.0, 2.0) + UV) / 4.0;
		a_vita = t < 0.35 ? 1.0 : 0.0;
	} else {
		float m = mix(0.06, 0.27, t);
		vec3 p = vec3(xz.x + VERTEX.x * m, y, xz.y - VERTEX.y * m);
		POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
		cella = (vec2(2.0, 3.0) + UV) / 4.0;
		a_vita = 1.0 - t * t;
	}
}

void fragment() {
	ALBEDO = colore;
	ALPHA = texture(atlante, cella).a * a_vita * alfa;
}
