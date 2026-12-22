shader_type spatial;
render_mode unshaded;
// Una finestra accesa vista da fuori: la lampada in basso, le tende ai lati, un tremolio appena percettibile.
// INSTANCE_CUSTOM: x = quanto è accesa (0 = spenta), y = un numero suo per non essere tutte uguali.

uniform float lampade = 0.0;
varying vec2 v_dati;

void vertex() {
	v_dati = INSTANCE_CUSTOM.xy;
}

void fragment() {
	float acceso = lampade * v_dati.x;
	float lume = 1.0 - smoothstep(0.0, 0.85, length((UV - vec2(0.3 + 0.4 * v_dati.y, 0.72)) * vec2(1.3, 1.0)));
	float pieghe = 0.75 + 0.25 * sin(UV.x * 55.0 + v_dati.y * 20.0);
	float tenda = smoothstep(0.26, 0.2, min(UV.x, 1.0 - UV.x) + 0.05 * sin(UV.y * 3.0 + v_dati.y * 6.0));
	vec3 caldo = mix(vec3(0.75, 0.3, 0.07), vec3(1.5, 0.92, 0.45), lume);
	caldo = mix(caldo, caldo * vec3(0.72, 0.5, 0.4) * pieghe, tenda);
	caldo *= 0.93 + 0.07 * sin(TIME * 2.3 + v_dati.y * 40.0) * sin(TIME * 5.1 + v_dati.y * 9.0);
	ALBEDO = mix(vec3(0.02, 0.028, 0.032), caldo, acceso);
}
