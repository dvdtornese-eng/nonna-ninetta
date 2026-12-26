shader_type spatial;
// L'acqua in fondo al pozzo e nella pila: scura, lucida, con un leggero tremolio.
// Con `catino` (la bacinella accanto al pozzo, materiali/comuni/acqua_secchio.tres) si vede da vicino: riflette il cielo
// a chiazze, la parete di fondo si specchia scura e sul giro resta il bordo bagnato. Il disco è un ventaglio di raggio
// qualunque: le misure sono in raggi (0 al centro, 1 al bordo).
#include "res://materiali/comune-terra/terra_comune.gdshaderinc"

uniform float catino = 0.0;

varying vec3 v_mondo;
varying vec2 v_giro;  // dal centro al bordo, in raggi e nel verso del mondo

void vertex() {
	v_mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 d = mat3(MODEL_MATRIX) * vec3(VERTEX.x, 0.0, VERTEX.z);
	v_giro = length(VERTEX.xz) > 0.0001 ? normalize(d.xz) : vec2(0.0);
}

void fragment() {
	vec2 p = v_mondo.xz / 1.3;
	float a = texture(rumore, p + vec2(TIME * 0.018, 0.0)).g;
	float b = texture(rumore, p * 1.7 - vec2(0.0, TIME * 0.022)).g;
	vec3 nw = normalize(vec3((a - 0.5) * 0.18, 1.0, (b - 0.5) * 0.18));
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
	ALBEDO = vec3(0.012, 0.035, 0.032) * (1.0 + catino * 1.6);
	ROUGHNESS = 0.05;
	SPECULAR = 0.6;
	if (catino > 0.5) {
		float r = length(v_giro);
		vec2 lontano = normalize(v_mondo.xz - CAMERA_POSITION_WORLD.xz);
		float fondo = dot(v_giro, lontano);  // 1 sull'orlo di là, -1 su quello di qua
		float cielo = smoothstep(0.42, 0.68, texture(rumore, v_giro * 0.22 + vec2(a, b) * 0.05 + TIME * 0.004).r);
		float parete = smoothstep(0.5, 0.95, fondo) * smoothstep(0.55, 0.85, r);  // l'orlo di là, specchiato
		ALBEDO = mix(ALBEDO, vec3(0.05, 0.022, 0.009), parete);
		SPECULAR = mix(mix(0.24, 0.46, smoothstep(-0.7, 0.6, fondo)), 0.68, cielo) * (1.0 - 0.8 * parete);
		// il bordo: il filo chiaro dove l'acqua sale sulla parete e sopra la terracotta bagnata, lucida e scura
		float filo = smoothstep(0.87, 0.91, r) * (1.0 - smoothstep(0.92, 0.95, r));
		float bagno = smoothstep(0.93, 0.955, r);
		ALBEDO = mix(mix(ALBEDO, vec3(0.16, 0.13, 0.1), filo), vec3(0.19, 0.066, 0.022), bagno);
		ROUGHNESS = mix(0.05, 0.16, bagno);
		SPECULAR = mix(mix(SPECULAR, 0.8, filo), 0.12, bagno);
	}
}
