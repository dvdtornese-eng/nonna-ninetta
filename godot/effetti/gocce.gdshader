shader_type spatial;
// Le gocce che cadono dai cornicioni: ognuna si gonfia un attimo sul bordo, cade e fa un piccolo schizzo.
// L'istanza sta sul bordo; INSTANCE_CUSTOM = (fase, ritmo, quota del suolo, -).
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

global uniform float tempo_mondo;

uniform sampler2D atlante : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 colore : source_color = vec3(0.85, 0.9, 0.97);

varying vec2 cella;
varying float a_;

void vertex() {
	vec4 d = INSTANCE_CUSTOM;
	vec3 p = MODEL_MATRIX[3].xyz;
	float alto = p.y - d.z;
	float cade = sqrt(2.0 * alto / 9.8);
	float giro = cade + 0.18 + 0.4 + d.y * 1.6;  // cade, schizzo, attesa sul bordo
	float t = fract(tempo_mondo / giro + d.x) * giro;
	vec4 vista;
	vec2 q;
	float n;
	if (t < cade) {
		p.y -= 4.9 * t * t;
		float v = 9.8 * t;
		q = VERTEX.xy * vec2(0.032, 0.05 + v * 0.028);
		n = 8.0;
		a_ = 1.0;
		vista = VIEW_MATRIX * vec4(p, 1.0);
		POSITION = PROJECTION_MATRIX * vec4(vista.xyz + vec3(q, 0.0), 1.0);
	} else if (t < cade + 0.18) {
		float s = (t - cade) / 0.18;
		float m = 0.08 + s * 0.28;
		POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p.x + VERTEX.x * m, d.z + 0.012, p.z - VERTEX.y * m, 1.0);
		n = 14.0;
		a_ = (1.0 - s) * 0.85;
	} else {
		float s = smoothstep(giro - 0.6, giro, t);
		vista = VIEW_MATRIX * vec4(p, 1.0);
		POSITION = PROJECTION_MATRIX * vec4(vista.xyz + vec3(VERTEX.xy * 0.045 * s, 0.0), 1.0);
		n = 8.0;
		a_ = s * 0.8;
	}
	cella = (vec2(mod(n, 4.0), floor(n / 4.0)) + UV) / 4.0;
}

void fragment() {
	ALBEDO = colore;
	ALPHA = texture(atlante, cella).a * a_;
}
