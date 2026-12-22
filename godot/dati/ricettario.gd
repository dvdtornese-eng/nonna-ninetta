extends Node
## Il ricettario e i dati di chi gioca (API ricettario.php, stesse regole di gioco.js).
## Qui ci sono lo stato e le regole; la rete è in rete_ricettario.gd, le liste personali in stato_personale.gd,
## la ricerca in ricerca.gd. Le viste ascoltano `caricato` e `mio_cambiato`.

signal caricato()  ## ricette pronte o aggiornate (anche dopo un tentativo fallito: guardare `rete`)
signal mio_cambiato()  ## preferite, salvate, preparate, scoperte

const CODA := "ninetta-coda"  ## [{chi, azione, corpo}]: scritture personali che aspettano la rete o l'accesso
const MAX_CODA := 60
const CACHE := "ninetta-cache"  ## {quando: ms, d: risposta di «tutte»}
const ATTESA_IA := 45.0  ## secondi: il server aspetta al massimo due modelli da 20

var ricette: Array = []  ## le schede intere, in ordine di titolo
var categorie: Array = []
var rete: StringName = &"attesa"  ## attesa, ok, cache, errore
var quando_cache := 0.0  ## ms: il giorno della copia usata senza rete
var account := false
var redazione := false
var mio := StatoPersonale.vuoto()
var festa := {}  ## la festa di oggi: {chiave, nome, ricette: [{slug, titolo}]} oppure {}
var stagione: StringName = &"estate"
var caricando := false
var ritenta_ogni := 10.0  ## secondi fra un tentativo e l'altro quando non c'è nessuna ricetta da mostrare
var _in_attesa := false

# stato delle viste che deve restare passando da una all'altra
var filtri := Ricerca.filtri_vuoti()
var filtri_aperti := false
var aperta := ""  ## slug della ricetta sullo schermo (contesto per la chat)
var passo_corrente := -1  ## indice del passo che si sta cucinando, −1 fuori dalla cucina
var da_registrare := {}  ## {slug, porzioni}: la ricetta appena portata in tavola, la segna la vista «fine»

var ia_attiva := false
var storia_chat: Array = []  ## [{role, content}], solo le risposte dell'IA (contesto per chiedi.php)

var http: RicettarioRete
var timer: TimerInCorso  ## i timer dei passi avviati
var _csrf := ""
var _chi := ""  ## impronta dell'account (mai il nome) per la coda delle scritture
var _svuotando := false
var _mondo_visto := false  ## la schermata d'attesa è andata via: da qui gli avvisi si possono mostrare
var _per_slug := {}


func _init() -> void:
	http = RicettarioRete.new()
	add_child(http)
	timer = TimerInCorso.new()
	add_child(timer)


func _ready() -> void:
	stagione = Ambiente.stagione
	Eventi.mondo_pronto.connect(func() -> void: _mondo_visto = true)  # collegato per primo: l'avviso in attesa lo trova già vero
	# nelle prove senza schermo (GUT) non si va in rete da soli
	if DisplayServer.get_name() != "headless":
		carica.call_deferred()


## Carica se non è ancora stato fatto: le viste lo chiamano senza pensarci
func assicura() -> void:
	if rete == &"attesa" and not caricando:
		carica()


## Ricette, poi le cose di chi gioca, poi l'IA. «Riprova» richiama questa
func carica(pronta: Dictionary = {}) -> void:
	if caricando:
		return
	caricando = true
	await _sessione()
	await _carica_ricette(pronta)
	caricando = false
	if rete == &"errore":
		_ritenta_fra_poco()
	_applica_mondo()
	# il quaderno di questo dispositivo PRIMA di annunciare le ricette: le viste ci scrivono subito (le scoperte), e
	# scrivendo su un quaderno ancora vuoto cancellerebbero preferite e preparate
	if not account:
		_mio_locale()
	timer.riprendi(ricette)
	caricato.emit()
	await _carica_mio()
	await _inizia_ia()


func riprova() -> void:
	if caricando:
		return
	await carica()
	if rete == &"ok":
		Eventi.avviso.emit("Ricettario aggiornato.")
	elif rete == &"errore":
		Eventi.avviso.emit("Ancora niente: riprova tra poco.")


func ricetta(slug: String) -> Dictionary:
	return _per_slug.get(slug, {})


## Le ricette della stagione di adesso (vista Casa)
func di_stagione() -> Array:
	return ricette.filter(func(r: Dictionary) -> bool: return (r.get("stagioni", []) as Array).has(String(stagione)))


## Segna una ricetta: stato = preferita, salvata, vista, preparata
func segna(slug: String, stato: String, attivo: bool) -> void:
	if not StatoPersonale.LISTE.has(stato):
		return
	var cambiato := StatoPersonale.segna(mio, slug, stato, attivo)
	if cambiato:
		mio_cambiato.emit()
	if account:
		var e := await _scrivi("stato", {"slug": slug, "stato": stato, "attivo": attivo})
		if e != "":
			Eventi.avviso.emit(e)
	elif stato != "vista" and cambiato:
		StatoPersonale.salva_locale(mio)


## Un luogo o una festa incontrati (vanno nel quaderno)
func scopri(tipo: String, chiave: String) -> void:
	if not StatoPersonale.scopri(mio, tipo, chiave):
		return
	mio_cambiato.emit()
	if account:
		await _scrivi("scoperta", {"tipo": tipo, "chiave": chiave})
	else:
		StatoPersonale.salva_locale(mio)


## La ricetta portata in tavola: cronologia del quaderno, sul server o qui
func registra_preparata(slug: String, porzioni: int) -> void:
	var r := ricetta(slug)
	if r.is_empty():
		return
	StatoPersonale.preparata(mio, slug, str(r.titolo), porzioni)
	mio_cambiato.emit()
	if account:
		var e := await _scrivi("preparata", {"slug": slug, "porzioni": porzioni})
		if e != "":
			Eventi.avviso.emit(e)
	else:
		StatoPersonale.salva_locale(mio)


## «Nonna, cosa preparo?»: {trovate, ricette: [slug]}
func proponi(richiesta: String) -> Dictionary:
	var r := await http.richiesta(Rete.gioco("ricettario.php?azione=proponi&q=" + richiesta.uri_encode()))
	if _va_bene(r):
		var slug: Array = (r.dati.get("ricette", []) as Array).map(func(x: Dictionary) -> String: return str(x.slug))
		return {"trovate": bool(r.dati.get("trovate", false)), "ricette": slug.filter(func(s: String) -> bool: return _per_slug.has(s))}
	return Ricerca.proponi(ricette, richiesta)


## Chiede alla nonna: rende {testo, ia: bool, ricette: [slug]}; senza IA cerca nel ricettario
func chiedi(domanda: String, slug: String = "") -> Dictionary:
	var aperta_ora := ricetta(slug if slug != "" else aperta)
	if not ia_attiva or Rete.pubblico():
		return _offline(domanda, aperta_ora, "")
	var corpo := {"domanda": domanda.left(400), "slug": slug,
		"contesto": "Sta cucinando, passo %d." % (passo_corrente + 1) if passo_corrente >= 0 else "",
		"storia": storia_chat.slice(-8)}
	var r := await http.richiesta(Rete.gioco("chiedi.php"), corpo, ["X-CSRF-Token: " + _csrf], ATTESA_IA)
	if r.codice == 403:  # gettone scaduto: se ne prende uno nuovo e si riprova una volta sola
		await _sessione()
		if _csrf != "":
			r = await http.richiesta(Rete.gioco("chiedi.php"), corpo, ["X-CSRF-Token: " + _csrf], ATTESA_IA)
	if not r.rete:
		return _offline(domanda, aperta_ora, Risposte.SENZA_RETE + " ")
	var d: Variant = r.dati
	if r.codice == 200 and d is Dictionary and d.get("ok", false) and str(d.get("testo", "")) != "":
		storia_chat.append_array([{"role": "user", "content": domanda}, {"role": "assistant", "content": str(d.testo)}])
		storia_chat = storia_chat.slice(-8)
		return {"testo": str(d.testo), "ia": true, "ricette": []}
	if r.codice in [401, 403, 503]:
		ia_attiva = false
	var prima := ""
	if r.codice == 429:  # il server dice quale limite è (al minuto, di oggi, quota): vale la sua frase
		prima = str(d.get("errore", "")) if d is Dictionary else ""
		prima = (prima if prima != "" else "Piano piano, mi gira la testa!") + " "
	return _offline(domanda, aperta_ora, prima)


func _offline(domanda: String, aperta_ora: Dictionary, prima: String) -> Dictionary:
	var e := Risposte.rispondi(domanda, ricette, aperta_ora, passo_corrente)
	return {"testo": prima + str(e.testo), "ia": false, "ricette": e.ricette}


static func _va_bene(r: Dictionary) -> bool:
	return r.rete and r.codice == 200 and r.dati is Dictionary and r.dati.get("ok", false)


## Il gettone per scrivere (CSRF): dal link pubblico non serve, si gioca in sola lettura
func _sessione() -> void:
	if Rete.pubblico():
		return
	var r := await http.richiesta(Rete.sito("/api/sessione.php"))
	if r.dati is Dictionary:
		_csrf = str(r.dati.get("csrf", "")) if r.dati.get("utente") != null else ""
		if _csrf != "":
			_chi = str(r.dati.utente).sha256_text().left(16)


## Senza ricette si riprova da soli: quando torna la rete la scheda d'errore se ne va senza toccare niente.
## La domanda è muta: le viste si ridisegnano solo se è arrivata la risposta
func _ritenta_fra_poco() -> void:
	if _in_attesa or not is_inside_tree():
		return
	_in_attesa = true
	await get_tree().create_timer(ritenta_ogni).timeout
	_in_attesa = false
	await ritenta()


func ritenta() -> void:
	if rete != &"errore" or caricando:
		return
	var r := await http.richiesta(Rete.gioco("ricettario.php?azione=tutte"))
	if rete != &"errore" or caricando:
		return
	if _va_bene(r):
		await carica(r)
	else:
		_ritenta_fra_poco()


func _carica_ricette(pronta: Dictionary = {}) -> void:
	var indirizzo := Rete.gioco("ricettario.php?azione=tutte")
	var r := pronta if not pronta.is_empty() else await http.richiesta(indirizzo)
	if not _va_bene(r):
		r = await http.richiesta(indirizzo)  # un secondo tentativo in silenzio: l'avviso solo dopo due no veri
	var dati := {}
	if _va_bene(r):
		dati = r.dati
		rete = &"ok"
		quando_cache = 0.0
		Memoria.scrivi(CACHE, {"quando": CucinaSalvata.adesso_ms(), "d": dati})
	else:
		var c: Variant = Memoria.leggi(CACHE)
		if c is Dictionary and c.get("d") is Dictionary:
			dati = c.d
			rete = &"cache"
			quando_cache = float(c.get("quando", 0))
			_avvisa_senza_rete()
		elif not ricette.is_empty():
			rete = &"cache"  # un tentativo fallito non butta via quello che c'era
			return
		else:
			rete = &"errore"
	usa(dati)


## Mai durante il caricamento: se la masseria non si vede ancora, l'avviso aspetta lei (e vale solo se serve ancora)
func _avvisa_senza_rete() -> void:
	if not _mondo_visto:
		if not Eventi.mondo_pronto.is_connected(_avvisa_senza_rete):
			Eventi.mondo_pronto.connect(_avvisa_senza_rete, CONNECT_ONE_SHOT)
		return
	if rete == &"cache":
		Eventi.avviso.emit("Senza rete: uso il ricettario salvato su questo dispositivo.")


## Mette in memoria una risposta di «tutte» (usata anche dalle prove)
func usa(dati: Dictionary) -> void:
	ricette = (dati.get("ricette", []) as Array).duplicate()
	var chiavi := {}
	for x: Dictionary in ricette:
		chiavi[x.slug] = Ricerca.piano(str(x.titolo))
	ricette.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return chiavi[a.slug] < chiavi[b.slug])
	_per_slug = {}
	for x: Dictionary in ricette:
		_per_slug[str(x.slug)] = x
	categorie = dati.get("categorie", [])
	account = bool(dati.get("account", false)) and not Rete.pubblico()
	redazione = bool(dati.get("redazione", false)) and not Rete.pubblico()
	var s := str(dati.get("stagione_oggi", ""))
	# dal ricettario salvato sul dispositivo la stagione può essere vecchia di mesi: allora vale quella della data
	stagione = StringName(s) if s != "" and rete != &"cache" and Avvio.parametro("giorno") == "" and Avvio.parametro("stagione") == "" else Ambiente.stagione
	festa = Calendario.festa(Calendario.oggi(), ricette)


func _applica_mondo() -> void:
	Ambiente.imposta(stagione, Ambiente.tempo, Calendario.festa_mondo(Calendario.oggi(), festa))


func _mio_locale() -> void:
	mio = StatoPersonale.vuoto()
	StatoPersonale.unisci(mio, StatoPersonale.locale())


func _carica_mio() -> void:
	if not account:
		mio_cambiato.emit()
		return
	await _svuota_coda()
	var r := await http.richiesta(Rete.gioco("ricettario.php?azione=mio"))
	if _va_bene(r):
		mio = StatoPersonale.vuoto()
		StatoPersonale.unisci(mio, r.dati)
		await _migra_vecchio()
	else:
		_mio_locale()
	StatoPersonale.con_coda(mio, _coda())
	mio_cambiato.emit()


## Le ricette finite nella versione 1 passano nel quaderno dell'account, una volta sola
func _migra_vecchio() -> void:
	var fatte := StatoPersonale.da_migrare()
	if fatte.is_empty() or not _va_bene(await _manda("importa_locale", {"fatte": fatte})):
		return
	StatoPersonale.segna_migrata()
	var r := await http.richiesta(Rete.gioco("ricettario.php?azione=mio"))
	if _va_bene(r):
		StatoPersonale.unisci(mio, r.dati)


## Scrittura personale sul server; torna "" se è andata, altrimenti il messaggio da mostrare. Se manca la rete o
## l'accesso è scaduto mentre si cucinava, la scrittura non si perde: resta in coda qui e parte appena si può
func _scrivi(azione: String, corpo: Dictionary) -> String:
	if not account:
		return ""
	var r := await _manda(azione, corpo)
	if _va_bene(r):
		_svuota_coda()
		return ""
	if _rifiutata(r):
		var e := str(r.dati.get("errore", ""))
		return e if e != "" else "Non sono riuscita a salvare."
	if corpo.get("stato", "") == "vista":
		return ""  # «vista» non merita né coda né avviso
	var coda := _coda()
	coda.append({"chi": _chi, "azione": azione, "corpo": corpo})
	Memoria.scrivi(CODA, coda.slice(-MAX_CODA))
	return "" if azione == "scoperta" else "L'ho segnato qui: lo metto nel tuo quaderno appena torna il collegamento."


## Una scrittura, con il gettone rinnovato una volta se è scaduto
func _manda(azione: String, corpo: Dictionary) -> Dictionary:
	var r := {"rete": false, "codice": 0, "dati": null}
	for giro in 2:
		if _csrf == "" or giro > 0:
			await _sessione()
		if _csrf == "":
			return r
		r = await http.richiesta(Rete.gioco("ricettario.php?azione=" + azione), corpo, ["X-CSRF-Token: " + _csrf])
		var scaduto: bool = r.rete and (int(r.codice) in [401, 403] or not r.dati is Dictionary)
		if not scaduto:
			return r
	return r


## Il server ha capito e ha detto di no: riprovare non serve
static func _rifiutata(r: Dictionary) -> bool:
	return r.rete and r.dati is Dictionary and int(r.codice) >= 400 and int(r.codice) < 500 and not int(r.codice) in [401, 403, 408, 429]


## Le scritture in attesa di questo account (un altro account sullo stesso dispositivo non le vede)
func _coda() -> Array:
	var v: Variant = Memoria.leggi(CODA, [])
	return (v as Array).filter(func(x: Variant) -> bool: return x is Dictionary and x.get("corpo") is Dictionary) if v is Array else []


func _svuota_coda() -> void:
	if _svuotando or _chi == "":
		return
	_svuotando = true
	for voce: Dictionary in _coda():
		if str(voce.get("chi", "")) != _chi:
			continue
		var r := await _manda(str(voce.azione), voce.corpo)
		if not _va_bene(r) and not _rifiutata(r):
			break
		var resto := _coda()
		resto.erase(voce)
		Memoria.scrivi(CODA, resto)
	_svuotando = false


func _inizia_ia() -> void:
	ia_attiva = false
	if Rete.pubblico() or _csrf == "":
		return
	var r := await http.richiesta(Rete.gioco("chiedi.php"))
	ia_attiva = _va_bene(r) and bool(r.dati.get("attiva", false))
