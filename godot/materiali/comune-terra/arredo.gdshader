shader_type spatial;
// Le cose dell'aia (giare, legni, ferri, paglia, verdure appese): il colore sta nei vertici, la materia in UV2.x.
// La grana si prende dal rumore in coordinate del mondo: nessuna texture in più da scaricare.
#include "res://materiali/comune-terra/terra_comune.gdshaderinc"

varying vec3 v_mondo;
varying vec3 v_nor;

void vertex() {
	v_mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_nor = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	int materia = int(UV2.x + 0.5);
	vec3 n = normalize(v_nor);
	vec3 tb = n * n;
	vec4 g = texture(rumore, v_mondo.zy * 1.3) * tb.x + texture(rumore, v_mondo.xz * 1.3) * tb.y + texture(rumore, v_mondo.xy * 1.3) * tb.z;
	vec4 l = texture(rumore, vec2(v_mondo.x + v_mondo.z, v_mondo.y) * 0.31);
	vec3 c = pow(COLOR.rgb, vec3(2.2)) * (0.9 + 0.2 * UV2.y);
	float ruvido = 0.9;
	float lucido = 0.2;
	float metallo = 0.0;
	if (materia == 0) {  // coccio: chiazze di cottura e il sale bianco che affiora in basso
		c *= 0.82 + 0.36 * l.r;
		c = mix(c, c * 1.6 + vec3(0.04), smoothstep(0.66, 0.9, g.g * 0.5 + l.a * 0.5) * 0.35);
		ruvido = 0.82;
	} else if (materia == 1) {  // legno: venature lunghe
		float vena = texture(rumore, vec2((v_mondo.x + v_mondo.z) * 0.6 + v_mondo.y * 7.0, (v_mondo.x - v_mondo.z) * 6.0) * 0.6).b;
		c *= 0.72 + 0.56 * vena;
		c = mix(c, vec3(lumin(c)) * 1.1, l.g * 0.3);  // il sole lo ha ingrigito a tratti
		ruvido = 0.8;
	} else if (materia == 2) {  // ferro e latta, con un filo di ruggine
		c = mix(c, vec3(0.16, 0.055, 0.015), smoothstep(0.6, 0.85, l.b * 0.5 + g.g * 0.5) * 0.6);
		ruvido = 0.55;
		lucido = 0.45;
		metallo = 0.35;
	} else if (materia == 3) {  // paglia e vimini: fili incrociati
		float fili = sin((v_mondo.x + v_mondo.y * 1.7 + v_mondo.z) * 260.0) * sin((v_mondo.x - v_mondo.y * 1.3 - v_mondo.z) * 190.0);
		c *= 0.88 + 0.22 * fili * (1.0 - smoothstep(3.0, 9.0, length(VERTEX))) + 0.2 * (g.b - 0.5);
		ruvido = 0.95;
	} else if (materia == 4) {  // pietra leccese: grana e licheni
		c *= 0.74 + 0.5 * g.b * 0.6 + 0.3 * l.r;
		c = mix(c, vec3(0.2, 0.22, 0.14), smoothstep(0.78, 0.92, l.a) * 0.45);
		ruvido = 0.94;
	} else if (materia == 5) {  // verdure e foglie: la buccia lucida
		ruvido = 0.42;
		lucido = 0.4;
	} else {  // stoffa e corda
		c *= 0.85 + 0.3 * g.b;
		ruvido = 0.96;
	}
	// il piede sporco di terra e in ombra
	float h = v_mondo.y - quota_suolo(v_mondo.xz);
	bool pietra = materia == 4;  // la pietra chiara riflette l'aia: piede meno nero e più riverbero sui fianchi in ombra
	float piede = mix(pietra ? 0.8 : 0.55, 1.0, smoothstep(0.0, 0.3, h));
	c *= piede;
	float sopra = smoothstep(0.3, 0.9, n.y);
	c *= 1.0 - 0.3 * bagnato;
	ruvido = mix(ruvido, 0.25, bagnato * sopra * 0.8);
	ALBEDO = notturno(c);
	ROUGHNESS = ruvido;
	SPECULAR = mix(lucido, 0.5, bagnato);
	METALLIC = metallo;
	AO = piede;
	AO_LIGHT_AFFECT = 0.3;
	// il riverbero caldo dell'aia sulle facce in ombra, e un filo di luna di notte
	EMISSION = c * (vec3(0.11, 0.08, 0.052) * ora_giorno * (pietra ? 2.4 - 1.6 * sopra : 1.0 - sopra) + vec3(0.004, 0.008, 0.018) * ora_notte);
}
