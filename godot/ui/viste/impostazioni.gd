extends Vista
## Impostazioni: quattro canali audio, grafica, movimento, la masseria di oggi, crediti e licenze.

const CANALI := [
	["musica", "Musica", "Brani tranquilli liberi da diritti, scaricati solo quando la accendi."],
	["ambiente", "Ambiente", "Vento, mare, galline di giorno e grilli di notte."],
	["effetti", "Effetti", "Timer, sfrigolio, piccoli suoni dei pulsanti."],
	["voce", "Voce della nonna", "Legge il fumetto ad alta voce. Senza, resta il fumetto."],
]
const BRANI := [["auto", "Segue l'ora"], ["mare", "Seaside Village"], ["bossa", "Bossa Town"], ["villaggio", "Quiet Village"], ["casa", "A Place I Call Home"], ["calabrese", "Tarantella calabrese (1923)"], ["zampogna", "Tarantella con zampogna (1917)"]]
const CREDITI := """Motore: Godot Engine (licenza MIT), prove con GUT (MIT).
Caratteri: Gloock, Figtree, Kalam (SIL Open Font License 1.1).
Modelli 3D low poly creati con Meshy.
Musica: «Seaside Village» e «Bossa Town» di Karate Studios, «Quiet Village» di Holizna, «A Place I Call Home» di Tsorthan Grove, in pubblico dominio (CC0) da OpenGameArt.org; due tarantelle d'epoca, «Tarantella calabrese» (Alessandro Verrecchia e Frank Di Meo, 1923) e «Tarantella con zampogna» (Michele Lentine e Antonio Papariello, 1917), dischi Victor in pubblico dominio, dalla Library of Congress, National Jukebox.
Le ricette vengono dalle fonti indicate in ogni scheda, le foto hanno autore e licenza sulla loro scheda."""


func mostra(_argomento: String) -> void:
	svuota()
	titolo = "Impostazioni"
	add_child(Pezzi.testo("Il gioco funziona anche in silenzio. Ogni suono si accende e si regola da solo.", &"Muto"))
	for c: Array in CANALI:
		_canale(c[0], c[1], c[2])
	_grafica()
	_movimento()
	_masseria()
	_crediti()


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
	c.add_child(Pezzi.cursore("Volume " + nome.to_lower(), float(stato.get("vol", 0.5)), func(v: float) -> void: Suoni.imposta(chiave, "vol", v)))
	c.add_child(Pezzi.testo(nota, &"Muto"))
	if chiave == "musica":
		var brani := Pezzi.riga()
		var gruppo := ButtonGroup.new()
		for b: Array in BRANI:
			var modo: String = b[0]
			var chip := Pezzi.chip(b[1], str(stato.get("modo", "auto")) == modo, func(si: bool) -> void:
				if si:
					Suoni.imposta("musica", "modo", modo))
			chip.button_group = gruppo
			brani.add_child(chip)
		c.add_child(brani)
	add_child(q)


## Un gruppo di scelte: una sola accesa
func _scelte(chiave: String, voci: Array) -> void:
	var riga := Pezzi.riga()
	var gruppo := ButtonGroup.new()
	for v: Array in voci:
		var valore: String = v[0]
		var chip := Pezzi.chip(v[1], str(Preferenze.scelte.get(chiave, "auto")) == valore, func(si: bool) -> void:
			if si:
				Preferenze.scegli(chiave, valore))
		chip.button_group = gruppo
		riga.add_child(chip)
	add_child(riga)


func _grafica() -> void:
	add_child(Pezzi.sezione("Grafica"))
	_scelte("qualita", [["auto", "Automatica"], ["piena", "Piena"], ["leggera", "Leggera"]])
	var ora := "piena: ombre e modelli ricchi" if Preferenze.qualita() == &"piena" else "leggera: meno effetti, consuma meno batteria"
	add_child(Pezzi.testo("Adesso è %s. Il cambio vale dal prossimo avvio del gioco." % ora, &"Muto"))


func _movimento() -> void:
	add_child(Pezzi.sezione("Movimento"))
	_scelte("movimento", [["auto", "Come il dispositivo"], ["ridotto", "Ridotto"], ["pieno", "Pieno"]])
	add_child(Pezzi.testo("Ridotto: niente entrate animate, la camera sta ferma.", &"Muto"))


func _masseria() -> void:
	add_child(Pezzi.sezione("La masseria oggi"))
	var festa := Calendario.festa(Ambiente.data, Ricettario.ricette)
	add_child(Pezzi.testo("%s, %s%s." % [Calendario.NOMI_STAGIONE[String(Ambiente.stagione)], Ambiente.tempo, ", " + str(festa.nome) if not festa.is_empty() else ""]))
	add_child(Pezzi.testo("Il tempo è inventato dal gioco, non è il meteo vero.", &"Muto"))
	if Ricettario.redazione:
		add_child(Pezzi.sezione("Redazione"))
		add_child(Pezzi.bottone("Apri la redazione del ricettario", func() -> void: Ponte.apri(Rete.gioco("redazione.html")), &"Velato", &"quaderno"))


func _crediti() -> void:
	add_child(Pezzi.sezione("Crediti e licenze"))
	add_child(Pezzi.testo(CREDITI, &"Muto"))
	var licenza := Pezzi.testo(Engine.get_license_text(), &"Muto")
	licenza.visible = false
	var tasto := Pezzi.bottone("Leggi la licenza di Godot", func() -> void: licenza.visible = not licenza.visible, &"Link")
	add_child(tasto)
	add_child(licenza)
