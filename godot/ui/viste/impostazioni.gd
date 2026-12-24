extends Vista
## Impostazioni: quattro canali audio, grafica, movimento, la masseria di oggi, crediti e licenze.

const Casa := preload("res://ui/viste/casa.gd")
const CANALI := [
	["musica", "Musica", "Brani tranquilli liberi da diritti, scaricati solo quando la accendi."],
	["ambiente", "Ambiente", "Vento, mare, galline di giorno e grilli di notte."],
	["effetti", "Effetti", "Timer, sfrigolio, piccoli suoni dei pulsanti."],
	["voce", "Voce della nonna", "Legge il fumetto ad alta voce. Senza, resta il fumetto."],
]
const BRANI := [["auto", "Segue l'ora"], ["alba", "Alba in masseria"], ["pizzica", "Pizzica della nonna"], ["serenata", "Serenata sotto la pergola"], ["barchetta", "Barchetta al tramonto"], ["mare", "Seaside Village"], ["bossa", "Bossa Town"], ["villaggio", "Quiet Village"], ["casa", "A Place I Call Home"], ["calabrese", "Tarantella calabrese (1923)"], ["zampogna", "Tarantella con zampogna (1917)"]]
## Che cosa usa il gioco e di chi è (dettagli in audio/CREDITI.md e nei CREDITS del gioco di prima)
const CREDITI := [
	["Motore", "Godot Engine (MIT). Ripiego di decompressione fflate (MIT). Prove con GUT (MIT)."],
	["Voce della nonna", "Voce sintetica: Kokoro-82M (Apache 2.0), voce italiana «if_sara», con kokoro-onnx (MIT) ed eSpeak NG per generare i file. Non imita nessuna persona scelta da noi."],
	["Musica", "«Alba in masseria», «Pizzica della nonna», «Serenata sotto la pergola» e «Barchetta al tramonto» composte per questo gioco, con gli strumenti di FluidR3 (licenza MIT). «Seaside Village» e «Bossa Town» di Karate Studios, «Quiet Village» di Holizna, «A Place I Call Home» di Tsorthan Grove (CC0, OpenGameArt.org). «Tarantella calabrese» (Verrecchia e Di Meo, 1923) e «Tarantella con zampogna» (Lentine e Papariello, 1917), dischi Victor di pubblico dominio: Library of Congress, National Jukebox."],
	["Suoni", "Ambiente ed effetti sintetizzati per questo gioco."],
	["Modelli 3D", "Nonna, case, Ape, bici, galline e oggetti: creati con Meshy. Cane e gatto di Quaternius, gallo di CDmir (CC0). Mobili e superfici della casa: Poly Haven (CC0). Terreno, piante, muretti e asino fatti per il gioco."],
	["Caratteri", "Gloock, Figtree e Kalam (SIL Open Font License 1.1)."],
	["Ricette e foto", "Le ricette vengono dalle fonti indicate in ogni scheda; le foto hanno autore e licenza sulla loro scheda."],
]

## la qualità con cui il gioco è partito: questa pagina si carica prima che la si possa cambiare
static var _di_avvio: StringName = Preferenze.qualita()

var _brano: Label  ## che cosa sta suonando

## l'elenco dei brani è lungo: sta chiuso finché non lo si vuole (e resta aperto ridisegnando)
static var _brani_aperti := false


func _ready() -> void:
	Suoni.cambiati.connect(_scrivi_brano)


func _scrivi_brano() -> void:
	if not is_instance_valid(_brano):
		return
	var t := Suoni.traccia()
	_brano.visible = not t.is_empty()
	if _brano.visible:
		_brano.text = "Suona: %s, %s" % [t.nome, t.autore]


func mostra(_argomento: String) -> void:
	if not Suoni.musica.canzone_scelta.is_connected(_canzone_nuova):
		Suoni.musica.canzone_scelta.connect(_canzone_nuova)
	svuota()
	titolo = "Impostazioni"
	add_child(Pezzi.testo("Il gioco funziona anche in silenzio. Ogni suono si accende e si regola da solo.", &"Muto"))
	_testo_grande()
	for c: Array in CANALI:
		_canale(c[0], c[1], c[2])
	_grafica()
	_movimento()
	_comandi()
	_masseria()
	_prima()
	_crediti()


func _canzone_nuova() -> void:
	mostra("")


func _canale(chiave: String, nome: String, nota: String) -> void:
	var stato: Dictionary = Suoni.canali.get(chiave, {})
	var q := Pezzi.riquadro()
	var c := Pezzi.colonna(q)
	c.add_theme_constant_override(&"separation", 2)
	var riga := HBoxContainer.new()
	var n := Pezzi.testo(nome, &"Sottotitolo")
	n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	riga.add_child(n)
	riga.add_child(Pezzi.interruttore(nome + ": acceso o spento", bool(stato.get("on", false)), func(si: bool) -> void:
		Suoni.imposta(chiave, "on", si)
		if chiave == "voce" and si and Gioco.nonna:
			Gioco.nonna.di("Eccomi, ora mi senti?")))
	c.add_child(riga)
	var cursore := Pezzi.cursore("Volume " + nome.to_lower(), float(stato.get("vol", 0.5)), func(v: float) -> void: Suoni.imposta(chiave, "vol", v))
	if chiave == "effetti":  # lasciando il cursore si sente quanto è forte
		cursore.drag_ended.connect(func(_cambiato: bool) -> void: Suoni.effetto(&"tocco"))
	c.add_child(cursore)
	c.add_child(Pezzi.testo(nota, &"Muto"))
	if chiave == "musica":
		var brani := Pezzi.riga()
		var gruppo := ButtonGroup.new()
		for b: Array in BRANI:
			var modo: String = b[0]
			var nome_brano := str(b[1])
			if Grandezza.fattore() > 1.0:
				nome_brano = nome_brano.replace(" (", "\n(").replace("Tarantella con ", "Tarantella\ncon ")  # sennò a 320 punti non ci sta
			# a ogni tocco, anche su quello già scelto: con la musica spenta è «fammi sentire questo»
			var chip := Pezzi.chip(nome_brano, str(stato.get("modo", "auto")) == modo, func(_si: bool) -> void: pass)
			chip.button_group = gruppo
			chip.pressed.connect(_suona.bind(modo))
			brani.add_child(chip)
		_brano = Pezzi.testo("", &"Forte")
		c.add_child(_brano)
		_scrivi_brano()
		var elenco := VBoxContainer.new()
		elenco.add_child(brani)
		_tua_canzone(elenco, brani, gruppo)
		c.add_child(_tasto_brani(elenco, str(stato.get("modo", "auto"))))
		c.add_child(elenco)
	add_child(q)


## «Brano: …» apre e chiude l'elenco: undici nomi in vista spingevano gli altri suoni fuori dallo schermo
func _tasto_brani(elenco: Control, modo: String) -> Button:
	elenco.visible = _brani_aperti
	var scelti := BRANI.filter(func(b: Array) -> bool: return b[0] == modo)
	var nome := "La tua canzone" if scelti.is_empty() else str(scelti[0][1])
	var tasto := Pezzi.largo(Pezzi.bottone("Brano: " + nome, func() -> void:
		_brani_aperti = not _brani_aperti
		elenco.visible = _brani_aperti, &"Velato", &"suono"))
	tasto.accessibility_name = "Scegli il brano"
	tasto.tooltip_text = "Scegli il brano"
	return tasto


## La canzone presa dal dispositivo: si sceglie dal file, si ripete o no; il volume è quello della musica
func _tua_canzone(c: VBoxContainer, brani: Control, gruppo: ButtonGroup) -> void:
	var musica := Suoni.musica
	if not musica.tua.is_empty():
		var chip := Pezzi.chip("La tua: " + str(musica.tua.nome).left(28), str(Suoni.canali.musica.modo) == "file", func(_si: bool) -> void: pass)
		chip.button_group = gruppo
		chip.pressed.connect(_suona.bind("file"))
		brani.add_child(chip)
		var riga := HBoxContainer.new()
		var t := Pezzi.testo("Ripeti la tua canzone")
		t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		riga.add_child(t)
		riga.add_child(Pezzi.interruttore("Ripeti la tua canzone", bool(Suoni.canali.musica.get("ripeti", true)), func(si: bool) -> void:
			Suoni.imposta("musica", "ripeti", si)))
		c.add_child(riga)
	if OS.has_feature("web"):
		c.add_child(Pezzi.largo(Pezzi.bottone("Una tua canzone…" if musica.tua.is_empty() else "Cambia canzone…", musica.scegli_canzone, &"Velato", &"suono")))
		c.add_child(Pezzi.testo("Scegli un file audio: resta solo su questo dispositivo e si dimentica chiudendo il gioco.", &"Muto"))


## Scegliere un brano è volerlo sentire: la musica si accende, se era spenta. La pagina si rifà col nome nuovo sul tasto
func _suona(modo: String) -> void:
	Suoni.imposta("musica", "modo", modo)
	if not bool(Suoni.canali.musica.on):
		Suoni.imposta("musica", "on", true)
	ridisegna.call_deferred()


## Rifà la pagina lasciandola dov'era, col fuoco sullo stesso comando
func ridisegna() -> void:
	var p := get_parent()
	while p and not p is ScrollContainer:
		p = p.get_parent()
	var y: int = (p as ScrollContainer).scroll_vertical if p else 0
	var fuoco := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	var nome := ""
	var con_tastiera := false
	if fuoco and is_ancestor_of(fuoco):
		nome = _nome_di(fuoco)
		con_tastiera = fuoco.has_focus(true)
	mostra("")
	if nome != "":
		for c: Control in find_children("*", "Control", true, false):
			if c.focus_mode == Control.FOCUS_ALL and _nome_di(c) == nome:
				c.grab_focus(not con_tastiera)
				break
	if p:
		(p as ScrollContainer).set_deferred(&"scroll_vertical", y)


static func _nome_di(c: Control) -> String:
	return c.accessibility_name if c.accessibility_name != "" else str(c.get("text"))


func _testo_grande() -> void:
	add_child(Pezzi.sezione("Grandezza del testo"))
	_scelte("testo", Grandezza.SCELTE, "normale", func() -> void: ridisegna.call_deferred())  # i nomi lunghi vanno a capo da sé
	var leggi := Pezzi.versione_da_leggere()
	leggi.theme_type_variation = &"Link"  # un tasto a tutta larghezza fra le scelte e i suoni pareva il comando principale
	leggi.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	add_child(leggi)
	add_child(Pezzi.testo("Le ricette in una pagina semplice, senza la masseria: si ingrandisce, si copia e si stampa.", &"Muto"))


## Un gruppo di scelte: una sola accesa
func _scelte(chiave: String, voci: Array, di_partenza: String = "auto", dopo: Callable = Callable()) -> void:
	var riga := Pezzi.riga()
	var gruppo := ButtonGroup.new()
	var scelto := str(Preferenze.scelte.get(chiave, di_partenza))
	if scelto == "normale" and chiave == "movimento":
		scelto = "pieno"  # «Normale» del gioco di prima
	for v: Array in voci:
		var valore: String = v[0]
		var chip := Pezzi.chip(v[1], scelto == valore, func(si: bool) -> void:
			if si:
				Preferenze.scegli(chiave, valore)
				if dopo.is_valid():
					dopo.call())
		chip.button_group = gruppo
		riga.add_child(chip)
	add_child(riga)


func _grafica() -> void:
	add_child(Pezzi.sezione("Grafica"))
	var nota := Pezzi.testo("", &"Muto")
	var riavvia := Pezzi.largo(Pezzi.bottone("Riavvia il gioco adesso", riavvia_gioco, &"Velato", &"ricarica"))
	var scrivi := func() -> void:
		nota.text = nota_grafica(Preferenze.qualita(), _di_avvio)
		riavvia.visible = Preferenze.qualita() != _di_avvio and OS.has_feature("web")
	_scelte("qualita", [["auto", "Automatica"], ["piena", "Piena"], ["leggera", "Leggera"]], "auto", scrivi)
	add_child(nota)
	add_child(riavvia)
	scrivi.call()


## Che cosa si sta vedendo e che cosa cambia solo ripartendo
static func nota_grafica(scelta: StringName, di_avvio: StringName) -> String:
	var testi := {&"piena": "piena: ombre e modelli ricchi", &"leggera": "leggera: meno effetti, consuma meno batteria"}
	if scelta == di_avvio:
		return "Adesso è %s." % testi[scelta]
	return "Hai scelto la %s. Nitidezza e cielo cambiano subito; case, piante e ombre dal prossimo avvio." % testi[scelta].get_slice(":", 0)


static func riavvia_gioco() -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.get_interface("location").reload()


func _movimento() -> void:
	add_child(Pezzi.sezione("Movimento"))
	_scelte("movimento", [["auto", "Come il dispositivo"], ["ridotto", "Ridotto"], ["pieno", "Pieno"]])
	add_child(Pezzi.testo("Ridotto: niente entrate animate, la camera e la nonna cambiano posto senza tragitto. Vale subito.", &"Muto"))


## Le scorciatoie, scritte una volta: sul telefono non servono
## Cosa fa il dito, oppure mouse e tasti: la guida è una sola (`ui/comandi.gd`)
func _comandi() -> void:
	add_child(Pezzi.sezione("Comandi"))
	add_child(Pezzi.largo(Pezzi.bottone("Come si gioca", func() -> void:
		if Gioco.interfaccia and Gioco.interfaccia.has_method(&"comandi"):
			Gioco.interfaccia.comandi())))


func _masseria() -> void:
	add_child(Pezzi.sezione("La masseria oggi"))
	var festa := Calendario.festa(Ambiente.data, Ricettario.ricette)
	add_child(Pezzi.testo("%s, %s%s." % [Calendario.NOMI_STAGIONE[String(Casa.stagione_di(Ambiente.data))], Ambiente.tempo, ", " + str(festa.nome) if not festa.is_empty() else ""]))
	add_child(Pezzi.testo("Il tempo è inventato dal gioco, non è il meteo vero.", &"Muto"))
	if Ricettario.redazione:
		add_child(Pezzi.sezione("Redazione"))
		add_child(Pezzi.largo(Pezzi.bottone("Apri la redazione del ricettario", func() -> void: Ponte.apri(Rete.gioco("redazione.html")), &"Velato", &"quaderno")))


func _crediti() -> void:
	add_child(Pezzi.sezione("Crediti e licenze"))
	var q := Pezzi.riquadro()
	var c := Pezzi.colonna(q)
	c.add_theme_constant_override(&"separation", 2)
	for voce: Array in CREDITI:
		c.add_child(Pezzi.testo(voce[0], &"Sopra"))
		c.add_child(Pezzi.testo(voce[1], &"Muto"))
	add_child(q)
	var licenza := Pezzi.testo(Engine.get_license_text(), &"Muto")
	licenza.visible = false
	add_child(Pezzi.bottone("Leggi la licenza di Godot", func() -> void: licenza.visible = not licenza.visible, &"Link"))
	add_child(licenza)


## Il gioco di prima resta online: si torna lì nella stessa scheda
func _prima() -> void:
	add_child(Pezzi.sezione("Il gioco di prima"))
	add_child(Pezzi.largo(Pezzi.bottone("Torna alla versione di prima", func() -> void: vai(Rete.gioco("prima.html")), &"Velato", &"indietro")))
	if not Rete.pubblico():
		add_child(Pezzi.largo(Pezzi.bottone("Esci e torna a tornil", func() -> void: vai(Rete.sito("/dashboard")), &"Velato", &"casa")))


static func vai(indirizzo: String) -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.get_interface("location").href = indirizzo
	else:
		OS.shell_open(indirizzo)
