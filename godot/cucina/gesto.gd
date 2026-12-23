class_name GestoMani
extends Node3D
## La base di un gesto. Il dito arriva come punti sul piano di lavoro (coordinate del gesto, y = `piano`):
## chi gioca col dito, col mouse o dalla tastiera passa sempre da premi/muovi/rilascia.
## Non ci sono errori: ogni movimento o fa avanzare o non fa niente.

const Cibo := preload("res://cucina/cibo.gd")

var passo: Dictionary = {}
var ricetta_nome := ""  ## il titolo della ricetta, in minuscolo (per i passi che non nominano il cibo)
var ingredienti := ""  ## i nomi degli ingredienti della ricetta, in minuscolo
var calmo := false
var in_casa := false  ## si lavora nella cucina vera: il tavolo e la spianatoia ci sono già
var fatto := 0.0  ## avanzamento 0…1
var premuto := false
var dito := Vector3.ZERO
var piano := 0.02  ## quota del piano su cui scorre il dito
var centro := Vector3(0, 0.03, 0)  ## dove guarda la camera
var raggio := 0.24  ## metà larghezza da tenere in vista
var alto := 0.2  ## metà altezza
var elevazione := 52.0  ## gradi della camera sopra il piano
var istruzione := ""
var frase_fine := ""  ## se vuota, la nonna ne dice una delle solite
var tieni_fermo := false  ## il gesto è tenere premuto: un dito fermo non va sostituito
var sola_andata := false  ## la mano che fa vedere va da qui a lì (freccia sola), non avanti e indietro
var _suonato: Dictionary = {}
var _sbuffi: Dictionary = {}  ## i soffi (farina, gocce, stelle): uno per tipo e colore, riacceso dove serve


## Costruisce gli oggetti
func prepara() -> void:
	pass


func premi(p: Vector3) -> void:
	premuto = true
	dito = p


func muovi(p: Vector3) -> void:
	dito = p


func rilascia() -> void:
	premuto = false


## Il dito finto della tastiera: dove sta dopo `t` secondi di tasto tenuto giù
func guida(t: float) -> Vector3:
	return Vector3(cos(t * 4.0) * 0.08, piano, sin(t * 4.0) * 0.06)


## Il movimento che l'ombra del dito fa vedere la prima volta: non deve cambiare niente nel gesto
func accenno(t: float) -> Vector3:
	return guida(t)


func avanza(quanto: float) -> void:
	fatto = clampf(fatto + quanto, 0.0, 1.0)


## Un suono del gioco, al massimo ogni `ms` (i nomi nuovi tacciono finché il reparto suono non li aggiunge)
func suono(nome: StringName, ms: int = 250) -> void:
	var ora := Time.get_ticks_msec()
	if ora - int(_suonato.get(nome, -100000)) < ms:
		return
	_suonato[nome] = ora
	Suoni.effetto(nome)


## Annuncia un momento del gesto: effetti e suoni del gioco ascoltano `Eventi.gesto`
func momento(nome: StringName, p: Vector3, ms: int = 300) -> void:
	var ora := Time.get_ticks_msec()
	if ora - int(_suonato.get(nome, -100000)) < ms or not is_inside_tree():
		return
	_suonato[nome] = ora
	Eventi.gesto.emit(nome, to_global(p))


func vibra(ms: int = 15) -> void:
	if not calmo:
		Ponte.vibra(ms)


## Uno sbuffo breve in un punto del gesto: &"farina" (nuvola che si posa), &"gocce" (schizzo che ricade),
## &"stelle" (scintille dorate). Col movimento ridotto niente.
func sbuffo(tipo: StringName, p: Vector3, colore: Color = Color(1.0, 0.8, 0.35)) -> void:
	if calmo or not is_inside_tree():
		return
	var chiave := String(tipo) + colore.to_html()
	var n: CPUParticles3D = _sbuffi.get(chiave)
	if n == null:
		match tipo:
			&"farina":
				n = Forme.nuvola(self, 9, 0.8, 0.055, Color(colore, 0.5), Vector3(0, -0.03, 0), 0.13, 85.0, true)
			&"gocce":
				n = Forme.nuvola(self, 14, 0.42, 0.009, colore, Vector3(0, -1.7, 0), 0.4, 55.0)
			_:
				n = Forme.nuvola(self, 10, 0.65, 0.036, colore, Vector3(0, -0.25, 0), 0.24, 75.0)
				Forme.stellata(n)
		_sbuffi[chiave] = Forme.scoppio(n)
	n.position = p
	n.restart()


## Un pezzo è finito (un'orecchietta, uno stampino, una foglia nella ciotola): due scintille proprio lì
func pezzo_fatto(p: Vector3) -> void:
	sbuffo(&"stelle", p + Vector3(0, 0.03, 0))


## Il testo del passo, per scegliere ortaggio o liquido (non si inventa niente: si legge)
func testo_passo() -> String:
	return str(passo.get("testo", "")).to_lower()


## Che cosa si sta cucinando fra i cibi ammessi: lo dice il passo, se no il titolo, se no gli ingredienti
func cibo(ammessi: Array, altrimenti: StringName = &"") -> StringName:
	return Cibo.primo([testo_passo(), ricetta_nome, ingredienti], ammessi, altrimenti)


func ha_parola(parole: Array) -> bool:
	var t := testo_passo()
	for p: String in parole:
		if t.contains(p):
			return true
	return false


## La spianatoia sotto la pasta: a casa c'è già quella della cucina
func spianatoia(largo: float, fondo: float) -> void:
	if not in_casa:
		Forme.ombra(self, largo * 1.3, fondo * 1.35, Vector3(0, -0.034, 0), 0.6)
		Forme.pezzo(self, Forme.lastra(largo, fondo, 0.03, 0.035), Forme.legno(), Vector3(0, -0.015, 0))


## Un suono che dura (mestolo, filo che scorre): 0 lo ferma
func continuo(nome: StringName, quanto: float) -> void:
	Suoni.continuo(nome, quanto, global_position if in_casa else null)
