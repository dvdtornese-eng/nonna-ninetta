shader_type spatial;
// L'acqua in fondo al pozzo e nella pila: scura, lucida, con un leggero tremolio.
#include "res://materiali/comune-terra/terra_comune.gdshaderinc"

varying vec3 v_mondo;

void vertex() {
	v_mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = v_mondo.xz / 1.3;
	float a = texture(rumore, p + vec2(TIME * 0.018, 0.0)).g;
	float b = texture(rumore, p * 1.7 - vec2(0.0, TIME * 0.022)).g;
	vec3 nw = normalize(vec3((a - 0.5) * 0.18, 1.0, (b - 0.5) * 0.18));
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
	ALBEDO = vec3(0.012, 0.035, 0.032);
	ROUGHNESS = 0.05;
	SPECULAR = 0.6;
}
