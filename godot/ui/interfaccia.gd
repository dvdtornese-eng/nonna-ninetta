extends Control
## L'interfaccia. PROVVISORIA: solo i nomi concordati.


func _enter_tree() -> void:
	Gioco.interfaccia = self


## Apre una vista: casa, archivio, ricetta, cucina, fine, quaderno, proponi, mappa, impostazioni
func apri(_vista: StringName, _slug: String = "") -> void:
	pass


## La vista aperta adesso
func vista() -> StringName:
	return &"casa"


## Una scritta breve che compare e se ne va
func avviso(_testo: String) -> void:
	pass


## Il rettangolo dello schermo lasciato libero dal pannello, in punti dell'interfaccia
func libero() -> Rect2:
	return get_viewport_rect()
