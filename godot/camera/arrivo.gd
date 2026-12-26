extends RefCounted
## L'arrivo alla masseria: la discesa dall'alto e la ripresa da ponente, con la nonna al pozzo, la masseria a sinistra,
## a destra il mare e il cielo. La ripresa resta finché lei non si muove e nessuno gira o ingrandisce la vista.
## Dove la parte libera è piccola (telefono) o stretta (iPad in piedi), dallo stesso posto si punta lei e si stringe.

const DURA_S := 5.0
const DA := Vector3(24.0, 20.0, 30.0)  ## da dove parte la discesa, rispetto a lei
## sul telefono si parte più vicini e dal lato da cui poi si guarda (ponente): da lontano aveva lei ridotta a un puntino
## di spalle, ed era il primo sguardo del gioco
const DA_PICCOLO := Vector3(-9.5, 5.5, 5.5)
const STRETTO_DA_SUBITO := 0.6  ## e col campo già stretto per questa parte: lei si vede dal primo fotogramma
const POSTO := Vector3(-9.0, 4.2, -1.0)
## col telefono in piedi da più in basso: stretti su di lei, dall'alto restavano solo le pietre per terra
const POSTO_IN_PIEDI := Vector3(-9.0, 2.9, -1.0)
const MIRA := Vector3(8.0, 2.2, 1.8)
const LATO_PICCOLO := 500.0  ## punti: con un lato della parte libera più corto di così si punta lei
const ALTA := 3.4  ## m che devono stare nella parte libera in altezza
const LARGA := 2.6  ## m che devono starci in larghezza
## col telefono in piedi si stringe un poco (lei non resti una figurina) senza perdere il cortile
const ALTA_IN_PIEDI := 2.9  ## col foglio di casa basso sotto i suoi piedi resta un poco di cortile
const LARGA_IN_PIEDI := 2.0
## telefono basso (nel sito, con le barre del Portale: 390x461) la striscia libera è di un centinaio di punti: si stringe
## ancora, lei dalla testa ai piedi e poco intorno
const ALTA_STRISCIOLINA := 2.0
const STRISCIOLINA := Vector2(130.0, 300.0)  ## punti liberi in altezza: sotto il primo tutta stretta, sopra il secondo no
const DI_LATO := 0.14  ## di quanta larghezza lei sta a destra del centro: a sinistra resta la masseria
const Veduta := preload("res://camera/veduta.gd")

var in_posa := false  ## si sta ancora sulla ripresa d'arrivo
var resta_s := 0.0  ## s di discesa che mancano
var _saltata := false  ## si è già aperta una ricetta: niente discesa dall'alto


## Da dove comincia la discesa per quella parte libera
static func da(libero: Rect2) -> Vector3:
	return DA_PICCOLO if libero.has_area() and minf(libero.size.x, libero.size.y) < LATO_PICCOLO else DA


## Quanto il campo è già stretto quando la discesa comincia (0 = quello dello schermo, 1 = quello della ripresa)
static func stretto_da(libero: Rect2) -> float:
	if not libero.has_area() or minf(libero.size.x, libero.size.y) >= LATO_PICCOLO:
		return 0.0
	return 1.0 if libero.size.y < STRISCIOLINA.y * 0.75 else STRETTO_DA_SUBITO


## La ripresa per quella parte libera: {posto, mira, campo}; campo 0 = quello normale
static func ripresa(libero: Rect2, schermo: Vector2, piedi: Vector3) -> Dictionary:
	if not libero.has_area() or minf(libero.size.x, libero.size.y) >= LATO_PICCOLO:
		return {"posto": POSTO, "mira": MIRA, "campo": 0.0}
	# in piedi anche quando lo schermo è poco più alto che largo, se la parte libera lo prende da un lato all'altro
	var in_piedi := libero.size.x < schermo.y * 0.75 or libero.size.x >= schermo.x - 1.0 and libero.size.x < LATO_PICCOLO
	var minima := ALTA
	if in_piedi:
		minima = lerpf(ALTA_STRISCIOLINA, ALTA_IN_PIEDI, clampf(inverse_lerp(STRISCIOLINA.x, STRISCIOLINA.y, libero.size.y), 0.0, 1.0))
	var alta := maxf(minima, (LARGA_IN_PIEDI if in_piedi else LARGA) * libero.size.y / libero.size.x)
	var mira := piedi + Vector3(0, minf(1.3, alta * 0.5), -DI_LATO * alta * libero.size.x / libero.size.y)
	var posto := POSTO_IN_PIEDI if in_piedi else POSTO
	var campo := Veduta.campo(alta, posto.distance_to(mira), libero.size.y / maxf(1.0, schermo.y))
	return {"posto": posto, "mira": mira, "campo": minf(campo, Veduta.CAMPO_MASSIMO)}


## Scendendo, dove guardare senza perderla: verso «mira», ma non più in là di quanto la parte libera la tenga dentro
static func tenendola(da: Vector3, testa: Vector3, mira: Vector3, libero: Rect2, schermo_alto: float, campo: float) -> Vector3:
	var a := testa - da
	var b := mira - da
	var lato := minf(libero.size.x, libero.size.y) / maxf(1.0, schermo_alto)
	var massimo := 0.8 * atan(lato * tan(deg_to_rad(campo) / 2.0))
	var angolo := a.angle_to(b)
	if angolo <= massimo or angolo < 0.001:
		return mira
	return da + a.normalized().slerp(b.normalized(), massimo / angolo) * b.length()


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
