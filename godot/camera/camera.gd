class_name CameraNonna
extends Camera3D
## La camera che segue la nonna (mondo.js «camera e interazione»): inseguimento morbido girandole intorno, inquadratura
## di ogni luogo, orbita col dito o col mouse, pizzico e rotella, niente muri, chiome né terreno attraversati, il centro
## nella parte dello schermo libera dal pannello. Riconosce il tocco sulla nonna (capsula analitica) e sugli animali,
## che si vanno a guardare da vicino (primo_piano.gd). Dito e mouse: dito.gd; casa: stanze.gd; muri: ostacoli.gd.
## Dipende da: Gioco.nonna, Quote, Preferenze, Eventi, gruppo «animali».

const Luoghi := preload("res://nonna/luoghi.gd")
const Ostacoli := preload("res://camera/ostacoli.gd")
const Dito := preload("res://camera/dito.gd")
const Stanze := preload("res://camera/stanze.gd")
const PrimoPiano := preload("res://camera/primo_piano.gd")
const Mani := preload("res://camera/mani.gd")
const Arrivo := preload("res://camera/arrivo.gd")
const Veduta := preload("res://camera/veduta.gd")

const TESTA_SOPRA := 0.24  ## dal centro della testa al bordo alto dell'inquadratura, con un po' d'aria (m)
const CAMPO_ALTO := 56.0  ## gradi, schermo in piedi
const CAMPO_FOGLIO := 66.0  ## col foglio a metà resta una striscia: si allarga per farci stare viso e mani
## dove sta la testa nella parte libera (0 = bordo alto): col foglio a metà più in basso, per il fumetto sopra
const TESTA_IN_FOGLIO := 0.47
const TESTA_IN_SCENA := 0.28
const CAMPO_LARGO := 44.0
const ZOOM := Vector2(0.55, 2.2)
const ALZO := Vector2(-0.6, 0.9)
const PASSO_MAX := 4.5  ## m/s: girando per mettersi al suo posto la camera non fa scatti
const TAGLIO := 0.11  ## m: più vicino di così un muro entra nel piano vicino della camera
const PASSO_ARCO := 3.0  ## m/s: da una stanza all'altra
const TESTA_LARGA := 1.35  ## m: in casa la camera non le viene più vicina di così
const RAGGIO_NONNA := 0.3
const DITO_PUNTI := 22.0  ## sul telefono la nonna è piccola: vale anche il tocco che le passa accanto
const AL_POSTO := 1.4  ## m dalla sua postazione: fino a qui i passi (scansarsi, tornare al lavoro) non sono «in strada»
const IN_ARRIVO := 9.0  ## m dalla meta: da qui, camminando fuori, la camera sta già dal lato della vista del luogo

var imbardata := 0.0
var alzo := 0.0
var zoom := 1.0

var _pos := Vector3(7, 4.5, 12)
var _sguarda := Vector3(0, 1.4, 0)
var _alza := 0.0  ## quanto sta più in alto del solito per vederle le gambe oltre un muretto
var _fissa := false
var _arrivo := Arrivo.new()
var _da_saltare := false  ## passata la porta: si riposiziona al primo fotogramma, quando lei è già di là
var _libero := Rect2()
var _campo := CAMPO_LARGO  ## di adesso, seguendo lei
var _campo_schermo := CAMPO_LARGO  ## quello che lo schermo chiede, prima di guardare dov'è lei
var ostacoli := Ostacoli.new()
var _dito := Dito.new()
var _tocchi: Dictionary = _dito.tocchi  ## indice del dito (o −1 per il mouse) → posizione
var _stanze := Stanze.new()
var _primo := PrimoPiano.new()
var _primo_luogo: StringName  ## dov'era lei quando si è andati dall'animale
var _toccando := false  ## si sta chiedendo agli animali se il dito è su di loro
var _preso := false

var _mani := Mani.new()  ## inquadratura ravvicinata sulle mani di chi gioca (cucina)
var _campo_ora := 0.0  ## campo visivo di adesso; 0 = quello normale


func _enter_tree() -> void:
	Gioco.camera = self


func _exit_tree() -> void:
	if Gioco.camera == self:
		Gioco.camera = null


func _ready() -> void:
	near = 0.08
	far = 3000.0  # il mare arriva a 2.600 m
	current = true
	_pos = position
	_dito.su_gira = _gira
	_dito.su_ingrandisci = _ingrandisci
	_dito.su_tocco = _tocco
	Eventi.mondo_pronto.connect(_entra)
	Eventi.tutto_pronto.connect(ostacoli.prepara_chiome)
	Eventi.passo_ricetta.connect(func(_s: String, _i: int, _p: Dictionary) -> void: _chiudi_entrata())
	Eventi.vista_cambiata.connect(func(v: StringName, _s: String) -> void:
		if v in [&"ricetta", &"cucina"]:
			_chiudi_entrata())
	Eventi.dentro_fuori.connect(func(_d: bool) -> void:
		_da_saltare = true
		_primo.chiudi(true))
	Eventi.gesto.connect(_su_gesto)
	get_viewport().size_changed.connect(_misura)
	_misura()


func _misura() -> void:
	var s := get_viewport().get_visible_rect().size
	_campo_schermo = lerpf(CAMPO_ALTO, CAMPO_FOGLIO, clampf((0.75 - _quota_libera()) / 0.3, 0.0, 1.0)) if s.x < s.y else CAMPO_LARGO
	_campo = _campo_schermo
	if not _fissa and Gioco.nonna:
		_campo = _campo_voluto()
	_proietta()


## Il centro della vista nella parte libera dello schermo: la «lente spostata», senza girare la camera
func _proietta(campo_voluto: float = 0.0) -> void:
	var campo := campo_voluto if campo_voluto > 0.0 else (_campo_ora if _campo_ora > 0.0 else _campo)
	var s := get_viewport().get_visible_rect().size
	var d := Vector2.ZERO
	if _libero.has_area() and not _fissa:
		d = _libero.get_center() - s / 2.0
		d.x = clampf(d.x, -s.x * 0.3, s.x * 0.3)
		d.y = clampf(d.y, -s.y * 0.3, s.y * 0.3)
	if d.length() < 1.0:
		projection = PROJECTION_PERSPECTIVE
		fov = campo
		return
	var alto := 2.0 * near * tan(deg_to_rad(campo) / 2.0)
	set_frustum(alto, Vector2(-d.x, d.y) * alto / s.y, near, far)


func _entra() -> void:
	ostacoli.prepara()
	if not Gioco.nonna or _fissa or not _arrivo.comincia():
		return
	if Preferenze.calmo():
		salta_dietro()
		return
	_arrivo.scendi()
	_pos = Gioco.nonna.global_position + Arrivo.da(_libero)
	_sguarda = Gioco.nonna.testa()


## Chi apre una ricetta vuole vedere lei subito: la discesa iniziale si chiude (o non parte nemmeno). Anche a discesa
## finita si va di taglio: girandole intorno dalla ripresa d'arrivo la camera passava dietro l'arco del pozzo
func _chiudi_entrata() -> void:
	_primo.chiudi()
	var in_ripresa := _arrivo.in_posa
	if _arrivo.chiudi(true) or in_ripresa:
		salta_dietro()


# --- ciò che usano gli altri reparti

## Porta la camera su un'inquadratura ravvicinata (le mani di chi cucina) in «durata» secondi e ferma l'orbita col
## dito. «trasformazione» è nel mondo; «campo» in gradi (0 = quello normale). Si torna con lascia_mani().
func mani_arrivate() -> bool:
	return _mani.arrivata()


func mani(trasformazione: Transform3D, campo: float, durata: float) -> void:
	var da := _campo_ora if _campo_ora > 0.0 else _campo
	_mani.rimetti()
	# in casa, se la strada passa per un muro (lo stipite del camino) si stacca secco invece di attraversarlo
	if Gioco.nonna and Gioco.nonna.dentro and ostacoli.colpisce(global_position, trasformazione.origin, ostacoli.maglie_casa()):
		durata = 0.0
	_mani.inizia(global_transform, trasformazione, da, campo if campo > 0.0 else _campo, 0.0 if Preferenze.calmo() else durata)
	_arrivo.chiudi()
	_dito.lascia()
	_primo.chiudi(true)


## Lascia le mani: la camera torna a seguire la nonna, morbida, e la nonna torna al suo posto
func lascia_mani() -> void:
	if not _mani.attive:
		return
	_mani.attive = false
	_mani.rimetti()
	# riparte da dove sta, guardando dove sta guardando: niente scatti
	_pos = global_position
	_alza = 0.0
	var lontano := _pos.distance_to(Gioco.nonna.testa()) if Gioco.nonna else 2.0
	_sguarda = _pos - global_basis.z * maxf(0.5, lontano)
	if Gioco.nonna:
		Gioco.nonna.lascia_mani()


func sulle_mani() -> bool:
	return _mani.attive


## Ferma la camera in un punto (prove); fissa(false) la libera
func fissa(si: bool, da: Vector3 = Vector3.ZERO, verso: Vector3 = Vector3.ZERO, campo: float = 0.0) -> void:
	_fissa = si
	_arrivo.resta_s = 0.0
	_primo.chiudi(true)
	_misura()
	if si:
		look_at_from_position(da, verso)
		if campo > 0.0:
			fov = campo
	else:
		salta_dietro()


## Il riquadro libero dello schermo (senza pannello): la nonna ci sta al centro
func inquadra_libero(rettangolo: Rect2) -> void:
	_libero = rettangolo
	_misura()


## «Solo nonna»: torna davanti a lei, un po' più vicina
func inquadra() -> void:
	_primo.chiudi()
	_arrivo.in_posa = false
	imbardata = 0.0
	alzo = 0.0
	zoom = 0.72
	if Gioco.nonna:
		Gioco.nonna.guarda_chi_gioca(3.0)


## Dove cade sullo schermo un punto poco sopra la testa della nonna, in punti dell'interfaccia; INF se non si vede
func punto_fumetto() -> Vector2:
	if not Gioco.nonna:
		return Vector2.INF
	var p := Gioco.nonna.testa() + Vector3(0, 0.2, 0)
	if is_position_behind(p):
		return Vector2.INF
	var q := unproject_position(p)
	var s := get_viewport().get_visible_rect().size
	if not Rect2(-s * 0.025, s * 1.05).has_point(q):
		return Vector2.INF
	return q


## La parte dello schermo senza pannello (tutto, se non c'è)
func riquadro_libero() -> Rect2:
	return _libero if _libero.has_area() else get_viewport().get_visible_rect()


## Il primo piano su un animale è in corso
func guarda_animale() -> bool:
	return _primo.aperto()


## Va subito dove deve stare (dopo la porta, o quando la nonna compare altrove)
func salta_dietro() -> void:
	if _fissa or not Gioco.nonna:
		return
	_da_saltare = false
	_arrivo.resta_s = 0.0
	_pos = _voluta()
	_alza = _quanto_alzare()
	_campo = _campo_voluto()
	_sguarda = _mira()
	_applica()
	_proietta()


# --- il fotogramma

func _process(delta: float) -> void:
	passo_camera(minf(delta, 0.05))


func passo_camera(dt: float) -> void:
	if _fissa or not Gioco.nonna:
		return
	if _mani.attive:
		global_transform = _mani.passo(dt)
		_campo_ora = _mani.campo
		_proietta()
		_mani.togli_monconi(self)
		return
	var scorre := _dito.passo(dt, Preferenze.calmo())
	if scorre != Vector2.ZERO:
		_gira(scorre)
	if _campo_ora > 0.0:  # tornando dalle mani il campo visivo si riapre piano
		_campo_ora = lerpf(_campo_ora, _campo, 1.0 - exp(-dt * 4.0))
		if absf(_campo_ora - _campo) < 0.05:
			_campo_ora = 0.0
		_proietta()
	if _da_saltare:
		salta_dietro()
	if _arrivo.resta_s > 0.0:
		_passo_entrata(dt)
		return
	_segui(dt)
	_passo_primo(dt)


func _segui(dt: float) -> void:
	var nonna := Gioco.nonna
	var calmo := Preferenze.calmo()
	var mira := nonna.mira_camera() != null
	var svelta := 3.5 if nonna.dentro else 1.6  # camminando in casa gli spazi sono stretti: non si resta indietro
	var k := 1.0 if calmo else 1.0 - exp(-dt * (svelta if nonna.in_cammino else 2.4))
	var ks := 1.0 if calmo else 1.0 - exp(-dt * (6.0 if nonna.in_cammino and nonna.dentro else (2.5 if mira else 4.0)))
	if _dito.attivo():  # sotto il dito la vista risponde subito, non a rimorchio
		k = maxf(k, 1.0 - exp(-dt * 14.0))
		ks = maxf(ks, k)
	# mentre si volta da ferma per partire, «davanti a lei» è ancora dove guardava prima: si aspetta che si incammini,
	# sennò la camera parte dalla parte sbagliata (all'uliveto finiva dietro l'albero)
	var si_volta := nonna.in_cammino and not nonna.dentro and nonna.velocita() == 0.0 and not _dito.attivo()
	_verso(_pos if si_volta else _voluta(), k, dt)
	_sguarda = _sguarda.lerp(_mira(), ks)
	# si controlla dove la camera è davvero, non dove vorrebbe: mentre insegue resta indietro
	var serve := _quanto_alzare()
	# sale in fretta e scende piano, così non saltella lungo un muretto
	_alza = lerpf(_alza, serve, 1.0 if calmo else 1.0 - exp(-dt * (4.0 if serve > _alza else 1.2)))
	_applica()
	var campo := _campo_voluto()
	if not is_equal_approx(campo, _campo):
		_campo = campo if calmo or absf(campo - _campo) < 0.05 else lerpf(_campo, campo, 1.0 - exp(-dt * 2.5))
		_proietta()


## il campo visivo per come sta adesso: sulla striscia del telefono si allarga quanto serve perché lei ci stia
func _campo_voluto() -> float:
	if _in_arrivo():
		var c: float = _ripresa().campo
		return c if c > 0.0 else _campo_schermo
	var lontano := (_pos + Vector3(0, _alza, 0)).distance_to(Gioco.nonna.testa())
	var campo := _campo_schermo
	var schermo := get_viewport().get_visible_rect().size
	var dove: StringName = &"" if _in_strada() else Gioco.nonna.luogo
	if Veduta.striscia(_libero):
		campo = Veduta.campo(Veduta.alta(dove, schermo), lontano, _quota_libera())
	elif _in_colonna():
		campo = Veduta.campo(Veduta.LARGA_COLONNA, lontano, _libero.size.x / maxf(1.0, schermo.y))
	elif Veduta.ALTA_LARGA_AL.has(dove):
		campo = Veduta.campo(Veduta.ALTA_LARGA_AL[dove], lontano, _quota_libera())
	return clampf(campo, _campo_schermo, Veduta.CAMPO_MASSIMO)


func _in_colonna() -> bool:
	return Veduta.colonna(_libero, get_viewport().get_visible_rect().size)


func _ripresa() -> Dictionary:
	return Arrivo.ripresa(_libero, get_viewport().get_visible_rect().size, Gioco.nonna.global_position)


## Sopra la vista della nonna si sfuma quella sull'animale; se lei parte, si torna da lei
func _passo_primo(dt: float) -> void:
	if not _primo.attivo():
		return
	if Gioco.nonna.in_cammino or Gioco.nonna.luogo != _primo_luogo:
		_primo.chiudi()
	var normale := _campo_ora if _campo_ora > 0.0 else _campo
	var w := _primo.passo(self, dt, Preferenze.calmo())
	if w > 0.0:
		var v := _primo.vista()
		var t := global_transform.interpolate_with(v, w)
		if not Gioco.nonna.dentro:  # da lontano ci va ad arco, sopra muretti e schiene
			t.origin.y += sin(PI * w) * minf(1.6, global_position.distance_to(v.origin) * 0.08)
		global_transform = t
	_proietta(lerpf(normale, PrimoPiano.CAMPO, w))


## L'entrata: dall'alto e da lontano scende fino all'inquadratura del luogo, e ci arriva proprio allo scadere.
## Lo sguardo lascia lei per il panorama solo alla fine: a metà discesa non esce mai dall'inquadratura
func _passo_entrata(dt: float) -> void:
	var u := _arrivo.avanza(dt)
	_pos = (Gioco.nonna.global_position + Arrivo.da(_libero)).lerp(_voluta(), u)
	_campo = lerpf(_campo_schermo, _campo_voluto(), maxf(u, Arrivo.stretto_da(_libero)))
	var testa := Gioco.nonna.testa()
	_sguarda = Arrivo.tenendola(_pos, testa, testa.lerp(_mira(), u * u * u), riquadro_libero(), get_viewport().get_visible_rect().size.y, _campo)
	_applica()
	_proietta()


## la ripresa d'arrivo, se vale ancora
func _in_arrivo() -> bool:
	return _arrivo.vale(Gioco.nonna, imbardata == 0.0 and alzo == 0.0 and zoom == 1.0)


func _quanto_alzare() -> float:
	if Gioco.nonna.dentro or _in_arrivo():
		return 0.0
	return ostacoli.alzata(Gioco.nonna.global_position, _pos)


func _applica() -> void:
	var da := _pos + Vector3(0, _alza, 0)
	if Gioco.nonna and not Gioco.nonna.dentro:
		da = ostacoli.scansa_bestie(da, get_tree())
	if da.distance_squared_to(_sguarda) > 0.01:
		look_at_from_position(da, _sguarda)


## dove guarda: in altezza mette la testa al suo posto nella parte libera (sopra ci sta il fumetto, sotto le mani);
## di lato va verso il punto scritto dalla scena del gesto, senza far uscire il viso
func _mira() -> Vector3:
	if _in_arrivo():
		return _ripresa().mira
	var testa := Gioco.nonna.testa()
	var quota := _quota_libera()
	var mezza := _pos.distance_to(testa) * tan(deg_to_rad(_campo) / 2.0)  # mezzo schermo in metri, alla testa
	var mira := testa
	var m: Variant = Gioco.nonna.mira_camera()
	if m != null:
		var s := get_viewport().get_visible_rect().size
		var largo := mezza * (_libero.size.x if _libero.has_area() else s.x) / maxf(1.0, s.y)
		# su uno schermo largo lei resta quasi al centro della parte libera: il punto del gesto la sposta poco
		var quanto := 0.45 if s.x < s.y else 0.16
		if Veduta.striscia(_libero) or _in_colonna():
			quanto = 0.2  # poco posto: verso il punto del gesto lei finiva sul bordo, mezza sotto il pannello
		var lato := Vector2(m.x - testa.x, m.z - testa.z).limit_length(largo * quanto)
		mira += Vector3(lato.x, 0, lato.y)
	if not _in_strada():
		mira += Veduta.VERSO.get(Gioco.nonna.luogo, Vector3.ZERO)
	var dove := lerpf(TESTA_IN_FOGLIO, TESTA_IN_SCENA, clampf((quota - 0.4) / 0.45, 0.0, 1.0))
	if Veduta.striscia(_libero):
		dove = Veduta.testa_in(&"" if _in_strada() else Gioco.nonna.luogo, get_viewport().get_visible_rect().size)
	elif _in_colonna():
		dove = Veduta.TESTA_IN_COLONNA
	# mai oltre il bordo alto: la testa resta intera con un po' d'aria
	mira.y = testa.y - maxf(0.0, minf((0.5 - dove) * quota * 2.0 * mezza, quota * mezza - TESTA_SOPRA))
	return mira


## quanta parte dell'altezza dello schermo resta libera dal pannello (1 = tutta)
func _quota_libera() -> float:
	if not _libero.has_area():
		return 1.0
	return clampf(_libero.size.y / maxf(1.0, get_viewport().get_visible_rect().size.y), 0.3, 1.0)


## la posizione che la camera vorrebbe adesso, con i limiti di stanza, terreno e muri
func _voluta() -> Vector3:
	if _in_arrivo():
		return _ripresa().posto
	var nonna := Gioco.nonna
	var p := nonna.global_position
	var st: Dictionary = Luoghi.stazioni().get(nonna.luogo, {})
	var off: Vector3
	var in_strada := _in_strada()
	if in_strada or st.is_empty():
		var h := nonna.direzione()
		var avanti := Vector3(sin(h), 0, cos(h))
		var lontano := 2.3 if nonna.dentro else 3.4
		var lato := 0.9 if nonna.dentro else 1.6
		# arrivando si sta dal fianco da cui poi si guarda il luogo: per cambiare fianco all'ultimo la camera le girava
		# davanti, e all'uliveto in mezzo c'è l'albero
		if not nonna.dentro and not st.is_empty() and p.distance_to(Luoghi.nodi()[nonna.luogo].p) < IN_ARRIVO:
			if Vector3(avanti.z, 0, -avanti.x).dot(Veduta.POSTO.get(nonna.luogo, st.camera)) < 0.0:
				lato = -lato
		off = avanti * lontano + Vector3(avanti.z * lato, 1.6 if nonna.dentro else 1.75, -avanti.x * lato)
	else:
		off = Veduta.POSTO.get(nonna.luogo, st.camera)
		if Veduta.striscia(_libero):
			off = Veduta.POSTO_AL.get(nonna.luogo, off)
		elif _in_colonna():
			off = Veduta.POSTO_IN_COLONNA.get(nonna.luogo, off)
		elif _libero.size.y > _libero.size.x:
			off = Veduta.POSTO_IN_PIEDI.get(nonna.luogo, off)
		off = nonna.camera_seduta(off)
	if not nonna.dentro:
		# e si sta un poco più indietro, quanto serve perché ci stiano 1,35 m di altezza (al più un terzo in più)
		var serve := 1.35 / (_quota_libera() * 2.0 * tan(deg_to_rad(_campo_schermo) / 2.0))
		off *= clampf(serve / maxf(0.1, off.length()), 1.0, 1.33)
	if nonna.dentro:
		if in_strada and imbardata == 0.0 and alzo == 0.0:
			return _stanze.davanti(p, nonna.testa(), nonna.direzione(), _pos, _vede_in_casa, _stretto_in_casa, zoom)
		return _in_casa(p, off)
	var out := p + _girata(off, 1.0)
	out.y = maxf(out.y, maxf(Quote.altezza(out.x, out.z) + 0.7, p.y + 0.4))
	if nonna.in_cammino:
		out = ostacoli.scansa_arco(p, nonna.testa(), out, _pos)
	else:
		out = ostacoli.scansa_lanterna(p, nonna.testa(), out)
	out = ostacoli.guarda_oltre(p, out)
	out.y = maxf(out.y, Quote.altezza(out.x, out.z) + 0.5)
	return ostacoli.scoperta(p, Gioco.nonna.testa(), out)


## Sta andando da un luogo all'altro. I passi per rimettersi al suo posto dopo un gesto non contano: presi per un
## cammino, la camera le andava davanti, cioè dietro lo stipite del camino
func _in_strada() -> bool:
	if not Gioco.nonna.in_cammino:
		return false
	var nodo: Dictionary = Luoghi.nodi().get(Gioco.nonna.luogo, {})
	# la distanza è nello spazio: dentro e fuori hanno le stesse x e z, ma 200 m di quota in mezzo
	return nodo.is_empty() or Gioco.nonna.global_position.distance_to(nodo.p) > AL_POSTO


func _vede_in_casa(da: Vector3, a: Vector3) -> bool:
	return not ostacoli.colpisce(da, a, ostacoli.maglie_casa())


func _stretto_in_casa(q: Vector3) -> bool:
	return ostacoli.tocca(q, ostacoli.maglie_casa())


## lo scostamento del luogo con la vista data da chi gioca, tutta (k=1) o in parte
func _girata(off: Vector3, k: float) -> Vector3:
	var g := off.rotated(Vector3.UP, imbardata * k) * lerpf(1.0, zoom, k)
	g.y += alzo * 2.0 * k
	return g


## dentro casa la vista si gira fin dove i muri lo permettono: se in mezzo c'è la cappa o un arco, torna verso
## l'inquadratura del luogo (che è già scelta bene, e non si controlla)
func _in_casa(p: Vector3, off: Vector3) -> Vector3:
	var testa := Gioco.nonna.testa()
	var busto := p + Vector3(0, 1.0, 0)
	var out := Vector3.ZERO
	for k: float in [1.0, 0.75, 0.5, 0.25, 0.0]:
		out = Stanze.nella_stanza(p + _girata(off, k), p.x)
		if imbardata == 0.0 and alzo == 0.0 and zoom == 1.0:
			break
		# si devono vedere sia il viso sia le mani, e ai lati niente muri vicini: al focolare girando la vista lo
		# stipite si prendeva un terzo dello schermo, nero
		var lato := (out - testa).cross(Vector3.UP).normalized() * 0.5
		if _vede_in_casa(testa, out) and _vede_in_casa(busto, out) \
				and _vede_in_casa(out.lerp(testa + lato, 0.6), out) and _vede_in_casa(out.lerp(testa - lato, 0.6), out):
			break
	return ostacoli.stacca(testa, out, true)


## va dove deve girando intorno alla nonna (angolo, distanza e altezza ciascuno per conto suo): passando dall'altra
## parte non le passa attraverso. In casa, da una stanza all'altra e mentre cammina, va dritta e passa per gli archi
func _verso(voluta: Vector3, k: float, dt: float) -> void:
	var nonna := Gioco.nonna
	var n := nonna.global_position
	var meta := voluta
	if nonna.dentro:
		meta = Stanze.via(_pos, voluta)
	var o := Vector2(_pos.x - n.x, _pos.z - n.z)
	var w := Vector2(meta.x - n.x, meta.z - n.z)
	if k >= 1.0:
		_pos = voluta
		return
	var prima := _pos
	var lontanissima := o.length() > 40.0
	if meta != voluta:  # verso un arco si va di buon passo, senza rallentare sull'imbocco
		_pos = _pos.move_toward(meta, PASSO_ARCO * dt)
	elif o.length() < 0.05 or w.length() < 0.05 or lontanissima:
		_pos = _pos.lerp(meta, k)
	else:
		var a0 := atan2(o.x, o.y)
		var a := a0 + wrapf(atan2(w.x, w.y) - a0, -PI, PI) * k
		var r := lerpf(o.length(), w.length(), k)
		_pos = Vector3(n.x + sin(a) * r, lerpf(_pos.y, meta.y, k), n.z + cos(a) * r)
	if not lontanissima and not _dito.attivo():
		_pos = prima.move_toward(_pos, PASSO_MAX * dt)
	var testa := nonna.testa()
	if not nonna.dentro:
		var libera := ostacoli.fuori_dalle_chiome(testa, _pos)
		# anche scansando una chioma niente salti: entrandoci ci si tira fuori in pochi fotogrammi, non in uno
		_pos = libera if lontanissima or _dito.attivo() else prima.move_toward(libera, PASSO_MAX * dt)
		return
	# in casa gli spazi sono stretti: se lei le viene addosso si scosta, senza uscire dalle mura
	var via := Vector3(_pos.x - testa.x, 0, _pos.z - testa.z)
	if nonna.in_cammino and via.length() < TESTA_LARGA and via.length() > 0.01:
		_pos += via.normalized() * minf(TESTA_LARGA - via.length(), 2.0 * dt)
		# se c'è un muro alle spalle non si può arretrare: ci si alza
		_pos.y = minf(_pos.y + (TESTA_LARGA - via.length()) * dt * 2.0, Quote.INTERNI_Y + 2.5)
	_pos = Stanze.dentro_le_mura(_pos)
	if nonna.in_cammino and not _vede_in_casa(testa, _pos):
		_pos = _pos.move_toward(ostacoli.libera(testa, _pos, ostacoli.maglie_casa(), 0.8), PASSO_MAX * dt)
	_pos = ostacoli.stacca(testa, _pos, true)
	if not lontanissima and not _dito.attivo():  # anche scansando un muro, niente salti
		_pos = prima.move_toward(_pos, PASSO_MAX * 2.0 * dt)
		# ma nel muro no: quel che resta per non tagliarlo si fa subito (sono pochi centimetri)
		_pos = ostacoli.stacca(testa, _pos, true, 0.6, TAGLIO)


# --- dito e mouse

func _unhandled_input(event: InputEvent) -> void:
	if _mani.attive:
		return  # sulle mani comanda la cucina
	_dito.evento(event)


func _gira(d: Vector2) -> void:
	if _primo.aperto():
		_primo.gira(d)
		return
	imbardata = wrapf(imbardata - d.x * 0.006, -PI, PI)
	alzo = clampf(alzo + d.y * 0.004, ALZO.x, ALZO.y)


func _ingrandisci(fattore: float) -> void:
	if _primo.aperto():
		_primo.ingrandisci(self, fattore)
		return
	zoom = clampf(zoom * fattore, ZOOM.x, ZOOM.y)


## Un tocco: lei, un animale, o niente. Sull'animale si va a guardare; toccando altrove si torna
func _tocco(dove: Vector2, doppio: bool) -> void:
	if doppio and not _primo.attivo():  # la vista torna com'era
		imbardata = 0.0
		alzo = 0.0
		zoom = 1.0
	if _primo.aperto():  # l'animale davanti viene prima di lei dietro
		if not _chiedi_animali(dove):
			_primo.chiudi()
			if tocca_nonna(dove):
				_tocco_nonna()
	elif tocca_nonna(dove):
		_primo.chiudi()
		_tocco_nonna()
	else:
		_chiedi_animali(dove)


func _tocco_nonna() -> void:
	Gioco.nonna.guarda_chi_gioca(4.0)
	Eventi.nonna_toccata.emit()
	Gioco.nonna.tocco()


## gli animali rispondono al tocco con un gesto: quello dice quale guardare
func _chiedi_animali(dove: Vector2) -> bool:
	_preso = false
	_toccando = true
	get_tree().call_group(&"animali", &"tocca", dove)
	_toccando = false
	return _preso


func _su_gesto(nome: StringName, dove: Vector3) -> void:
	if not _toccando or _mani.attive or _fissa or not Gioco.nonna:
		return  # il gallo che canta all'alba da sé non sposta la camera
	if _primo.apri(self, nome, dove):
		_preso = true
		_primo_luogo = Gioco.nonna.luogo
		_arrivo.chiudi()


## Il punto dello schermo cade sulla nonna? Capsula dai fianchi alla testa, portata sullo schermo (i raggi di Godot
## non tengono conto della lente spostata quando c'è il pannello: la proiezione sì)
func tocca_nonna(punto: Vector2) -> bool:
	if not Gioco.nonna or not Gioco.nonna.is_visible_in_tree():
		return false
	var p := Gioco.nonna.global_position
	var basso := p + Vector3(0, 0.2, 0)
	var alto := p + Vector3(0, 1.55, 0)
	if is_position_behind(basso) or is_position_behind(alto):
		return false
	var a := unproject_position(basso)
	var b := unproject_position(alto)
	var vicino := Geometry2D.get_closest_point_to_segment(punto, a, b)
	var meta := (basso + alto) / 2.0
	var raggio := unproject_position(meta).distance_to(unproject_position(meta + global_basis.x * RAGGIO_NONNA))
	if Preferenze.tocco:
		raggio = maxf(raggio, DITO_PUNTI)
	return punto.distance_to(vicino) < raggio
