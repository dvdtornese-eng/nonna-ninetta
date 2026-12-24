extends RefCounted
## La nonna quando piove: si mette il fazzoletto se è all'aperto, lascia i lavori di fuori e va in casa, non li mette
## nel giro e ha le sue frasi. Se la mandano fuori lo stesso ci va col capo coperto, fa e poi rientra.
## Il tempo lo dà `Ambiente`. Dipende da: la nonna (nonna.gd), luoghi, giro, fazzoletto, Ambiente, Pacchi.

const Luoghi := preload("res://nonna/luoghi.gd")
const Fazzoletto := preload("res://nonna/fazzoletto.gd")

const RESTA_S := 3.0  ## s fuori, libera, prima di mettersi al riparo (finito di parlare)
const MANDATA_S := 14.0  ## se ce l'hanno mandata, fa il suo lavoro e poi rientra

const INIZIA := ["Uh, comincia a piovere! Mi copro la testa.", "Eccola, l'acqua. Meglio rientrare."]
const FINITA := ["Ha spiovuto, finalmente.", "Non piove più: fra poco si torna fuori."]
const AL_RIPARO := {
	&"pozzo": "Il secchio aspetta: oggi l'acqua la porta il cielo.",
	&"orto": "La cicoria la raccolgo quando spiove.",
	&"uliveto": "Gli ulivi si bagnano anche senza di me. Vado dentro.",
	&"belvedere": "Con questa pioggia il mare lo guardo un'altra volta.",
}
const MANDATA := ["Con quest'acqua mi copro bene la testa e faccio in fretta.", "Va bene, ma col fazzoletto in testa."]
const FRASI := {
	&"tocco": ["Che acqua! Meno male che ho il fazzoletto in testa.", "Vieni al riparo, che ti prende un malanno."],
	&"riposo": ["Riposo gli occhi un minuto. Se mi tocchi, torno."],  # in sala resta in piedi: niente «mi siedo»
	&"sveglia": ["Eccomi, eccomi! Mi ero incantata a sentire la pioggia."],
}

var fazzoletto := Fazzoletto.new()

var _n: Nonna
var _pioveva := false
var _fuori_da := 0.0  ## s che è fuori sotto l'acqua senza altro da dire
var _meta: StringName = &""  ## l'ultimo luogo dove stava andando
var _mandata := false
var _da_dire := false


func prepara(nonna: Nonna) -> void:
	_n = nonna
	_pioveva = piove()


static func piove() -> bool:
	return Ambiente.tempo == &"pioggia"


## un lavoro all'aperto
static func scoperto(luogo: StringName) -> bool:
	var st: Dictionary = Luoghi.stazioni().get(luogo, {})
	return not st.is_empty() and not st.dentro


## dove va a riposare: al belvedere, o in sala se piove e la casa c'è
func dove_riposa() -> StringName:
	return &"sala" if piove() and Pacchi.pronto(&"casa") else &"belvedere"


## le frasi adatte: quelle della pioggia se piove (al tocco solo se è fuori), se no quelle di sempre
func frasi(quali: StringName, di_sempre: Array) -> Array:
	if not piove() or (quali == &"tocco" and _n.dentro):
		return di_sempre
	return FRASI.get(quali, di_sempre)


func avanza(dt: float) -> void:
	var p := piove()
	_copri(p and not _n.dentro)
	if p != _pioveva:
		_pioveva = p
		_fuori_da = 0.0
		if _n.pronta() and not _n.dentro and not Gioco.in_cucina and not _n.sta_parlando():
			_n.di((INIZIA if p else FINITA).pick_random())
	_segui(p)
	if not p or not _puo_ripararsi():
		_fuori_da = 0.0
		return
	_fuori_da += dt
	if _fuori_da < (MANDATA_S if _mandata else RESTA_S) or not Pacchi.pronto(&"casa"):
		return
	var era := _n.luogo
	if _n.cambia() != &"":
		_fuori_da = 0.0
		_mandata = false
		if AL_RIPARO.has(era):
			_n.di(AL_RIPARO[era])


func _copri(si: bool) -> void:
	if si and not fazzoletto.maglia:
		fazzoletto.prepara(_n.scheletro())
	if fazzoletto.maglia:
		fazzoletto.maglia.visible = si


## Sotto l'acqua il giro non la porta fuori: se la meta è all'aperto ce l'ha mandata qualcuno
func _segui(p: bool) -> void:
	if _n.luogo != _meta:
		var prima := _meta
		_meta = _n.luogo
		_mandata = p and prima != &"" and scoperto(_meta)
		_da_dire = _mandata
	# la frase la dice arrivata: detta per strada faceva voltare lei e la camera a metà cammino
	if _da_dire and not _n.in_cammino and _n.pronta():
		_da_dire = false
		if p and not Gioco.in_cucina and not _n.sta_parlando():
			_n.di(MANDATA.pick_random())


func _puo_ripararsi() -> bool:
	return _n.pronta() and not _n.dentro and scoperto(_n.luogo) and _n.giro_acceso() and not Gioco.in_cucina \
		and not Preferenze.calmo() and _n.stato == &"AttivitaQuotidiana" and _n.libera()
