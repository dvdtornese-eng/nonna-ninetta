class_name GestoMani
extends Node3D
## La base di un gesto. Il dito arriva come punti sul piano di lavoro (coordinate del gesto, y = `piano`):
## chi gioca col dito, col mouse o dalla tastiera passa sempre da premi/muovi/rilascia.
## Non ci sono errori: ogni movimento o fa avanzare o non fa niente.

var passo: Dictionary = {}
var calmo := false
var fatto := 0.0  ## avanzamento 0…1
var premuto := false
var dito := Vector3.ZERO
var piano := 0.02  ## quota del piano su cui scorre il dito
var centro := Vector3(0, 0.03, 0)  ## dove guarda la camera
var raggio := 0.24  ## metà larghezza da tenere in vista
var alto := 0.2  ## metà altezza
var elevazione := 52.0  ## gradi della camera sopra il piano
var istruzione := ""
var _suonato: Dictionary = {}


## Costruisce gli oggetti
func prepara() -> void:
	pass


## La tavola sotto il gesto: nella scena di ripiego c'è già un tavolo, a casa c'è la spianatoia
func premi(p: Vector3) -> void:
	premuto = true
	dito = p


func muovi(p: Vector3) -> void:
	dito = p


func rilascia() -> void:
	premuto = false


## Il dito finto della tastiera: dove sta dopo `t` secondi di tasto tenuto giù
func guida(t: float) -> Vector3:
	return Vector3(cos(t * 4.0) * 0.08, piano, sin(t * 4.0) * 0.06)


func avanza(quanto: float) -> void:
	fatto = clampf(fatto + quanto, 0.0, 1.0)


## Un suono del gioco, al massimo ogni `ms` (i nomi nuovi tacciono finché il reparto suono non li aggiunge)
func suono(nome: StringName, ms: int = 250) -> void:
	var ora := Time.get_ticks_msec()
	if ora - int(_suonato.get(nome, -100000)) < ms:
		return
	_suonato[nome] = ora
	Suoni.effetto(nome)


## Annuncia un momento del gesto: effetti e suoni del gioco ascoltano `Eventi.gesto`
func momento(nome: StringName, p: Vector3, ms: int = 300) -> void:
	var ora := Time.get_ticks_msec()
	if ora - int(_suonato.get(nome, -100000)) < ms or not is_inside_tree():
		return
	_suonato[nome] = ora
	Eventi.gesto.emit(nome, to_global(p))


func vibra(ms: int = 15) -> void:
	if not calmo:
		Ponte.vibra(ms)


## Il testo del passo, per scegliere ortaggio o liquido (non si inventa niente: si legge)
func testo_passo() -> String:
	return str(passo.get("testo", "")).to_lower()


func ha_parola(parole: Array) -> bool:
	var t := testo_passo()
	for p: String in parole:
		if t.contains(p):
			return true
	return false
