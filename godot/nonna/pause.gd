extends RefCounted
## Le attese non sono vuote. Quando non ha da lavorare, camminare né parlare (aspetta il forno, guarda le mani di chi
## cucina, ha servito il piatto, riposa) fra un respiro e l'altro fa una piccola cosa: si asciuga le mani, si
## sistema i capelli, si stira, mette il pugno sul fianco, si tocca il mento, annusa quel che cuoce. Mai due volte di
## fila la stessa. Sceglie la clip; a suonarla e a lasciarla è gesti.gd (`gesti.pausa`).

const TUTTE: Array[StringName] = [&"PausaGrembiule", &"PausaCiocca", &"PausaReni", &"PausaFianco", &"PausaMento"]
const AI_FUOCHI: Array[StringName] = [&"PausaAnnusa", &"PausaGrembiule", &"PausaMento", &"PausaFianco"]
## seduta sul sedile: niente che chieda di stare in piedi
const DA_SEDUTA: Array[StringName] = [&"PausaGrembiule", &"PausaCiocca", &"PausaMento", &"PausaAnnusa"]
## mentre chi gioca cucina: cose piccole, che non distraggono
const GUARDANDO: Array[StringName] = [&"PausaMento", &"PausaGrembiule", &"PausaCiocca"]
## a riposo i gesti del belvedere non girano in tondo: finito un giro, due piccole cose e poi ricomincia
const CONTEMPLA: Array[StringName] = [&"Belvedere", &"Sera"]
const PRIMA := Vector2(1.5, 3.0)  ## s di respiro prima della prima
const TRA := Vector2(2.0, 4.0)  ## s fra una e l'altra
const GUARDANDO_TRA := Vector2(3.5, 6.0)

var _n: Nonna
var _caso := RandomNumberGenerator.new()  ## suo: non sposta le scelte del giro quotidiano (le prove fissano il seme)
var _attesa := 0.0
var _tra := 2.0
var _ultima: StringName = &""
var _coda: Array = []  ## [clip, secondi]: la fila fra un giro e l'altro del belvedere


func prepara(nonna: Nonna) -> void:
	_n = nonna
	_caso.randomize()
	_tra = _caso.randf_range(PRIMA.x, PRIMA.y)


## per le prove
func semina(seme: int) -> void:
	_caso.seed = seme


func scorda() -> void:
	_n.gesti.pausa = &""
	_coda = []
	_attesa = 0.0
	_tra = _caso.randf_range(PRIMA.x, PRIMA.y)


## Prima di `gesti.scegli`: decide se cominciare o finire una piccola cosa
func avanza(dt: float) -> void:
	if not _ferma_davvero():
		scorda()
		return
	var clip: StringName = _n.gesti.pausa
	if clip != &"":
		var v := _n.voce_clip()
		var quanto: float = _coda[0][1] if not _coda.is_empty() else _n._anim.durata(clip)
		if v.get("nome", &"") == clip and v.t >= quanto - 0.05:
			_coda.pop_front()
			_n.gesti.pausa = _coda[0][0] if not _coda.is_empty() else &""
			_attesa = 0.0
		return
	var base: StringName = _n.gesti.clip_ora(false, _n.tempo)
	if base == &"Idle":
		_attesa += dt
		if _attesa >= _tra:
			_n.gesti.pausa = _scegli(_quali())
			var spazio := GUARDANDO_TRA if _n.gesti.osserva else TRA
			_tra = _caso.randf_range(spazio.x, spazio.y)
	elif base in CONTEMPLA and not _n.giro_acceso() and not Gioco.in_cucina:
		var v := _n.voce_clip()
		if v.get("nome", &"") == base and v.cicli >= 1:
			var prima := _scegli(_quali())
			var poi := _scegli(_quali())
			_coda = [[prima, _n._anim.durata(prima)], [&"Idle", _caso.randf_range(1.5, 3.0)], [poi, _n._anim.durata(poi)]]
			_n.gesti.pausa = prima
	else:
		_attesa = 0.0


## niente che chieda le gambe, le mani o la voce
func _ferma_davvero() -> bool:
	return not Preferenze.calmo() and not _n.in_cammino and _n._cammino.voluto.is_empty() and not _n.sta_parlando() \
			and not _n._saluto.attivo() and not _n._richiamo.attivo() and _n._piatto.fase in [&"", &"servito", &"resta"]


func _quali() -> Array[StringName]:
	if _n.gesti.osserva:
		return GUARDANDO
	if _n._seduta.k > 0.0:
		return DA_SEDUTA
	return AI_FUOCHI if _n.luogo in [&"forno", &"focolare"] else TUTTE


func _scegli(rosa: Array[StringName]) -> StringName:
	var buone := rosa.filter(func(c: StringName) -> bool: return c != _ultima and _n._anim.clip.has(c))
	if buone.is_empty():
		return &""
	_ultima = buone[_caso.randi() % buone.size()]
	return _ultima
