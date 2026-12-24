// L'acqua versata: trasparente e lucida, con i cerchi che partono da dove cade il filo, il menisco chiaro
// lungo la parete e i riflessi che tremano. `disco` 0 è il filo che scende.
shader_type spatial;
render_mode blend_mix, cull_disabled;

uniform vec4 colore : source_color = vec4(0.5, 0.72, 0.82, 0.5);
uniform vec2 dove = vec2(0.0); // dove cade il filo, sul disco di raggio 1
uniform float forza = 0.0;
uniform float disco = 1.0;
uniform float mosso = 1.0;

varying vec3 p;

float hash(vec2 q) { return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453); }
float rumore(vec2 q) {
	vec2 i = floor(q), f = fract(q);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	p = VERTEX;
}

void fragment() {
	float t = TIME * mosso;
	if (disco > 0.5) {
		float r = length(p.xz);
		vec2 via = p.xz - dove;
		float d = length(via);
		float onda = sin(d * 24.0 - t * 11.0) * exp(-d * 2.4) * forza;
		vec2 piega = via / max(d, 0.001) * onda * 0.3
			+ (vec2(rumore(p.xz * 3.5 + vec2(t * 0.4, 0.0)), rumore(p.xz * 3.5 + vec2(3.0, t * 0.35))) - 0.5) * 0.2;
		NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(piega.x, 0.0, piega.y, 0.0)).xyz);
		float orlo = smoothstep(0.8, 0.99, r);
		float riga = 1.0 - smoothstep(0.0, 0.035, abs(r - 0.958));
		float luce = smoothstep(0.66, 0.9, rumore(p.xz * 5.0 + vec2(t * 0.5, -t * 0.3)));
		ALBEDO = mix(colore.rgb * 0.82, colore.rgb * 1.15, orlo) + riga * 0.45 + max(onda, 0.0) * 0.35;
		ALPHA = clamp(colore.a * (0.7 + 0.4 * orlo) + riga * 0.35 + abs(onda) * 0.25 + luce * 0.1, 0.0, 0.95);
		EMISSION = vec3(riga * 0.22 + luce * 0.07 + max(onda, 0.0) * 0.12);
	} else {
		float corre = 0.5 + 0.5 * sin(p.y * 22.0 + t * 19.0 + p.x * 900.0);
		ALBEDO = colore.rgb * (1.05 + corre * 0.3);
		ALPHA = clamp(colore.a * 0.9 + corre * 0.25, 0.0, 0.95);
		EMISSION = vec3(corre * corre * 0.22);
	}
	ROUGHNESS = 0.05;
	SPECULAR = 0.7;
}
