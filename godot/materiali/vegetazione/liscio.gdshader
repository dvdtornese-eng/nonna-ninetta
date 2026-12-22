shader_type spatial;
// Piante grasse, frutti e vasi a tinta unita: fermi (le agavi quasi), bagnati con la pioggia.
render_mode cull_disabled;
#include "comune.gdshaderinc"

uniform vec3 tinta : source_color = vec3(0.5);
uniform float ruvido = 0.6;
uniform float punte = 0.0; // schiarisce verso l'alto (agave)
uniform vec2 lod_entra = vec2(-2.0, -1.0);
uniform vec2 lod_esce = vec2(100000.0, 100001.0);
uniform vec3 occhio = vec3(0.0);

varying float v_in;
varying float v_out;
varying float v_h;

void vertex() {
	float d = distance(occhio, MODEL_MATRIX[3].xyz + vec3(0.0, 1.5, 0.0));
	v_in = lod_entra.y > lod_entra.x && lod_entra.x >= 0.0 ? smoothstep(lod_entra.x, lod_entra.y, d) : 1.01;
	v_out = smoothstep(lod_esce.x, lod_esce.y, d);
	v_h = VERTEX.y;
}

void fragment() {
	float r = ign(FRAGCOORD.xy);
	if (r >= v_in || r < v_out) {
		discard;
	}
	ALBEDO = bagna_colore(mix(tinta, tinta * 1.5 + 0.03, punte * smoothstep(0.1, 0.65, v_h)));
	ROUGHNESS = mix(ruvido, 0.25, bagnato);
	SPECULAR = 0.35;
	EMISSION = ALBEDO * 0.08 * ora_giorno;
}
