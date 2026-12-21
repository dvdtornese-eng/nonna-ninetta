extends Node
## Quattro canali indipendenti: musica, ambiente, effetti, voce. PROVVISORIO: solo i nomi concordati.

signal cambiati()

var canali := {"musica": {"on": false, "vol": 0.6, "modo": "auto"}, "ambiente": {"on": false, "vol": 0.5}, "effetti": {"on": true, "vol": 0.6}, "voce": {"on": false, "vol": 1.0, "velocita": 0.95}}


func effetto(_nome: StringName) -> void:
	pass


func parla(_testo: String) -> void:
	pass


func zitta() -> void:
	pass


func sta_parlando() -> bool:
	return false


## Quanto è aperta la bocca adesso, 0…1 (dal volume della voce)
func bocca() -> float:
	return 0.0


func imposta(_canale: String, _chiave: String, _valore: Variant) -> void:
	pass
