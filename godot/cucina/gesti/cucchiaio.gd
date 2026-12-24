extends "res://cucina/gesti/friggi.gd"
## Le pittule col cucchiaio: si porta l'impasto sopra l'olio caldo e a ogni punto nuovo ne cade un poco.
## La pentola e le bolle sono quelle della frittura; qui non si gira niente, si cala soltanto.

const RIPOSO := Vector3(0.12, 0.092, 0.14)  ## sull'orlo, davanti a destra: le pittule restano in vista

var _impasto: MeshInstance3D  ## il boccone sul cucchiaio
var _china := 0.0  ## quanto resta del colpo di polso


func prepara() -> void:
	super()
	istruzione = "Sull'olio: ogni tocco, una pittula"
	for n in _schiumarola.get_children():
		n.queue_free()
	var legno := Forme.legno()
	var coppa := Forme.pezzo(_schiumarola, Forme.tornio([Vector2(0.001, -0.012), Vector2(0.024, -0.009), Vector2(0.036, 0.006), Vector2(0.031, 0.007), Vector2(0.02, -0.001), Vector2(0.001, -0.003)], 24), legno)
	coppa.scale.z = 1.25
	var manico := Forme.pezzo(_schiumarola, Forme.lastra(0.018, 0.23, 0.015, 0.008, 0.005), legno, Vector3(0, 0.05, 0.137))
	manico.rotation.x = deg_to_rad(-24.0)
	_impasto = Forme.pezzo(_schiumarola, Cibo.maglia(&"pittula"), Forme.materiale(Color("eadcae"), 0.7), Vector3(0, 0.012, 0))
	_impasto.scale = Vector3.ONE * 0.85
	_schiumarola.position = RIPOSO


func _quanti() -> void:
	PEZZI = 9
	quale = &"pittula"


func _cala(p: Vector3) -> void:
	var prima := _posti.size()
	super(p)
	if _posti.size() == prima:
		return
	_china = 0.3
	suono(&"posa", 150)
	momento(&"posa", _posti[prima], 200)
	sbuffo(&"gocce", _posti[prima] + Vector3(0, 0.01, 0), Color("e8b424"))
	_giri[prima] = 1  # appena calata gonfia e prende colore
	_mm.set_instance_color(prima, _tinte[1])
	fatto = float(_posti.size()) / PEZZI
	istruzione = "Ancora, dove c'è posto" if fatto < 1.0 else "Eccole che gonfiano!"


func muovi(p: Vector3) -> void:
	dito = p
	if premuto:
		_cala(p)


## La destra tiene il cucchiaio per il manico
func _mani_al_lavoro(delta: float) -> void:
	var b := _schiumarola.basis
	impugna(1, _schiumarola.position + b * Vector3(0, 0.084, 0.212), b * -Vector3(0, 0.41, 0.91), Vector3(-1.0, -0.35, -0.15), delta, 22.0)


## Il dito finto va in tondo, ora largo ora stretto, finché ha calato tutto
func guida(t: float) -> Vector3:
	return Vector3(cos(t * 3.0), 0, sin(t * 3.0)) * (0.11 if fmod(t, 4.2) < 2.1 else 0.035) + Vector3(0, piano, 0)


func accenno(t: float) -> Vector3:
	return Vector3(cos(t * 3.5) * 0.09, piano, sin(t * 3.5) * 0.09)


func _muovi_attrezzo(delta: float) -> void:
	_china = maxf(0.0, _china - delta)
	_impasto.visible = _china <= 0.0 and _posti.size() < PEZZI
	var meta := Vector3(dito.x, 0.105, dito.z) if premuto else RIPOSO
	_schiumarola.position = _schiumarola.position.lerp(meta, 1.0 - exp(-delta * 14.0))
	_schiumarola.rotation.z = _china * 3.4
