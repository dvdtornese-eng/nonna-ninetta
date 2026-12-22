extends Node
## L'ora, il sole, il vento, la stagione e il tempo della masseria: una sola fonte per cielo, mare, piante, effetti e suoni.
## Si legge a ogni fotogramma; i cambi di fase e di stagione arrivano anche da `Eventi`.
## Gli stessi valori stanno nei parametri globali degli shader: ora_giorno, ora_crepuscolo, ora_notte, vento, tempo_mondo.

const VENTI := [["Scirocco", 135.0], ["Tramontana", 0.0], ["Maestrale", 315.0], ["Levante", 90.0], ["Libeccio", 225.0], ["Grecale", 45.0]]
const TAPPE := [[&"alba", 0.255], [&"giorno", 0.42], [&"tramonto", 0.735], [&"notte", 0.9]]
const NOMI_FASE := {&"alba": "Alba", &"giorno": "Giorno", &"tramonto": "Tramonto", &"notte": "Notte"}
const GIORNATA := 480.0  ## secondi veri per un giorno della masseria

var data := {}
var stagione: StringName = &"estate"
var tempo: StringName = &"sereno"
var festa: StringName = &""

var ora := 0.5  ## 0…1, mezzanotte = 0
var fase: StringName = &"giorno"
var secondi := 0.0  ## tempo del mondo, per le animazioni
var fermo := false  ## le prove fermano il tempo
var alto := 0.0  ## seno dell'altezza del sole, −1…1
var giorno_k := 1.0
var crepuscolo_k := 0.0
var notte_k := 0.0
var lampade_k := 0.0  ## quanto sono accese lanterna e lampade
var sole_dir := Vector3.UP  ## verso il sole
var luna_dir := Vector3.DOWN
var vento := Vector3.ZERO  ## dove soffia, lungo quanto è forte (0,2…0,9)
var vento_forza := 0.5
var vento_nome := "Scirocco"

var _giorno_n := 0
var _meta := -1.0  ## l'ora verso cui il tempo corre quando si tocca il pulsante della fase


func _enter_tree() -> void:
	data = Calendario.oggi()
	stagione = Calendario.stagione(data)
	tempo = Calendario.tempo(data)
	festa = Calendario.festa_mondo(data, {})
	if Avvio.parametro("stagione") != "":
		stagione = StringName(Avvio.parametro("stagione"))
	if Avvio.parametro("tempo") != "":
		tempo = StringName(Avvio.parametro("tempo"))
	ora = (data.hour + data.minute / 60.0) / 24.0
	if Avvio.parametro("ora") != "":
		ora = float(Avvio.parametro("ora"))
	_conti()


func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	secondi += dt
	if not fermo:
		if _meta >= 0.0:
			ora += dt * 0.18
			if ora >= _meta:
				ora = _meta
				_meta = -1.0
		else:
			ora += dt / GIORNATA
		if ora >= 1.0:
			ora -= 1.0
			_giorno_n += 1
			if _meta >= 0.0:
				_meta -= 1.0
	_conti()


## Fa passare il tempo fino alla fase dopo
func avanza_fase() -> void:
	var i := 0
	for k in TAPPE.size():
		if TAPPE[k][0] == fase:
			i = k
	_meta = TAPPE[(i + 1) % 4][1]
	if _meta < ora:
		_meta += 1.0


func imposta_ora(nuova: float) -> void:
	ora = fposmod(nuova, 1.0)
	_meta = -1.0
	_conti()


func imposta(nuova_stagione: StringName, nuovo_tempo: StringName, nuova_festa: StringName) -> void:
	stagione = nuova_stagione
	tempo = nuovo_tempo
	festa = nuova_festa
	Eventi.ambiente_cambiato.emit()


func ora_scritta() -> String:
	return "%02d:%02d" % [int(ora * 24.0), int(ora * 1440.0) % 60]


func _conti() -> void:
	var ang := (ora - 0.25) * TAU
	alto = sin(ang)
	# Il sole sta a sud (+Z), dalla parte del mare: scalda le facciate verso chi guarda e luccica sull'acqua
	sole_dir = Vector3(-cos(ang), alto * 0.85, 0.55).normalized()
	luna_dir = -sole_dir
	luna_dir.y = absf(sole_dir.y) * 0.9 + 0.12
	luna_dir.z = 0.55
	luna_dir = luna_dir.normalized()
	giorno_k = smoothstep(-0.05, 0.35, alto)
	crepuscolo_k = 1.0 - minf(1.0, absf(alto) / 0.3)
	notte_k = smoothstep(-0.02, 0.2, -alto)
	lampade_k = smoothstep(-0.15, 0.1, -alto)
	var v: Array = VENTI[_giorno_n % VENTI.size()]
	var a := deg_to_rad(v[1])
	vento_nome = v[0]
	vento_forza = 0.45 + 0.3 * sin(secondi * 0.13) + 0.15 * sin(secondi * 0.71)
	vento = Vector3(cos(a), 0, sin(a)) * vento_forza
	RenderingServer.global_shader_parameter_set(&"ora_giorno", giorno_k)
	RenderingServer.global_shader_parameter_set(&"ora_crepuscolo", crepuscolo_k)
	RenderingServer.global_shader_parameter_set(&"ora_notte", notte_k)
	RenderingServer.global_shader_parameter_set(&"vento", vento)
	RenderingServer.global_shader_parameter_set(&"tempo_mondo", fmod(secondi, 3600.0))
	var nuova := &"alba" if ora >= 0.2 and ora < 0.29 else (&"giorno" if ora >= 0.29 and ora < 0.69 else (&"tramonto" if ora >= 0.69 and ora < 0.77 else &"notte"))
	if nuova != fase:
		fase = nuova
		Eventi.fase_cambiata.emit(fase)
