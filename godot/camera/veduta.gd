extends RefCounted
## Quanto mondo deve stare nella parte libera dello schermo. Sul telefono resta una striscia (circa 330 punti fra la barra
## e il foglio): con l'inquadratura degli schermi grandi lei la riempie, e il fumetto le finisce addosso. Lì il campo
## si allarga (la camera non si sposta, quindi niente muri nuovi) finché ci stanno ALTA metri, con la testa un po' più
## in basso per lasciare al fumetto il posto sopra.

const PICCOLA := 500.0  ## punti: una parte libera alta meno di così è una striscia
const ALTA := 1.8  ## m che ci devono stare, alla distanza della testa
const TESTA_IN := 0.45  ## dove cade la testa nella striscia (0 = bordo alto)
const CAMPO_MASSIMO := 84.0  ## gradi su tutto lo schermo (la striscia ne vede meno della metà: niente distorsioni)
## dove la striscia vuole altro: al pozzo la conca dell'acqua sta per terra davanti a lei
const ALTA_AL := {&"pozzo": 2.6}
## la camera del luogo sulla striscia, rispetto alla nonna: al pozzo più alta e girata, perché la conca non stia sotto il
## foglio; alla dispensa dall'altro lato, perché da vicino lei usciva di lato e davanti c'era solo il formaggio
const POSTO_AL := {&"pozzo": Vector3(3.3, 3.0, -0.5), &"dispensa": Vector3(-0.4, 1.7, -1.8)}


static func striscia(libero: Rect2) -> bool:
	return libero.has_area() and libero.size.y < PICCOLA


## il campo visivo (gradi, su tutto lo schermo) con cui nella parte libera stanno «alta» metri a quella distanza;
## «quota» è la parte di altezza dello schermo lasciata libera
static func campo(alta: float, distanza: float, quota: float) -> float:
	return rad_to_deg(2.0 * atan(alta / (2.0 * maxf(0.5, distanza) * maxf(0.2, quota))))
