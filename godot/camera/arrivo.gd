extends RefCounted
## L'arrivo alla masseria: la discesa dall'alto e la ripresa da ponente, con la nonna al pozzo, la masseria a sinistra,
## a destra il mare e il cielo. La ripresa resta finché lei non si muove e nessuno gira o ingrandisce la vista.

const DURA_S := 5.0
const DA := Vector3(24.0, 20.0, 30.0)  ## da dove parte la discesa, rispetto a lei
const POSTO := Vector3(-9.0, 4.2, -1.0)
const MIRA := Vector3(8.0, 2.2, 1.8)
const MIRA_STRETTA := Vector3(8.0, 2.2, -0.9)  ## sul telefono si gira verso la masseria: portale, finestre e lei a destra

var in_posa := false  ## si sta ancora sulla ripresa d'arrivo
var resta_s := 0.0  ## s di discesa che mancano
var _saltata := false  ## si è già aperta una ricetta: niente discesa dall'alto


## vero se si può cominciare (chi ha già aperto una ricetta vuole vedere lei subito)
func comincia() -> bool:
	if _saltata:
		return false
	in_posa = true
	return true


func scendi() -> void:
	resta_s = DURA_S


## si lascia la ripresa e la discesa; vero se si stava ancora scendendo
func chiudi(per_sempre: bool = false) -> bool:
	var scendeva := resta_s > 0.0
	_saltata = _saltata or per_sempre
	in_posa = false
	resta_s = 0.0
	return scendeva


## un fotogramma di discesa: rende quanta strada è fatta, da 0 a 1
func avanza(dt: float) -> float:
	resta_s = maxf(0.0, resta_s - dt)
	var u := 1.0 - resta_s / DURA_S
	return u * u * (3.0 - 2.0 * u)


## vale solo al pozzo, ferma, con la vista non toccata: al primo cambio si lascia per sempre
func vale(nonna: Nonna, intatta: bool) -> bool:
	if in_posa:
		in_posa = intatta and not nonna.dentro and not nonna.in_cammino and nonna.luogo == &"pozzo"
	return in_posa
