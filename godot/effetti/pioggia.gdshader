shader_type spatial;
// La pioggia: strisce in un cubo che segue la camera ma resta ferma nel mondo; il vento le inclina.
// INSTANCE_CUSTOM = (x, y, z a caso 0…1, velocità a caso)
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

global uniform float tempo_mondo;
global uniform vec3 vento;

uniform float lato = 18.0;
uniform float alto = 11.0;
uniform vec3 colore : source_color = vec3(0.82, 0.87, 0.95);
const vec3 CONTRO_CIELO = vec3(0.86, 0.88, 0.94);  // un filo più scura della luce: sul cielo coperto si stacca
uniform float alfa = 0.75;

varying float a_lungo;
varying float traverso;
varying float vicino;

void vertex() {
	vec4 d = INSTANCE_CUSTOM;
	vec3 cam = CAMERA_POSITION_WORLD;
	float v = 8.0 + d.w * 3.0;
	vec3 vel = vec3(vento.x * 3.2, -v, vento.z * 3.2);
	vec3 base = vec3(d.x * lato, d.y * alto, d.z * lato) + vel * mod(tempo_mondo, 300.0);
	vec3 p = cam + mod(base - cam, vec3(lato, alto, lato)) - vec3(lato, alto, lato) * 0.5;
	vec3 asse = normalize(vel);
	vec3 verso = p - cam;
	float dist = length(verso);
	vec3 fianco = normalize(cross(asse, verso));
	// mai più sottile di circa un punto dello schermo
	float largo = max(0.015, dist * 0.0033);
	p += asse * VERTEX.y * (0.5 + d.w * 0.3) + fianco * VERTEX.x * largo;
	a_lungo = UV.y;
	traverso = UV.x;
	vicino = smoothstep(0.6, 2.2, dist) * (1.0 - smoothstep(lato * 0.3, lato * 0.5, length(verso.xz)));
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
}

void fragment() {
	ALBEDO = colore * CONTRO_CIELO;
	ALPHA = alfa * vicino * sin(a_lungo * 3.14159) * (1.0 - abs(traverso - 0.5) * 2.0);
}
