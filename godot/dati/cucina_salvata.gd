class_name CucinaSalvata
extends RefCounted
## La cucina a metà: ingredienti spuntati, porzioni e passo si ricordano su questo dispositivo (chiave
## nn-cucina-<slug>, stesso formato di gioco.js) per due giorni; si cancellano a fine ricetta.

const PREFISSO := "nn-cucina-"
const SCADE_MS := 2 * 24 * 3600 * 1000


static func adesso_ms() -> float:
	return floorf(Time.get_unix_time_from_system() * 1000.0)


static func leggi(slug: String) -> Dictionary:
	var v: Variant = Memoria.leggi(PREFISSO + slug)
	if not v is Dictionary or adesso_ms() - float(v.get("t", 0)) > SCADE_MS:
		if v != null:
			Memoria.togli(PREFISSO + slug)
		return {}
	return v


## Aggiunge o cambia i campi dati (got, serv, cucina, passo)
static func scrivi(slug: String, campi: Dictionary) -> void:
	var v := leggi(slug)
	v.merge(campi, true)
	v["t"] = adesso_ms()
	var spuntati := (v.get("got", {}) as Dictionary).values().any(func(x: Variant) -> bool: return bool(x))
	if not spuntati and not v.get("cucina", false):
		Memoria.togli(PREFISSO + slug)
	else:
		Memoria.scrivi(PREFISSO + slug, v)


static func togli(slug: String) -> void:
	Memoria.togli(PREFISSO + slug)


## La cucina iniziata e non finita più recente di una ricetta che esiste ancora: {slug, ricetta, stato} o {}
static func in_sospeso(ricette: Array) -> Dictionary:
	var meglio := {}
	for r: Dictionary in ricette:
		var v := leggi(str(r.slug))
		if v.get("cucina", false) and not (r.get("passi", []) as Array).is_empty():
			if meglio.is_empty() or float(v.t) > float(meglio.stato.t):
				meglio = {"slug": str(r.slug), "ricetta": r, "stato": v}
	return meglio


## Il passo salvato, tenuto dentro i limiti della ricetta
static func passo(stato: Dictionary, r: Dictionary) -> int:
	return clampi(int(float(stato.get("passo", 0))), 0, maxi(0, (r.get("passi", []) as Array).size() - 1))
