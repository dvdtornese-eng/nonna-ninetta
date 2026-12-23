class_name Vista
extends VBoxContainer
## La base di ogni vista del pannello (casa, archivio, ricetta, cucina, fine, quaderno, proponi, mappa, impostazioni).
## L'interfaccia carica res://ui/viste/<nome>.tscn, la mette nel pannello che scorre e chiama mostra(argomento).

signal titolo_cambiato(titolo: String)

const ARIA := 16  ## punti fra un pezzo e l'altro
const ARIA_GIRATO := 8  ## col telefono girato la lista è alta un palmo: i pezzi stanno più stretti

## Quello che si legge nella barra del pannello
var titolo := "":
	set(nuovo):
		titolo = nuovo
		titolo_cambiato.emit(nuovo)


func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override(&"separation", ARIA)


## Girato il telefono si stringe (e rigirato si riallarga); chi ha scelto un'aria sua la tiene
func _notification(cosa: int) -> void:
	if cosa != NOTIFICATION_ENTER_TREE and cosa != NOTIFICATION_RESIZED:
		return
	var ora := get_theme_constant(&"separation")
	if ora == ARIA or ora == ARIA_GIRATO:
		var voluta := ARIA_GIRATO if Misure.corto(get_viewport_rect().size) else ARIA
		if ora != voluta:
			add_theme_constant_override(&"separation", voluta)


## Riempie la vista; `argomento` è la parte dell'indirizzo dopo la barra (lo slug della ricetta) o vuoto
func mostra(_argomento: String) -> void:
	pass


## Prima di andarsene: false per restare (per esempio mentre si chiede conferma)
func si_puo_uscire() -> bool:
	return true


## Toglie tutto il contenuto, per ridisegnare
func svuota() -> void:
	for figlio in get_children():
		remove_child(figlio)
		figlio.queue_free()
