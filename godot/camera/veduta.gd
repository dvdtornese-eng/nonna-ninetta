extends RefCounted
## Quanto mondo deve stare nella parte libera dello schermo. Sul telefono resta una striscia (circa 330 punti fra la barra
## e il foglio): con l'inquadratura degli schermi grandi lei la riempie, e il fumetto le finisce addosso. Lì il campo
## si allarga (la camera non si sposta, quindi niente muri nuovi) finché ci stanno ALTA metri, con la testa un po' più
## in basso per lasciare al fumetto il posto sopra.

const PICCOLA := 500.0  ## punti: una parte libera alta meno di così è una striscia
const STRETTA := 660.0  ## col foglio di casa basso un telefono alto passa i 500: stretto com'è, resta una striscia
const ALTA := 1.8  ## m che ci devono stare, alla distanza della testa
const TESTA_IN := 0.45  ## dove cade la testa nella striscia (0 = bordo alto)
## schermo largo: al focolare e al forno la camera le sta vicina e col campo di sempre restava senza piedi e con la testa sotto
## la barra. Quanti metri di altezza ci devono stare, alla distanza della testa
const ALTA_LARGA_AL := {&"focolare": 2.15, &"forno": 2.45}
const CAMPO_MASSIMO := 84.0  ## gradi su tutto lo schermo (la striscia ne vede meno della metà: niente distorsioni)
## col telefono girato la parte libera è bassa ma larga: il fumetto si arrangia di lato e lei deve starci dalla testa ai
## piedi (con le misure della striscia in piedi restava tagliata alle ginocchia)
const ALTA_GIRATO := 2.4  ## m
const TESTA_IN_GIRATO := 0.38  ## sopra resta il posto per un fumetto di due righe
## dove la striscia vuole altro: al pozzo la conca dell'acqua sta per terra davanti a lei, all'orto lavora chinata
const ALTA_AL := {&"pozzo": 2.45, &"orto": 2.4}
## e la testa più in su, perché sotto ci stiano le cose per terra
const TESTA_IN_AL := {&"pozzo": 0.37}
## la camera del luogo sulla striscia, rispetto alla nonna: al pozzo da poco più a sud, sennò il puteale le copriva
## le gambe, e non troppo alta, sennò lei diventa una figurina; alla dispensa dall'altro lato, perché da vicino lei
## usciva di lato e davanti c'era solo il formaggio
## schermo in piedi col foglio giù (la parte libera è più alta che larga): in dispensa la camera di luoghi.gd le stava
## addosso, testa sotto i tasti e braccio a tutto schermo
const POSTO_IN_PIEDI := {&"dispensa": Vector3(-0.4, 1.7, -1.8)}
const POSTO_AL := {&"pozzo": Vector3(3.0, 2.3, 0.45), &"dispensa": Vector3(-0.4, 1.7, -1.8)}
## la camera del luogo scelta qui al posto di quella di luoghi.gd, su ogni schermo: al focolare lo stipite del camino
## copriva la pentola e un terzo della vista. Di fianco: da dietro di lei si vedeva solo la schiena (né viso né mani).
## All'orto la camera stava dentro le porche guardando il muro: dell'orto non si vedeva niente. Da sud-ovest: lei di
## tre quarti e il cesto di fianco (da sud lo copriva lei e la cicoria colta spariva nel niente)
## Al forno da più indietro: da vicino lei riempiva la vista e la bocca del forno restava tagliata
const POSTO := {&"focolare": Vector3(1.9, 1.75, 0.55), &"orto": Vector3(-1.8, 2.05, 2.4), &"tagliere": Vector3(0.45, 2.15, -1.6),
	&"forno": Vector3(2.3, 1.8, -0.55)}
## di quanto lo sguardo va oltre la testa, verso il mobile del gesto (m, nel mondo): al forno verso la bocca
const VERSO := {&"forno": Vector3(-0.1, 0, -0.35)}
## iPad in piedi: accanto alla colonna resta una fetta alta e stretta, e con il campo normale lei la riempie
const LARGA_COLONNA := 1.5  ## m che devono starci in larghezza, alla distanza della testa
## e la testa quasi a metà: con la camera più in giù mezza fetta era pavimento, sopra ci stanno archi, volte e cielo
const TESTA_IN_COLONNA := 0.45
## la camera del luogo accanto alla colonna: in dispensa da vicino c'erano solo lei e il forno
## e in sala da quella di sempre c'era una sedia enorme in primo piano: di fianco al tavolo si vedono lei e il piatto
const POSTO_IN_COLONNA := {&"dispensa": Vector3(-0.4, 1.7, -1.8), &"sala": Vector3(2.5, 2.2, 0.2)}


## quanti metri di altezza ci devono stare sulla striscia, in quel luogo («» = camminando)
static func alta(dove: StringName, schermo: Vector2) -> float:
	return maxf(ALTA_AL.get(dove, ALTA), ALTA_GIRATO if schermo.x > schermo.y else ALTA)


## dove cade la testa nella striscia (0 = bordo alto)
static func testa_in(dove: StringName, schermo: Vector2) -> float:
	return TESTA_IN_GIRATO if schermo.x > schermo.y else float(TESTA_IN_AL.get(dove, TESTA_IN))


static func colonna(libero: Rect2, schermo: Vector2) -> bool:
	return schermo.x < schermo.y and libero.has_area() and libero.size.x < mini(int(PICCOLA), int(schermo.x)) and not striscia(libero)


static func striscia(libero: Rect2) -> bool:
	return libero.has_area() and (libero.size.y < PICCOLA or (libero.size.x < PICCOLA and libero.size.y < STRETTA))


## il campo visivo (gradi, su tutto lo schermo) con cui nella parte libera stanno «alta» metri a quella distanza;
## «quota» è la parte di altezza dello schermo lasciata libera
static func campo(alta: float, distanza: float, quota: float) -> float:
	return rad_to_deg(2.0 * atan(alta / (2.0 * maxf(0.5, distanza) * maxf(0.2, quota))))
