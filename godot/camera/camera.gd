class_name CameraNonna
extends Camera3D
## La camera che segue la nonna. PROVVISORIA: guarda la nonna da un punto fisso. La scrive la parte «nonna».


func _enter_tree() -> void:
	Gioco.camera = self


## Ferma la camera in un punto (prove); fissa(false) la libera
func fissa(si: bool, da: Vector3 = Vector3.ZERO, verso: Vector3 = Vector3.ZERO, campo: float = 0.0) -> void:
	if si:
		look_at_from_position(da, verso)
		if campo > 0.0:
			fov = campo


## Il riquadro libero dello schermo (senza pannello): la nonna ci sta al centro
func inquadra_libero(_rettangolo: Rect2) -> void:
	pass


## «Solo nonna»: torna davanti a lei, un po' più vicina
func inquadra() -> void:
	pass


## Dove cade sullo schermo un punto poco sopra la testa della nonna, in punti dell'interfaccia; INF se non si vede
func punto_fumetto() -> Vector2:
	return Vector2.INF
