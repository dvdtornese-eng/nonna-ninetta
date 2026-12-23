// Gli scogli: calcare chiaro in cima, scuro e lucido dove l'acqua lo bagna, un filo di alghe a pelo d'acqua.
shader_type spatial;

uniform sampler2D grana : repeat_enable, filter_linear_mipmap;
uniform float mare_y = -2.85;
uniform float forza = 0.4;

global uniform float tempo_mondo;
global uniform float ora_notte;

varying vec3 mondo;
varying vec3 nor;

// la grana proiettata dai tre lati: nessuna faccia la stira
vec4 da_tre_lati(vec3 p, vec3 peso) {
	return texture(grana, p.zy) * peso.x + texture(grana, p.xz) * peso.y + texture(grana, p.xy) * peso.z;
}

void vertex() {
	mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	nor = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 peso = nor * nor * nor * nor;
	peso /= peso.x + peso.y + peso.z;
	vec4 r = da_tre_lati(mondo * 0.31, peso);
	vec4 fine = da_tre_lati(mondo * 1.3, peso);
	// lo stesso calcare chiaro della scogliera
	vec3 c = mix(vec3(0.43, 0.34, 0.22), vec3(0.62, 0.53, 0.37), smoothstep(0.25, 0.75, r.g + (fine.r - 0.5) * 0.45));
	// buchi del calcare mangiato dal sale
	c *= 0.68 + 0.32 * smoothstep(0.28, 0.46, fine.b);
	float su = mondo.y - mare_y + (r.b - 0.5) * 0.25;
	float battente = 0.5 + 0.5 * sin(tempo_mondo * 1.35 + mondo.x * 0.45);
	float bagnato = 1.0 - smoothstep(0.08, 0.22 + 0.2 * forza + 0.14 * battente, su);
	c = mix(c, c * vec3(0.3, 0.3, 0.27), bagnato);
	c = mix(c, vec3(0.035, 0.055, 0.02), (1.0 - smoothstep(-0.02, 0.14, su)) * 0.85);
	float grigio = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(c, vec3(grigio * 0.9, grigio, grigio * 1.25), ora_notte * 0.7);
	// il calcare è mangiato a buchi e creste: la luce lo prende a grana, non a facce piatte
	vec3 mossa = vec3(fine.r - 0.5, fine.g - 0.5, fine.b - 0.5) * 0.9 + (r.rgb - 0.5) * 0.9;
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * mossa);
	ALBEDO = c;
	ROUGHNESS = mix(0.95, 0.38, bagnato);
	SPECULAR = mix(0.2, 0.42, bagnato);
}
