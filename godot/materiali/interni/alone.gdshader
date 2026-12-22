// Un alone morbido (bagliore del forno, della fiammella, della lampada): sommato alla luce.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
uniform vec3 colore : source_color = vec3(1.0, 0.55, 0.2);
uniform float forza = 0.5;
uniform bool gira = true;
void vertex() {
	if (gira) {
		vec3 centro = MODEL_MATRIX[3].xyz;
		vec3 dx = INV_VIEW_MATRIX[0].xyz, dy = INV_VIEW_MATRIX[1].xyz;
		float s = length(MODEL_MATRIX[0].xyz);
		POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(centro + (dx * VERTEX.x + dy * VERTEX.y) * s, 1.0);
	} else {
		// scrivendo POSITION in un ramo, Godot non fa più da sé la proiezione: va scritta anche qui
		POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	}
}
void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float a = pow(clamp(1.0 - r, 0.0, 1.0), 2.2);
	ALBEDO = colore * a * forza;
}
