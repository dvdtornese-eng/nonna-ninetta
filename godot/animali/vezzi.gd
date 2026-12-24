class_name Vezzi
extends RefCounted
## Le piccole cose di chi sta fermo (annusare, grattarsi, guardarsi intorno…): una alla volta, mai la stessa due volte
## di fila, con pause a caso che sfalsano le bestie fra loro. Qui si sceglie che cosa e quanto; la posa la dà ognuno.

var nome := &""  ## quello in corso, vuoto se nessuno
var t := 0.0
var durata := 0.0
var peso := 0.0  ## 0..1, dolce in entrata e in uscita
var pausa: Vector2  ## s fra un vezzo e l'altro (minimo, massimo)
var lato := 1.0  ## da che parte si gira, cambia ogni volta
var contati: Dictionary[StringName, int] = {}  ## quante volte ha fatto ogni cosa (per le prove)

var _attesa := 0.0
var _ultimo := &""


func _init(pausa_: Vector2) -> void:
	pausa = pausa_
	_attesa = randf_range(0.2, pausa_.y + 1.5)


## «si_puo»: {nome: [secondi minimi, massimi]} di quello che adesso si può fare; vuoto = niente vezzi
func avanza(dt: float, si_puo: Dictionary) -> void:
	if nome != &"":
		t += dt
		if t >= durata or not si_puo.has(nome):
			smetti()
	else:
		_attesa -= dt
		if _attesa <= 0.0 and not si_puo.is_empty():
			var nomi: Array = si_puo.keys()
			if nomi.size() > 1:
				nomi.erase(_ultimo)
			nome = nomi.pick_random()
			durata = randf_range(si_puo[nome][0], si_puo[nome][1])
			lato = 1.0 if randf() < 0.5 else -1.0
			t = 0.0
			contati[nome] = contati.get(nome, 0) + 1
	peso = 0.0 if nome == &"" else minf(smoothstep(0.0, 0.3, t), smoothstep(0.0, 0.4, durata - t))


## Mette sul corpo la posa e i colpetti del vezzo, quanto dice il peso
func vesti(corpo: Quadrupede, posa: Dictionary, colpi: Dictionary = {}) -> void:
	corpo.vezzo = posa
	corpo.vezzo_peso = peso
	for k: String in colpi:
		colpi[k] *= peso
	corpo.scosse = colpi


func smetti() -> void:
	if nome == &"":
		return
	_ultimo = nome
	nome = &""
	peso = 0.0
	_attesa = randf_range(pausa.x, pausa.y)
