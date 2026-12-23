extends RefCounted
## Il lavoro di ogni luogo: che gesto si fa lì, quando si può lasciarlo a metà (mani libere), dove guardarlo, e quale
## clip suonare in ogni fotogramma con la sua sfumatura.
## Dipende da: luoghi, cammino, animazioni, saluto, oggetti.

const Luoghi := preload("res://nonna/luoghi.gd")
const Cammino := preload("res://nonna/cammino.gd")
const Animazioni := preload("res://nonna/animazioni.gd")
const Saluto := preload("res://nonna/saluto.gd")
const Oggetti := preload("res://nonna/oggetti.gd")

## la velocità a cui la clip Walking (0,8 s) non fa scivolare i piedi a velocità 1, misurata sul modello scalato
const PASSO_NATURALE := 1.735
const GIRI := [&"GiraS45", &"GiraS90", &"GiraS135", &"GiraD45", &"GiraD90", &"GiraD135", &"Gira180"]
## quando, nella clip, la sinistra è libera e può accompagnare le parole mentre la destra lavora (s)
const SINISTRA := {&"Focolare": [[2.3, 6.4]], &"Dispensa": [[0.0, 3.0], [10.2, 12.0]], &"Uliveto": [[12.0, 14.0]]}
## i momenti delle clip degli atti, da annunciare (`Eventi.gesto`): [istante s, nome, oggetto o «mano_d»]
const MOMENTI := {
	&"Stendi": [[2.4, &"impasta", "og_sfoglia"], [3.9, &"impasta", "og_sfoglia"], [5.4, &"impasta", "og_sfoglia"], [6.9, &"impasta", "og_sfoglia"]],
	&"Forma": [[1.8, &"impasta", "og_filone"], [3.0, &"impasta", "og_filone"]],
	&"Spargi": [[2.6, &"farina", "mano_d"], [3.0, &"farina", "mano_d"], [4.4, &"farina", "mano_d"], [4.8, &"farina", "mano_d"], [6.2, &"farina", "mano_d"], [6.6, &"farina", "mano_d"]],
	&"Ciotola": [[2.0, &"mescola", "og_cucchiaio"], [3.9, &"mescola", "og_cucchiaio"], [5.8, &"mescola", "og_cucchiaio"]],
	&"Assaggia": [[3.2, &"soffia", "og_mestolo"], [3.7, &"soffia", "og_mestolo"]],
	&"Friggi": [[2.9, &"vapore", "og_schiumarola"], [4.7, &"posa", "og_piatto_fritto"], [6.3, &"vapore", "og_schiumarola"], [8.1, &"posa", "og_piatto_fritto"]],
	&"Aggiungi": [[3.3, &"versa_acqua", "og_filo"], [6.8, &"versa_fine", "og_filo"]],
}

var _cammino: Cammino
var _anim: Animazioni
var _saluto: Saluto
var _oggetti: Oggetti

## sta guardando le mani di chi cucina: niente gesto del luogo
var osserva := false
## clip che tiene una volta arrivata, al posto del gesto del luogo (servire il piatto); «» = il gesto del luogo
var al_posto: StringName = &""

const FRETTA := 1.8  ## quanto va più svelta quando ci mette lena («sprona»)
var fretta_fino := -1.0  ## tempo fino a cui ci mette lena

const CONGEDO_S := 3.5  ## entro tanto lascia il lavoro quando la si manda altrove
var _congedo_fino := -1.0  ## tempo entro cui avere le mani libere; −1 = nessuno la aspetta
var _voce: Dictionary = {}  ## la voce di cui si stanno annunciando i momenti
var _prima := 0.0


func prepara(cammino: Cammino, anim: Animazioni, saluto: Saluto, oggetti: Oggetti) -> void:
	_cammino = cammino
	_anim = anim
	_saluto = saluto
	_oggetti = oggetti


## il gesto del luogo dove sta, se l'atto di adesso lo prevede («» = nessuno)
func qui() -> StringName:
	if osserva or al_posto != &"":
		return &""
	var suo: StringName = Luoghi.GESTO_ATTO.get(_cammino.luogo, {}).get(_cammino.atto, &"")
	if suo != &"" and _anim.clip.has(suo):
		return suo
	for tabella: Dictionary in [Luoghi.GESTO, Luoghi.GESTO_ALTRO]:
		var g: Array = tabella.get(_cammino.luogo, [])
		if not g.is_empty() and g[1].has(_cammino.atto) and _anim.clip.has(g[0]):
			return g[0]
	return &""


## un dato scritto dalla scena del gesto di adesso (libera, testa, mira)
func _dato(nome: String, altrimenti: Variant) -> Variant:
	var g := qui()
	var chiave := "%s_%s" % [nome, g] if _famiglia_di(g) != &"" else Oggetti.chiave(_cammino.luogo, g, nome)
	return _oggetti.dato(_cammino.luogo, chiave, altrimenti)


## la clip principale del luogo di cui «clip» è un atto in più («» = non lo è)
func _famiglia_di(clip: StringName) -> StringName:
	for l: StringName in Luoghi.GESTO_ATTO:
		if (Luoghi.GESTO_ATTO[l] as Dictionary).values().has(clip):
			return Luoghi.GESTO[l][0]
	return &""


# --- per «oggetti.resta», che conosce solo la clip principale di ogni luogo: le clip degli atti contano come lei

func peso(clip: StringName) -> float:
	var w := _anim.peso(clip)
	for l: StringName in Luoghi.GESTO_ATTO:
		if Luoghi.GESTO[l][0] == clip:
			var visti: Array[StringName] = []
			for atto: StringName in Luoghi.GESTO_ATTO[l]:
				var c: StringName = Luoghi.GESTO_ATTO[l][atto]
				if not visti.has(c):
					visti.append(c)
					w += _anim.peso(c)
	return w


## di un atto in più non si ricorda niente (istante fuori da ogni intervallo libero): andandosene, tutto torna a posto
func voce() -> Dictionary:
	var v := _anim.voce()
	var principale := _famiglia_di(v.get("nome", &""))
	return v if principale == &"" else {"nome": principale, "t": -10.0}


## può parlare con la sola sinistra mentre lavora?
func sinistra_libera() -> bool:
	var g := qui()
	if g == &"" or _cammino.occupata() or _anim.corrente() != g:
		return false
	for x: Array in SINISTRA.get(g, []):
		if _anim.voce().t >= x[0] and _anim.voce().t <= x[1] - 0.3:
			return true
	return false


## Annuncia i momenti attraversati dalla clip di un atto (le altre le annuncia «oggetti.gd»)
func annuncia(v: Dictionary, mano: Vector3) -> void:
	if v.is_empty():
		return
	if not is_same(v, _voce):
		_voce = v
		_prima = -0.001
	var t: float = v.t
	var da := _prima
	_prima = t
	if v.get("vel", 1.0) < 0.0 or v.quota < 0.5:
		return
	for m: Array in MOMENTI.get(v.nome, []):
		var quando: float = m[0]
		if (quando > da and quando <= t) if t >= da else (quando > da or quando <= t):
			var n := _oggetti.nodo(m[2])
			Eventi.gesto.emit(m[1], n.global_position if n else mano)


## il punto che la camera deve guardare durante il gesto (scritto nella scena), o null
func mira() -> Variant:
	var g := qui()
	if g == &"" or _cammino.occupata() or _anim.corrente() != g or (_saluto.attivo() and _saluto.in_corso.tutto):
		return null
	var m_scritta: Variant = _dato("mira", null)
	if not m_scritta is Array:
		return null
	# più punti nel tempo ([[t, x, y, z], …]): in cantina giù mentre è accovacciata, su quando annusa
	if m_scritta[0] is Array:
		var t: float = _anim.voce().t
		var m: Array = m_scritta[0]
		for e: Array in m_scritta:
			if e[0] <= t:
				m = e
		m_scritta = m.slice(1)
	return _oggetti.nel_mondo(_cammino.luogo, Vector3(m_scritta[0], m_scritta[1], m_scritta[2]))


func in_intervallo(dato: String, t: float, prima: float, dopo: float) -> bool:
	for x: Array in _dato(dato, []):
		if t >= x[0] - prima and t <= x[1] + dopo:
			return true
	return false


## può lasciare adesso il lavoro e partire?
func mani_libere() -> bool:
	if _saluto.attivo() and _saluto.in_corso.tutto:
		return false  # finisce di salutare, poi va
	var g := qui()
	if g == &"" or _anim.corrente() != g or (_dato("libera", []) as Array).is_empty():
		return true
	return in_intervallo("libera", _anim.voce().t, 0.0, 0.0)


## quanta clip manca alle mani libere: andando avanti (positivo) o, se è molto più vicino, tornando indietro e
## rimettendo a posto ciò che ha appena preso (negativo)
func _strada_libera() -> float:
	var t: float = _anim.voce().t
	var d := _anim.durata(_anim.corrente())
	var avanti := INF
	var indietro := INF
	for x: Array in _dato("libera", []):
		var a: float = x[0]
		var b: float = x[1]
		if t >= a and t <= b:
			return 0.0
		avanti = minf(avanti, a - t if a >= t else a + d - t)
		indietro = minf(indietro, t - b if b <= t else t + d - b)
	if avanti == INF:
		return 0.0
	return -indietro - 0.05 if avanti > CONGEDO_S and indietro < avanti else avanti + 0.05


func clip_ora(parla: bool, tempo: float) -> StringName:
	var p := _cammino.pezzo()
	if _cammino.in_moto and not p.is_empty() and p.tipo == &"gira":
		return p.clip if p.clip != &"" else &"Idle"
	if _cammino.occupata():
		return &"Walking"
	if al_posto != &"":
		return al_posto if al_posto != &"Idle" or not parla else &"Parla"
	var g := qui()
	if g != &"":
		return g
	if osserva:
		return &"Parla" if parla else &"Idle"
	if parla and (_cammino.atto == &"wait" or fmod(tempo, 6.0) / 6.0 < 0.62):
		return &"Parla"
	return Luoghi.CLIP_ATTO.get(_cammino.atto, &"Tocca")


## quanto dura il passaggio da una clip all'altra: corto fra camminata e giri a passi (i piedi devono combaciare),
## più lungo quando comincia o lascia il gesto di un luogo (il busto si china, le mani vanno agli oggetti)
func _sfuma(a: StringName, b: StringName) -> float:
	if (a == &"Walking" and GIRI.has(b)) or (GIRI.has(a) and b == &"Walking"):
		return 0.25
	var gesti := (Luoghi.GESTO.values() + Luoghi.GESTO_ALTRO.values()).map(func(g: Array) -> StringName: return g[0])
	for atti: Dictionary in Luoghi.GESTO_ATTO.values():
		gesti.append_array(atti.values())
	if gesti.has(b):
		return 0.5
	if gesti.has(a) and b == &"Walking":
		return 0.45
	if a == &"Walking" and b == &"Idle":
		return 0.4
	return 0.35


## cambia clip quando serve e le dà la velocità giusta; «passo» è la lunghezza del passo di adesso (1 = intera)
func scegli(parla: bool, tempo: float, passo: float) -> void:
	var st := clip_ora(parla, tempo)
	var prima := _anim.corrente()
	if st != prima:
		_saluto.interrompi()
		_anim.suona(st, _sfuma(prima, st) if prima != &"" else 0.0)
	var v := _anim.voce()
	if v.is_empty():
		return
	# la camminata va al passo della velocità: i piedi non scivolano
	if v.nome == &"Walking":
		v.vel = maxf(0.06, _cammino.v / (PASSO_NATURALE * passo))
	elif tempo < fretta_fino and v.nome == qui() and _cammino.voluto.is_empty():
		v.vel = FRETTA
	elif not _saluto.attivo():
		# aspettando le mani libere, un gesto lungo accelera un poco (mai durante il saluto, che lo ferma)
		if v.nome != qui() or _cammino.voluto.is_empty():
			_congedo_fino = -1.0
			v.vel = 1.0
			return
		if _congedo_fino < 0.0:
			_congedo_fino = tempo + CONGEDO_S
		var strada := _strada_libera()
		var svelta := clampf(absf(strada) / maxf(0.4, _congedo_fino - tempo), 1.0, 3.2)
		v.vel = -svelta if strada < 0.0 else svelta
