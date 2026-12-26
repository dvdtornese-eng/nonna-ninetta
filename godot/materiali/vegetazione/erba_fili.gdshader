shader_type spatial;
// I fili d'erba veri, vicino alla camera (entro `raggio`): lame di 3 triangoli, punta a sé, piede del colore del suolo,
// il sole li attraversa. Verso il bordo si accorciano mentre i cartelli (erba.gdshader) prendono il loro posto.
render_mode cull_disabled, world_vertex_coords, shadows_disabled;
#include "comune.gdshaderinc"
#include "erba_comune.gdshaderinc"

uniform float raggio = 12.0;
uniform float piega = 0.12;
// INSTANCE_CUSTOM: x = forma, y = caso, z = larghezza, w = quanto è prato sotto

varying flat vec3 v_suolo;
varying flat vec3 v_punta;

void vertex() {
	vec3 base = MODEL_MATRIX[3].xyz;
	float alto = length(MODEL_MATRIX[1].xyz);
	float h = UV.x; // 0 piede → 1 punta
	float d = distance(CAMERA_POSITION_WORLD, base);
	float k = 1.0 - smoothstep(raggio - 2.5, raggio, d);
	vec3 p = VERTEX - base;
	p *= k;
	float forza = length(vento) * quiete;
	vec3 dv = forza > 0.001 ? normalize(vento) : vec3(1.0, 0.0, 0.0);
	float onda = sin(tempo_mondo * 2.3 - dot(base.xz, dv.xz) * 0.55 + INSTANCE_CUSTOM.y * 2.0) * 0.55
			+ sin(tempo_mondo * 4.1 + UV.y * 20.0) * 0.2 + 0.45;
	p += dv * forza * onda * piega * h * h * alto * 2.0 * k;
	VERTEX = base + p;
	// luce come il terreno, un filo verso il lato del filo: niente lame nere
	NORMAL = normalize(vec3(NORMAL.x * 0.35, 1.0, NORMAL.z * 0.35));
	vec3 suolo;
	vec3 punta;
	colori_erba(base.xz, INSTANCE_CUSTOM.w, INSTANCE_CUSTOM.y, suolo, punta);
	v_suolo = suolo;
	v_punta = punta;
	float uno = fract(UV.y * 7.13 + INSTANCE_CUSTOM.y);
	v_punta *= 0.82 + 0.4 * uno;
}

void fragment() {
	float h = UV.x;
	vec3 c = mix(v_suolo, mix(v_punta, v_suolo * 1.5, 0.22), smoothstep(0.0, 0.75, h));
	c *= mix(0.66, 1.08, smoothstep(0.0, 0.5, h)); // il cuore del cespo in ombra: dà il volume
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	ALBEDO = notte_bagnato(c, bagnato);
	ROUGHNESS = mix(mix(0.9, 0.62, step(0.5, fresco)), 0.6, bagnato);
	// poco riflesso anche da bagnata: col sole basso di fronte le lame diventavano bianche (RIFLESSO, comune.gdshaderinc)
	SPECULAR = RIFLESSO;
	BACKLIGHT = ALBEDO * vec3(0.5, 0.5, 0.2) * h;
	EMISSION = ALBEDO * 0.07 * ora_giorno;
}
