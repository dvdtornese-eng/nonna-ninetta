// Il mare: colore per profondità (turchese in riva, blu al largo), riflesso del cielo, scia di sole e luna, schiuma.
// Non usa le luci della scena: fa i suoi conti con gli stessi colori del cielo, così all'orizzonte si fondono.
shader_type spatial;
render_mode unshaded, fog_disabled, cull_back;

#include "res://mondo/cielo/cielo_colori.gdshaderinc"

uniform sampler2D riva : filter_linear, repeat_disable;
uniform sampler2D rumore : repeat_enable, filter_linear_mipmap;
uniform sampler2D increspature : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 riva_rett;
uniform float costa_z = 35.0;
uniform vec2 scorri = vec2(0.0);
uniform vec3 luna_dir = vec3(0.0, -1.0, 0.0);
uniform float notte = 0.0;
uniform vec3 luce_acqua : source_color = vec3(1.0);
uniform vec3 basso_fondale : source_color = vec3(0.13, 0.63, 0.62);
uniform vec3 largo : source_color = vec3(0.02, 0.27, 0.43);

global uniform vec3 vento;
global uniform float tempo_mondo;

varying vec3 mondo;
varying float distanza;  // dalla riva, in metri
varying vec2 pendenza;

float da_riva(vec2 p) {
	vec2 uv = (p - riva_rett.xy) * riva_rett.zw;
	float fuori = clamp(p.y - costa_z, 0.0, 32.0);
	vec2 b = min(uv, 1.0 - uv);
	float dentro = smoothstep(0.0, 0.08, min(b.x, b.y + step(0.5, uv.y)));
	return mix(fuori, textureLod(riva, clamp(uv, 0.0, 1.0), 0.0).r * 32.0, dentro);
}

// una sinusoide: somma l'altezza e la pendenza
float onda(vec2 p, vec2 dir, float lunga, float alta, float passo, inout vec2 pend) {
	float k = TAU / lunga;
	float a = dot(p, dir) * k - tempo_mondo * passo;
	pend += dir * (cos(a) * alta * k);
	return sin(a) * alta;
}

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	distanza = da_riva(w.xz);
	float forza = 0.35 + length(vento);
	// al largo la griglia è troppo rada per le onde: le si spegne e restano le normali
	float k = smoothstep(0.5, 9.0, distanza) * (1.0 - smoothstep(40.0, 150.0, w.z - costa_z + abs(w.x - 4.0) * 0.5)) * forza;
	vec2 pend = vec2(0.0);
	float y = 0.0;
	y += onda(w.xz, normalize(vec2(0.15, -1.0)), 17.0, 0.13, 1.25, pend);
	y += onda(w.xz, normalize(vec2(-0.55, -0.83)), 9.5, 0.06, 1.7, pend);
	y += onda(w.xz, normalize(vec2(0.8, -0.6)), 5.5, 0.028, 2.3, pend);
	VERTEX.y += y * k;
	pendenza = pend * k;
	mondo = w + vec3(0.0, y * k, 0.0);
}

void fragment() {
	vec3 verso = CAMERA_POSITION_WORLD - mondo;
	float lontano = length(verso);
	vec3 V = verso / lontano;
	float forza = length(vento);

	// increspature: due trame che scorrono; lontano si spianano per non scintillare
	vec2 n1 = texture(increspature, (mondo.xz - scorri * 1.3) * 0.11 + vec2(0.0, -tempo_mondo * 0.022)).rg * 2.0 - 1.0;
	vec2 n2 = texture(increspature, mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * (mondo.xz - scorri * 0.7) * 0.29 + vec2(tempo_mondo * 0.03, 0.0)).rg * 2.0 - 1.0;
	vec2 n3 = texture(increspature, mondo.xz * 0.021 + vec2(tempo_mondo * 0.006, -tempo_mondo * 0.004)).rg * 2.0 - 1.0;
	vec2 g = (n1 * 0.55 + n2 * 0.4) * (0.22 + 0.4 * forza) / (1.0 + lontano * 0.012) + n3 * 0.22 / (1.0 + lontano * 0.002);
	vec3 N = normalize(vec3(-pendenza.x - g.x, 1.0, -pendenza.y - g.y));

	// --- schiuma: orlo sulla riva e creste che vanno e vengono
	float r1 = texture(rumore, mondo.xz * 0.045 + vec2(tempo_mondo * 0.006, tempo_mondo * 0.004)).r;
	float r2 = texture(rumore, mondo.xz * 0.19 - vec2(tempo_mondo * 0.018, tempo_mondo * 0.012)).r;
	float r3 = texture(rumore, mondo.xz * 0.43 + vec2(tempo_mondo * 0.01, -tempo_mondo * 0.022)).r;
	float grana = smoothstep(0.3, 0.75, r2 * 0.5 + r3 * 0.5);
	float dc = distanza + (r1 - 0.5) * 2.2;
	float frangente = smoothstep(0.55, 0.98, sin(dc * 1.5 + tempo_mondo * 1.5 + r1 * 5.0) * 0.5 + 0.5);
	float orlo = 1.0 - smoothstep(0.15, 1.3 + forza, dc);
	float schiuma = max(orlo * (0.45 + 0.55 * grana), frangente * (1.0 - smoothstep(1.0, 5.0 + forza * 2.0, dc)) * grana);
	// col vento teso qualche cresta bianca anche al largo
	schiuma = max(schiuma, smoothstep(0.72, 0.82, r2) * smoothstep(0.55, 0.75, r1) * smoothstep(0.55, 0.9, forza) * 0.5 / (1.0 + lontano * 0.01));
	schiuma = clamp(schiuma, 0.0, 1.0);

	// --- colore dell'acqua
	float fondo = smoothstep(1.0, 20.0, distanza + (r1 - 0.5) * 7.0);
	vec3 corpo = mix(basso_fondale, largo, fondo);
	// macchie scure di posidonia e scogli sommersi sul basso fondale
	corpo *= 1.0 - 0.38 * smoothstep(0.52, 0.66, texture(rumore, mondo.xz * 0.017).r) * (1.0 - fondo) * smoothstep(1.5, 5.0, distanza);
	float onda_luce = 0.88 + 0.24 * clamp(dot(N, normalize(sole_dir + vec3(0.0, 0.6, 0.0))), 0.0, 1.0);
	corpo *= max(luce_acqua, vec3(0.04, 0.07, 0.13)) * onda_luce;  // di notte non diventa un buco nero

	float nv = clamp(dot(N, V), 0.0, 1.0);
	float fresnel = 0.02 + 0.98 * pow(1.0 - nv, 5.0);
	vec3 R = reflect(-V, N);
	R.y = abs(R.y);
	vec3 specchio = colore_cielo(normalize(R));
	vec3 c = mix(corpo, specchio * 0.92, min(fresnel, 0.75));

	// --- sole e luna sull'acqua: un colpo stretto e scintille nella scia
	float s = max(dot(R, sole_dir), 0.0);
	float brilla = smoothstep(0.55, 0.75, r3);
	c += sole_colore * (pow(s, 700.0) * 5.0 + pow(s, 90.0) * brilla * 1.4 + pow(s, 25.0) * 0.12) * sole_vis * (1.0 - velatura);
	float m = max(dot(R, luna_dir), 0.0);
	c += vec3(0.55, 0.66, 0.95) * (pow(m, 500.0) * 2.2 + pow(m, 60.0) * brilla * 0.7 + pow(m, 14.0) * 0.06) * notte * (1.0 - velatura);

	// la strada d'argento sotto la luna: la luna è alta, lo specchio vero non si vedrebbe; si allunga sulla sua direzione
	float scia = max(dot(normalize(R.xz + vec2(1e-5)), normalize(luna_dir.xz + vec2(1e-5))), 0.0);
	c += vec3(0.4, 0.52, 0.8) * pow(scia, 40.0) * (0.04 + 0.5 * brilla * smoothstep(0.0, 0.35, g.y + 0.12)) * notte * (1.0 - velatura);

	c = mix(c, vec3(0.9, 0.94, 0.96) * luce_acqua * (0.85 + 0.3 * r3), schiuma * 0.92);

	// --- foschia: in fondo il mare prende il colore dell'orizzonte in quella direzione
	vec3 basso = normalize(vec3(-V.x, 0.004, -V.z));
	float foschia = smoothstep(30.0, 900.0, lontano);
	foschia = max(pow(foschia, 0.75), smoothstep(700.0, 2200.0, lontano));
	foschia = max(foschia, velatura * smoothstep(8.0, 260.0, lontano) * 0.85);
	c = mix(c, colore_cielo(basso), foschia);
	ALBEDO = c;
}
