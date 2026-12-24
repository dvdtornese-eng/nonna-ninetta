shader_type spatial;
// Fumo e vapore continui: ogni istanza sta sulla bocca da cui esce, il resto è tutto calcolato qui (nessun lavoro
// in GDScript). INSTANCE_CUSTOM = (fase 0…1, seme, forza, -).
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;

global uniform float tempo_mondo;
global uniform vec3 vento;

uniform sampler2D atlante : source_color, filter_linear_mipmap, repeat_disable;
uniform float vita = 7.0;        // s
uniform float salita = 3.0;      // m
uniform float deriva = 4.0;      // m al massimo del vento
uniform vec2 misura = vec2(0.3, 2.2);  // m
uniform vec3 colore : source_color = vec3(0.6);
uniform vec3 colore_fine : source_color = vec3(0.8);
uniform float alfa = 0.4;
uniform float agita = 0.25;      // m
uniform vec3 luce : source_color = vec3(1.0);
uniform float entra = 0.1;     // parte della vita in cui compare: piccola = si vede già dalla bocca
uniform vec2 forma = vec2(1.0);  // schiaccia o allunga lo sbuffo: il vapore sale a fili, non a palle
uniform float slancio = 1.6;   // quanto parte veloce e poi rallenta salendo
uniform float ondeggia = 0.0;  // >0: filo che serpeggia (sbuffo dritto, piegato a onda nella tessitura)

varying vec3 cella;      // angolo del fotogramma nell'atlante, seme
varying vec2 punto;
varying vec4 tinta;

void vertex() {
	vec4 d = INSTANCE_CUSTOM;
	float t = fract(tempo_mondo / vita + d.x);
	vec3 p = MODEL_MATRIX[3].xyz;
	p.y += salita * (1.0 - pow(1.0 - t, slancio)) * (0.85 + d.y * 0.3);
	p += vento * deriva * t * t * (0.75 + d.y * 0.5);
	float a = tempo_mondo * 0.9 + d.y * 40.0;
	p.x += sin(a + p.y * 1.7) * agita * t;
	p.z += cos(a * 0.77 + p.y * 2.1) * agita * t;
	float m = mix(misura.x, misura.y, sqrt(t)) * (0.8 + d.y * 0.4) * d.z;
	float giro = ondeggia > 0.0 ? (d.y - 0.5) * 0.5 : d.y * 6.2832 + (d.y - 0.5) * t * 2.5;
	float s = sin(giro), k = cos(giro);
	vec2 q = mat2(vec2(k, s), vec2(-s, k)) * VERTEX.xy * m * forma;
	vec4 vista = VIEW_MATRIX * vec4(p, 1.0);
	POSITION = PROJECTION_MATRIX * vec4(vista.xyz + vec3(q, 0.0), 1.0);
	float f = floor(min(t * 8.0, 7.0));
	cella = vec3(mod(f, 4.0), floor(f / 4.0), d.y);
	punto = d.y > 0.5 ? vec2(1.0 - UV.x, UV.y) : UV;
	float a_ = smoothstep(0.0, entra, t) * (1.0 - smoothstep(0.3, 1.0, t)) * alfa * smoothstep(0.2, 0.9, -vista.z);
	// più chiaro in alto che in basso: la luce viene dal cielo
	tinta = vec4(mix(colore, colore_fine, smoothstep(0.0, 0.7, t)) * luce * (0.9 + VERTEX.y * 0.3), a_);
}

void fragment() {
	vec2 uv = punto;
	if (ondeggia > 0.0) {
		uv.x = clamp(uv.x + ondeggia * sin(uv.y * 8.0 + cella.z * 40.0 + tempo_mondo * 2.6), 0.0, 1.0);
	}
	vec4 t = texture(atlante, (cella.xy + uv) / 4.0);
	float a = t.a * tinta.a;
	if (a < 0.004) {
		discard;
	}
	// non premoltiplicato: la curva dei toni, applicata a un colore già moltiplicato per l'alfa, lo faceva nero
	ALBEDO = t.rgb * tinta.rgb;
	ALPHA = a;
}
