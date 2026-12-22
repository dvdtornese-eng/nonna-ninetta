class_name StanzeCasa
extends RefCounted
## La pianta della casa (misure di app-sorgenti/nonna-ninetta-3d/interni.py): tre stanze in fila lungo x,
## cantina | cucina | sala, con un arco in ciascun muro divisorio; porta e finestre a sud (+z).
## Coordinate locali della casa: y = 0 al pavimento.

const CANTINA := &"cantina"
const CUCINA := &"cucina"
const SALA := &"sala"
const ORDINE: Array[StringName] = [CANTINA, CUCINA, SALA]  ## da ovest a est
const PROFONDITA := 2.8  ## metà profondità delle stanze (z da -2,8 a 2,8)
const MURI_X := [-3.775, 3.775]  ## mezzeria dei muri divisori
## archi: x del muro, centro e mezza larghezza in z, altezza al colmo
const VARCHI := [
	{"da": CANTINA, "a": CUCINA, "x": -3.775, "z": 0.0, "mezzo": 0.65, "alto": 2.35},
	{"da": CUCINA, "a": SALA, "x": 3.775, "z": 0.0, "mezzo": 0.7, "alto": 2.55},
]
## spazio interno (x0, x1) e altezza del colmo della volta
const MISURE := {
	CANTINA: {"x0": -8.6, "x1": -3.95, "alto": 3.8},
	CUCINA: {"x0": -3.6, "x1": 3.6, "alto": 4.15},
	SALA: {"x0": 3.95, "x1": 9.4, "alto": 3.95},
}


## La stanza di un punto locale (nei muri divisori vale la metà più vicina)
static func di(p: Vector3) -> StringName:
	if p.x < MURI_X[0]:
		return CANTINA
	if p.x > MURI_X[1]:
		return SALA
	return CUCINA


## Il volume interno di una stanza, locale
static func volume(nome: StringName) -> AABB:
	var m: Dictionary = MISURE.get(nome, MISURE[CUCINA])
	return AABB(Vector3(m.x0, 0.0, -PROFONDITA), Vector3(m.x1 - m.x0, m.alto, PROFONDITA * 2.0))
