shader_type spatial;
render_mode cull_disabled;
// Il bucato: il vento gonfia il panno (di più in basso), le righe e i quadretti sono disegnati qui.
#include "res://materiali/comune-terra/terra_comune.gdshaderinc"

global uniform vec3 vento;
global uniform float tempo_mondo;

varying vec3 v_mondo;

void vertex() {
	float k = UV.y * UV.y;
	float forza = 0.35 + length(vento);
	float onda = sin(tempo_mondo * 2.3 + VERTEX.x * 1.9 + VERTEX.z * 1.3 + UV2.x * 6.28 + UV.x * 2.2) * 0.62
		+ sin(tempo_mondo * 4.1 + UV.x * 7.0 + UV.y * 3.0 + UV2.x * 3.0) * 0.24;
	float spinta = dot(vento, NORMAL);
	VERTEX += NORMAL * (onda * 0.55 + spinta * 0.9) * forza * k * 0.2;
	VERTEX.y += abs(onda + spinta) * k * 0.055 * forza;
	v_mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	int disegno = int(UV2.y + 0.5);
	if (disegno == 1 || disegno == 3) {
		float r = step(0.72, fract(UV.x * 4.0 + 0.14)) * step(0.02, UV.y);
		float bordo = step(0.82, UV.y) * step(UV.y, 0.9);
		c = mix(c, disegno == 1 ? vec3(0.38, 0.022, 0.01) : vec3(0.025, 0.07, 0.18), max(r * 0.85, bordo));
	} else if (disegno == 2) {
		float qx = step(0.5, fract(UV.x * 4.5));
		float qy = step(0.5, fract(UV.y * 5.5));
		c = mix(c, vec3(0.7, 0.68, 0.62), (qx + qy) * 0.42);
	}
	// la trama e le grinze
	c *= 0.9 + 0.2 * texture(rumore, UV * vec2(1.7, 2.3) + UV2.x).g;
	c *= 1.0 - 0.12 * step(UV.y, 0.035);  // l'orlo piegato sulla corda
	vec3 n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	if (dot(n, VIEW) < 0.0) {
		n = -n;
	}
	NORMAL = normalize(mix(NORMAL * (FRONT_FACING ? 1.0 : -1.0), n, 0.7));
	ALBEDO = notturno(c);
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
	BACKLIGHT = c * 0.3;
	EMISSION = c * (vec3(0.07, 0.055, 0.04) * ora_giorno + vec3(0.004, 0.008, 0.018) * ora_notte);
}
