class_name CameraNonna
extends Camera3D
## La camera che segue la nonna (mondo.js «camera e interazione»): inseguimento morbido girandole intorno, inquadratura
## di ogni luogo, orbita col dito o col mouse, pizzico e rotella, niente muri né terreno attraversati, il centro nella
## parte dello schermo libera dal pannello. Riconosce il tocco sulla nonna (capsula analitica).
## Dipende da: Gioco.nonna, Quote, Preferenze, Eventi.

const Luoghi := preload("res://nonna/luoghi.gd")
const Ostacoli := preload("res://camera/ostacoli.gd")

const TESTA_SOPRA := 0.24  ## dal centro della testa al bordo alto dell'inquadratura, con un po' d'aria (m)
const CAMPO_ALTO := 56.0  ## gradi, schermo in piedi
const CAMPO_FOGLIO := 66.0  ## col foglio a metà resta una striscia: si allarga per farci stare viso e mani
## dove sta la testa nella parte libera (0 = bordo alto): col foglio a metà più in basso, per il fumetto sopra
const TESTA_IN_FOGLIO := 0.47
const TESTA_IN_SCENA := 0.28
const CAMPO_LARGO := 44.0
const ZOOM := Vector2(0.55, 2.2)
const ALZO := Vector2(-0.6, 0.9)
const ENTRATA_S := 5.0
const ENTRATA_DA := Vector3(24.0, 20.0, 30.0)
## la ripresa d'arrivo, da ponente verso levante: la nonna al pozzo, la masseria a sinistra, a destra il mare e il cielo.
## Resta finché lei non si muove e nessuno gira o ingrandisce la vista.
const ARRIVO_DA := Vector3(-9.0, 4.2, -1.0)
const ARRIVO_A := Vector3(8.0, 2.2, 1.8)
const ARRIVO_A_STRETTO := Vector3(8.0, 2.2, -0.9)  ## sul telefono si gira verso la masseria: portale, finestre e lei a destra
const TOCCO_S := 0.3
const TOCCO_PUNTI := 10.0
const DOPPIO_S := 0.32
const RAGGIO_NONNA := 0.3
const DITO_PUNTI := 22.0  ## sul telefono la nonna è piccola: vale anche il tocco che le passa accanto

var imbardata := 0.0
var alzo := 0.0
var zoom := 1.0

var _pos := Vector3(7, 4.5, 12)
var _sguarda := Vector3(0, 1.4, 0)
var _alza := 0.0  ## quanto sta più in alto del solito per vederle le gambe oltre un muretto
var _fissa := false
var _arrivo := false  ## si sta ancora sulla ripresa d'arrivo
var _entrata := 0.0
var _senza_entrata := false  ## si è già aperta una ricetta: niente discesa dall'alto
var _da_saltare := false  ## passata la porta: si riposiziona al primo fotogramma, quando lei è già di là
var _libero := Rect2()
var _campo := CAMPO_LARGO
var _ostacoli := Ostacoli.new()
var _tocchi: Dictionary = {}  ## indice del dito (o −1 per il mouse) → posizione
var _giu_ms := 0
var _giu_dove := Vector2.INF
var _ultimo_tocco_ms := -1000
var _pizzico := 0.0
var _zoom_pizzico := 1.0

## inquadratura ravvicinata sulle mani di chi gioca (cucina)
var _mani := false
var _mani_da := Transform3D.IDENTITY
var _mani_a := Transform3D.IDENTITY
var _mani_t := 1.0  ## s trascorsi
var _mani_dur := 1.0
var _campo_da := 0.0
var _campo_ora := 0.0  ## campo visivo di adesso; 0 = quello normale
var _campo_meta := 0.0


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
	Eventi.mondo_pronto.connect(_entra)
	Eventi.passo_ricetta.connect(func(_s: String, _i: int, _p: Dictionary) -> void: _chiudi_entrata())
	Eventi.vista_cambiata.connect(func(v: StringName, _s: String) -> void:
		if v in [&"ricetta", &"cucina"]:
			_chiudi_entrata())
	Eventi.dentro_fuori.connect(func(_d: bool) -> void: _da_saltare = true)
	get_viewport().size_changed.connect(_misura)
	_misura()


func _misura() -> void:
	var s := get_viewport().get_visible_rect().size
	_campo = lerpf(CAMPO_ALTO, CAMPO_FOGLIO, clampf((0.75 - _quota_libera()) / 0.3, 0.0, 1.0)) if s.x < s.y else CAMPO_LARGO
	_proietta()


## Il centro della vista nella parte libera dello schermo: la «lente spostata», senza girare la camera
func _proietta() -> void:
	var campo := _campo_ora if _campo_ora > 0.0 else _campo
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
	_ostacoli.prepara()
	if not Gioco.nonna or _fissa or _senza_entrata:
		return
	_arrivo = true
	if Preferenze.calmo():
		salta_dietro()
		return
	_entrata = ENTRATA_S
	_pos = Gioco.nonna.global_position + ENTRATA_DA
	_sguarda = Gioco.nonna.testa()


## Chi apre una ricetta vuole vedere lei subito: la discesa iniziale si chiude (o non parte nemmeno)
func _chiudi_entrata() -> void:
	_senza_entrata = true
	_arrivo = false
	if _entrata > 0.0:
		salta_dietro()


# --- ciò che usano gli altri reparti

## Porta la camera su un'inquadratura ravvicinata (le mani di chi cucina) in «durata» secondi e ferma l'orbita col
## dito. «trasformazione» è nel mondo; «campo» in gradi (0 = quello normale). Si torna con lascia_mani().
func mani(trasformazione: Transform3D, campo: float, durata: float) -> void:
	_mani_da = global_transform
	_mani_a = trasformazione.orthonormalized()
	_campo_da = _campo_ora if _campo_ora > 0.0 else _campo
	_campo_meta = campo if campo > 0.0 else _campo
	_mani_dur = 0.01 if Preferenze.calmo() else maxf(0.01, durata)
	_mani_t = 0.0
	_mani = true
	_arrivo = false
	_entrata = 0.0
	_tocchi.clear()


## Lascia le mani: la camera torna a seguire la nonna, morbida, e la nonna torna al suo posto
func lascia_mani() -> void:
	if not _mani:
		return
	_mani = false
	# riparte da dove sta, guardando dove sta guardando: niente scatti
	_pos = global_position
	_alza = 0.0
	var lontano := _pos.distance_to(Gioco.nonna.testa()) if Gioco.nonna else 2.0
	_sguarda = _pos - global_basis.z * maxf(0.5, lontano)
	if Gioco.nonna:
		Gioco.nonna.lascia_mani()


func sulle_mani() -> bool:
	return _mani


func _passo_mani(dt: float) -> void:
	_mani_t = minf(_mani_dur, _mani_t + dt)
	var u := _mani_t / _mani_dur
	u = u * u * u * (u * (u * 6.0 - 15.0) + 10.0)
	global_transform = _mani_da.interpolate_with(_mani_a, u)
	_campo_ora = lerpf(_campo_da, _campo_meta, u)
	_proietta()


## Ferma la camera in un punto (prove); fissa(false) la libera
func fissa(si: bool, da: Vector3 = Vector3.ZERO, verso: Vector3 = Vector3.ZERO, campo: float = 0.0) -> void:
	_fissa = si
	_entrata = 0.0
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
	_arrivo = false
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


## Va subito dove deve stare (dopo la porta, o quando la nonna compare altrove)
func salta_dietro() -> void:
	if _fissa or not Gioco.nonna:
		return
	_da_saltare = false
	_entrata = 0.0
	_pos = _voluta()
	_sguarda = _mira()
	_alza = _quanto_alzare()
	_applica()


# --- il fotogramma

func _process(delta: float) -> void:
	passo_camera(minf(delta, 0.05))


func passo_camera(dt: float) -> void:
	if _fissa or not Gioco.nonna:
		return
	if _mani:
		_passo_mani(dt)
		return
	if _campo_ora > 0.0:  # tornando dalle mani il campo visivo si riapre piano
		_campo_ora = lerpf(_campo_ora, _campo, 1.0 - exp(-dt * 4.0))
		if absf(_campo_ora - _campo) < 0.05:
			_campo_ora = 0.0
		_proietta()
	if _da_saltare:
		salta_dietro()
	if _entrata > 0.0:
		_passo_entrata(dt)
		return
	var nonna := Gioco.nonna
	var calmo := Preferenze.calmo()
	var mira := nonna.mira_camera() != null
	var k := 1.0 if calmo else 1.0 - exp(-dt * (1.6 if nonna.in_cammino else 2.4))
	var ks := 1.0 if calmo else 1.0 - exp(-dt * (2.5 if mira else 4.0))
	_verso(_voluta(), k)
	_sguarda = _sguarda.lerp(_mira(), ks)
	# si controlla dove la camera è davvero, non dove vorrebbe: mentre insegue resta indietro
	var serve := _quanto_alzare()
	# sale in fretta e scende piano, così non saltella lungo un muretto
	_alza = lerpf(_alza, serve, 1.0 if calmo else 1.0 - exp(-dt * (4.0 if serve > _alza else 1.2)))
	_applica()


## L'entrata: dall'alto e da lontano scende fino all'inquadratura del luogo, e ci arriva proprio allo scadere
func _passo_entrata(dt: float) -> void:
	_entrata = maxf(0.0, _entrata - dt)
	var u := 1.0 - _entrata / ENTRATA_S
	u = u * u * (3.0 - 2.0 * u)
	var rimane := _entrata
	_entrata = 0.0  # la meta è l'inquadratura vera del luogo
	var meta := _voluta()
	var mira := _mira()
	_entrata = rimane
	_pos = (Gioco.nonna.global_position + ENTRATA_DA).lerp(meta, u)
	_sguarda = Gioco.nonna.testa().lerp(mira, u)
	_applica()


## vale solo al pozzo, ferma, con la vista non toccata: al primo cambio si lascia per sempre
func _in_arrivo() -> bool:
	if _arrivo:
		var n := Gioco.nonna
		_arrivo = not n.dentro and not n.in_cammino and n.luogo == &"pozzo" and imbardata == 0.0 and alzo == 0.0 and zoom == 1.0
	return _arrivo


func _quanto_alzare() -> float:
	if Gioco.nonna.dentro or _in_arrivo():
		return 0.0
	return _ostacoli.alzata(Gioco.nonna.global_position, _pos)


func _applica() -> void:
	var da := _pos + Vector3(0, _alza, 0)
	if da.distance_squared_to(_sguarda) > 0.01:
		look_at_from_position(da, _sguarda)


## dove guarda: in altezza mette la testa al suo posto nella parte libera (sopra ci sta il fumetto, sotto le mani);
## di lato va verso il punto scritto dalla scena del gesto, senza far uscire il viso
func _mira() -> Vector3:
	if _in_arrivo():
		var s := get_viewport().get_visible_rect().size
		return ARRIVO_A_STRETTO if s.x < s.y else ARRIVO_A
	var testa := Gioco.nonna.testa()
	var quota := _quota_libera()
	var mezza := _pos.distance_to(testa) * tan(deg_to_rad(_campo) / 2.0)  # mezzo schermo in metri, alla testa
	var mira := testa
	var m: Variant = Gioco.nonna.mira_camera()
	if m != null:
		var s := get_viewport().get_visible_rect().size
		var largo := mezza * (_libero.size.x if _libero.has_area() else s.x) / maxf(1.0, s.y)
		# su uno schermo largo lei resta quasi al centro della parte libera: il punto del gesto la sposta poco
		var lato := Vector2(m.x - testa.x, m.z - testa.z).limit_length(largo * (0.45 if s.x < s.y else 0.16))
		mira += Vector3(lato.x, 0, lato.y)
	var dove := lerpf(TESTA_IN_FOGLIO, TESTA_IN_SCENA, clampf((quota - 0.4) / 0.45, 0.0, 1.0))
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
		return ARRIVO_DA
	var nonna := Gioco.nonna
	var p := nonna.global_position
	var st: Dictionary = Luoghi.stazioni().get(nonna.luogo, {})
	var off: Vector3
	if nonna.in_cammino or st.is_empty():
		var h := nonna.direzione()
		var avanti := Vector3(sin(h), 0, cos(h))
		var lontano := 2.3 if nonna.dentro else 3.4
		var lato := 0.9 if nonna.dentro else 1.6
		off = avanti * lontano + Vector3(avanti.z * lato, 1.6 if nonna.dentro else 1.75, -avanti.x * lato)
	else:
		off = st.camera
	if not nonna.dentro:
		# e si sta un poco più indietro, quanto serve perché ci stiano 1,35 m di altezza (al più un terzo in più)
		var serve := 1.35 / (_quota_libera() * 2.0 * tan(deg_to_rad(_campo) / 2.0))
		off *= clampf(serve / maxf(0.1, off.length()), 1.0, 1.33)
	var out := p + _girata(off, 1.0)
	if nonna.dentro:
		out = _in_casa(p, off)
	else:
		out.y = maxf(out.y, maxf(Quote.altezza(out.x, out.z) + 0.7, p.y + 0.4))
		out = _ostacoli.guarda_oltre(p, out)
		out.y = maxf(out.y, Quote.altezza(out.x, out.z) + 0.5)
	return out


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
		out = _nella_stanza(p + _girata(off, k), p.x)
		out.y = clampf(out.y, Quote.INTERNI_Y + 0.5, Quote.INTERNI_Y + 3.2)
		if imbardata == 0.0 and alzo == 0.0 and zoom == 1.0:
			break
		# si devono vedere sia il viso sia le mani
		if _ostacoli.libera_dentro(testa, out).is_equal_approx(out) and _ostacoli.libera_dentro(busto, out).is_equal_approx(out):
			break
	return out


func _nella_stanza(q: Vector3, x_nonna: float) -> Vector3:
	var r := Luoghi.stanza(x_nonna)
	q.x = clampf(q.x, r.x + 0.25, r.y - 0.25)
	q.z = clampf(q.z, -2.55, 2.55)
	return q


## va dove deve girando intorno alla nonna (angolo, distanza e altezza ciascuno per conto suo): passando dall'altra
## parte non le passa attraverso
func _verso(voluta: Vector3, k: float) -> void:
	var n := Gioco.nonna.global_position
	var o := Vector2(_pos.x - n.x, _pos.z - n.z)
	var w := Vector2(voluta.x - n.x, voluta.z - n.z)
	if k >= 1.0 or o.length() < 0.05 or w.length() < 0.05 or o.length() > 40.0:
		_pos = _pos.lerp(voluta, k)
		return
	var a0 := atan2(o.x, o.y)
	var a := a0 + wrapf(atan2(w.x, w.y) - a0, -PI, PI) * k
	var r := lerpf(o.length(), w.length(), k)
	_pos = Vector3(n.x + sin(a) * r, lerpf(_pos.y, voluta.y, k), n.z + cos(a) * r)
	if Gioco.nonna.dentro:
		_pos = _nella_stanza(_pos, n.x)


# --- dito e mouse

func _unhandled_input(event: InputEvent) -> void:
	if _mani:
		return  # sulle mani comanda la cucina
	if event is InputEventScreenTouch:
		if event.pressed:
			_giu(event.index, event.position)
		else:
			_su(event.index, event.position, event.canceled)
	elif event is InputEventScreenDrag:
		_muove(event.index, event.position)
	elif event is InputEventMagnifyGesture:
		zoom = clampf(zoom / maxf(0.2, event.factor), ZOOM.x, ZOOM.y)
	elif event is InputEventMouse and event.device != InputEvent.DEVICE_ID_EMULATION:
		if event is InputEventMouseButton:
			if event.button_index == MOUSE_BUTTON_LEFT:
				if event.pressed:
					_giu(-1, event.position)
				else:
					_su(-1, event.position, false)
			elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
				var passo: float = 0.1 * (event.factor if event.factor > 0.0 else 1.0)
				zoom = clampf(zoom * (1.0 + passo * (-1.0 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0)), ZOOM.x, ZOOM.y)
		elif event is InputEventMouseMotion:
			_muove(-1, event.position)


func _distanza_dita() -> float:
	var v := _tocchi.values()
	return (v[0] as Vector2).distance_to(v[1])


func _giu(dito: int, dove: Vector2) -> void:
	_tocchi[dito] = dove
	if _tocchi.size() == 1:
		_giu_ms = Time.get_ticks_msec()
		_giu_dove = dove
	else:
		_giu_dove = Vector2.INF  # due dita: non è un tocco
		if _tocchi.size() == 2:
			_pizzico = _distanza_dita()
			_zoom_pizzico = zoom


func _muove(dito: int, dove: Vector2) -> void:
	if not _tocchi.has(dito):
		return
	var d: Vector2 = dove - _tocchi[dito]
	_tocchi[dito] = dove
	if _tocchi.size() == 1:
		imbardata = wrapf(imbardata - d.x * 0.006, -PI, PI)
		alzo = clampf(alzo + d.y * 0.004, ALZO.x, ALZO.y)
	elif _tocchi.size() == 2:
		zoom = clampf(_zoom_pizzico * _pizzico / maxf(20.0, _distanza_dita()), ZOOM.x, ZOOM.y)


func _su(dito: int, dove: Vector2, annullato: bool) -> void:
	if not _tocchi.erase(dito) or annullato or not _tocchi.is_empty() or _giu_dove == Vector2.INF:
		return
	var ms := Time.get_ticks_msec()
	if ms - _giu_ms >= TOCCO_S * 1000.0 or dove.distance_to(_giu_dove) >= TOCCO_PUNTI:
		return
	if ms - _ultimo_tocco_ms < DOPPIO_S * 1000.0:  # doppio tocco: la vista torna com'era
		imbardata = 0.0
		alzo = 0.0
		zoom = 1.0
	_ultimo_tocco_ms = ms
	if tocca_nonna(dove):
		Gioco.nonna.guarda_chi_gioca(4.0)
		Eventi.nonna_toccata.emit()
		Gioco.nonna.tocco()
	else:
		get_tree().call_group(&"animali", &"tocca", dove)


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
