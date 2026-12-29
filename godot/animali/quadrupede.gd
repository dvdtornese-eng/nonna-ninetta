class_name Quadrupede
extends Node3D
## Un quadrupede animato tutto a codice: passo con gli zoccoli piantati a terra (non scivolano mai), gambe con
## cinematica inversa, collo, testa, coda, orecchie, sdraiato e seduto. Serve asino, gatto e cane: cambia solo la
## «ricetta» delle ossa. Il nodo si muove nel mondo (posizione e rotazione y), la posa sta nello spazio del nodo
## (y in su, z in avanti).

const GRATTA_DISTESA := 0.92  ## volte la gamba (coscia e stinco): quanto al massimo si allunga per grattarsi

## La posa che il comportamento chiede: ogni voce si raggiunge con dolcezza
var voglio := {
	"abbassa": 0.0,  ## quanto scende il corpo (m)
	"beccheggio": 0.0,  ## il corpo si inclina: positivo = muso in su
	"sdraiato": 0.0,
	"seduto": 0.0,
	"raccolto": 0.0,  ## sdraiato con le zampe davanti ritirate sotto il petto (il gatto che dorme)
	"curva": 0.0,  ## il corpo piegato di lato a ciambella, muso verso la coda
	"collo": 0.0,  ## positivo = testa giù (rad, spartito fra le ossa del collo)
	"collo_gira": 0.0,
	"testa": 0.0,  ## positivo = muso giù
	"testa_gira": 0.0,
	"coda_alza": 0.0,
	"coda_gira": 0.0,
	"coda_onda": 0.0,  ## ampiezza dello scodinzolio (rad)
	"coda_ritmo": 3.0,  ## rad/s
	"orecchie": 0.0,  ## positivo = indietro
	"occhi": 1.0,  ## 1 aperti, 0 chiusi (solo chi ha le palpebre)
	"inarca": 0.0,  ## stiracchiata: schiena giù davanti
	"gratta": 0.0,  ## una zampa dietro gratta il fianco
	"bruca": 0.0,  ## la bocca mastica
	"bocca": 0.0,  ## 1 spalancata (solo chi ha la mandibola: l'asino)
	"pompa": 0.0,  ## i fianchi che si gonfiano (il raglio)
	"allunga": 0.0,  ## il collo si distende (frazione in più fra le sue ossa): per arrivare all'erba
	"testa_inclina": 0.0,  ## la testa piegata di lato (curiosità, fusa)
	"scrolla": 0.0,  ## scrollata di testa (mosche, piacere)
	"zampa": 0.0,  ## la zampa davanti sinistra alzata che saluta
	"lecca": 0.0,  ## la stessa zampa portata al muso
	"inchino": 0.0,  ## la stiracchiata: zampe davanti lunghe, petto giù, groppa su
	"rollio": 0.0,  ## il corpo sul fianco (lo scrollone)
}
## il vezzo del momento: voci che si sovrappongono alla posa voluta, quanto dice «vezzo_peso»
var vezzo := {}
var vezzo_peso := 0.0
## colpetti svelti (leccate, scrollate) da sommare alla posa: passati per la dolcezza sparivano
var scosse := {}
var morbido := 4.0  ## quanto in fretta si raggiunge la posa
var alzata := 0.0  ## m: di quanto il corpo è in aria (il saltino di chi è toccato), zampe comprese

var scheletro: Skeleton3D
var gambe: Array[Dictionary] = []
var velocita := 0.0  ## m/s in avanti, la dà chi muove il nodo
var quota := func(x: float, z: float) -> float: return Quote.altezza(x, z)
var andatura := Andatura.new()
var passo_lungo := 0.8  ## m percorsi in un ciclo
var alza_piede := 0.1

var _cfg: Dictionary
var _modello: Node3D
var _base_y := 0.0
var _xf := Transform3D.IDENTITY  ## dallo scheletro al nodo
var _nomi: Dictionary[StringName, int] = {}
var _rp: PackedVector3Array = []  ## posizione di riposo di ogni osso, nello spazio del nodo
var _rq: Array[Basis] = []
var _delta: Array[Basis] = []
var _p: PackedVector3Array = []
var _globale: Array[Basis] = []
var _padre: PackedInt32Array = []
var _adesso := {}
var _t := 0.0
var _abbassa_passo := 0.0
## di quanto il terreno sale da dietro a davanti (rad). Il corpo lo segue: restando in bolla, in salita le zampe davanti
## si accovacciavano (30-39° di ginocchio). Solo per chi lo chiede nella ricetta («segue_pendio»)
var _pendio := 0.0
var _gonfio := Vector3.ONE  ## il fianco col fiato: scala della prima vertebra della schiena
var _z := Vector2.ZERO  ## dove stanno a riposo gli zoccoli: x dietro, y davanti
var _ruolo: PackedInt32Array = []  ## 0 niente, 1 collo, 2 testa, 3 coda, 4 orecchio, 5 palpebra, 6 schiena, 7 bacino, 8 mandibola
var _quanto: PackedInt32Array = []  ## posto nella catena
var _lato: PackedFloat32Array = []

enum { R_NIENTE, R_COLLO, R_TESTA, R_CODA, R_ORECCHIO, R_PALPEBRA, R_SCHIENA, R_BACINO, R_MASCELLA }


## ricetta: {collo:[...], testa:"", coda:[...], orecchie:[L,R], palpebre:[L,R], schiena:[...], bacino:"",
##   gambe:[{ossa:[su,giu,(cannone),(piede)], punta:Vector3, polo:±1, fase:0..1, davanti:bool}]}
func prepara(modello: Node3D, ricetta: Dictionary) -> void:
	_cfg = ricetta
	_modello = modello
	_base_y = modello.position.y
	add_child(modello)
	var anim := modello.find_child("AnimationPlayer", true, false)
	if anim:
		anim.free()
	scheletro = modello.find_children("*", "Skeleton3D", true, false)[0]
	var n: Node = scheletro
	while n != self:
		_xf = (n as Node3D).transform * _xf
		n = n.get_parent()
	var quante := scheletro.get_bone_count()
	_rp.resize(quante)
	_rq.resize(quante)
	_delta.resize(quante)
	_p.resize(quante)
	_globale.resize(quante)
	_padre.resize(quante)
	_ruolo.resize(quante)
	_quanto.resize(quante)
	_lato.resize(quante)
	for i in quante:
		var r := _xf * scheletro.get_bone_global_rest(i)
		_rp[i] = r.origin
		_rq[i] = r.basis.orthonormalized()
		_padre[i] = scheletro.get_bone_parent(i)
		_nomi[StringName(scheletro.get_bone_name(i))] = i
	for k: String in ["collo", "coda", "schiena"]:
		var ruolo: int = {"collo": R_COLLO, "coda": R_CODA, "schiena": R_SCHIENA}[k]
		var elenco: Array = ricetta.get(k, [])
		for j in elenco.size():
			_segna(elenco[j], ruolo, j, 0.0)
	_segna(ricetta.get("testa", ""), R_TESTA, 0, 0.0)
	_segna(ricetta.get("bacino", ""), R_BACINO, 0, 0.0)
	_segna(ricetta.get("mascella", ""), R_MASCELLA, 0, 0.0)
	for j in ricetta.get("orecchie", []).size():
		_segna(ricetta.orecchie[j], R_ORECCHIO, 0, 1.0 if j == 0 else -1.0)
	for j in ricetta.get("palpebre", []).size():
		_segna(ricetta.palpebre[j], R_PALPEBRA, 0, 0.0)
	for g: Dictionary in ricetta.gambe:
		var ossa: Array[int] = []
		for o: String in g.ossa:
			ossa.append(_nomi[StringName(o)])
		var tre: bool = g.get("tre", ossa.size() == 4)
		var fine: Vector3 = g.get("punta", _rp[ossa[-1]])
		var gamba := {"ossa": ossa, "tre": tre, "polo": float(g.polo), "davanti": bool(g.davanti),
			"l1": _rp[ossa[0]].distance_to(_rp[ossa[1]]), "l2": _rp[ossa[1]].distance_to(_rp[ossa[2]] if ossa.size() > 2 else fine)}
		if ossa.size() == 2:
			gamba.l2 = _rp[ossa[1]].distance_to(fine)
		# quanto è lunga a riposo dall'anca a dove arriva la cinematica inversa
		gamba.riposo = _rp[ossa[0]].distance_to(_rp[ossa[2]] if ossa.size() > 2 else fine)
		gambe.append(andatura.aggiungi(fine, float(g.fase), gamba))
		_z[1 if gamba.davanti else 0] += fine.z * 2.0 / ricetta.gambe.size()
	_adesso = voglio.duplicate()
	for m: MeshInstance3D in modello.find_children("*", "MeshInstance3D", true, false):
		# la posa muove la maglia oltre il suo riquadro di riposo: allargo perché non sparisca al bordo dello schermo
		m.extra_cull_margin = 0.5


func _segna(nome: String, ruolo: int, posto: int, lato: float) -> void:
	if nome != "" and _nomi.has(StringName(nome)):
		var i := _nomi[StringName(nome)]
		_ruolo[i] = ruolo
		_quanto[i] = posto
		_lato[i] = lato


## Mette i piedi a terra dove si trova ora (dopo uno spostamento improvviso)
func pianta() -> void:
	andatura.quota = quota
	andatura.pianta(global_transform)
	_pendio = _pendenza()


func _pendenza() -> float:
	if not _cfg.get("segue_pendio", false):
		return 0.0
	var dietro := global_transform * Vector3(0, 0, _z.x)
	var davanti := global_transform * Vector3(0, 0, _z.y)
	return atan2(float(quota.call(davanti.x, davanti.z)) - float(quota.call(dietro.x, dietro.z)), _z.y - _z.x)


## Un punto del corpo a riposo dopo che il corpo ha preso la pendenza: gira sul perno e resta alto uguale a metà fra
## gli zoccoli davanti e quelli dietro (davanti sale quanto dietro scende)
func _inclinato(punto: Vector3, perno: Vector3) -> Vector3:
	var alza := (perno.z - (_z.x + _z.y) * 0.5) * sin(_pendio)
	return perno + Basis(Vector3.RIGHT, -_pendio) * (punto - perno) + Vector3(0, alza, 0)


## Ritta sulle zampe (non sdraiata né seduta): solo così si può camminare senza strisciare
func in_piedi() -> bool:
	return _adesso.sdraiato < 0.12 and _adesso.seduto < 0.12


## Quanto è in piedi adesso: 0 seduta o sdraiata, 1 ritta
func ritto() -> float:
	return clampf(1.0 - (maxf(_adesso.sdraiato, _adesso.seduto) - 0.12) / 0.3, 0.0, 1.0)


func posizione_osso(nome: StringName) -> Vector3:
	return global_transform * _p[_nomi[nome]]


## Dove sta davvero (nel mondo) la punta della zampa «i», dopo la posa: anche per le gambe senza osso del piede
## (il cane). Serve a misurare lo scivolamento
func punta_zampa(i: int) -> Vector3:
	var g := gambe[i]
	var ossa: Array[int] = g.ossa
	var ultimo: int = ossa[-1]
	if ossa.size() == 4 or (ossa.size() == 3 and not g.tre):
		return global_transform * _p[ultimo]
	return global_transform * (_p[ultimo] + _delta[ultimo] * ((g.fine as Vector3) - _rp[ultimo]))


func ha_piedi_in_volo() -> bool:
	return andatura.in_volo() > 0


func aggiorna(dt: float) -> void:
	andatura.quota = quota
	andatura.passo_lungo = passo_lungo
	andatura.alza = alza_piede
	_t += dt
	andatura.avanza(dt, global_transform)
	_pendio = lerpf(_pendio, _pendenza(), 1.0 - exp(-6.0 * dt))
	# scende svelto (la gamba non si deve stirare), risale morbido
	var serve := _quanto_scendere()
	_abbassa_passo = lerpf(_abbassa_passo, serve, 1.0 - exp(-(40.0 if serve > _abbassa_passo else 8.0) * dt))
	for k: String in voglio:
		var r := morbido * (3.0 if k in ["occhi", "bocca", "pompa"] else 1.0)
		var meta: float = voglio[k]
		if vezzo_peso > 0.0 and vezzo.has(k):
			meta = lerpf(meta, vezzo[k], vezzo_peso)
			r = maxf(r, 6.0)  # un vezzo è una cosa decisa: con la flemma della posa non si vedeva
		_adesso[k] = lerpf(_adesso[k], meta, 1.0 - exp(-r * dt))
	_modello.position.y = _base_y + alzata
	for k: String in scosse:
		_adesso[k] += scosse[k]
	_posa()
	for k: String in scosse:
		_adesso[k] -= scosse[k]


## Il corpo scende quanto basta perché le gambe (a riposo quasi tese) arrivino agli zoccoli piantati: camminando,
## in curva, ma anche da fermo su un terreno storto
func _quanto_scendere() -> float:
	if _adesso.sdraiato > 0.5 or _adesso.seduto > 0.5:
		return 0.0
	var dentro := global_transform.affine_inverse()
	var giu := 0.0
	for g in gambe:
		var anca := _inclinato(_rp[g.ossa[0]], _perno())
		var fine: Vector3 = g.fine
		var lungo: float = (float(g.l1) + float(g.l2)) * (1.0 + float(_cfg.get("elastiche", 0.0)) * 0.6)
		if g.tre:
			lungo += (fine - _rp[g.ossa[2]]).length() * 0.8
		var piede := dentro * (g.pianta as Vector3)
		var suolo: float = (dentro * (g.prima as Vector3)).y if g.in_volo else piede.y
		var lato := Vector2(anca.x - piede.x, anca.z - piede.z).length()
		giu = maxf(giu, anca.y - suolo - fine.y - sqrt(maxf(0.0, lungo * lungo * 0.985 - lato * lato)))
	var h := float(_cfg.get("corpo_h", 0.5))
	if velocita > 0.01:
		giu += h * 0.012  # il corpo nel passo dondola in su di altrettanto
	return clampf(giu, 0.0, float(_cfg.get("giu_max", h * 0.2)))


func _perno() -> Vector3:
	return Vector3(0, (_cfg.get("centro", Vector3(0, 0.5, 0)) as Vector3).y, _cfg.get("perno_z", 0.1))


func _posa() -> void:
	var sdr: float = _adesso.sdraiato
	var sed: float = _adesso.seduto
	var respiro := sin(_t * (1.6 if sdr > 0.5 else 2.3))
	var centro: Vector3 = _cfg.get("centro", Vector3(0, 0.5, 0))
	var corpo_h: float = _cfg.get("corpo_h", centro.y)
	# il corpo: scende, beccheggia; seduto si impenna sulle zampe davanti
	var dondolio := 0.0
	if velocita > 0.01:
		dondolio = sin(andatura.fase * TAU * 2.0) * corpo_h * 0.012
	var giu: float = _adesso.abbassa + _abbassa_passo + sdr * corpo_h * _cfg.get("sdraio", 0.55) - dondolio - respiro * corpo_h * 0.004
	var inchino: float = _adesso.inchino
	giu += inchino * corpo_h * float((_cfg.get("inchino", Vector2.ZERO) as Vector2).x)
	var beccheggio: float = _adesso.beccheggio + sed * _cfg.get("seduta", 0.55) - inchino * 0.4
	var perno := _perno()
	var corpo := Basis(Vector3.BACK, _adesso.rollio) * Basis(Vector3.RIGHT, -beccheggio - _pendio - sdr * float(_cfg.get("sdraio_becco", 0.0)))
	var giu_vero: float = giu + sed * corpo_h * _cfg.get("seduta_giu", 0.12) - (perno.z - (_z.x + _z.y) * 0.5) * sin(_pendio)
	var curva: float = _adesso.curva * float(_cfg.get("curva", 0.0))
	for i in _rp.size():
		var p := _padre[i]
		var locale := Basis.IDENTITY
		match _ruolo[i]:
			R_SCHIENA:
				# inarcata (stiracchiata) e leggera ondulazione del passo
				var k := 1.0 if _quanto[i] == 0 else -1.6
				locale = Basis(Vector3.RIGHT, _adesso.inarca * 0.22 * k) * Basis(Vector3.UP, sin(andatura.fase * TAU) * 0.035 * minf(velocita * 3.0, 1.0) + curva)
				if _quanto[i] == 0:
					# chi dorme ha il fiato lungo: il fianco si vede salire e scendere; ragliando l'asino li pompa
					var fiato := respiro * (1.0 + 2.0 * sdr)
					var pompa: float = _adesso.pompa
					_gonfio = Vector3(1.0 + fiato * 0.012 + pompa * 0.085, 1.0 + fiato * 0.008 + pompa * 0.05, 1.0)
			R_COLLO:
				var parti: float = 1.0 / _cfg.collo.size()
				# chi ha il collo lungo lo abbassa quasi tutto dalle spalle: a parti uguali si arrotolava a ricciolo
				var piega: float = _cfg.collo_pesi[_quanto[i]] if _cfg.has("collo_pesi") else parti
				locale = Basis(Vector3.UP, _adesso.collo_gira * parti) * Basis(Vector3.RIGHT, _adesso.collo * piega
					+ beccheggio * parti * 0.7 + (sin(andatura.fase * TAU * 2.0 + 0.8) * 0.035 if velocita > 0.01 else 0.0))
			R_TESTA:
				var mastica: float = _adesso.bruca * sin(_t * 9.0) * 0.05 + _adesso.bruca * sin(_t * 2.1) * 0.08
				var scuote: float = _adesso.gratta * sin(_t * 22.0) * 0.18 + _adesso.scrolla * sin(_t * 19.0) * 0.45
				locale = Basis(Vector3.UP, _adesso.testa_gira) * Basis(Vector3.RIGHT, _adesso.testa + mastica) * Basis(Vector3.BACK, scuote + _adesso.testa_inclina)
			R_MASCELLA:
				var mastica: float = _adesso.bruca * maxf(0.0, sin(_t * 9.0)) * 0.14
				locale = Basis(Vector3.RIGHT, _adesso.bocca * 0.45 + mastica)
			R_CODA:
				var j := _quanto[i]
				var onda: float = sin(_t * _adesso.coda_ritmo - j * 0.9) * _adesso.coda_onda
				locale = Basis(Vector3.UP, onda + _adesso.coda_gira) * Basis(Vector3.RIGHT, _adesso.coda_alza * (1.0 if j == 0 else 0.35))
			R_ORECCHIO:
				var scatto := maxf(0.0, sin(_t * 0.9 + _lato[i] * 2.0) - 0.96) * 14.0
				locale = Basis(Vector3.RIGHT, -_adesso.orecchie - scatto * 0.25) * Basis(Vector3.BACK, -_lato[i] * (0.05 + absf(_adesso.orecchie) * 0.4))
		if p < 0:
			_delta[i] = corpo * locale
			_p[i] = perno + corpo * (_rp[i] - perno) - Vector3(0, giu_vero, 0)
		else:
			if _ruolo[p] == R_CODA:
				_sopra_terra(p, _rp[i] - _rp[p])
			_delta[i] = _delta[p] * locale
			_p[i] = _p[p] + _delta[p] * (_rp[i] - _rp[p]) * (1.0 + _stira(i))
	var coda: Array = _cfg.get("coda", [])
	if coda.size() > 1:  # l'ultima vertebra non ha figlie: la punta continua come il pezzo prima
		var punta: int = _nomi[StringName(coda[-1])]
		_sopra_terra(punta, _rp[punta] - _rp[_padre[punta]])
	for g in gambe:
		_gamba(g, sdr, sed)
	_scrivi()


## La coda non passa sotto terra: seduti la groppa scende e l'attacco con lei, il pavimento ne mangiava un pezzo e la
## punta pareva staccata. Il pezzo che finirebbe sotto si alza quanto basta, restando lungo uguale
func _sopra_terra(osso: int, pezzo: Vector3) -> void:
	var minimo: float = _cfg.get("coda_min", -INF)
	var v := _delta[osso] * pezzo
	if _p[osso].y + v.y >= minimo:
		return
	var lungo := v.length()
	var su := minf(minimo - _p[osso].y, lungo * 0.95)
	var lato := Vector2(v.x, v.z)
	lato = (lato.normalized() if lato.length() > 0.001 else Vector2(0, -1)) * sqrt(lungo * lungo - su * su)
	_delta[osso] = Basis(Quaternion(v.normalized(), Vector3(lato.x, su, lato.y).normalized())) * _delta[osso]


## Di quanto si distende il pezzo che porta a quest'osso: la testa e le vertebre del collo dopo la prima
func _stira(i: int) -> float:
	return float(_adesso.allunga) if _ruolo[i] == R_TESTA or (_ruolo[i] == R_COLLO and _quanto[i] > 0) else 0.0


## Cinematica inversa di una gamba: anca (dal corpo) → piede (dal passo, o ripiegato se sdraiato o seduto)
func _gamba(g: Dictionary, sdr: float, sed: float) -> void:
	var ossa: Array[int] = g.ossa
	var su := ossa[0]
	var anca := _p[su]
	var piede := global_transform.affine_inverse() * (g.pianta as Vector3)
	piede.y += (g.fine as Vector3).y
	var fine: Vector3 = g.fine
	var davanti: bool = g.davanti
	var lun: float = g.l1 + g.l2
	# a riposo ogni specie ha i suoi posti (ricette.gd): [x in volte la larghezza, altezza, avanti rispetto al riposo]
	if sdr > 0.001:
		var posto: Vector3 = _cfg.sdraiato_davanti if davanti else _cfg.sdraiato_dietro
		if davanti:
			posto = posto.lerp(_cfg.get("raccolto_davanti", posto), _adesso.raccolto)
		piede = piede.lerp(Vector3(fine.x * posto.x, posto.y, fine.z + posto.z), sdr)
	if sed > 0.001:
		var posto: Vector3 = _cfg.seduto_davanti if davanti else _cfg.seduto_dietro
		piede = piede.lerp(Vector3(fine.x * posto.x, posto.y, fine.z + posto.z), sed)
	# nella stiracchiata le zampe davanti vanno avanti a passettini (sollevate: non strisciano)
	var inchino: float = _adesso.inchino if davanti else 0.0
	if inchino > 0.001:
		var avanti: float = (_cfg.get("inchino", Vector2.ZERO) as Vector2).y
		piede += Vector3(0, sin(PI * clampf(inchino, 0.0, 1.0)) * lun * 0.12, inchino * lun * avanti)
		if _cfg.has("polso_a_terra"):
			piede.y = lerpf(piede.y, piede.y - fine.y + float((_cfg.sdraiato_davanti as Vector3).y), inchino)
	# la zampa sinistra al muso, per lavarsi
	var lecca: float = _adesso.lecca if davanti and fine.x > 0.0 else 0.0
	if lecca > 0.001:
		var t_i := _nomi[StringName(_cfg.testa)]
		# poco sotto il muso, dove arriva la lingua
		var muso: Vector3 = _p[t_i] + _delta[t_i] * (_cfg.get("muso", Vector3.ZERO) as Vector3)
		piede = piede.lerp(muso + Vector3(fine.x * 0.45, -float(_cfg.get("corpo_h", 0.3)) * 0.27, -0.01), lecca)
	# a ciambella le zampe davanti girano col petto, sennò restano dritte e il corpo gli passa sopra
	if davanti and absf(_adesso.curva) > 0.001 and _cfg.has("curva"):
		var perno: Vector3 = _rp[_nomi[StringName(_cfg.schiena[0])]]
		var giro := Basis(Vector3.UP, _adesso.curva * float(_cfg.curva) * 2.0)
		var girato := perno + giro * (piede - perno)
		piede = Vector3(girato.x, piede.y, girato.z)
	# una zampa dietro si gratta dietro l'orecchio
	var gratta: float = _adesso.gratta
	if gratta > 0.01 and not davanti and fine.x > 0.0:
		var testa_p: Vector3 = _p[_nomi[StringName(_cfg.testa)]]
		# dietro l'orecchio, non davanti al petto: la zampa ci arriva tutta (e la testa le va incontro)
		var bersaglio := testa_p + Vector3(fine.x * 1.1, -0.01 + sin(_t * 24.0) * 0.035, -0.07)
		# e non ci arriva tirandosi: si ferma prima, con la gamba ancora piegata
		var anca_g: Vector3 = _p[ossa[0]]
		var lontano: float = (bersaglio - anca_g).length()
		var arriva: float = lun * GRATTA_DISTESA
		if lontano > arriva:
			bersaglio = anca_g + (bersaglio - anca_g) * (arriva / lontano)
		piede = piede.lerp(bersaglio, gratta)
	# saluta con la zampa davanti sinistra
	var zampa: float = _adesso.zampa if davanti and fine.x > 0.0 else 0.0
	if zampa > 0.001:
		piede = piede.lerp(Vector3(fine.x * 1.1, fine.y + lun * (0.45 + sin(_t * 9.0) * 0.07), fine.z + lun * 0.5), zampa)
	var meta := piede
	var cannone := Vector3.ZERO
	if g.tre:
		var ca := ossa[2]
		var riposo: Vector3 = (_rp[ossa[3]] if ossa.size() == 4 else fine) - _rp[ca]
		# a riposo il cannone si stende per terra in avanti, col garretto dietro (col segno opposto il piede finiva
		# dietro il garretto: zampe al contrario); in volo il piede si ripiega all'indietro
		var piega: float = -maxf(sdr, sed) * float(_cfg.get("piega_a_terra", 1.2)) + (0.45 * sin(PI * float(g.s)) if g.in_volo else 0.0)
		if gratta > 0.01 and fine.x > 0.0:
			piega = lerpf(piega, -1.3, gratta)
		cannone = Basis(Vector3.RIGHT, piega) * riposo
		meta = piede - cannone
	var d := meta - anca
	var l1: float = g.l1
	var l2: float = g.l2
	# chi ha le gambe dritte come pali (l'asino) le allunga e accorcia di un niente: sennò tre centimetri di pendio gli
	# piegavano le ginocchia di trenta gradi e pareva accovacciato. In volo torna la gamba di sempre
	var molla: float = _cfg.get("elastiche", 0.0)
	if molla > 0.0:
		var s := clampf(d.length() / float(g.riposo), 1.0 - molla, 1.0 + molla * 0.6)
		s = lerpf(s, 1.0, sin(PI * float(g.s)) if g.in_volo else 0.0)
		l1 *= s
		l2 *= s
	# zampa tirata al limite: al prossimo fotogramma fa un passetto invece di strisciare
	g.urgente = sdr < 0.02 and sed < 0.02 and gratta < 0.02 and zampa < 0.02 and lecca < 0.02 and inchino < 0.02 and not g.in_volo and d.length() > l1 + l2 + 0.004
	var dist := clampf(d.length(), absf(l1 - l2) + 0.001, l1 + l2 - 0.001)
	var verso := d.normalized()
	var polo := Vector3(0, 0, g.polo)
	# a riposo gomiti e ginocchi hanno un loro verso (x = in fuori), scritto nella ricetta
	var a_terra := maxf(sdr, sed if not davanti else 0.0)
	if a_terra > 0.3 and _cfg.has("polo_sdraiato_davanti"):
		var q: Vector3 = _cfg.polo_sdraiato_davanti if davanti else _cfg.polo_sdraiato_dietro
		polo = Vector3(signf(fine.x) * q.x, q.y, q.z).normalized()
	# grattandosi il ginocchio va in fuori, piegato: teso fino all'orecchio pareva un tubo di gomma
	if not davanti and fine.x > 0.0 and gratta > 0.01:
		polo = polo.lerp(Vector3(1.0, -0.3, 0.2), gratta).normalized()
	polo = (polo - verso * polo.dot(verso)).normalized()
	var a := (dist * dist + l1 * l1 - l2 * l2) / (2.0 * dist)
	var h := sqrt(maxf(0.0, l1 * l1 - a * a))
	var ginocchio := anca + verso * a + polo * h
	var estremo := anca + verso * dist
	_punta(su, _rp[ossa[1]] - _rp[su], ginocchio - anca)
	var giu := ossa[1]
	_p[giu] = ginocchio
	var fine_giu: Vector3 = _rp[ossa[2]] if ossa.size() > 2 else fine
	_punta(giu, fine_giu - _rp[giu], estremo - ginocchio)
	if g.tre:
		var ca := ossa[2]
		_p[ca] = estremo
		var riposo: Vector3 = (_rp[ossa[3]] if ossa.size() == 4 else fine) - _rp[ca]
		_punta(ca, riposo, cannone)
		if ossa.size() == 4:
			_p[ossa[3]] = estremo + cannone
			# il piede si piega e si ridistende nel volo, senza scatti allo stacco e all'appoggio
			_delta[ossa[3]] = Basis(Vector3.RIGHT, 0.7 * sin(PI * float(g.s)) if g.in_volo else 0.0)
	elif ossa.size() == 3:
		# lo zoccolo resta piano (un po' piegato mentre è in aria)
		_p[ossa[2]] = estremo
		var volo: float = 0.7 * sin(PI * float(g.s)) if g.in_volo else 0.0
		# da sfinge o stiracchiandosi l'avambraccio va a terra e il piede si distende in avanti
		var steso: float = maxf(sdr, float(_adesso.inchino)) * float(_cfg.get("polso_a_terra", 0.0)) if davanti else 0.0
		_delta[ossa[2]] = Basis(Vector3.RIGHT, maxf(volo, zampa * 0.9) - lecca * 1.4 - steso)


## Ruota un osso perché il suo segmento di riposo «da» guardi verso «a»
func _punta(osso: int, da: Vector3, a: Vector3) -> void:
	var p := _padre[osso]
	var base := _delta[p] if p >= 0 else Basis.IDENTITY
	var ora := (base * da).normalized()
	_delta[osso] = Basis(Quaternion(ora, a.normalized())) * base


func _scrivi() -> void:
	var inv := _xf.basis.inverse()
	var inv_t := _xf.affine_inverse()
	for i in _rp.size():
		_globale[i] = inv * (_delta[i] * _rq[i])
		var p := _padre[i]
		var locale := _globale[i] if p < 0 else _globale[p].inverse() * _globale[i]
		if _ruolo[i] == R_PALPEBRA:
			scheletro.set_bone_pose_scale(i, Vector3.ONE * clampf(1.0 - _adesso.occhi, 0.02, 1.0))
		scheletro.set_bone_pose_rotation(i, locale.get_rotation_quaternion())
		# il fiato gonfia solo il fianco: chi ci sta attaccato (petto e collo) si rimette della sua misura
		if _ruolo[i] == R_SCHIENA and _quanto[i] == 0:
			scheletro.set_bone_pose_scale(i, _gonfio)
		elif p >= 0 and _ruolo[p] == R_SCHIENA and _quanto[p] == 0:
			scheletro.set_bone_pose_scale(i, Vector3.ONE / _gonfio)
		if _ruolo[i] == R_TESTA or _ruolo[i] == R_COLLO:
			scheletro.set_bone_pose_position(i, scheletro.get_bone_rest(i).origin * (1.0 + _stira(i)))
		if p < 0:
			scheletro.set_bone_pose_position(i, inv_t * _p[i])
