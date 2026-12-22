shader_type spatial;
// Impostore ottaedrico: un rettangolo rivolto alla camera con la vista giusta dell'albero, presa da un atlante di 8×8
// direzioni. Le quattro viste vicine si mescolano pesate dalla trasparenza (in leggera una sola); le normali cotte fanno
// sì che il sole lo illumini come l'albero vero. La posizione e il giro dell'istanza stanno in MODEL_MATRIX.
render_mode cull_disabled, shadows_disabled;
#include "comune.gdshaderinc"

uniform sampler2D atlante : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D normali : hint_default_white, filter_linear_mipmap, repeat_disable;
uniform vec3 centro = vec3(0.0); // del volume dell'albero, nelle coordinate del modello
uniform float raggio = 3.0;
uniform bool quattro = true;
uniform bool con_normali = true;
uniform vec3 tinta : source_color = vec3(1.0);
uniform float argento = 0.0;
uniform float contrasto = 0.0; // luminanza media dell'atlante (ulivi); 0 = niente
uniform float cielo = 0.04;
uniform float ombra_tronco = 0.0; // gli ulivi: il tronco sotto la chioma resta in ombra
uniform vec2 lod_entra = vec2(30.0, 34.0);
uniform vec3 occhio = vec3(0.0);

const float G = 8.0;

varying flat vec4 v_qa;
varying flat vec2 v_f0;
varying vec2 v_off;
varying flat vec2 v_fr;
varying float v_in;
varying flat vec2 v_cs; // coseno e seno del giro
varying flat vec3 v_dl;

vec3 imp_dir(vec2 f) {
	vec2 p = 2.0 * f / (G - 1.0) - 1.0;
	vec3 d = vec3((p.x - p.y) * 0.5, 0.0, (p.x + p.y) * 0.5);
	d.y = max(1.0 - abs(d.x) - abs(d.z), 0.0);
	return normalize(d);
}

void vertex() {
	mat3 m = mat3(MODEL_MATRIX);
	float scala = length(m[0]);
	vec3 origine = MODEL_MATRIX[3].xyz;
	v_cs = vec2(m[0].x, -m[0].z) / scala;
	vec3 dw = CAMERA_POSITION_WORLD - (MODEL_MATRIX * vec4(centro, 1.0)).xyz;
	vec3 dl = normalize(transpose(m) * dw);
	dl.y = max(dl.y, 0.02);
	dl = normalize(dl);
	vec3 oc = dl / (abs(dl.x) + abs(dl.y) + abs(dl.z));
	vec2 gg = clamp(vec2(oc.x + oc.z, oc.z - oc.x) * 0.5 + 0.5, 0.0, 1.0) * (G - 1.0);
	vec2 f0 = min(floor(gg), vec2(G - 2.0));
	v_fr = gg - f0;
	if (!quattro) {
		f0 += step(vec2(0.5), v_fr);
	}
	v_f0 = f0;
	vec3 destra = normalize(vec3(dl.z, 0.0, -dl.x));
	v_dl = dl;
	v_off = VERTEX.xy * 2.0;
	VERTEX = centro + (VERTEX.x * destra + VERTEX.y * cross(dl, destra)) * 2.0 * raggio;
	v_in = smoothstep(lod_entra.x, lod_entra.y, distance(occhio, origine + vec3(0.0, 1.5, 0.0)));
}

vec2 imp_q(vec3 o, vec3 d) {
	vec3 rx = normalize(vec3(d.z, 0.0, -d.x));
	return vec2(dot(o, rx), dot(o, cross(d, rx))) / (2.0 * raggio) + 0.5;
}

vec2 imp_uv(vec2 q, vec2 f, float lato) {
	float e = 0.5 / lato;
	q = clamp(q, vec2(e), vec2(1.0 - e));
	return (f + vec2(q.x, 1.0 - q.y)) / G;
}

void fragment() {
	if (ign(FRAGCOORD.xy) >= v_in) {
		discard;
	}
	float lato = float(textureSize(atlante, 0).x) / G;
	vec3 destra = normalize(vec3(v_dl.z, 0.0, -v_dl.x));
	vec3 off = (v_off.x * destra + v_off.y * cross(v_dl, destra)) * raggio;
	vec4 col;
	vec3 nl = vec3(0.0);
	if (!quattro) {
		vec2 uv = imp_uv(imp_q(off, imp_dir(v_f0)), v_f0, lato);
		col = texture(atlante, uv, -0.6);
		if (con_normali) {
			nl = texture(normali, uv).xyz * 2.0 - 1.0;
		}
	} else {
		vec2 fr = v_fr;
		vec4 w = vec4((1.0 - fr.x) * (1.0 - fr.y), fr.x * (1.0 - fr.y), (1.0 - fr.x) * fr.y, fr.x * fr.y);
		vec2 u0 = imp_uv(imp_q(off, imp_dir(v_f0)), v_f0, lato);
		vec2 u1 = imp_uv(imp_q(off, imp_dir(v_f0 + vec2(1.0, 0.0))), v_f0 + vec2(1.0, 0.0), lato);
		vec2 u2 = imp_uv(imp_q(off, imp_dir(v_f0 + vec2(0.0, 1.0))), v_f0 + vec2(0.0, 1.0), lato);
		vec2 u3 = imp_uv(imp_q(off, imp_dir(v_f0 + vec2(1.0, 1.0))), v_f0 + vec2(1.0, 1.0), lato);
		vec4 c0 = texture(atlante, u0, -0.6);
		vec4 c1 = texture(atlante, u1, -0.6);
		vec4 c2 = texture(atlante, u2, -0.6);
		vec4 c3 = texture(atlante, u3, -0.6);
		// la vista più vicina pesa molto di più: mescolare le quattro alla pari impasta la chioma
		vec4 wa = w * w * w * vec4(c0.a, c1.a, c2.a, c3.a);
		float at = wa.x + wa.y + wa.z + wa.w;
		vec4 wl = w * w * w;
		col = vec4((c0.rgb * wa.x + c1.rgb * wa.y + c2.rgb * wa.z + c3.rgb * wa.w) / max(at, 0.0001), at / (wl.x + wl.y + wl.z + wl.w));
		if (con_normali) {
			nl = (texture(normali, u0).xyz * 2.0 - 1.0) * wa.x + (texture(normali, u1).xyz * 2.0 - 1.0) * wa.y
				+ (texture(normali, u2).xyz * 2.0 - 1.0) * wa.z + (texture(normali, u3).xyz * 2.0 - 1.0) * wa.w;
		}
	}
	// le mipmap smagriscono il ritaglio: lo riallargo col livello di dettaglio
	vec2 px = (v_off * 0.5 + 0.5) * lato;
	float lod = max(0.0, 0.5 * log2(max(dot(dFdx(px), dFdx(px)), dot(dFdy(px), dFdy(px)))));
	ALPHA = col.a * (1.0 + lod * 0.2);
	ALPHA_SCISSOR_THRESHOLD = 0.42;
	vec3 c = col.rgb * tinta;
	// un poco di contrasto: a distanza la chioma resta fatta di ciuffi e non diventa una nuvola liscia
	if (contrasto > 0.0) {
		c *= clamp(pow(dot(col.rgb, vec3(0.3, 0.55, 0.15)) / contrasto, 0.45), 0.65, 1.35);
	}
	float verde = smoothstep(0.85, 1.0, c.g / max(c.r, 0.001));
	float luma = dot(c, vec3(0.3, 0.55, 0.15));
	c = mix(c, vec3(luma) * vec3(1.42, 1.6, 1.38) + 0.018, argento * verde);
	ALBEDO = bagna_colore(c);
	ROUGHNESS = mix(0.85, 0.45, bagnato);
	SPECULAR = 0.12;
	vec3 n = normalize(nl + vec3(0.0, 0.0001, 0.0));
	if (!con_normali) {
		n = normalize(v_dl * 0.6 + vec3(v_off.x * 0.6 * destra.x, v_off.y * 0.7 + 0.3, v_off.x * 0.6 * destra.z));
	}
	NORMAL = normalize(mat3(VIEW_MATRIX) * vec3(v_cs.x * n.x + v_cs.y * n.z, n.y, -v_cs.y * n.x + v_cs.x * n.z));
	// il tronco sta nell'ombra della sua chioma (l'impostore non riceve ombre)
	ALBEDO *= mix(1.0, 0.45, ombra_tronco * (1.0 - verde));
	BACKLIGHT = ALBEDO * verde * vec3(0.18, 0.2, 0.09);
	EMISSION = ALBEDO * cielo * ora_giorno;
}
