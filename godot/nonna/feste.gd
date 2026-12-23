extends RefCounted
## Ciò che fa quando si cucina insieme (W.cheer e W.boost del gioco three.js). «festeggia»: ricetta finita, batte le
## mani e le alza; se stava per portare il piatto, lo prende dopo. «sprona»: un aiuto; se sta lavorando ci mette
## lena (con uno sbuffo di farina alla spianatoia) e fa sì col capo, se è libera alza il pugno: «forza!».
## La battuta la dice solo se non sta già dicendo altro: la frase della ricetta, dalla cucina, vince.
## Un passo fatto con le mani: mentre chi gioca lavora lei è nascosta, appena ricompare batte le mani.

const FESTA: Array[String] = ["Evviva! Che profumo, si mangia!", "Battimani! Ce l'abbiamo fatta insieme.", "Questa sì che è una soddisfazione!"]
const SPRONA: Array[String] = ["Forza, che ci siamo!", "Su, che le mani imparano facendo.", "Dai, ancora un poco e ci siamo."]
const LENA_S := 1.6
const APPLAUSO_ENTRO_S := 30.0  ## più tardi il passo è passato di mente

var _n: Nonna
var _poi: StringName = &""  ## dove portare il piatto, finito di festeggiare
var _applauso_entro := -1.0  ## tempo entro cui battere le mani per il passo riuscito (−1 = niente)


func prepara(nonna: Nonna) -> void:
	_n = nonna


func festeggia() -> void:
	_n.attivita()
	_n.guarda_chi_gioca(5.0)
	_n.viso.espressione(&"sorriso", 3.0)
	_dici(FESTA)
	# in cammino batte le mani senza fermarsi; ferma, lascia tutto e si volta
	var intero := not _n.in_cammino
	_gesto(&"FestaT" if intero else &"Festa", intero)
	rimanda_piatto()


func sprona() -> void:
	_n.attivita()
	_n.guarda_chi_gioca(3.0)
	_n.viso.espressione(&"sorriso", 2.0)
	_dici(SPRONA)
	var g: StringName = _n.gesti.qui()
	if not _n.in_cammino and g != &"" and _n.clip_corrente() == g:
		_n.gesti.fretta_fino = _n.tempo + LENA_S
		if _n.luogo == &"tavola":
			Eventi.gesto.emit(&"farina", _n.mano_destra())
		_gesto(&"Cenno", false)
	else:
		_gesto(&"Cenno" if _n._piatto.fase != &"" else &"Forza", false)


## se ha appena preso il piatto, lo posa un momento: le mani servono
func rimanda_piatto() -> void:
	var s: Dictionary = _n._saluto.in_corso
	if _n._piatto.fase != &"porta" or s.is_empty() or not s.nome in [&"Festa", &"FestaT"]:
		return
	_poi = _n.luogo
	_n._piatto.togli(true)
	_n.gesti.al_posto = &"Idle"


func applaudi_dopo() -> void:
	_applauso_entro = _n.tempo + APPLAUSO_ENTRO_S


func _applaudi() -> void:
	if _applauso_entro < 0.0 or not _n.is_visible_in_tree() or _n.in_cammino or _n.gesti.osserva or _n._saluto.attivo():
		return
	var in_tempo := _n.tempo <= _applauso_entro
	_applauso_entro = -1.0
	if not in_tempo:
		return
	_n.guarda_chi_gioca(4.0)
	_n.viso.espressione(&"sorriso", 3.0)
	var g: StringName = _n.gesti.qui()
	var al_lavoro: bool = g != &"" and _n.clip_corrente() == g and not _n.gesti.in_intervallo("libera", _n.voce_clip().t, 0.0, 0.0)
	if al_lavoro:
		_n.saluta()  # ha le mani impegnate: ne alza una
	else:
		_gesto(&"FestaT", true)


func avanza() -> void:
	_applaudi()
	if _poi == &"":
		return
	if _n.luogo != _poi or _n.gesti.al_posto != &"Idle":
		_poi = &""  # l'hanno mandata altrove
	elif not _n._saluto.attivo():
		_poi = &""
		_n._piatto.comincia()
		_n.gesti.al_posto = &""


func _gesto(nome: StringName, intero: bool) -> void:
	if _n._saluto.attivo() or _n._cammino.porta_attiva or not _n._anim.clip.has(nome):
		return
	var g: StringName = _n.gesti.qui()
	var fermo: Dictionary = _n._anim.voce() if intero and g != &"" and _n.clip_corrente() == g else {}
	_n._saluto.comincia(_n._anim, _n._cammino.piano, nome, fermo)
	if intero:
		var occhio: Vector3 = _n._occhio()
		var verso := atan2(occhio.x - _n._cammino.pos.x, occhio.z - _n._cammino.pos.z)
		_n.guarda_chi_gioca(_n._saluto.prepara_volta(_n._anim, _n._cammino.piano, _n.rotation.y, verso, _n._cammino.faccia))


func _dici(frasi: Array[String]) -> void:
	if _n.pagina_corrente() == "":
		_n.di(frasi.pick_random(), {"stato": &"Spiegazione"})
