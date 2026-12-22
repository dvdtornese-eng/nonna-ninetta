shader_type spatial;
// L'occhio: iride ambrata con la pupilla a fessura (rosso del vertice = iride) e un punto di luce
uniform vec3 iride : source_color = vec3(0.72, 0.66, 0.18);

void fragment() {
	ALBEDO = mix(vec3(0.004), iride, COLOR.r);
	ROUGHNESS = 0.08;
	SPECULAR = 0.6;
	EMISSION = iride * COLOR.r * 0.06;
}
