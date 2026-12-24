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

## quando, in ogni clip, ha in mano qualcosa che lasciato lì tornerebbe al suo posto da solo (il bicchiere in aria, il
## secchio appeso, il portello del forno): [da, a] in secondi. Misurati sugli oggetti, li controlla
## test_nonna_gesti.gd: se si rifà una scena, la prova dice dove non tornano.
const TIENE := {
	&"Pozzo": [[2.8, 17.8]], &"Orto": [[2.4, 6.2]], &"Focolare": [[2.2, 12.3]], &"Sala": [[2.0, 4.2], [5.7, 7.6]],
	&"Semina": [[0.35, 7.3]],
	&"Forno": [[2.0, 9.0]], &"Taglia": [[1.8, 8.9]], &"Cantina": [[1.9, 10.3]], &"Dispensa": [[2.8, 10.0]],
	&"Uliveto": [[2.1, 10.6]], &"Legna": [[2.6, 4.8]], &"Stendi": [[1.6, 7.6]], &"Forma": [[0.8, 11.2]],
	&"Spargi": [[1.4, 7.5]], &"Ciotola": [[0.7, 7.2]], &"Assaggia": [[1.6, 7.3]], &"Friggi": [[1.2, 10.5]],
	&"Aggiungi": [[1.6, 8.3]],
}
const POSA_S := 0.9  ## con qualcosa in mano, quanto ci mette a posarlo quando la si manda altrove
const POSA_VEL := Vector2(2.0, 4.0)  ## quanto va svelta la clip per posarlo: oltre, le mani frullano
const POSA_AVVIO_S := 0.25  ## in tanto passa dal suo ritmo a quello nuovo, anche invertendolo, senza strappo
const POSA_MANI := 2.0  ## m/s: oltre, posando, la clip rallenta (nei tratti svelti le mani facevano 13 cm a fotogramma)

var _cammino: Cammino
var _anim: Animazioni
var _saluto: Saluto
var _oggetti: Oggetti

## sta guardando le mani di chi cucina: niente gesto del luogo
var osserva := false
## clip che tiene una volta arrivata, al posto del gesto del luogo (servire il piatto); «» = il gesto del luogo
var al_posto: StringName = &""
## una piccola cosa nelle attese (la sceglie pause.gd); «» = niente
var pausa: StringName = &""
## negli ultimi centimetri comincia già ciò che farà da ferma (non col piatto: lì decide «servire»)
var anticipa := true
## il passo di adesso fa asciugare la pasta: in cantina ci sono le sagne stese (altrimenti in cantina aspetta e basta)
var sagne := false

const FRETTA := 1.8  ## quanto va più svelta quando ci mette lena («sprona»)
var fretta_fino := -1.0  ## tempo fino a cui ci mette lena

const CONGEDO_S := 3.5  ## entro tanto lascia il lavoro quando la si manda altrove
var _congedo_fino := -1.0  ## tempo entro cui avere le mani libere; −1 = nessuno la aspetta
var _posa_vel := 0.0  ## velocità (col verso) a cui porta la clip per posare ciò che ha in mano; 0 = non sta posando
var _posa_da := 0.0  ## tempo in cui ha cominciato a posare
var _polsi: Array[Vector3] = []  ## dov'erano le mani al fotogramma prima, mentre posa
var _polsi_t := 0.0
## rende [mano sinistra, mano destra] nel mondo
var polsi: Callable = func() -> Array[Vector3]: return []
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
		if not g.is_empty() and g[1].has(_cammino.atto) and _anim.clip.has(g[0]) and (g[0] != &"Asciuga" or sagne):
			# di notte o col brutto tempo al belvedere non si ripara gli occhi dal sole
			if g[0] == &"Belvedere" and _anim.clip.has(&"Sera") and (Ambiente.tempo != &"sereno" or Ambiente.notte_k > 0.5):
				return &"Sera"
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


## in quell'istante di quella clip ha in mano qualcosa che non si può lasciare a mezz'aria
func tiene(clip: StringName, t: float) -> bool:
	for x: Array in TIENE.get(clip, []):
		if t > x[0] and t < x[1]:
			return true
	return false


## ha in mano qualcosa adesso: finché è così non parte, neppure se l'attesa è finita
func in_mano() -> bool:
	var g := qui()
	return g != &"" and _anim.corrente() == g and tiene(g, _anim.voce().t)


## quanta clip manca per posare ciò che ha in mano: avanti (positivo) o indietro (negativo), dalla parte più vicina
func _strada_posa(clip: StringName, t: float) -> float:
	for x: Array in TIENE.get(clip, []):
		if t > x[0] and t < x[1]:
			return float(x[1]) - t + 0.05 if float(x[1]) - t <= t - float(x[0]) else float(x[0]) - t - 0.05
	return 0.0


## a che velocità va la clip per posare: si decide una volta quanta e da che parte, poi la frenano le mani
func _vel_posa(prima: float, posa: float, tempo: float) -> float:
	var ora: Array[Vector3] = polsi.call()
	if _posa_vel == 0.0:
		_posa_vel = signf(posa) * clampf(absf(posa) / POSA_S, POSA_VEL.x, POSA_VEL.y)
		_posa_da = tempo
		_polsi = []
	var vel := lerpf(1.0, _posa_vel, smoothstep(0.0, POSA_AVVIO_S, tempo - _posa_da))
	var corsa := 0.0  # m fatti dalla mano più svelta nell'ultimo fotogramma
	for i in mini(ora.size(), _polsi.size()):
		corsa = maxf(corsa, ora[i].distance_to(_polsi[i]))
	if corsa > 0.001:
		var tetto := maxf(1.0, absf(prima) * POSA_MANI * maxf(0.0, tempo - _polsi_t) / corsa)
		vel = clampf(vel, -tetto, tetto)
	_polsi = ora
	_polsi_t = tempo
	return vel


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
	if _cammino.occupata() and not (anticipa and _cammino.in_arrivo()):
		return &"Walking"
	if al_posto != &"":
		if al_posto != &"Idle":
			return al_posto
		return &"Parla" if parla else (pausa if pausa != &"" else &"Idle")
	if pausa != &"" and not parla:
		return pausa
	var g := qui()
	if g != &"":
		return g
	if osserva:
		return &"Parla" if parla else &"Idle"
	if parla and (_cammino.atto == &"wait" or fmod(tempo, 6.0) / 6.0 < 0.62):
		return &"Parla"
	return Luoghi.CLIP_ATTO.get(_cammino.atto, &"Tocca")


func _in_piedi(c: StringName) -> bool:
	return c == &"Idle" or c == &"Parla" or String(c).begins_with("Pausa")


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
		# fra il respiro, le parole e le piccole cose resta dov'è: il saluto va avanti. Prima la festa per la ricetta
		# finita si fermava dopo mezzo secondo, appena cominciava a parlare
		if not (_in_piedi(st) and _in_piedi(prima)):
			_saluto.interrompi()
		# mandata via: la clip che sfuma resta ferma dov'è. Lasciata correre alla velocità con cui posava andava oltre
		# la fine e ricominciava da capo: le olive tornavano sull'albero mentre lei si voltava
		if (_posa_vel != 0.0 or _congedo_fino >= 0.0) and not _anim.voce().is_empty():
			_anim.voce().vel = 0.0
		_posa_vel = 0.0
		_congedo_fino = -1.0  # se n'è andata: camminata e giri dopo non vanno fermati
		_anim.suona(st, _sfuma(prima, st) if prima != &"" else 0.0)
	var v := _anim.voce()
	if v.is_empty():
		return
	# la camminata va al passo della velocità: i piedi non scivolano
	if v.nome == &"Walking":
		v.vel = maxf(0.06, _cammino.v / (PASSO_NATURALE * passo))
	elif v.nome in GIRI and _cammino.in_moto:  # voltandosi per andare, i passi vanno col corpo
		v.vel = Cammino.GIRO_SVELTO
	elif tempo < fretta_fino and v.nome == qui() and _cammino.voluto.is_empty():
		v.vel = FRETTA
	elif not _saluto.attivo():
		# aspettando le mani libere, un gesto lungo accelera un poco (mai durante il saluto, che lo ferma)
		if v.nome != qui() or _cammino.voluto.is_empty():
			_congedo_fino = -1.0
			_posa_vel = 0.0
			v.vel = 1.0
			return
		# con qualcosa in mano lo posa alla svelta (o lo rimette dov'era, tornando indietro): prima partiva dopo un
		# terzo di secondo e bicchiere, brocca e portello del forno tornavano a posto da soli, per aria
		var posa := _strada_posa(v.nome, v.t)
		if posa != 0.0:  # la velocità si decide una volta: ricalcolata man mano, gli ultimi centimetri non finivano mai
			v.vel = _vel_posa(float(v.vel), posa, tempo)
			return
		_posa_vel = 0.0
		if _congedo_fino < 0.0:
			_congedo_fino = tempo + CONGEDO_S
		var strada := _strada_libera()
		var svelta := clampf(absf(strada) / maxf(0.4, _congedo_fino - tempo), 1.0, 3.2)
		v.vel = -svelta if strada < 0.0 else svelta
