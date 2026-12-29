class_name StanzeCasa
extends RefCounted
## La pianta della casa (misure di app-sorgenti/nonna-ninetta-3d/interni.py): tre stanze in fila lungo x,
## cantina | cucina | sala, con un arco in ciascun muro divisorio; porta e finestre a sud (+z).
## Coordinate locali della casa: y = 0 al pavimento.

const Pulizia := preload("res://casa/pulizia.gd")  ## per percorso: la legge anche l'importatore del modello
## il forno vecchio nel guscio (mattoni piatti): questi triangoli non si tengono, al loro posto c'è interni-forno.glb
const VECCHIO_FORNO := AABB(Vector3(-3.575, 0.015, -2.77), Vector3(1.735, 1.71, 1.75))
## i due triangoli di pavimento nel vano della porta: presi per muro, mostravano l'intonaco stirato a strisce.
## Al loro posto c'è la pietra della soglia (casa.gd)
const VECCHIA_SOGLIA := AABB(Vector3(-0.75, -0.02, 2.81), Vector3(1.5, 0.04, 0.5))
const SCARTATO := 255  ## in `prepara_guscio`: il triangolo non si disegna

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


## Per il guscio (una maglia sola): di ogni triangolo il posto in ORDINE della sua stanza (o SCARTATO), di ogni punto il
## tipo di muro. È lento ma non cambia mai: lo fa l'importatore (mondo/terra/banco_importa.gd) e resta nel modello.
static func prepara_guscio(v: PackedVector3Array, ind: PackedInt32Array, t: Transform3D) -> Dictionary:
	var rovinati := Pulizia.da_togliere(v, ind, t)  # gli oggetti minuti che rifà dettagli.gd
	var stanze := PackedByteArray()
	@warning_ignore("integer_division")
	stanze.resize(ind.size() / 3)
	for i in range(0, ind.size(), 3):
		var c := t * ((v[ind[i]] + v[ind[i + 1]] + v[ind[i + 2]]) / 3.0)
		@warning_ignore("integer_division")
		var n := i / 3
		stanze[n] = SCARTATO if VECCHIO_FORNO.has_point(c) or VECCHIA_SOGLIA.has_point(c) or rovinati.has(n) else ORDINE.find(di(c))
	var tipi := PackedByteArray()
	tipi.resize(v.size())
	var muri := Pulizia.tipi_muro(v, ind, t)
	for i in v.size():
		tipi[i] = int(muri[i].x)
	return {"chiave": chiave_guscio(v.size(), ind.size()), "stanze": stanze, "tipi": tipi}


## Se cambiano le scatole di ciò che si toglie (o il modello), ciò che sta nel modello non vale più
static func chiave_guscio(punti: int, indici: int) -> int:
	return hash([Pulizia.SCATOLE, VECCHIO_FORNO, VECCHIA_SOGLIA, punti, indici])
