extends RefCounted
## Le mani che accompagnano le parole: quando racconta e non ha niente da tenere (cammina, sta ferma) le braccia di
## «Dice1-3» si sommano a ciò che fa il resto del corpo, un gesto diverso a ogni pagina del fumetto.
## Dipende da: animazioni (gli strati). Chi decide se le mani sono libere è la nonna.

const Animazioni := preload("res://nonna/animazioni.gd")

const CLIP: Array[StringName] = [&"Dice1", &"Dice2", &"Dice3"]
const SINISTRE: Array[StringName] = [&"DiceS1", &"DiceS2"]  ## quando la destra lavora
const PESO := 0.9
const ENTRA_S := 0.45
const ESCE_S := 0.35

var clip: StringName = &""
var peso := 0.0
var _t := 0.0
var _prossima: StringName = &""
var _giro := 0


## A ogni pagina nuova del fumetto: il gesto seguente (mai due volte di fila lo stesso)
func pagina() -> void:
	_prossima = CLIP[_giro % CLIP.size()]
	_giro += 1


## Lo strato delle braccia: dopo il saluto (che riscrive gli strati) e prima di avanzare il miscelatore
func strato(dt: float, anim: Animazioni, parla: bool, sola_sinistra: bool = false) -> void:
	# il gesto cambia solo a mani giù: prima esce quello di prima, poi entra il nuovo
	var voluta := SINISTRE[_giro % SINISTRE.size()] if sola_sinistra else _prossima
	var cambia := voluta != clip
	peso = move_toward(peso, 1.0 if parla and not cambia else 0.0, dt / (ENTRA_S if parla and not cambia else ESCE_S))
	if cambia and peso <= 0.0:
		clip = voluta
		_t = 0.0
	if peso <= 0.0 or not anim.clip.has(clip):
		return
	_t = fposmod(_t + dt, maxf(0.1, anim.durata(clip)))
	var w := peso * peso * (3.0 - 2.0 * peso)
	anim.strati.append({"nome": clip, "t": _t, "peso": w * PESO, "alto": true})


## Dopo un salto (o una prova): le mani ripartono da giù
func scorda() -> void:
	peso = 0.0
	_t = 0.0
