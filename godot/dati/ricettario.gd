extends Node
## Il ricettario e i dati di chi gioca (API ricettario.php). PROVVISORIO: solo i nomi concordati.

signal caricato()  ## ricette pronte o aggiornate
signal mio_cambiato()  ## preferite, salvate, preparate, scoperte

var ricette: Array = []  ## le schede intere, in ordine di titolo
var categorie: Array = []
var rete: StringName = &"attesa"  ## attesa, ok, cache, errore
var account := false
var redazione := false
var mio := {"preferite": [], "salvate": [], "viste": [], "preparate": [], "cronologia": [], "scoperte": []}


func carica() -> void:
	pass


func ricetta(slug: String) -> Dictionary:
	for r: Dictionary in ricette:
		if r.slug == slug:
			return r
	return {}


## Segna una ricetta: stato = preferita, salvata, vista, preparata
func segna(_slug: String, _stato: String, _attivo: bool) -> void:
	pass


## Un luogo o una festa incontrati (vanno nel quaderno)
func scopri(_tipo: String, _chiave: String) -> void:
	pass


## Chiede alla nonna: rende {testo, ia: bool, ricette: [slug]}; senza IA cerca nel ricettario
func chiedi(_domanda: String, _slug: String = "") -> Dictionary:
	return {}
