extends RefCounted
## Quello che il modello di fico, mandorlo e melograno non ha: i frutti appesi fra le foglie (fichi e mandorle
## d'estate) e i fiori scarlatti del melograno in primavera. Si appendono alle carte della chioma stessa, così
## nessuno resta per aria; il colore sta nel vertice (materiali/vegetazione/colore.gdshader).

const C := preload("res://mondo/verde/costruttore.gd")

const QUANTI := {"fico_frutti": 40, "mandorlo_frutti": 30, "melograno_fiori": 46}
const SOTTO := 0.07 ## m: quanto sotto il centro della carta pende il frutto


## → la maglia nelle coordinate della chioma `foglie` (carte di quattro vertici)
static func appesi(cosa: String, foglie: Mesh) -> ArrayMesh:
	var v: PackedVector3Array = foglie.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	@warning_ignore("integer_division")
	var carte := v.size() / 4
	var centro := Vector3.ZERO
	for p in v:
		centro += p / v.size()
	var caso := RandomNumberGenerator.new()
	caso.seed = cosa.length() * 7 + 3
	var st := C.new()
	for k: int in QUANTI[cosa]:
		var c := (k * 37 + caso.randi_range(0, 5)) % carte
		var p := (v[c * 4] + v[c * 4 + 1] + v[c * 4 + 2] + v[c * 4 + 3]) * 0.25
		var fuori := (p - centro).normalized()
		p += fuori * caso.randf_range(0.03, 0.1) - Vector3(0, SOTTO * caso.randf_range(0.5, 1.5), 0)
		match cosa:
			"fico_frutti": # viola e verdi, a goccia
				var maturo := Color(0.34, 0.14, 0.3) if caso.randf() < 0.55 else Color(0.5, 0.56, 0.2)
				st.palla(p, Vector3(0.042, 0.056, 0.042), 2, 5, maturo.darkened(0.15), maturo.lightened(0.1))
			"mandorlo_frutti": # malli verde grigio
				st.palla(p, Vector3(0.022, 0.036, 0.016), 2, 4, Color(0.55, 0.62, 0.42), Color(0.66, 0.7, 0.5))
			_: # fiori scarlatti a coppetta
				st.palla(p + Vector3(0, SOTTO, 0), Vector3(0.024, 0.032, 0.024), 2, 5, Color(0.8, 0.16, 0.05), Color(1.0, 0.38, 0.08))
	return st.maglia()
