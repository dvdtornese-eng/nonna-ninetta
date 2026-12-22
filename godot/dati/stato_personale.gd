class_name StatoPersonale
extends RefCounted
## Preferite, salvate, preparate, cronologia e scoperte. Senza account stanno in «ninetta-locale»
## (stesso formato di gioco.js), con account sul server: qui ci sono le regole, la rete è di Ricettario.

const CHIAVE := "ninetta-locale"
const VECCHIA := "ninetta"  ## versione 1 del gioco: {done: {...}, migrata}
const LISTE := {"preferita": "preferite", "salvata": "salvate", "vista": "viste", "preparata": "preparate"}
const QUANTE_CRONOLOGIA := 100


static func vuoto() -> Dictionary:
	return {"preferite": [], "salvate": [], "viste": [], "preparate": [], "cronologia": [], "scoperte": []}


## Quello scritto su questo dispositivo (le «viste» non si salvano)
static func locale() -> Dictionary:
	var v: Variant = Memoria.leggi(CHIAVE, {})
	var esito := {}
	for k: String in ["preferite", "salvate", "preparate", "cronologia", "scoperte"]:
		var x: Variant = (v as Dictionary).get(k) if v is Dictionary else null
		esito[k] = x if x is Array else []
	return esito


static func salva_locale(mio: Dictionary) -> void:
	Memoria.scrivi(CHIAVE, {"preferite": mio.preferite, "salvate": mio.salvate, "preparate": mio.preparate,
		"cronologia": (mio.cronologia as Array).slice(0, QUANTE_CRONOLOGIA), "scoperte": mio.scoperte})


## Unisce una risposta del server (o la memoria locale) in `mio`, solo per le liste presenti
static func unisci(mio: Dictionary, da: Dictionary) -> void:
	for k: String in mio.keys():
		if da.get(k) is Array:
			mio[k] = da[k]


## Mette o toglie uno slug in testa alla lista di quello stato; torna true se è cambiato qualcosa
static func segna(mio: Dictionary, slug: String, stato: String, attivo: bool) -> bool:
	if not LISTE.has(stato):
		return false
	var l: Array = mio[LISTE[stato]]
	var i := l.find(slug)
	if attivo and i < 0:
		l.push_front(slug)
		return true
	if not attivo and i >= 0:
		l.remove_at(i)
		return true
	return false


static func scopri(mio: Dictionary, tipo: String, chiave: String) -> bool:
	if (mio.scoperte as Array).any(func(s: Dictionary) -> bool: return s.tipo == tipo and s.chiave == chiave):
		return false
	mio.scoperte.append({"tipo": tipo, "chiave": chiave})
	return true


static func preparata(mio: Dictionary, slug: String, titolo: String, porzioni: int) -> void:
	var d := Time.get_datetime_string_from_system(true, true)
	mio.cronologia.push_front({"slug": slug, "titolo": titolo, "porzioni": porzioni, "quando": d})
	segna(mio, slug, "preparata", true)


## I nomi delle ricette finite nella versione 1 da passare all'account (vuoto se già fatto o niente)
static func da_migrare() -> Array:
	var v: Variant = Memoria.leggi(VECCHIA)
	if not v is Dictionary or v.get("migrata", false) or not v.get("done") is Dictionary:
		return []
	return (v.done as Dictionary).keys()


static func segna_migrata() -> void:
	var v: Variant = Memoria.leggi(VECCHIA)
	if v is Dictionary:
		v["migrata"] = true
		Memoria.scrivi(VECCHIA, v)


## Le scritture ancora in coda si vedono già nel quaderno
static func con_coda(mio: Dictionary, coda: Array) -> void:
	for voce: Dictionary in coda:
		var c: Dictionary = voce.corpo
		match str(voce.get("azione", "")):
			"stato": segna(mio, str(c.get("slug", "")), str(c.get("stato", "")), bool(c.get("attivo", true)))
			"scoperta": scopri(mio, str(c.get("tipo", "")), str(c.get("chiave", "")))
			"preparata": segna(mio, str(c.get("slug", "")), "preparata", true)
