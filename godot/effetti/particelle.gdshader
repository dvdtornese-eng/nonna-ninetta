shader_type spatial;
// Le particelle a colpi (farina, schizzi, scintille, scaglie…): un quadratino per particella, un disegno solo.
// Dati d'istanza: prima colonna della base = velocità; INSTANCE_CUSTOM = (cella, angolo, misura m, modo).
// modo: 0 rivolta a chi guarda, 1 luce che si somma, 2 stesa a terra, 3 scia lungo la velocità (somma), 4 scia che copre
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;

uniform sampler2D atlante : source_color, filter_linear_mipmap, repeat_disable;

varying vec2 cella;
varying vec2 dentro;
varying flat float modo;
varying flat float solido; // foglia, oliva o seme rivolti a chi guarda

void vertex() {
	vec3 p = MODEL_MATRIX[3].xyz;
	vec3 v = MODEL_MATRIX[0].xyz;
	vec4 d = INSTANCE_CUSTOM;
	modo = d.w;
	float c = floor(d.x + 0.5);
	cella = (vec2(mod(c, 4.0), floor(c / 4.0)) + UV) / 4.0;
	dentro = UV;
	solido = d.w < 0.5 && c > 11.5 && c < 13.5 ? 1.0 : 0.0;
	vec2 q = VERTEX.xy * d.z;
	vec4 vista = VIEW_MATRIX * vec4(p, 1.0);
	if (modo > 1.5 && modo < 2.5) {
		POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p + vec3(q.x, 0.0, -q.y), 1.0);
	} else {
		if (modo > 2.5) {
			// scia: l'asse x del quadratino segue la velocità vista dalla camera
			vec3 vv = (VIEW_MATRIX * vec4(v, 0.0)).xyz;
			vec2 dir = length(vv.xy) > 0.001 ? normalize(vv.xy) : vec2(0.0, 1.0);
			float lunga = d.z + length(vv.xy) * 0.028;
			q = dir * VERTEX.x * lunga + vec2(-dir.y, dir.x) * VERTEX.y * d.z * 0.45;
		} else {
			float s = sin(d.y), k = cos(d.y);
			q = vec2(k * q.x - s * q.y, s * q.x + k * q.y);
		}
		POSITION = PROJECTION_MATRIX * vec4(vista.xyz + vec3(q, 0.0), 1.0);
	}
	// vicinissimo alla camera sfuma, così uno sbuffo non copre lo schermo
	COLOR.a *= smoothstep(0.15, 0.6, -vista.z);
}

void fragment() {
	vec4 t = texture(atlante, cella);
	float a = t.a * COLOR.a;
	if (a < 0.004) {
		discard;
	}
	vec3 tinta = t.rgb * COLOR.rgb;
	if (solido > 0.5) {
		// un poco di volume: chiaro in alto, in ombra sotto, con un punto di luce
		tinta *= mix(1.3, 0.75, dentro.y);
		tinta += (COLOR.rgb + 0.2) * 0.3 * smoothstep(0.2, 0.0, distance(dentro, vec2(0.4, 0.4)));
	}
	// senza luce il renderer Compatibility scrive i colori così come sono (sRGB): alfa premoltiplicata diretta
	ALBEDO = tinta * a;
	ALPHA = (modo > 0.5 && modo < 1.5) || (modo > 2.5 && modo < 3.5) ? 0.0 : a;
}
