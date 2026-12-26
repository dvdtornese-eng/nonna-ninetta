shader_type spatial;
// Ciuffi d'erba, papaveri e simili: cartelli che si girano verso la camera attorno al piede, si piegano col vento e
// lontano si rimpiccioliscono fino a sparire (ognuno alla sua distanza), così il prato si dirada senza un bordo netto.
render_mode cull_disabled, world_vertex_coords, shadows_disabled;
#include "comune.gdshaderinc"
#include "erba_comune.gdshaderinc"

uniform sampler2D atlante : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float primavera = 0.0;
uniform float raggio_fili = 0.0; // entro questa distanza ci sono i fili veri e il cartello non si disegna
uniform vec2 distanze = vec2(40.0, 90.0);
uniform float larghezza = 1.15; // rispetto all'altezza
uniform float piega = 0.14; // m di vento sulla cima
uniform bool papavero = false;
// COLOR dell'istanza (INSTANCE_CUSTOM): x = quale ciuffo (0-3), y = caso, z = larghezza, w = prato (1) o terra (0) sotto

varying float v_h;
varying flat float v_caso;
varying flat float v_cella;
varying flat float v_prato;
varying flat vec3 v_suolo;
varying flat vec3 v_punta;

void vertex() {
	vec3 base = MODEL_MATRIX[3].xyz;
	float alto = length(MODEL_MATRIX[1].xyz);
	v_cella = INSTANCE_CUSTOM.x;
	v_caso = INSTANCE_CUSTOM.y;
	v_prato = INSTANCE_CUSTOM.w;
	float largo = larghezza * (INSTANCE_CUSTOM.z > 0.0 ? INSTANCE_CUSTOM.z : 1.0);
	vec3 verso = CAMERA_POSITION_WORLD - base;
	float d = length(verso);
	verso /= max(d, 0.001);
	float soglia = mix(distanze.x, distanze.y, v_caso);
	float k = 1.0 - smoothstep(soglia * 0.75, soglia, d);
	if (raggio_fili > 0.0 && !papavero) {
		k *= smoothstep(raggio_fili - 2.5, raggio_fili, d);
	}
	vec3 suolo;
	vec3 punta;
	colori_erba(base.xz, INSTANCE_CUSTOM.w, INSTANCE_CUSTOM.y, suolo, punta);
	v_suolo = suolo;
	v_punta = punta;
	vec3 destra = normalize(vec3(verso.z, 0.0001, -verso.x));
	vec3 su = normalize(vec3(0.0, 1.0, 0.0) - verso * verso.y * 0.5);
	v_h = 1.0 - UV.y;
	vec3 p = destra * (UV.x - 0.5) * largo * (v_caso > 0.5 ? 1.0 : -1.0) + su * v_h;
	p *= alto * k;
	float forza = length(vento) * quiete;
	vec3 dv = forza > 0.001 ? normalize(vento) : vec3(1.0, 0.0, 0.0);
	float onda = sin(tempo_mondo * 2.3 - dot(base.xz, dv.xz) * 0.55 + v_caso * 2.0) * 0.55 + sin(tempo_mondo * 4.1 + v_caso * 20.0) * 0.18 + 0.45;
	p += dv * forza * onda * piega * v_h * v_h * k * quiete;
	VERTEX = base + p;
	NORMAL = normalize(vec3(verso.x * 0.35, 1.0, verso.z * 0.35));
}

void fragment() {
	vec3 c;
	float a;
	if (papavero) {
		vec2 q = UV - vec2(0.5, 0.22);
		float r = length(q * vec2(1.0, 1.25));
		bool margherita = v_cella > 0.5;
		float ang = atan(q.y, q.x);
		float petali = margherita ? 0.14 + 0.055 * abs(cos(ang * 5.0 + v_caso * 6.0)) : 0.21 + 0.035 * cos(ang * 4.0 + v_caso * 6.0);
		bool fiore = r < petali;
		bool stelo = abs(UV.x - 0.5 - sin(UV.y * 5.0 + v_caso * 6.0) * 0.02) < 0.012 && UV.y > 0.25;
		vec3 petalo = margherita ? (r < 0.055 ? vec3(0.8, 0.45, 0.02) : vec3(0.82, 0.8, 0.72))
				: (r < 0.05 ? vec3(0.02, 0.008, 0.008) : vec3(0.68, 0.03, 0.012) * (0.75 + 1.1 * r));
		c = fiore ? petalo : vec3(0.1, 0.19, 0.03);
		a = fiore || stelo ? 1.0 : 0.0;
	} else {
		vec2 uv = (vec2(v_cella, 0.0) + clamp(UV, vec2(0.004), vec2(0.996))) * vec2(0.25, 0.5);
		vec4 t = texture(atlante, uv);
		vec2 px = uv * vec2(textureSize(atlante, 0));
		float lod = max(0.0, 0.5 * log2(max(dot(dFdx(px), dFdx(px)), dot(dFdy(px), dFdy(px)))));
		a = t.a * (1.0 + lod * 0.3);
		// della tessitura resta solo il chiaroscuro: il colore è quello del suolo che sale verso la punta
		float ombra = clamp(0.75 + chiaro_di(t.rgb) * 1.1, 0.85, 1.25);
		c = mix(v_suolo, v_punta * ombra, smoothstep(0.02, 0.7, v_h));
		if (ign(FRAGCOORD.xy) > v_h * 6.0 + 0.1) {
			a = 0.0;
		}
	}
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	ALPHA = a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ALBEDO = notte_bagnato(c, bagnato);
	ROUGHNESS = mix(0.93, 0.45, bagnato);
	SPECULAR = mix(0.06, RIFLESSO, bagnato);
	BACKLIGHT = ALBEDO * vec3(0.5, 0.5, 0.2) * v_h;
	EMISSION = ALBEDO * 0.07 * ora_giorno;
}
