extends RefCounted
## Dove sta la nonna e come ci va: esegue il piano di `percorso.gd`, cambia strada a metà, aspetta di avere le mani
## libere prima di lasciare un gesto e passa la porta di casa dietro il velo.

const Luoghi := preload("res://nonna/luoghi.gd")
const Percorso := preload("res://nonna/percorso.gd")

const BUIO_S := 0.36  ## quanto ci mette il velo a chiudersi
const ATTESA_MANI_S := 0.35  ## s: chi sceglie un luogo vede la risposta subito; oltre, lascia il gesto (se non ha niente in mano)
## per partire si volta a passi un po' più svelti delle clip Gira* (a velocità 1 mezzo giro durava 2,1 s e il primo
## passo arrivava dopo quasi 3 s); gli ultimi fotogrammi, dove la clip è già ferma, non li aspetta
const GIRO_SVELTO := 1.15
const GIRO_FINE := 0.93  ## parte della durata: oltre il profilo del giro è fermo (a 0,86 il piede, ancora in aria, strisciava di 5 cm)
const ATTESA_CASA_S := 25.0  ## oltre, se gli interni non arrivano, si torna al pozzo
const GIRO_PRONTO := 5.0  ## 1/s
const GIRO_MAX := 1.6  ## rad/s
const GIRO_ACC := 7.0  ## rad/s²
const SVELTA_OLTRE_S := 4.0  ## ricetta: se a piedi ci vuole più di tanto, passa in dissolvenza
const INGRESSO_M := 1.2  ## da quanto lontano ricompare, per fare a piedi gli ultimi passi
## negli ultimi centimetri va così piano che la camminata si fermava a metà passo, un piede per aria
const ARRIVO_M := 0.09
const ARRIVO_V := 0.55  ## m/s

var pos := Vector3(0, 0, 0.7)
var faccia := PI
var nodo: StringName = &"pozzo"  ## l'ultimo nodo passato
var luogo: StringName = &"pozzo"  ## la postazione dove sta o dove va
var atto: StringName = &"water"
var prima: StringName = &""
var pezzi: Array = []
var v := 0.0
var in_moto := false
var dentro := false
var voluto: Dictionary = {}  ## {luogo, atto}: la meta che aspetta mani libere o la fine di un pezzo
var piano := Percorso.new()

## rende true se può lasciare adesso il gesto che sta facendo
var mani_libere: Callable = func() -> bool: return true
## rende true se non va interrotta neppure quando l'attesa è finita: un saluto a tutto corpo, che finisce da sé, o
## qualcosa in mano, che prima posa
var trattenuta: Callable = func() -> bool: return false
## rende true se gli interni ci sono
var casa_pronta: Callable = func() -> bool: return true
var velo: CanvasLayer
## chi compare quando la casa arriva: la nonna intera (passi, camera), non solo il cammino
var riprova_salto: Callable = salta
## chiamata quando ricompare dopo la dissolvenza (la nonna rimette a posto ossa, cose e camera)
var comparsa: Callable = func() -> void: pass

## ferma fuori postazione (accanto a chi cucina), girata così; NAN = quella della postazione
var faccia_fine := NAN
var rientro := Vector2.INF  ## da dove si è accostata torna sulla strada passando di qui (il fianco del sedile)
var porta_attiva := false
var _gira_v := 0.0  ## rad/s: voltandosi da ferma parte e si ferma piano
var _attesa_casa := 0.0  ## secondi passati davanti alla porta ad aspettare gli interni
var _attesa_mani := 0.0  ## secondi che la meta voluta aspetta le mani libere
var _fuori_strada := false  ## parte da un punto fuori dai sentieri (si era fatta da parte)
var _salto_dopo: Dictionary = {}  ## {luogo, atto}: dove comparire appena la casa arriva
var _porta_fase := &""
var _porta_t := 0.0


func pezzo() -> Dictionary:
	return {} if pezzi.is_empty() else pezzi[0]


## La nonna si sta muovendo (cammina, si volta per partire o passa la porta)
func occupata() -> bool:
	return in_moto or porta_attiva


## sta per fermarsi: è l'ultimo tratto, rallenta e mancano pochi centimetri
func in_arrivo() -> bool:
	var p := pezzo()
	return in_moto and not porta_attiva and voluto.is_empty() and pezzi.size() == 1 and p.tipo == &"via" \
			and float(p.L) - float(p.s) < ARRIVO_M and v < ARRIVO_V


## a tagliare si sposta al tagliere: alla tavola il coltello non c'è e farebbe il gesto a mani vuote
static func posto(nome: StringName, a: StringName) -> StringName:
	return &"tagliere" if nome == &"tavola" and a == &"cut" else nome


## «subito» = non aspetta le mani libere (l'attesa è già finita)
func vai(nome: StringName, a: StringName, subito: bool = false) -> void:
	nome = posto(nome, a)
	var stazioni := Luoghi.stazioni()
	if not stazioni.has(nome):
		return
	if a == &"":
		a = Luoghi.ATTO_GIRO.get(nome, &"wait")
	if luogo == nome and not in_moto and not porta_attiva and is_nan(faccia_fine):
		atto = a
		voluto = {}
		return
	_salto_dopo = {}
	var p := pezzo()
	if in_moto and _attesa_casa > 0.0:  # ferma davanti alla porta, la casa non è ancora arrivata: può cambiare idea
		pezzi = []
		in_moto = false
		p = {}
	if (not in_moto and not subito and not mani_libere.call()) or (in_moto and not p.is_empty() and p.tipo != &"via") or porta_attiva:
		if voluto.is_empty():
			_attesa_mani = 0.0
		voluto = {"luogo": nome, "atto": a}
		return
	voluto = {}
	atto = a
	_attesa_casa = 0.0
	# si era fatta da parte: i suoi due passi non sono sui sentieri, quindi prima torna sul nodo e poi parte da lì
	# (tirando dritto verso la meta attraverserebbe tavolo e muri)
	_fuori_strada = not is_nan(faccia_fine)
	if _fuori_strada:
		pezzi = []
		in_moto = false
		v = 0.0
	faccia_fine = NAN
	if not _fuori_strada:
		rientro = Vector2.INF
	if luogo != nome:
		prima = luogo
	var partiva := not in_moto
	luogo = nome
	_ripianifica()
	if in_moto and partiva:
		Eventi.nonna_partita.emit(nome)


## Come «vai», ma chi aspetta ha fretta (un passo di ricetta): se è lontana si spegne e ricompare a due passi dalla
## meta, che raggiunge camminando. Mai correndo: i piedi scivolerebbero.
func sbrigati(nome: StringName, a: StringName) -> void:
	nome = posto(nome, a)
	if porta_attiva and _porta_fase == &"svelta":
		_dirigi(nome, a)  # ha già cominciato a spegnersi: cambia solo dove ricompare
		return
	var stazioni := Luoghi.stazioni()
	if not stazioni.has(nome) or (Luoghi.nodi()[nome].dentro and not casa_pronta.call()) or _quanto_ci_vuole(nome) <= SVELTA_OLTRE_S:
		vai(nome, a)
		return
	_dirigi(nome, a)
	voluto = {}
	_salto_dopo = {}
	pezzi = []
	in_moto = false
	v = 0.0
	porta_attiva = true
	_porta_fase = &"svelta"
	_porta_t = 0.0
	if velo:
		velo.buio(true)


## dove va (si sa subito, come con «vai»)
func _dirigi(nome: StringName, a: StringName) -> void:
	if luogo != nome:
		prima = luogo
	luogo = nome
	atto = a if a != &"" else Luoghi.ATTO_GIRO.get(nome, &"wait")


## secondi a piedi (circa): la strada a passo di casa, più il tempo di posare quello che ha in mano
func _quanto_ci_vuole(nome: StringName) -> float:
	if luogo == nome and not in_moto and is_nan(faccia_fine):
		return 0.0
	var p: Vector3 = Luoghi.nodi()[nodo].p
	var strada := Vector2(p.x - pos.x, p.z - pos.z).length() + (0.0 if nodo == nome else _lungo(nodo, nome))
	return strada / Percorso.V_DENTRO + (0.0 if in_moto or mani_libere.call() else 2.0)


## al buio: si mette sull'ultimo tratto della strada verso la meta (senza ripassare la porta) e riapre
func _ricompari() -> void:
	var nome := luogo
	var nodi := Luoghi.nodi()
	var punti: Array = [nodo]
	punti.append_array(Luoghi.percorso(nodo, nome))
	var i := punti.size() - 1
	var lungo := 0.0
	while i > 0 and lungo < INGRESSO_M and not Luoghi.passa_porta(punti[i - 1], punti[i]):
		lungo += (nodi[punti[i - 1]].p as Vector3).distance_to(nodi[punti[i]].p)
		i -= 1
	if i >= punti.size() - 1:  # è già sul nodo della meta: ci compare
		salta(nome, atto)
		comparsa.call()
		return
	var q: Vector3 = nodi[punti[i]].p
	var avanti: Vector3 = nodi[punti[i + 1]].p
	q = q.move_toward(avanti, maxf(0.0, lungo - INGRESSO_M))
	nodo = punti[i]
	faccia_fine = NAN
	rientro = Vector2.INF
	_fuori_strada = false
	_entra(nodi[nome].dentro)
	pos = q
	faccia = Percorso.rotta(Vector2(q.x, q.z), Vector2(avanti.x, avanti.z))
	pezzi = piano.pianifica({"x": q.x, "z": q.z, "h": faccia, "v": 0.0, "dentro": dentro, "da": nodo}, punti.slice(i + 1), nome)
	in_moto = not pezzi.is_empty()
	if in_moto:
		_avvia()
	_porta_fase = &"luce"
	_porta_t = 0.0
	if velo:
		velo.buio(false)
	comparsa.call()
	Eventi.nonna_partita.emit(nome)


## Compare subito in un luogo
func salta(nome: StringName, a: StringName) -> void:
	_gira_v = 0.0
	nome = posto(nome, a)
	var stazioni := Luoghi.stazioni()
	if not stazioni.has(nome):
		return
	var n: Dictionary = Luoghi.nodi()[nome]
	if n.dentro and not casa_pronta.call():
		_salto_dopo = {"luogo": nome, "atto": a}  # in una casa che non c'è si vedrebbe il vuoto: ci va appena arriva
		return
	_salto_dopo = {}
	_attesa_casa = 0.0
	porta_attiva = false
	if velo:
		velo.buio(false, true)
	luogo = nome
	nodo = nome
	atto = a if a != &"" else Luoghi.ATTO_GIRO.get(nome, &"wait")
	pezzi = []
	voluto = {}
	faccia_fine = NAN
	rientro = Vector2.INF
	v = 0.0
	in_moto = false
	_entra(n.dentro)
	pos = n.p
	faccia = stazioni[nome].faccia
	Eventi.nonna_arrivata.emit(nome)


func _entra(d: bool) -> void:
	if dentro != d:
		dentro = d
		Eventi.dentro_fuori.emit(d)


func _lungo(da: StringName, a: StringName) -> float:
	var nodi := Luoghi.nodi()
	var L := 0.0
	var q: Vector3 = nodi[da].p
	for n: StringName in Luoghi.percorso(da, a):
		L += 2.0 if Luoghi.passa_porta(da, n) else (nodi[n].p as Vector3).distance_to(q)
		q = nodi[n].p
		da = n
	return L


## il prossimo nodo verso cui cammina (per cambiare strada a metà)
func _verso(p: Dictionary) -> StringName:
	if p.is_empty() or p.tipo != &"via":
		return &""
	for m: Array in p.marchi:
		if p.S[m[0]] > p.s:
			return m[1]
	for i in range(1, pezzi.size()):
		if pezzi[i].tipo == &"via" and not pezzi[i].marchi.is_empty():
			return pezzi[i].marchi[0][1]
	return luogo


func _ripianifica() -> void:
	var meta := luogo
	var p := pezzo()
	var nodi := Luoghi.nodi()
	if not in_moto or p.is_empty() or p.tipo != &"via":
		if _fuori_strada and rientro.is_finite():
			_rientra(meta)
			return
		var strada: Array = [meta] if nodo == meta else Luoghi.percorso(nodo, meta)
		if _fuori_strada and nodo != meta and Vector2(nodi[nodo].p.x - pos.x, nodi[nodo].p.z - pos.z).length() > 0.25:
			strada.push_front(nodo)
		_fuori_strada = false
		pezzi = piano.pianifica({"x": pos.x, "z": pos.z, "h": faccia, "v": 0.0, "dentro": dentro, "da": nodo}, strada, meta)
	else:  # sta camminando: avanti fino al prossimo nodo, o (se è molto più corto) frena, si volta e torna indietro
		var verso := _verso(p)
		if verso == &"":
			verso = nodo
		var q := Vector2(pos.x, pos.z)
		var avanti := Vector2(nodi[verso].p.x, nodi[verso].p.z).distance_to(q) + (0.0 if verso == meta else _lungo(verso, meta))
		var indietro := Vector2(nodi[nodo].p.x, nodi[nodo].p.z).distance_to(q) + (0.0 if nodo == meta else _lungo(nodo, meta))
		if indietro < avanti - 1.0 and nodo != verso:
			var db := v * v / (2.0 * Percorso.DEC)
			var b := q + Vector2(sin(faccia), cos(faccia)) * db
			var P: Array = []
			piano._via(P, [[q.x, q.y, &""], [b.x, b.y, &""]], faccia, v, dentro, false)
			var strada: Array = [nodo]
			if nodo != meta:
				strada.append_array(Luoghi.percorso(nodo, meta))
			P.append_array(piano.pianifica({"x": b.x, "z": b.y, "h": faccia, "v": 0.0, "dentro": dentro, "da": nodo}, strada, meta))
			pezzi = P
		else:
			var strada: Array = [] if verso == nodo else [verso]
			if verso != meta:
				strada.append_array(Luoghi.percorso(verso, meta))
			pezzi = piano.pianifica({"x": pos.x, "z": pos.z, "h": faccia, "v": v, "dentro": dentro, "da": nodo}, strada, meta)
	in_moto = not pezzi.is_empty()
	if in_moto:
		_avvia()


func _rientra(meta: StringName) -> void:
	var n: Vector3 = Luoghi.nodi()[nodo].p
	pezzi = []
	var h: float = piano._via(pezzi, [[pos.x, pos.z, &""], [rientro.x, rientro.y, &""], [n.x, n.z, nodo]], faccia, 0.0, dentro, false)
	if nodo != meta:
		pezzi.append_array(piano.pianifica({"x": n.x, "z": n.z, "h": h, "v": 0.0, "dentro": dentro, "da": nodo}, Luoghi.percorso(nodo, meta), meta))
	rientro = Vector2.INF
	_fuori_strada = false
	in_moto = not pezzi.is_empty()
	if in_moto:
		_avvia()


func _avvia() -> void:
	var p := pezzo()
	if p.tipo == &"gira":
		p.t = 0.0
		p.h0 = faccia


func _prossimo() -> void:
	pezzi.pop_front()
	if not pezzi.is_empty():
		_avvia()
		return
	in_moto = false
	v = 0.0
	_gira_v = 0.0
	if is_nan(faccia_fine):
		Eventi.nonna_arrivata.emit(luogo)


## Due passi nella stessa stanza, fuori dai sentieri, e si ferma girata «verso» (rad): per farsi da parte.
## «tappa»: un punto per cui passare, quando andare diritti porterebbe il piede dove non deve
func accosta(dove: Vector2, verso: float, tappa := Vector2.INF) -> void:
	if porta_attiva or (in_moto and is_nan(faccia_fine)):
		return
	pezzi = []
	voluto = {}
	faccia_fine = verso
	var qui := Vector2(pos.x, pos.z)
	if qui.distance_to(dove) > 0.08:
		var punti := [[qui.x, qui.y, &""], [dove.x, dove.y, &""]]
		if tappa.is_finite():
			punti.insert(1, [tappa.x, tappa.y, &""])
		var h := piano._via(pezzi, punti, faccia, 0.0, dentro, false)
		if absf(Percorso.avvolgi(verso - h)) > Percorso.SOGLIA:
			pezzi.append(piano.gira(Percorso.avvolgi(verso - h), true))
	elif absf(Percorso.avvolgi(verso - faccia)) > Percorso.SOGLIA:
		pezzi.append(piano.gira(Percorso.avvolgi(verso - faccia), true))
	in_moto = not pezzi.is_empty()
	v = 0.0
	if in_moto:
		_avvia()


## Dopo «accosta», quando si è appena comparsi: è già lì, voltata
func arriva_subito(dove: Vector2) -> void:
	pos.x = dove.x
	pos.z = dove.y
	faccia = faccia_fine
	pezzi = []
	in_moto = false
	v = 0.0


func _chiudi_porta() -> void:
	porta_attiva = true
	_porta_fase = &"buio"
	_porta_t = 0.0
	if velo:
		velo.buio(true)


func avanza(dt: float) -> void:
	if not _salto_dopo.is_empty() and casa_pronta.call():
		var s := _salto_dopo
		_salto_dopo = {}
		riprova_salto.call(s.luogo, s.atto)
	if porta_attiva and _porta_fase == &"svelta":
		_porta_t += dt
		if _porta_t >= BUIO_S:
			_ricompari()
	elif porta_attiva and _porta_fase == &"luce":
		_porta_t += dt
		if _porta_t > BUIO_S:
			porta_attiva = false
	# la meta che aspettava: le mani libere nel gesto, la fine del giro sul posto o della porta
	if not voluto.is_empty() and not porta_attiva:
		var p0 := pezzo()
		var si: bool = (not p0.is_empty() and p0.tipo == &"via") if in_moto else mani_libere.call()
		var subito := false
		if not in_moto and not si:
			_attesa_mani += dt
			subito = _attesa_mani >= ATTESA_MANI_S and not trattenuta.call()
		if si or subito:
			var w := voluto
			voluto = {}
			vai(w.luogo, w.atto, subito)
	if in_moto and not pezzi.is_empty():
		_muovi(dt)
	else:
		in_moto = false
		v = 0.0
		# ferma: si volta dove dice la postazione
		var st: Dictionary = Luoghi.stazioni().get(luogo, {})
		if not st.is_empty() and not porta_attiva:
			# il resto del giro (meno di 30°) si fa piano: uno scatto muoverebbe mani e spalle di colpo
			var meta: float = st.faccia if is_nan(faccia_fine) else faccia_fine
			var scarto := Percorso.avvolgi(meta - faccia)
			_gira_v = move_toward(_gira_v, clampf(scarto * GIRO_PRONTO, -GIRO_MAX, GIRO_MAX), GIRO_ACC * dt)
			faccia = Percorso.avvolgi(faccia + _gira_v * dt)
	# quota: sul terreno fuori, sul pavimento dentro
	var y := Quote.INTERNI_Y if dentro else Quote.altezza(pos.x, pos.z)
	pos.y = y if absf(y - pos.y) > 3.0 else pos.y + (y - pos.y) * minf(1.0, dt * 12.0)


func _si_entra(verso: StringName) -> bool:
	return not Luoghi.nodi()[verso].dentro or casa_pronta.call()


func _muovi(dt: float) -> void:
	var p := pezzo()
	if p.tipo == &"gira":
		v = 0.0
		p.t += dt * GIRO_SVELTO
		var finito: bool = p.t >= p.dur * GIRO_FINE
		faccia = Percorso.avvolgi(p.h0 + p.ang * (1.0 if finito else Percorso.profilo_giro(p.t / p.dur)))
		if finito:
			_prossimo()
		return
	if p.tipo == &"porta":
		v = 0.0
		var n: Dictionary = Luoghi.nodi()[p.verso]
		if n.dentro and not casa_pronta.call():  # aspetta alla luce, davanti alla porta: il velo si chiude quando si può entrare
			_attesa_casa += dt
			if _attesa_casa > ATTESA_CASA_S:
				pezzi = []
				in_moto = false
				voluto = {}
				luogo = &""
				vai(&"pozzo", &"water")
			return
		_attesa_casa = 0.0
		if not porta_attiva:
			_chiudi_porta()
		_porta_t += dt
		if _porta_t < BUIO_S:
			return
		nodo = p.verso
		pos = n.p
		if pezzi.size() > 1 and pezzi[1].tipo == &"via":
			faccia = pezzi[1].H[0]
			v = pezzi[1].V[0]
		_entra(n.dentro)
		if velo:
			velo.buio(false)
		_porta_fase = &"luce"
		_porta_t = 0.0
		_prossimo()
		return
	# un tratto di strada
	var S: PackedFloat32Array = p.S
	var V: PackedFloat32Array = p.V
	var j: int = p.j
	var j1 := mini(j + 1, V.size() - 1)
	v = maxf(Percorso.V_MIN, V[j] + (V[j1] - V[j]) * minf(1.0, (p.s - S[j]) / maxf(1e-6, S[j1] - S[j])))
	p.s += v * dt
	while p.j < S.size() - 2 and S[p.j + 1] <= p.s:
		p.j += 1
	for m: Array in p.marchi:
		if m[0] <= p.j + 1 and S[m[0]] <= p.s:
			nodo = m[1]
	var dopo: Dictionary = pezzi[1] if pezzi.size() > 1 else {}
	# il buio comincia mentre cammina verso la porta
	if not dopo.is_empty() and dopo.tipo == &"porta" and not porta_attiva and _si_entra(dopo.verso) and float(p.L) - float(p.s) <= v * 0.4:
		_chiudi_porta()
	if p.s >= p.L:
		var k: int = S.size() - 1
		pos.x = p.X[k]
		pos.z = p.Z[k]
		faccia = p.H[k]
		if not dopo.is_empty() and dopo.tipo == &"porta":
			_porta_t = BUIO_S if porta_attiva else 0.0
		_prossimo()
		return
	j = p.j
	j1 = mini(j + 1, S.size() - 1)
	var u := minf(1.0, (p.s - S[j]) / maxf(1e-6, S[j1] - S[j]))
	pos.x = lerpf(p.X[j], p.X[j1], u)
	pos.z = lerpf(p.Z[j], p.Z[j1], u)
	faccia = Percorso.avvolgi(p.H[j] + Percorso.avvolgi(p.H[j1] - p.H[j]) * u)
