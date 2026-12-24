class_name GestoMani
extends Node3D
## La base di un gesto. Il dito arriva come punti sul piano di lavoro (coordinate del gesto, y = `piano`):
## chi gioca col dito, col mouse o dalla tastiera passa sempre da premi/muovi/rilascia.
## Non ci sono errori: ogni movimento o fa avanzare o non fa niente.

const Cibo := preload("res://cucina/cibo.gd")
const ManiNonna := preload("res://cucina/mani_nonna.gd")
const ManoViva := preload("res://cucina/mano_viva.gd")
const DI_LATO := 78.0  ## giro della mano il cui braccio esce di lato invece di attraversare il lavoro (gradi)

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
var _mani: Dictionary = {}  ## le mani della nonna in scena, per lato (+1 destra, -1 sinistra)
var _braccia: Node3D  ## il nodo delle due mani
var _braccia_viste := true
var _vive: Dictionary = {}  ## per lato: le molle di dita e polso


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


## Un pezzo è finito (un'orecchietta, uno stampino, una foglia nella ciotola): due scintille proprio lì. All'ultimo
## no: la riuscita fa le sue, tutt'attorno, e il piatto finito resta pulito
func pezzo_fatto(p: Vector3) -> void:
	if fatto < 0.999:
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


## Finché la camera si avvicina le mani non si vedono: a mezza strada la manica riempiva lo schermo, tutta a punte
func mostra_mani(si: bool) -> void:
	_braccia_viste = si
	if _braccia:
		_braccia.visible = si


## La mano della nonna di quel lato, nella posa chiesta. Nasce fuori campo, dalla parte di chi guarda, e di lì arriva
func mano(lato: int, posa: StringName) -> MeshInstance3D:
	var m: MeshInstance3D = _mani.get(lato)
	if m == null:
		m = ManiNonna.nuova(lato, posa)
		m.set_meta(&"posa", posa)
		if _braccia == null:
			_braccia = Node3D.new()
			_braccia.visible = _braccia_viste
			add_child(_braccia)
		_braccia.add_child(m)
		m.transform = Transform3D(ManiNonna.base_mano(lato, 25.0, 4.0), Vector3(0.22 * lato, piano + 0.04, 0.55))
		_mani[lato] = m
	elif m.get_meta(&"posa") != posa:
		ManiNonna.vesti(m, lato, posa)
		m.set_meta(&"posa", posa)
	return m


## Porta la mano, morbida, finché il suo punto `nome` (&"presa", &"palmo", &"pizzico") arriva in `dove`.
## Intanto vive: le dita stringono quanto `stringi` (0…1; lasciato a -1, stringono mentre si preme) e il polso segue
## il movimento. `manico`: la mano tiene qualcosa lungo quell'asse, e può solo ruotarci attorno.
func porta_mano(lato: int, posa: StringName, nome: StringName, dove: Vector3, base: Basis, delta: float, svelta: float = 14.0,
		stringi: float = -1.0, manico: Vector3 = Vector3.ZERO) -> void:
	if not ManiNonna.ci_sono():
		return
	var m := mano(lato, posa)
	if not calmo:
		var v: ManoViva = _vive.get(lato)
		if v == null:
			v = ManoViva.new()
			_vive[lato] = v
		var voglia := stringi if stringi >= 0.0 else (1.0 if premuto else 0.0)
		v.passo(dove, voglia * (1.0 if manico == Vector3.ZERO else 0.6), delta)
		ManiNonna.stringi(m, v.stretta)
		if manico == Vector3.ZERO:
			base = v.piegata(base)
			dove.y -= 0.006 * maxf(0.0, v.stretta)  # stringendo, la mano preme giù
		else:
			base = v.attorno(base, manico)
	var meta := Transform3D(base, dove - base * ManiNonna.punto(m, nome))
	m.transform = m.transform.interpolate_with(meta, 1.0 if calmo else 1.0 - exp(-delta * svelta))


## La mano dalla parte del pezzo (-1 sinistra, +1 destra), così il braccio non passa sopra gli altri; nel mezzo resta `era`
func dalla_parte(x: float, era: int) -> int:
	return -1 if x < -0.015 else (1 if x > 0.015 else era)


## Una mano che non serve se ne va fuori dal lavoro, di lato
func scosta(lato: int, delta: float) -> void:
	var m: MeshInstance3D = _mani.get(lato)
	if m:
		porta_mano(lato, m.get_meta(&"posa"), &"palmo", Vector3((raggio + 0.24) * lato, piano + 0.08, 0.14),
			ManiNonna.base_mano(lato, 82.0, 4.0), delta, 9.0, 0.0)


## La mano chiusa attorno a un manico: `dove` sta dentro il pugno, `asse` va dal mignolo al pollice lungo il manico,
## `dita` è da che parte girano le nocche (il braccio arriva dalla parte opposta)
func impugna(lato: int, dove: Vector3, asse: Vector3, dita: Vector3, delta: float, svelta: float = 18.0) -> void:
	if not ManiNonna.ci_sono():
		return
	# il verso del pugno nella mano va sul verso del manico, le dita verso `dita`
	var nel_pugno: Vector3 = ManiNonna.punto(mano(lato, &"presa"), &"asse")
	var a := asse.normalized()
	porta_mano(lato, &"presa", &"presa", dove, _terna(a, dita) * _terna(nel_pugno, Vector3.FORWARD).transposed(), delta, svelta, -1.0, a)


static func _terna(asse: Vector3, dita: Vector3) -> Basis:
	var d := (dita - asse * dita.dot(asse)).normalized()
	return Basis(asse, d, asse.cross(d))
