shader_type spatial;
// Fogliame a carte: ritaglio netto (alpha scissor), due facce con la stessa normale (quella piegata verso l'esterno della
// chioma, così il retro non diventa nero), rovescio d'argento per l'ulivo, luce che attraversa, vento per specie.
render_mode cull_disabled, specular_schlick_ggx;
#include "comune.gdshaderinc"

uniform sampler2D atlante : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float chioma = 0.04; // m
uniform float ramo = 0.012;
uniform float foglia = 0.006;
uniform float h0 = 0.9; // m sopra il piede: sotto non si muove niente (lì c'è il tronco)
uniform float h1 = 3.2;
uniform bool unite = false; // maglia unica di tante piante: l'altezza sul piede è in UV2.x, la fase in UV2.y
uniform float autunno = 0.0;
uniform float primavera = 0.0;
uniform vec3 tinta : source_color = vec3(1.0);
uniform float argento = 1.0;
uniform bool orto = false; // tessitura delle piante basse: niente ritocchi per specie
uniform bool a_quattro = true; // le carte sono quadrati di 4 vertici: ognuna ha il suo tono (non le foglie curve)
uniform bool vigna = false; // le carte di vite (il fico usa le stesse celle ma ha il suo verde) // il rovescio delle foglie d'ulivo
uniform float cielo = 0.05; // luce di cielo senza direzione: dentro la chioma arriva da ogni parte
uniform float di_taglio = 0.0; // 0 niente; sopra: le carte viste quasi di taglio (strisce stirate) spariscono
uniform vec2 lod_entra = vec2(-2.0, -1.0);
uniform vec2 lod_esce = vec2(100000.0, 100001.0);
uniform vec3 occhio = vec3(0.0);
uniform vec3 legno : source_color = vec3(0.45, 0.38, 0.3); // i rametti nudi d'inverno, come la corteccia che li porta

varying float v_in;
varying float v_out;
varying flat float v_tinta;
varying float v_ciuffo; // chiari e scuri a ciuffi dentro la chioma
varying flat float v_carta; // ogni carta di foglie ha il suo tono
varying flat float v_nudo; // rametto nudo d'inverno (spogli.gd): un nastro di legno, non una carta

void vertex() {
	vec3 origine = MODEL_MATRIX[3].xyz;
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float h = unite ? UV2.x : VERTEX.y;
	vec3 base = unite ? vec3(p.x - 0.0, p.y - UV2.x, UV2.y * 40.0) : origine;
	float peso = clamp((h - h0) / max(h1 - h0, 0.01), 0.0, 1.0);
	vec3 s = soffio(base, p, peso, chioma, ramo, foglia);
	mat3 m = mat3(MODEL_MATRIX);
	v_nudo = !orto && !vigna && UV.y >= 0.75 && UV.x >= 0.25 && UV.x < 0.5 ? 1.0 : 0.0;
	if (v_nudo > 0.5) {
		// il nastro si gira verso chi guarda ed è largo almeno un pixel (il ramo un poco di più), sennò da lontano
		// si spezza in puntini. Fermo come le branche: col vento se ne staccava
		bool assonometria = PROJECTION_MATRIX[3][3] > 0.5;
		vec3 occhi = assonometria ? INV_VIEW_MATRIX[2].xyz : normalize(CAMERA_POSITION_WORLD - p);
		vec3 di_lato = cross(m * TANGENT, occhi);
		di_lato /= max(length(di_lato), 0.001);
		float fondo = assonometria ? 1.0 : max(-(VIEW_MATRIX * vec4(p, 1.0)).z, 0.0);
		float pixel = 2.0 * fondo / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
		float mezzo = UV.x - 0.25;
		float lato = (UV.y - 0.875) * 16.0; // -1, 0 sulla punta, +1
		s = di_lato * lato * max(mezzo, pixel * clamp(0.4 + 30.0 * mezzo, 0.5, 0.9));
		NORMAL = normalize(transpose(m) * (occhi + di_lato * lato)); // tondo come un rametto
	}
	VERTEX += (transpose(m) * s) / max(dot(m[0], m[0]), 0.0001);
	float d = distance(occhio, origine + vec3(0.0, 1.5, 0.0));
	v_in = lod_entra.y > lod_entra.x && lod_entra.x >= 0.0 ? smoothstep(lod_entra.x, lod_entra.y, d) : 1.01;
	v_out = smoothstep(lod_esce.x, lod_esce.y, d);
	v_ciuffo = sin(dot(p, vec3(3.1, 2.3, 4.7))) * sin(dot(p, vec3(-4.3, 3.7, 2.9)));
	v_carta = a_quattro ? fract(float(VERTEX_ID / 4) * 0.6180339) : 0.5;
	v_tinta = fract(sin(dot(origine.xz + UV2.yy, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	float r = ign(FRAGCOORD.xy);
	if (r >= v_in || r < v_out) {
		discard;
	}
	vec4 t = texture(atlante, UV);
	// le mipmap di un ritaglio perdono copertura e la chioma lontana si sfoltisce: la alzo col livello
	vec2 px = UV * vec2(textureSize(atlante, 0));
	float lod = max(0.0, 0.5 * log2(max(dot(dFdx(px), dFdx(px)), dot(dFdy(px), dFdy(px)))));
	bool nudo = v_nudo > 0.5; // i rametti nudi sono pieni: non si ritaglia niente
	ALPHA = nudo ? 1.0 : t.a * (1.0 + lod * 0.28);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	if (!nudo && di_taglio > 0.0 && PROJECTION_MATRIX[3][3] < 0.5) { // non nelle ombre del sole (che sono in assonometria)
		vec3 faccia = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
		ALPHA *= smoothstep(di_taglio * 0.4, di_taglio * 1.6, abs(dot(faccia, VIEW)));
	}
	vec3 c = t.rgb * COLOR.rgb * tinta;
	bool riga_ulivo = !orto && UV.y < 0.25;
	bool riga_vite = vigna && UV.y >= 0.25 && UV.y < 0.5 && UV.x < 0.75;
	float luma = dot(c, vec3(0.3, 0.55, 0.15));
	if (riga_ulivo) {
		// foglie d'ulivo: sopra grigioverde, sotto argento; il vento le rigira e il riflesso corre sulla chioma
		float giro = 0.5 + 0.5 * sin(tempo_mondo * 1.6 + UV.x * 90.0 + UV.y * 130.0 + v_tinta * 6.3);
		float a = argento * (FRONT_FACING ? 0.08 + 0.14 * giro * step(0.45, v_tinta + 0.2 * giro) : 0.3 + 0.24 * giro);
		c = mix(c * vec3(1.0, 1.0, 0.95), vec3(luma) * vec3(1.25, 1.33, 1.19) + 0.018, a);
	} else if (riga_vite) {
		c *= vec3(0.8, 0.78, 0.74);
		c = mix(c, luma * mix(vec3(1.55, 0.82, 0.22), vec3(1.4, 0.42, 0.16), step(0.62, v_tinta)), autunno * (0.55 + 0.45 * v_tinta));
		c = mix(c, c * vec3(1.15, 1.25, 0.8), primavera);
	} else if (!orto) {
		c = mix(c, c * vec3(1.45, 1.05, 0.55), autunno * 0.5 * v_tinta);
		c = mix(c, c * vec3(1.08, 1.18, 0.85), primavera * 0.6);
	}
	c *= (0.92 + 0.16 * v_tinta) * (1.0 + 0.2 * v_ciuffo);
	// carte ora più gialle e chiare, ora più fredde e scure (l'ulivo resta d'argento, senza giallo)
	c *= riga_ulivo ? mix(vec3(0.84, 0.88, 0.9), vec3(1.16, 1.13, 1.0), v_carta) : mix(vec3(0.84, 0.88, 0.92), vec3(1.18, 1.12, 0.9), v_carta);
	if (nudo) { // legno: niente stagioni né ciuffi, solo un tono per rametto
		c = legno * COLOR.rgb;
	}
	ALBEDO = bagna_colore(c);
	ROUGHNESS = mix(0.8, 0.55, bagnato);
	SPECULAR = RIFLESSO;
	// chi guarda da sotto la chioma vede il rovescio con la luce che passa: chiaro, non nero
	float sotto = clamp(-(INV_VIEW_MATRIX * vec4(VIEW, 0.0)).y * 1.8, 0.0, 1.0);
	BACKLIGHT = nudo ? vec3(0.0) : ALBEDO * (riga_ulivo ? vec3(0.28, 0.34, 0.3) : vec3(0.55, 0.58, 0.2)) * (1.0 + sotto);
	// niente nero sotto la chioma: un poco di cielo senza direzione (si spegne di notte)
	// i rametti nudi sono fili: hanno il loro cielo, poco più delle branche (nero no, chiaro neppure)
	EMISSION = ALBEDO * (nudo ? 0.4 : cielo + 0.3 * sotto) * ora_giorno;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
