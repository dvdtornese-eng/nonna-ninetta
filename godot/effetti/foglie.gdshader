shader_type spatial;
// Le foglie d'autunno (e i petali dei mandorli in primavera): si staccano dalla chioma, scendono rigirandosi col vento
// e restano un po' a terra. L'istanza sta nella chioma; INSTANCE_CUSTOM = (fase, seme, quota del suolo, -);
// COLOR = colore della foglia.
render_mode cull_disabled, shadows_disabled;

global uniform float tempo_mondo;
global uniform vec3 vento;

uniform sampler2D atlante : source_color, filter_linear_mipmap, repeat_disable;
uniform vec2 cella = vec2(0.0, 3.0);    // casella dell'atlante: la foglia (o il seme, per il petalo)
uniform vec2 misura = vec2(0.085, 0.03);  // m: di base e quanto varia
uniform vec2 forma = vec2(1.0);         // larga e lunga: il petalo è il seme reso più tondo
uniform float caduta = 0.45;            // m/s
uniform float trasporto = 0.55;         // quanto il vento la porta via, per metro di caduta
uniform float sbanda = 0.3;             // m: quanto ondeggia in volo
uniform float trasparenza = 0.0;        // luce che passa attraverso (i petali in controluce)

varying vec2 uv_cella;

void vertex() {
	vec4 d = INSTANCE_CUSTOM;
	vec3 p = MODEL_MATRIX[3].xyz;
	float alto = p.y - d.z;
	float durata = alto / caduta + 9.0 + d.y * 8.0;  // il volo e poi la sosta a terra
	float t = fract(tempo_mondo / durata + d.x) * durata;
	float cade = alto / caduta;
	float s = min(t / cade, 1.0);
	float a = t * (1.6 + d.y) + d.x * 20.0;
	float volo = 1.0 - smoothstep(0.85, 1.0, s);
	p.y -= alto * s - 0.01;
	p.xz += vento.xz * s * alto * trasporto + vec2(sin(a), cos(a * 0.8)) * sbanda * volo * smoothstep(0.0, 0.2, s);
	// si rigira mentre scende, a terra sta piatta
	float rx = mix(0.0, sin(a * 1.9) * 1.3, volo);
	float ry = d.y * 6.2832 + a * 0.6 * volo;
	vec3 v = vec3(VERTEX.x * forma.x, 0.0, -VERTEX.y * forma.y) * (misura.x + d.y * misura.y) * (1.0 - smoothstep(durata - 2.0, durata, t)) * smoothstep(0.0, 0.8, t);
	v = vec3(v.x, -v.z * sin(rx), v.z * cos(rx));
	v = vec3(v.x * cos(ry) + v.z * sin(ry), v.y, -v.x * sin(ry) + v.z * cos(ry));
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p + v, 1.0);
	NORMAL = (inverse(MODEL_MATRIX) * vec4(0.0, cos(rx), sin(rx), 0.0)).xyz;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(p + v, 1.0)).xyz;
	uv_cella = (cella + UV) / 4.0;
}

void fragment() {
	vec4 t = texture(atlante, uv_cella);
	if (t.a < 0.5) {
		discard;
	}
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ALBEDO = COLOR.rgb * t.rgb;
	BACKLIGHT = ALBEDO * trasparenza;
	ROUGHNESS = 0.8;
}
