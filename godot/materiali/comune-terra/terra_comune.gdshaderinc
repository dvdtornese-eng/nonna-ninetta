// Cose che suolo, muri, intonaco e pietre leggono allo stesso modo.
global uniform float ora_giorno;
global uniform float ora_notte;

// mappe cotte da mondo/terra/cuoci_mappe.py (stessa pianta per tutti)
uniform sampler2D mappa : filter_linear_mipmap, repeat_disable;      // R piede scuro, G foglie, B sentieri
uniform sampler2D altezza_suolo : filter_linear, repeat_disable;     // R = (h + 3) / 5
uniform sampler2D rumore : filter_linear_mipmap_anisotropic, repeat_enable;  // R largo, G medio, B fine, A altro
uniform float bagnato = 0.0;  // 0 asciutto … 1 pioggia battente (lo scrive terra.gd)

const vec2 MAPPA_O = vec2(-45.75, -64.5);
const vec2 MAPPA_L = vec2(99.5, 101.0);

vec2 uv_mappa(vec2 xz) {
	return (xz - MAPPA_O) / MAPPA_L;
}

float quota_suolo(vec2 xz) {
	return textureLod(altezza_suolo, clamp(uv_mappa(xz), 0.0, 1.0), 0.0).r * 5.0 - 3.0;
}

float lumin(vec3 c) {
	return dot(c, vec3(0.3, 0.55, 0.15));
}

// di notte l'occhio perde il colore: la terra, la calce e le pietre si spengono e virano al blu
// (le luci calde restano quelle di lampade e finestre, che si sommano dopo con il colore pieno)
vec3 notturno(vec3 c) {
	return mix(c, vec3(lumin(c)) * vec3(0.82, 0.92, 1.10), ora_notte * 0.75);
}
