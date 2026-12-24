extends "res://cucina/gesti/friggi.gd"
## Scaldare l'olio (e basta): niente da girare. Tenendo giù il dito la mano sventola il fuoco col ventaglio di
## paglia, le fiamme si alzano e l'olio comincia a muoversi; quando è caldo una briciola d'impasto lo fa cantare.

const DURA_S := 5.0
const RIPOSO := Vector3(0.155, 0.02, 0.165)  ## dove sta il ventaglio, davanti a destra della pentola

var _ventaglio := Node3D.new()
var _briciola: MeshInstance3D
var _tempo := 0.0
var _pronto := false


func prepara() -> void:
	super()
	tieni_fermo = true
	istruzione = "Tieni premuto: sventola il fuoco"
	raggio = 0.245
	centro.x = 0.025
	_schiumarola.queue_free()
	_schiumarola = _ventaglio  # la frittura muove la schiumarola: qui al suo posto c'è il ventaglio
	add_child(_ventaglio)
	var paglia := Forme.materiale(Color("c9a35a"), 0.85)
	paglia.cull_mode = BaseMaterial3D.CULL_DISABLED
	var scura := Forme.materiale(Color("8d6a30"), 0.85)
	# il ventaglio di paglia intrecciata: quadrato, a scacchi (coi cerchi concentrici pareva un bersaglio)
	Forme.pezzo(_ventaglio, Forme.lastra(0.128, 0.112, 0.004, 0.014, 0.0015), paglia, Vector3(0, 0.002, 0.004))
	var filo := Forme.lastra(0.019, 0.0028, 0.0014, 0.001, 0.0003)  # un filo di paglia
	var st := SurfaceTool.new()
	for i in 6:
		for j in 5:  # a canestro: un quadretto coi fili per il lungo, quello accanto per il largo
			var giro := Basis(Vector3.UP, PI / 2.0 if (i + j) % 2 == 0 else 0.0)
			var meta := Vector3((i - 2.5) * 0.02, 0.0046, (j - 2.0) * 0.02 + 0.004)
			for k in 3:
				st.append_from(filo, 0, Transform3D(giro, meta + giro * Vector3(0, 0, (k - 1) * 0.006)))
	Forme.pezzo(_ventaglio, st.commit(), scura)
	Forme.pezzo(_ventaglio, Forme.lastra(0.02, 0.11, 0.017, 0.009, 0.006), Forme.legno(false), Vector3(0, 0.004, 0.115))
	_ventaglio.position = RIPOSO
	_ventaglio.rotation = Vector3(0.22, 0.6, 0.0)
	_briciola = Forme.pezzo(self, Cibo.maglia(&"pittula"), Forme.materiale(Color("eadcae"), 0.7), Vector3(-0.03, 0.043, 0.02))
	_briciola.scale = Vector3.ONE * 0.32
	_briciola.visible = false
	_fumo.emitting = false


func premi(p: Vector3) -> void:
	premuto = true
	dito = p


func muovi(p: Vector3) -> void:
	dito = p


func guida(_t: float) -> Vector3:
	return Vector3(0.05, piano, 0.06)


func accenno(t: float) -> Vector3:
	return guida(t)


## La destra impugna il manico del ventaglio
func _mani_al_lavoro(delta: float) -> void:
	_in_mano.visible = false
	var b := _schiumarola.basis
	impugna(1, _schiumarola.position + b * Vector3(0, 0.012, 0.125), b * Vector3(0, 0, -1), Vector3(-0.8, -0.45, -0.4), delta, 22.0)


func _process(delta: float) -> void:
	if premuto and fatto < 1.0:
		_tempo += delta
		avanza(delta / DURA_S)
		suono(&"soffia", 700)
		var batte := 0.0 if calmo else sin(_tempo * 13.0)
		_ventaglio.rotation = Vector3(0.22 + batte * 0.38, 0.6, batte * 0.12)
		_ventaglio.position = RIPOSO + Vector3(-0.012, 0.028 + batte * 0.01, -0.012)
	else:
		_ventaglio.rotation = _ventaglio.rotation.lerp(Vector3(0.22, 0.6, 0.0), 1.0 - exp(-delta * 8.0))
		_ventaglio.position = _ventaglio.position.lerp(RIPOSO, 1.0 - exp(-delta * 8.0))
	continuo(&"friggere", clampf(fatto - 0.35, 0.0, 0.5))
	var fuoco := get_node_or_null(^"FuocoSotto")
	if fuoco:
		fuoco.call(&"ravviva", 0.45 + fatto * 0.55 + (0.12 * absf(sin(_tempo * 13.0)) if premuto else 0.0))
	_olio.set_shader_parameter(&"bollore", clampf(fatto - 0.4, 0.0, 0.6) * 0.45)
	_fumo.emitting = fatto > 0.8 and not calmo
	if fatto >= 1.0 and not _pronto:
		_pronto = true
		_briciola.visible = true
		_posti = [Vector3(-0.03, 0.045, 0.02)]
		_schiuma[0] = Vector4(-0.03, 0.02, 1.35, 0.0)
		_olio.set_shader_parameter(&"pezzi", _schiuma)
		_olio.set_shader_parameter(&"quanti", 1)
		sbuffo(&"gocce", _posti[0], _gocce)
		momento(&"posa", _posti[0])
		vibra(30)
	_mani_al_lavoro(delta)
