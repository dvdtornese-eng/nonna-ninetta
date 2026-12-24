shader_type spatial;
// Corteccia (e pale dei fichi d'India): ferma, con il rilievo, un poco di cielo sotto la chioma, bagnata con la pioggia.
// Sui tronchi la corteccia si stende da tre lati sulla forma del legno, non con le UV del modello: sui tubi attorcigliati
// le UV stirate facevano strisce a spirale, da zebra. Le fibre salgono un poco torte, con nodi e chiazze.
render_mode cull_disabled;
#include "comune.gdshaderinc"

uniform sampler2D colore : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rilievo : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec3 tinta : source_color = vec3(0.8, 0.74, 0.65);
uniform float forza_rilievo = 1.0;
uniform float ruvido = 0.93;
uniform float cielo = 0.10;
uniform vec2 lod_entra = vec2(-2.0, -1.0);
uniform vec2 lod_esce = vec2(100000.0, 100001.0);
uniform vec3 occhio = vec3(0.0);

varying float v_in;
varying float v_out;
varying vec3 v_p;    // punto e normale nello spazio del modello: la corteccia sta attaccata al legno
varying vec3 v_n;
varying mat3 v_vista;

void vertex() {
	float d = distance(occhio, MODEL_MATRIX[3].xyz + vec3(0.0, 1.5, 0.0));
	v_in = lod_entra.y > lod_entra.x && lod_entra.x >= 0.0 ? smoothstep(lod_entra.x, lod_entra.y, d) : 1.01;
	v_out = smoothstep(lod_esce.x, lod_esce.y, d);
	v_p = VERTEX;
	v_n = NORMAL;
	v_vista = mat3(MODELVIEW_MATRIX);
}

// dove si legge la tessitura su un fianco: di traverso u, in su v; le fibre serpeggiano salendo
vec2 fianco(float u, float y) {
	u += 0.075 * sin(y * 4.3 + u * 2.1) + 0.028 * sin(y * 11.0 + u * 7.0);
	return vec2(u / 0.85, -y / 1.15);
}

void fragment() {
	float r = ign(FRAGCOORD.xy);
	if (r >= v_in || r < v_out) {
		discard;
	}
	vec3 n = normalize(v_n);
	vec3 w = n * n;
	w *= w;
	w /= w.x + w.y + w.z;
	vec2 ux = fianco(v_p.z, v_p.y);
	vec2 uz = fianco(v_p.x + 0.37, v_p.y);
	vec2 uy = v_p.xz / 0.85;
	vec3 c = texture(colore, ux).rgb * w.x + texture(colore, uy).rgb * w.y + texture(colore, uz).rgb * w.z;
	// la stessa immagine più larga: placche grandi e incavi fondi, così il tronco ha nodi e non una trama sola
	vec3 grande = texture(colore, vec2(v_p.x + v_p.z, v_p.y * 0.55) * 0.43 + vec2(0.31, 0.57)).rgb;
	float g = dot(grande, vec3(0.3, 0.6, 0.1));
	float l = dot(c, vec3(0.3, 0.6, 0.1));
	c *= mix(0.55, 1.22, smoothstep(0.05, 0.3, l));   // solchi più fondi, creste più chiare
	c *= mix(0.62, 1.28, smoothstep(0.1, 0.27, g));
	// legno d'olivo: grigio caldo, con vene brune dove la placca grande è scura
	c *= mix(vec3(1.2, 0.96, 0.7), vec3(1.08, 1.02, 0.9), smoothstep(0.12, 0.25, g));
	c *= tinta;
	ALBEDO = bagna_colore(c);
	// il rilievo, sugli stessi tre lati
	vec2 nx = texture(rilievo, ux).rg * 2.0 - 1.0;
	vec2 ny = texture(rilievo, uy).rg * 2.0 - 1.0;
	vec2 nz = texture(rilievo, uz).rg * 2.0 - 1.0;
	vec3 gobba = vec3(0.0, nx.y, nx.x) * w.x + vec3(ny.x, 0.0, -ny.y) * w.y + vec3(nz.x, nz.y, 0.0) * w.z;
	vec3 piega = normalize(n + gobba * forza_rilievo);
	NORMAL = normalize(v_vista * piega) * (FRONT_FACING ? 1.0 : -1.0);
	ROUGHNESS = mix(ruvido, 0.3, bagnato);
	SPECULAR = mix(0.2, 0.5, bagnato);
	EMISSION = ALBEDO * cielo * ora_giorno;
}
