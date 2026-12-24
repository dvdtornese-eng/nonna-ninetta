extends RefCounted
## Quello che fa viva una mano in posa: le dita che stringono e mollano e il polso che segue il dito, ognuno con la
## sua molla poco smorzata (un piccolo ritorno elastico). Tre numeri per mano: niente ossa da muovere per fotogramma.

const RIGIDA := 190.0  ## 1/s²
const SMORZA := 13.0  ## 1/s: un rimbalzo piccolo e via
const PASSO_S := 1.0 / 60.0
const DELTA_MAX := 0.1  ## un fotogramma lunghissimo non fa volare la mano
const PIEGA_PER_MS := 0.42  ## radianti di polso per ogni metro al secondo del dito
const CORSA_MAX := 0.42  ## m/s oltre i quali il polso non si piega di più

var stretta := 0.0  ## 0 in posa, 1 strette
var piega := Vector2.ZERO  ## radianti: x di lato, y avanti e indietro
var _v_stretta := 0.0
var _v_piega := Vector2.ZERO
var _da := Vector3.INF


## Un fotogramma: la mano va verso `dove` e le dita vogliono stringere `voglia` (0…1)
func passo(dove: Vector3, voglia: float, delta: float) -> void:
	var dt := minf(delta, DELTA_MAX)
	if dt <= 0.0:
		return
	var corsa := Vector3.ZERO if _da == Vector3.INF else (dove - _da) / maxf(delta, PASSO_S)
	_da = dove
	var meta := Vector2(corsa.x, corsa.z).limit_length(CORSA_MAX) * PIEGA_PER_MS
	var passi := ceili(dt / PASSO_S)
	var h := dt / passi
	for i in passi:
		_v_stretta += ((voglia - stretta) * RIGIDA - _v_stretta * SMORZA) * h
		stretta += _v_stretta * h
		_v_piega += ((meta - piega) * RIGIDA - _v_piega * SMORZA) * h
		piega += _v_piega * h


## La base della mano libera col polso che segue: le dita vanno avanti nel verso del movimento
func piegata(base: Basis) -> Basis:
	return Basis(Vector3.UP, -piega.x) * Basis(Vector3.RIGHT, piega.y) * base


## La mano su un manico ruota solo attorno al manico, così la presa non si apre
func attorno(base: Basis, asse: Vector3) -> Basis:
	return Basis(asse.normalized(), (piega.x + piega.y) * 0.5) * base
