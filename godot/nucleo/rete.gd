class_name Rete
extends RefCounted
## Gli indirizzi del gioco. Sul web tutto è relativo alla pagina: la versione Godot sta in …/nonna-ninetta/godot/,
## il ricettario (PHP), la musica e le voci un livello sopra o accanto. Nelle prove native `--server=http://127.0.0.1:8000/…`.

static var _pagina := ""


## La cartella di questa pagina, con la barra finale
static func pagina() -> String:
	if _pagina == "":
		if OS.has_feature("web"):
			var luogo := JavaScriptBridge.get_interface("location")
			_pagina = str(luogo.origin) + str(luogo.pathname).get_base_dir().trim_suffix("/") + "/"
			if str(luogo.pathname).ends_with("/"):
				_pagina = str(luogo.origin) + str(luogo.pathname)
		else:
			_pagina = Avvio.parametro("server", "http://127.0.0.1:8000/apps/nonna-ninetta/godot/")
	return _pagina


## Un file accanto alla pagina del gioco Godot
static func vicino(file: String) -> String:
	return pagina() + file


## Un file della cartella nonna-ninetta/ (ricettario.php, chiedi.php, musica/, foto…)
static func gioco(file: String) -> String:
	return pagina().trim_suffix("/").get_base_dir() + "/" + file


## Un indirizzo del sito, dalla radice
static func sito(percorso: String) -> String:
	var inizio := pagina().find("/", 8)
	return pagina().substr(0, inizio) + percorso


## Dal link pubblico (/p/<token>/) si gioca in sola lettura, senza account e senza IA
static func pubblico() -> bool:
	return pagina().contains("/p/")
