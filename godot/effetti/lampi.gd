extends Node
## I lampi dei giorni di pioggia: un bagliore breve e raro (uno, con un richiamo più debole: mai a raffica) e poi il
## tuono, tanto più tardi quanto più è lontano. Nessun disegno in più: si alza per mezzo secondo la luminosità
## dell'immagine (`adjustment_brightness` dell'ambiente di fuori, che nessun altro tocca; l'interfaccia resta com'è).
## In casa si sente solo il tuono. Con il movimento ridotto niente lampi né tuoni.

const ATTESA_PRIMA := Vector2(7.0, 18.0)  ## s da quando comincia a piovere
const ATTESA := Vector2(28.0, 70.0)  ## s fra un lampo e l'altro
const DURATA := 0.55  ## s
const PICCO_GIORNO := 0.28  ## quanto si aggiunge alla luminosità (1 = il doppio)
const PICCO_NOTTE := 0.75  # oltre, la calce si brucia
const RITARDO := Vector2(0.4, 4.5)  ## s del tuono: vicino, lontano
const FORZA := Vector2(1.1, 0.45)  ## forza del tuono: vicino, lontano

var _caso := RandomNumberGenerator.new()  ## suo: non sposta le scelte del gioco (le prove fissano il seme)
var calmo := false
var in_casa := false
## l'ambiente da illuminare: di suo quello del mondo (le prove ne danno uno loro)
var aria: Environment

var _tra := -1.0  ## s al prossimo lampo; < 0 = non ancora deciso
var _da := -1.0  ## s dal lampo in corso; < 0 = nessuno
var _picco := 0.0


func _ready() -> void:
	process_priority = 10  # dopo il cielo


func _exit_tree() -> void:
	_spegni()


## La forma del bagliore nel tempo (0…1): sale di colpo, si spegne, un richiamo dopo 0,18 s
static func curva(t: float) -> float:
	if t < 0.0 or t >= DURATA:
		return 0.0
	var primo := exp(-maxf(0.0, t - 0.04) / 0.07) * minf(1.0, t / 0.02)
	var richiamo := 0.45 * smoothstep(0.17, 0.2, t) * exp(-maxf(0.0, t - 0.2) / 0.09)
	return minf(1.0, primo + richiamo)


func _process(delta: float) -> void:
	if calmo or Ambiente.tempo != &"pioggia":
		_tra = -1.0
		_spegni()
		return
	var dt := minf(delta, 0.05)
	if _da >= 0.0:
		_da += dt
		if _da >= DURATA:
			_spegni()
		else:
			_mostra()
	if _tra < 0.0:
		_tra = _caso.randf_range(ATTESA_PRIMA.x, ATTESA_PRIMA.y)
	_tra -= dt
	if _tra <= 0.0:
		lampo(_caso.randf())


## Un lampo adesso; `lontano` 0 = sopra la testa, 1 = all'orizzonte
func lampo(lontano: float) -> void:
	_tra = _caso.randf_range(ATTESA.x, ATTESA.y)
	if calmo:
		return
	if not in_casa:
		_da = 0.02  # subito acceso: anche con pochi fotogrammi il primo lo mostra
		_picco = lerpf(PICCO_NOTTE, PICCO_GIORNO, Ambiente.giorno_k) * lerpf(1.0, 0.5, lontano)
		_mostra()
	var tuoni: Node = Suoni.ambiente
	if tuoni != null and tuoni.has_method(&"tuono"):
		tuoni.call(&"tuono", lerpf(RITARDO.x, RITARDO.y, lontano), lerpf(FORZA.x, FORZA.y, lontano))


func _mostra() -> void:
	var a := _aria()
	if a != null:
		a.adjustment_brightness = 1.0 + (0.0 if in_casa else _picco * curva(_da))


func _spegni() -> void:
	if _da < 0.0:
		return
	_da = -1.0
	var a := _aria()
	if a != null:
		a.adjustment_brightness = 1.0


func _aria() -> Environment:
	if aria == null and is_inside_tree():
		aria = get_viewport().find_world_3d().environment
	return aria
