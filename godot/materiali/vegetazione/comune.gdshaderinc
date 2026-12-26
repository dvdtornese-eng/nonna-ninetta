// Parti comuni agli shader del verde: vento per specie, stagioni, pioggia e passaggio fra i livelli di dettaglio.
// Il vento viene dai globali di `Ambiente`: direzione sul piano, lunga quanto è forte (0,2…0,9).
global uniform vec3 vento;
global uniform float tempo_mondo;
global uniform float ora_giorno;

uniform float bagnato = 0.0; // 0 asciutto, 1 sotto la pioggia
uniform float quiete = 1.0; // Preferenze.calmo(): il vento si smorza

// scostamento nel mondo (metri) di un punto di una pianta: `base` il piede, `p` il punto, `peso` 0 al piede/tronco → 1 in cima.
// La chioma dondola piano tutta insieme, i rami tremano per zone, la foglia vibra veloce: tre ampiezze diverse.
vec3 soffio(vec3 base, vec3 p, float peso, float chioma, float ramo, float foglia) {
	float forza = length(vento) * quiete;
	vec3 verso = forza > 0.001 ? normalize(vento) : vec3(1.0, 0.0, 0.0);
	float fase = dot(base.xz, vec2(0.37, 0.23));
	float raffica = 0.6 * sin(tempo_mondo * 1.1 + fase) + 0.4 * sin(tempo_mondo * 0.47 + fase * 2.3 + dot(p.xz, vec2(0.11, 0.07)));
	vec3 s = verso * forza * (0.45 + 0.55 * raffica) * chioma;
	float fr = dot(p, vec3(1.9, 1.3, 2.3));
	s += vec3(sin(tempo_mondo * 2.4 + fr), 0.4 * sin(tempo_mondo * 2.0 + fr * 1.4), cos(tempo_mondo * 2.1 + fr)) * ramo * forza;
	float ff = dot(p, vec3(11.0, 7.0, 13.0));
	s += vec3(0.7, 0.55, 0.5) * sin(tempo_mondo * 7.5 + ff) * foglia * (0.35 + forza);
	return s * peso * quiete;
}

// quanto riflette il verde. Godot al taglio porta il riflesso a 49,5·0,16·SPECULAR²: con 0,1 è l'8 per cento, con 0,35
// tutto, e al tramonto in controluce erba e foglie diventavano bianche
const float RIFLESSO = 0.1;

// rumore fisso sullo schermo: chi fra due livelli di dettaglio disegna quel punto
float ign(vec2 p) {
	return fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715))));
}

// pioggia: tutto più scuro e più lucido
vec3 bagna_colore(vec3 c) {
	return c * mix(1.0, 0.66, bagnato);
}
