class_name Nonna
extends Node3D
## La nonna: dove sta, dove va, che gesto fa, che cosa dice. PROVVISORIA: solo i nomi concordati e il modello fermo.
## Dipende da: Quote, Ambiente, Eventi, Preferenze.

var luogo: StringName = &"pozzo"
var atto: StringName = &"water"
var dentro := false
var in_cammino := false
var stato: StringName = &"AttivitaQuotidiana"


func _enter_tree() -> void:
	Gioco.nonna = self


## Manda la nonna in un luogo a fare un atto (vuoto = quello del luogo). Se ha le mani occupate prima finisce.
func vai_a(_luogo: StringName, _atto: StringName = &"") -> void:
	pass


## Compare subito nel luogo (movimento ridotto, prove)
func salta(_luogo: StringName, _atto: StringName = &"") -> void:
	pass


## I luoghi dove può andare
func luoghi() -> Array[StringName]:
	return []


## Dice un testo nel fumetto (e con la voce); opzioni: stato, perche, dopo (Callable)
func di(_testo: String, _opzioni: Dictionary = {}) -> void:
	pass


func sta_parlando() -> bool:
	return false


## Finisce la pagina del fumetto o passa alla prossima
func salta_battuta() -> void:
	pass


func pensa(_testo: String = "Fammi pensare") -> void:
	pass


## Cambia stato secondo la tabella dei passaggi; false se non si può
func vai_stato(_nuovo: StringName, _perche: String = "") -> bool:
	return false


## Il saluto dell'arrivo (ora, stagione, tempo, festa: vedi nonna.js saluto())
func saluto_arrivo(_contesto: Dictionary) -> void:
	pass


## Il tocco di chi gioca: prima saluta, poi cambia posto
func tocco() -> void:
	pass


func saluta() -> void:
	pass


## Va in un altro luogo scelto da lei; rende quale (vuoto se non può)
func cambia() -> StringName:
	return &""


## Si volta verso chi gioca per qualche secondo
func guarda_chi_gioca() -> void:
	pass


## Qualcuno ha toccato o scritto: non è più sola (sveglia dal riposo)
func attivita() -> void:
	pass


## Il giro della masseria acceso o spento
func giro(_si: bool) -> void:
	pass


## Ferma la nonna su un istante di una clip (prove); nome vuoto la libera
func forza_clip(_nome: StringName, _tempo: float = 0.0) -> void:
	pass


func testa() -> Vector3:
	return global_position + Vector3(0, 1.5, 0)
