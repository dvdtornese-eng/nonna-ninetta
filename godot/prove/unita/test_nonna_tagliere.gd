extends GutTest
## Sul tagliere sta ciò che il passo dice di tagliare (collaudo del 24/12: «trita le mandorle» e la nonna affettava
## zucchine). Le zucchine del modello tornano se il passo le vuole, se non lo dice o quando si lascia la cucina.

const DT := 1.0 / 60.0

var nonna: Nonna


func before_each() -> void:
	nonna = (load("res://nonna/nonna.tscn") as PackedScene).instantiate()
	add_child(nonna)
	nonna.set_process(false)
	nonna.giro(false)


func after_each() -> void:
	nonna.free()


func _passo(testo: String, azione := "cut") -> void:
	Eventi.passo_ricetta.emit("prova", 0, {"stazione": "tagliere", "azione": azione, "testo": testo})


func _avanti(secondi: float) -> void:
	for i in int(secondi / DT):
		nonna.passo_mondo(DT)


func _zucchina() -> bool:
	return (nonna._oggetti.nodo("og_zucchina") as Node3D).is_visible_in_tree()


func _mucchio() -> Node3D:
	return nonna._oggetti._mucchio


func test_le_mandorle_non_sono_zucchine() -> void:
	nonna.salta(&"tagliere", &"cut")
	_passo("Trita finemente le mandorle.")
	_avanti(4.0)
	assert_false(_zucchina(), "le zucchine non ci sono")
	assert_false((nonna._oggetti.nodo("og_ciotola") as Node3D).is_visible_in_tree(), "né le rondelle nella ciotola")
	assert_true(_mucchio() != null and _mucchio().is_visible_in_tree(), "c'è il mucchietto")
	assert_eq(nonna._oggetti.sul, &"mandorle")


func test_le_zucchine_restano_e_tornano() -> void:
	nonna.salta(&"tagliere", &"cut")
	_passo("Affetta le zucchine a rondelle.")
	_avanti(1.0)
	assert_true(_zucchina(), "le zucchine del modello")
	assert_null(_mucchio())
	_passo("Trita il prezzemolo.")
	_avanti(1.0)
	assert_false(_zucchina())
	Eventi.vista_cambiata.emit(&"casa", "")
	_avanti(1.0)
	assert_true(_zucchina(), "lasciata la cucina tornano le zucchine")
	assert_false(_mucchio().visible)
