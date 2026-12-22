class_name Griglia
extends Container
## Carte in colonne uguali; quante colonne lo decide la larghezza (2 nel telefono, 3 o 4 nel pannello largo).

var larghezza_minima := 140.0  ## sotto questa misura si passa a una colonna in meno
var spazio := 10.0
var massimo := 4


func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_PASS


func colonne(larghezza: float) -> int:
	return clampi(int((larghezza + spazio) / (larghezza_minima + spazio)), 1, massimo)


func _notification(che: int) -> void:
	if che == NOTIFICATION_SORT_CHILDREN:
		_disponi()
	elif che == NOTIFICATION_RESIZED:
		update_minimum_size()


func _visibili() -> Array[Control]:
	var v: Array[Control] = []
	for f in get_children():
		if f is Control and f.visible and not f.top_level:
			v.append(f)
	return v


## Le altezze delle righe per una larghezza data
func _righe(figli: Array[Control], n: int) -> Array[float]:
	var alte: Array[float] = []
	for i in figli.size():
		if i % n == 0:
			alte.append(0.0)
		alte[-1] = maxf(alte[-1], figli[i].get_combined_minimum_size().y)
	return alte


func _disponi() -> void:
	var figli := _visibili()
	var n := colonne(size.x)
	var w := floorf((size.x - spazio * (n - 1)) / n)
	# prima la larghezza: le carte calcolano l'altezza da quella
	for f in figli:
		f.size.x = w
	var alte := _righe(figli, n)
	var y := 0.0
	for i in figli.size():
		var riga := i / n
		if i % n == 0 and riga > 0:
			y += alte[riga - 1] + spazio
		fit_child_in_rect(figli[i], Rect2((i % n) * (w + spazio), y, w, alte[riga]))
	update_minimum_size()


func _get_minimum_size() -> Vector2:
	var alte := _righe(_visibili(), colonne(size.x))
	var h := 0.0
	for a in alte:
		h += a
	return Vector2(0, h + spazio * maxi(0, alte.size() - 1))
