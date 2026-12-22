// I gozzi: colore nei vertici; alfa 0 = la fascia prende il colore della barca, alfa 0,5 = vetro della lanterna.
shader_type spatial;

uniform float lampade = 0.0;

global uniform float ora_notte;

varying vec4 barca;

void vertex() {
	barca = INSTANCE_CUSTOM;
}

void fragment() {
	bool vetro = COLOR.a > 0.25 && COLOR.a < 0.75;
	vec3 c = COLOR.a < 0.25 ? barca.rgb : COLOR.rgb;
	// i colori sono scritti come si vedono: qui diventano lineari
	c = pow(c, vec3(2.2));
	float grigio = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(c, vec3(grigio * 0.9, grigio, grigio * 1.25), ora_notte * 0.6);
	ALBEDO = c;
	ROUGHNESS = 0.55;
	SPECULAR = 0.35;
	if (vetro) {
		EMISSION = vec3(1.0, 0.55, 0.18) * barca.a * lampade * 3.5;
	}
}
