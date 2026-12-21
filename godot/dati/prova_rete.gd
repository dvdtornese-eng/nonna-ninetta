extends Node
## Prova contro l'anteprima vera (vedi prova_rete.sh): carica il ricettario, controlla account, preferita andata e
## ritorno, proposta, foto e chat senza IA. Rimette tutto com'era.

var _errori := 0


func _ready() -> void:
	await Ricettario.carica()
	_controlla("ricette caricate dal server", Ricettario.rete == &"ok" and Ricettario.ricette.size() > 10, "%s, %d" % [Ricettario.rete, Ricettario.ricette.size()])
	_controlla("account riconosciuto dal cookie", Ricettario.account, "account=%s" % Ricettario.account)
	await get_tree().create_timer(1.5).timeout  # «mio» e IA arrivano dopo la lista
	var slug := str(Ricettario.ricette[0].slug)
	var prima: bool = Ricettario.mio.preferite.has(slug)
	await Ricettario.segna(slug, "preferita", not prima)
	Ricettario.mio.preferite = []
	await Ricettario._carica_mio()
	_controlla("preferita scritta sul server", Ricettario.mio.preferite.has(slug) != prima, slug)
	await Ricettario.segna(slug, "preferita", prima)
	await Ricettario._carica_mio()
	_controlla("preferita rimessa com'era", Ricettario.mio.preferite.has(slug) == prima, slug)
	var p := await Ricettario.proponi("ceci")
	_controlla("proposta del server", p.trovate and p.ricette.size() > 0, str(p))
	var media: Array = Ricettario.ricette.map(func(r: Dictionary) -> Array: return r.get("media", [])).filter(func(m: Array) -> bool: return not m.is_empty())
	_controlla("ci sono ricette con foto", not media.is_empty(), str(media.size()))
	var e := await Ricettario.chiedi("quanto ci vuole per ciceri e tria?")
	_controlla("chat", e.testo != "", "ia=%s %s" % [e.ia, e.testo])
	print("PROVA RETE: %s" % ("tutto a posto" if _errori == 0 else "%d errori" % _errori))
	get_tree().quit(1 if _errori else 0)


func _controlla(nome: String, va: bool, dettaglio: String) -> void:
	if not va:
		_errori += 1
	print("  %s  %s  [%s]" % ["ok" if va else "KO", nome, dettaglio])
