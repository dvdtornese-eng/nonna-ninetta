shader_type spatial;
render_mode cull_disabled;
// Il materiale della nonna, come quello importato, più palpebre e bocca disegnate sul viso (nonna/viso.gd).
// Il modello non ha forme né ossa del viso: «mappa» (mappa_viso.py) dice dove sta sulla testa ogni punto dell'immagine.

uniform sampler2D colore : source_color, filter_linear_mipmap;
uniform sampler2D normali : hint_normal, filter_linear_mipmap;
uniform sampler2D orm : hint_default_white, filter_linear_mipmap;
uniform sampler2D mappa : filter_linear;
uniform float forza_normali = 1.0;
uniform float palpebre : hint_range(0.0, 1.0) = 0.0;  // 0 aperti, 1 chiusi
uniform float bocca : hint_range(0.0, 1.0) = 0.0;

const vec2 ORIGINE = vec2(-0.06, 1.47);  // come in mappa_viso.py
const vec2 AMPIEZZA = vec2(0.12, 0.12);
const vec2 OCCHIO_S = vec2(-0.0365, 1.5708);
const vec2 OCCHIO_D = vec2(0.0322, 1.5708);
const vec2 OCCHIO = vec2(0.0155, 0.0068);  // mezza larghezza e mezza altezza
const vec2 LABBRA = vec2(-0.0005, 1.4990);
const float MEZZA_BOCCA = 0.0200;

// I colori scritti qui sono come li vede l'occhio (sRGB): col renderer Compatibility ALBEDO li vuole così.
void fragment() {
	vec3 albedo = texture(colore, UV).rgb;
	vec3 m = texture(mappa, UV).rgb;
	float liscia = 0.0;  // quanto il rilievo dell'immagine sparisce sotto la palpebra
	if (m.b > 0.99 && (palpebre > 0.01 || bocca > 0.01)) {
		vec2 p = ORIGINE + m.rg * AMPIEZZA;
		if (palpebre > 0.01) {
			vec2 c = p.x < 0.0 ? OCCHIO_S : OCCHIO_D;
			vec2 d = (p - c) / OCCHIO;
			float arco = max(1.0 - d.x * d.x, 0.0);
			float chiusa = -0.30 * arco;  // dove si incontrano le palpebre
			float sopra = mix(sqrt(arco) * 1.05, chiusa, palpebre);
			float sotto = mix(-sqrt(arco), chiusa, smoothstep(0.5, 1.0, palpebre));
			float ovale = 1.0 - smoothstep(0.85, 1.2, length(d * vec2(1.0, 0.92)));
			// la pelle delle palpebre: un poco più chiara al colmo, in ombra sotto il sopracciglio
			float alto = smoothstep(sopra - 0.1, sopra + 0.1, d.y);
			float basso = 1.0 - smoothstep(sotto - 0.1, sotto + 0.1, d.y);
			float coperto = max(alto, basso) * ovale;
			vec3 pelle = mix(vec3(0.68, 0.52, 0.43), vec3(0.57, 0.43, 0.36), smoothstep(0.1, 1.1, d.y));
			pelle = mix(pelle, vec3(0.64, 0.49, 0.41), 1.0 - smoothstep(-1.0, -0.2, d.y));
			pelle *= 0.92 + 0.16 * dot(albedo, vec3(0.33));  // resta la grana della pelle
			albedo = mix(albedo, pelle, coperto);
			liscia = coperto * 0.9;
			// le ciglia sul bordo della palpebra
			float ciglia = (1.0 - smoothstep(0.06, 0.22, abs(d.y - sopra))) * smoothstep(1.05, 0.75, abs(d.x)) * smoothstep(0.05, 0.35, palpebre);
			albedo = mix(albedo, vec3(0.24, 0.16, 0.12), ciglia * 0.85);
		}
		if (bocca > 0.01) {
			vec2 d = (p - LABBRA) / vec2(MEZZA_BOCCA, 0.0058);
			float arco = max(1.0 - d.x * d.x, 0.0);
			float apre = bocca * pow(arco, 0.8);
			float su = 0.22 * apre;
			float giu = -1.0 * apre;
			float buco = smoothstep(giu - 0.13, giu + 0.13, d.y) * (1.0 - smoothstep(su - 0.1, su + 0.1, d.y)) * smoothstep(0.02, 0.2, apre);
			vec3 cavo = mix(vec3(0.17, 0.07, 0.06), vec3(0.34, 0.16, 0.14), smoothstep(0.0, -1.0, d.y));
			// i denti di sopra, appena accennati
			cavo = mix(cavo, vec3(0.62, 0.55, 0.47), smoothstep(su - 0.42, su - 0.2, d.y) * smoothstep(0.35, 0.7, apre) * smoothstep(0.8, 0.45, abs(d.x)));
			albedo = mix(albedo, cavo, buco);
			// il labbro di sotto scende: resta rosso appena sotto l'apertura
			float labbro = (1.0 - smoothstep(0.1, 0.75, abs(d.y - (giu - 0.42)))) * smoothstep(0.0, 0.4, apre);
			albedo = mix(albedo, vec3(0.60, 0.38, 0.36), labbro * (1.0 - buco) * 0.6);
			liscia = max(liscia, buco);
		}
	}
	ALBEDO = albedo;
	NORMAL_MAP = mix(texture(normali, UV).rgb, vec3(0.5, 0.5, 1.0), liscia);
	NORMAL_MAP_DEPTH = forza_normali;
	vec3 r = texture(orm, UV).rgb;
	ROUGHNESS = r.g;
	METALLIC = r.b;
	SPECULAR = 0.5;
}
