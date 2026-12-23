shader_type spatial;
// Vetro e fiammella delle lanterne in un disegno solo. UV2.x = 0 è il vetro (di giorno un velo chiaro, acceso diventa
// ambra che supera il bianco); UV2.x = 1 è il quadro della fiamma con il suo alone, che guarda la camera.
// Alfa premoltiplicata: il vetro copre, la fiamma (alfa 0) si somma.
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, fog_disabled;

global uniform float tempo_mondo;

uniform float accesa = 0.0;
uniform float moto = 1.0;

const float MISURA = 0.8;  // m, il lato del quadro (l'alone)

varying flat float fiamma_;

void vertex() {
	fiamma_ = UV2.x;
	if (UV2.x > 0.5) {
		vec3 centro = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
		// spento non disegna niente
		POSITION = PROJECTION_MATRIX * vec4(centro + vec3(VERTEX.xy * MISURA * step(0.01, accesa), 0.09), 1.0);
	} else {
		POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	}
}

void fragment() {
	if (fiamma_ < 0.5) {
		if (!FRONT_FACING) {
			discard;
		}
		float orlo = 1.0 - abs(dot(NORMAL, VIEW));
		float a = mix(0.18 + orlo * 0.3, 0.42 + orlo * 0.25, accesa);
		ALBEDO = mix(vec3(0.5, 0.55, 0.55), vec3(1.5, 0.78, 0.28), accesa) * a;
		ALPHA = a;
	} else {
		vec2 p = (vec2(UV.x, 1.0 - UV.y) - 0.5) * MISURA;  // metri dal centro del vetro
		float t = tempo_mondo * moto;
		// la punta ondeggia, la base sta ferma sullo stoppino
		float su = clamp((p.y + 0.04) / 0.1, 0.0, 1.0);
		p.x += sin(t * 7.0 + p.y * 40.0) * 0.006 * su * moto;
		float alta = 0.05 + 0.006 * sin(t * 11.0) * moto;
		vec2 q = vec2(p.x / (0.021 * (1.0 - su * 0.75)), (p.y - 0.004) / alta);
		float lingua = smoothstep(1.0, 0.35, length(q));
		float r = length(p) / (MISURA * 0.5);
		float alone = exp(-r * r * 9.0) * max(0.0, 1.0 - r);
		ALBEDO = (vec3(2.4, 1.7, 0.7) * lingua + vec3(0.32, 0.17, 0.05) * alone) * accesa;
		ALPHA = 0.0;
	}
}
