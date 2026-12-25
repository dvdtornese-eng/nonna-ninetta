class_name TavolozzaCielo
extends RefCounted
## I colori del cielo e della luce secondo l'altezza del sole (Ambiente.alto, −1…1), con una tabella per il mattino
## (alba rosa) e una per la sera (arancio e viola), più il tempo e la stagione. Qui si fanno anche i conti di luce,
## ambiente e nebbia: `cielo.gd` li applica e basta, così le prove li controllano senza schermo.
## Il mare legge la stessa tavolozza (`ora`), così all'orizzonte i due si fondono.

## Colonne: altezza, zenit, orizzonte, orizzonte dalla parte del sole, cintura opposta, luce (sole o luna), energia della luce,
## energia dell'ambiente, esposizione, nube in luce, nube in ombra
const NOTTE := [-1.0, "17254f", "2c4170", "2c4170", "2c4170", "b2c0da", 0.72, 1.15, 1.0, "56648c", "243056"]
## Il buio si legge su `-Ambiente.alto`: a −0,3 (le 19) c'è ancora il crepuscolo, a −0,6 (prima notte) resta un filo
## di chiaro dov'è sceso il sole, a −1 è notte fonda.
const MATTINO := [
	NOTTE,
	[-0.6, "1a2a56", "31466f", "43426c", "31466f", "aebcdc", 0.66, 1.15, 1.02, "5a668e", "263258"],
	[-0.3, "243566", "55507c", "cc6a80", "404a72", "a0aede", 0.5, 1.25, 1.05, "685a84", "28305a"],
	[-0.12, "2e4a86", "8e6c9c", "ff8c92", "5a6096", "b4bcea", 0.2, 1.55, 1.15, "c87c92", "383e6c"],
	[-0.02, "4670b8", "d6a6bc", "ff9a90", "a48cc0", "ff9a88", 0, 2.09, 1.2, "ffaca4", "6e6494"],
	[0.1, "4f86cc", "e8c4c2", "ffb29e", "b4aed6", "ffb89c", 0.87, 1.7, 1.1, "ffcfc0", "8a86ae"],
	[0.3, "2f78ca", "bcd8f0", "f0d8c0", "a8cdf0", "ffe4c4", 1.33, 1.49, 1.0, "fff0e0", "8ea2c6"],
	[0.6, "1559bc", "9ccaf2", "b4daf4", "9ccaf2", "fff2de", 1.43, 1.49, 1.0, "ffffff", "9ab0d2"],
	[1.0, "0f50b2", "94c4f0", "aad4f4", "94c4f0", "fff4e4", 1.43, 1.49, 1.0, "ffffff", "9ab0d2"],
]
const SERA := [
	NOTTE,
	[-0.6, "1c2a58", "344672", "5c3e64", "344672", "aebcdc", 0.66, 1.15, 1.02, "5c628c", "283058"],
	[-0.3, "283470", "60508a", "ea7040", "524478", "a0aede", 0.5, 1.3, 1.08, "945888", "2e2a54"],
	[-0.12, "303c7e", "84568e", "ff6e2c", "704e88", "b4b4e4", 0.2, 1.55, 1.15, "d0647a", "40306a"],
	[-0.02, "344a8e", "a0669a", "ff6a2a", "7a5a92", "ff7a40", 0, 2.09, 1.2, "ff8456", "603e76"],
	[0.1, "3a66b0", "cc9ea0", "ff9840", "968abc", "ffa052", 1.15, 1.61, 1.1, "ffb068", "78608e"],
	[0.3, "2c72c4", "bcd2ea", "f8c880", "a4c2ea", "ffd9a8", 1.43, 1.49, 1.0, "ffe8c4", "8c96be"],
	[0.6, "1559bc", "9ccaf2", "bcd8ec", "9ccaf2", "fff0da", 1.43, 1.49, 1.0, "ffffff", "9ab0d2"],
	[1.0, "0f50b2", "94c4f0", "aad4f4", "94c4f0", "fff4e4", 1.43, 1.49, 1.0, "ffffff", "9ab0d2"],
]
const NOMI := ["zenit", "orizzonte", "orizzonte_sole", "antisole", "luce", "energia", "ambiente", "esposizione", "nube_luce", "nube_ombra"]
const COPERTURA := {&"sereno": 0.3, &"nuvoloso": 0.72, &"pioggia": 0.66}  ## quanti cumuli
const COLTRE := {&"sereno": 0.0, &"nuvoloso": 0.12, &"pioggia": 1.0}  ## strato compatto sopra i cumuli
const VELATURA := {&"sereno": 0.0, &"nuvoloso": 0.32, &"pioggia": 0.85}  ## quanto il grigio prende il posto del colore
## Il sole d'inverno passa basso (ombre lunghe), d'estate alto
const ALTEZZA_STAGIONE := {&"inverno": 0.8, &"autunno": 0.9, &"primavera": 1.0, &"estate": 1.12}
const FOSCHIA_STAGIONE := {&"inverno": 1.0, &"autunno": 0.8, &"primavera": 0.45, &"estate": 0.0}  ## nebbiolina del mattino
const ALTEZZA_MINIMA_LUCE := 0.22  ## sotto, le ombre diventano lunghissime e sgranate
const ALTEZZA_MINIMA_LUNA := 0.45  ## la luna bassa dà solo ombre a scalini: la luce la si tiene più alta
const SOLE_NETTO := 0.2  ## quanto in più dà il sole alto e sereno
const RIEMPIMENTO_NETTO := 0.4  ## e quanto resta del riempimento del cielo (0,6 senza sole netto)
const OMBRA_AZZURRA := Color("c4d6ff")  ## il riempimento delle ombre di giorno (ARCHITETTURA §4: ombre azzurre)
## La notte fuori va letta anche da uno schermo piccolo, o il cortile e la nonna si perdono nel blu
const NOTTE_RIEMPIMENTO := 1.2  ## quanto si alza il riempimento a notte fonda (di più, la nonna pareva un fantasma)
const NOTTE_LUNA := 1.25  ## e la luce della luna
const NOTTE_COPERTO := 0.6  ## quanto il cielo coperto alza il riempimento di notte

## La tavolozza di adesso: le voci di NOMI più sole_dir, luna_dir, sole_vis, notte, copertura, coltre, velatura,
## squarcio e i conti per luce, ambiente e nebbia
static var ora: Dictionary = {}


static func calcola() -> Dictionary:
	var tabella: Array = MATTINO if Ambiente.ora < 0.5 else SERA
	var h := Ambiente.alto
	var i := 0
	while i < tabella.size() - 2 and h > float(tabella[i + 1][0]):
		i += 1
	var a: Array = tabella[i]
	var b: Array = tabella[i + 1]
	var t := clampf(inverse_lerp(a[0], b[0], h), 0.0, 1.0)
	var d := {}
	for k in NOMI.size():
		if a[k + 1] is String:
			d[NOMI[k]] = Color(a[k + 1]).lerp(Color(b[k + 1]), t)
		else:
			d[NOMI[k]] = lerpf(a[k + 1], b[k + 1], t)
	var sole := Ambiente.sole_dir
	sole.y *= ALTEZZA_STAGIONE.get(Ambiente.stagione, 1.0)
	d.sole_dir = sole.normalized()
	d.luna_dir = Ambiente.luna_dir
	d.sole_vis = smoothstep(-0.07, 0.03, h)
	d.notte = Ambiente.notte_k
	_tempo_e_stagione(d)
	_luce_e_aria(d)
	ora = d
	return d


static func _tempo_e_stagione(d: Dictionary) -> void:
	var tempo := Ambiente.tempo
	var inverno := Ambiente.stagione == &"inverno"
	var velo: float = VELATURA.get(tempo, 0.0)
	d.velatura = velo
	d.copertura = COPERTURA.get(tempo, 0.3)
	d.coltre = COLTRE.get(tempo, 0.0)
	# quanto la coltre della pioggia si apre: d'inverno passa qualche lama di chiaro
	d.squarcio = 0.0 if tempo != &"pioggia" else (0.45 if inverno else 0.2)
	# inverno più limpido e freddo, estate un filo di foschia calda all'orizzonte
	var tinta: Color = {&"inverno": Color(0.9, 0.96, 1.06), &"estate": Color(1.05, 1.0, 0.92), &"autunno": Color(1.08, 0.97, 0.86), &"primavera": Color(0.97, 1.02, 1.0)}.get(Ambiente.stagione, Color.WHITE)
	d.orizzonte = d.orizzonte * tinta
	d.luce = d.luce * tinta
	# il cielo alto: slavato d'estate, cobalto d'inverno e in primavera
	var cielo: Color = {&"inverno": Color(0.86, 0.93, 1.04), &"estate": Color(1.14, 1.06, 0.97), &"autunno": Color(1.07, 0.98, 0.94), &"primavera": Color(0.92, 1.0, 1.05)}.get(Ambiente.stagione, Color.WHITE)
	d.zenit = d.zenit * cielo
	if velo <= 0.0:
		return
	var sole_alto := smoothstep(-0.05, 0.35, Ambiente.alto)
	for nome: String in ["zenit", "orizzonte", "orizzonte_sole", "antisole", "nube_luce", "nube_ombra", "luce"]:
		var c: Color = d[nome]
		# di notte il grigio del maltempo va schiarito, sennò il cielo diventa un buco nero
		var l := c.get_luminance() * (1.0 + 0.2 * Ambiente.notte_k)
		var grigio := Color(l * 0.95, l, l * 1.06)
		if nome == "zenit":
			grigio = grigio.lerp(d.orizzonte, 0.25 * sole_alto)
		d[nome] = c.lerp(grigio * (1.0 - 0.07 * velo), velo)
	if tempo == &"pioggia":
		# nuvole cariche: più scure del cielo grigio, sennò sembra solo foschia
		var di_giorno := 1.0 - Ambiente.notte_k
		d.nube_luce = (d.nube_luce as Color).darkened(0.1 * di_giorno)
		d.nube_ombra = (d.nube_ombra as Color).darkened(0.24 * di_giorno)
	# d'inverno il maltempo lascia passare qualche squarcio: più luce e un orizzonte chiaro e caldo, non una coperta grigia
	var smorza := 0.68
	if inverno:
		smorza = 0.58 if tempo == &"pioggia" else 0.5
	d.energia *= 1.0 - smorza * velo
	if inverno:
		var lama := velo * sole_alto
		d.orizzonte_sole = (d.orizzonte_sole as Color).lerp(Color("f2dcb8"), 0.4 * lama)
		d.luce = (d.luce as Color).lerp(Color("ffe6c0"), 0.6 * lama)
	d.ambiente *= 1.0 + 0.4 * velo
	# piove, ma è giorno: si apre un poco il diaframma, sennò l'arrivo sembra sera
	d.esposizione *= 1.0 + 0.16 * velo * sole_alto


## Quanta nebbiolina c'è la mattina presto (0…1): d'inverno e d'autunno, col cielo non coperto
static func foschia_mattina() -> float:
	if Ambiente.ora >= 0.5 or Ambiente.tempo == &"pioggia":
		return 0.0
	# sale piano: la nebbia si avvicina di centinaia di metri e a scatti si vedrebbe
	var finestra := smoothstep(-0.5, 0.05, Ambiente.alto) * (1.0 - smoothstep(0.15, 0.75, Ambiente.alto))
	return finestra * float(FOSCHIA_STAGIONE.get(Ambiente.stagione, 0.0))


## Luce direzionale (sole o luna), ambiente, esposizione, nebbia e correzione colore
static func _luce_e_aria(d: Dictionary) -> void:
	var h := Ambiente.alto
	var velo: float = d.velatura
	var crepuscolo := Ambiente.crepuscolo_k
	var buio := Ambiente.notte_k

	var di_giorno := h > -0.04
	var dir: Vector3 = d.sole_dir if di_giorno else d.luna_dir
	dir.y = maxf(dir.y, ALTEZZA_MINIMA_LUCE if di_giorno else ALTEZZA_MINIMA_LUNA)
	d.luce_dir = dir.normalized()
	# al passaggio fra sole e luna la luce passa per lo zero, così il cambio di direzione non si vede
	d.luce_energia = float(d.energia) * smoothstep(0.0, 0.05, absf(h + 0.04))
	# col sereno il sole comanda e il cielo riempie poco: senza questo stacco le ombre non si vedono e tutto pare
	# appoggiato nel vuoto (il riempimento scende qui sotto, in `amb_energia`)
	var netto := smoothstep(0.0, 0.3, h) * (1.0 - velo)
	d.luce_energia = minf(float(d.luce_energia) * (1.0 + SOLE_NETTO * netto), 1.6)  # oltre 1,6 la calce brucia
	d.ombra_opacita = lerpf(0.9, 0.84, Ambiente.notte_k) - 0.6 * velo  # sotto la luna il fondo non si chiude
	# il disco e l'alone hanno il colore del sole, anche quando la luce accesa è la luna
	d.sole_colore = Color("ff7a30").lerp(Color("fff0d0"), smoothstep(0.0, 0.35, h))
	d.terra = Color("17181f").lerp(Color("8c7254"), Ambiente.giorno_k).lerp(Color("8a5c48"), crepuscolo * 0.5)

	# l'ambiente è per la maggior parte il cielo, con un riempimento chiaro e azzurrino perché le ombre non si chiudano;
	# al crepuscolo il riempimento si scalda di più: la calce in ombra prende il color pesca, non il grigio
	var dorata := crepuscolo * (1.0 - velo)
	# lo schiarimento della notte vale per il cielo pulito: col coperto è già alzata dal velo, e sotto la pioggia
	# non si tocca, perché il mezzogiorno è già smorto
	var limpido := clampf(1.0 - 1.2 * velo, 0.0, 1.0)
	var chiaro := Color("fff1dc").lerp(OMBRA_AZZURRA, netto).lerp(Color("ffb47a"), dorata)
	var colore := (d.zenit as Color).lerp(d.orizzonte, 0.5).lerp(chiaro, 0.35 + 0.3 * dorata)
	# di notte il riempimento è freddo ma poco saturo (la calce resta calce, non blu elettrico); al crepuscolo
	# tiene il viola del cielo, poi si spegne piano fino alla notte fonda
	var notturno := Color("6a5e86").lerp(Color("5f5f78"), smoothstep(0.25, 0.65, -h))
	notturno = notturno.lerp(Color("737390"), limpido * smoothstep(0.25, 0.65, -h))
	d.amb_colore = colore.lerp(notturno, buio)
	d.amb_cielo = lerpf(0.55 - 0.25 * dorata, 0.3, buio)
	# di giorno meno riempimento, così la calce tiene la grana; di notte di più, o fuori non si vede la nonna
	d.amb_energia = float(d.ambiente) * lerpf(lerpf(lerpf(0.6, RIEMPIMENTO_NETTO, netto), 0.8, crepuscolo), 1.0 + NOTTE_COPERTO * velo, buio)
	# nell'ora dorata il cielo è carico e rimanda meno: un poco in più, sennò la terra si spegne col sole basso
	d.amb_energia *= 1.0 + 0.3 * crepuscolo * (1.0 - buio)
	# il coperto il riempimento lo alza già: lo schiarimento non ci si somma, sennò col nuvolo lei sbiancava
	d.amb_energia *= lerpf(1.0, maxf(1.0, NOTTE_RIEMPIMENTO / (1.0 + NOTTE_COPERTO * velo)), buio)
	d.luce_energia *= lerpf(1.0, NOTTE_LUNA, buio * limpido)

	var foschia := foschia_mattina() * (1.0 - velo)
	d.foschia = foschia
	if foschia > 0.0:
		d.orizzonte = (d.orizzonte as Color).lerp((d.orizzonte as Color).lerp(Color("e8e4e4"), 0.55), foschia * (1.0 - buio))
	# il lontano vira all'azzurro (prospettiva aerea), al tramonto all'oro
	d.nebbia_colore = (d.orizzonte as Color).lerp(d.zenit, 0.2 * netto).lerp(d.orizzonte_sole, 0.3 * crepuscolo)
	# estate afosa e lontano chiaro, inverno e primavera tersi; la nebbiolina del mattino avvicina tutto
	var afa: float = {&"estate": 0.75, &"autunno": 0.7, &"inverno": 1.2}.get(Ambiente.stagione, 1.0)
	d.nebbia_inizio = lerpf(20.0, 10.0, velo) * afa * (1.0 - 0.65 * foschia)
	d.nebbia_fine = lerpf(520.0, 260.0, velo) * afa * (1.0 - 0.55 * foschia)
	# sotto 1 la velatura sale presto e poi piano: gli ulivi a cento metri stanno già dietro quelli a dieci
	d.nebbia_curva = lerpf(0.65, 0.85, velo)
	d.nebbia_sole = 0.25 * crepuscolo * (1.0 - velo)
	d.saturazione = 1.14 - 0.16 * velo - 0.12 * buio - 0.05 * crepuscolo
	d.bagliore = lerpf(0.4, 0.8, Ambiente.lampade_k)  # oltre 0,8 le luci si sciolgono in un alone
	d.gradazione = _gradazione(netto, dorata, buio, velo)


## La correzione colore, una curva per canale a passi di un quarto (nero, ombre, mezzi toni, luci, bianco): ombre
## fredde e luci calde col sole, viola e ambra al tramonto, blu di notte (le lampade restano calde), piatta e fredda
## col cielo coperto. I mezzi toni non si toccano: l'esposizione resta quella.
static func _gradazione(netto: float, dorata: float, buio: float, velo: float) -> PackedColorArray:
	var scuri := Color(0.25, 0.25, 0.25).lerp(Color(0.228, 0.238, 0.264), netto).lerp(Color(0.238, 0.224, 0.272), dorata)
	var chiari := Color(0.75, 0.75, 0.75).lerp(Color(0.774, 0.762, 0.736), netto).lerp(Color(0.79, 0.755, 0.71), dorata)
	scuri = scuri.lerp(Color(0.33, 0.336, 0.37), buio)  # di notte si alzano le ombre (il lastricato), non i muri chiari
	chiari = chiari.lerp(Color(0.772, 0.752, 0.735), buio)
	scuri = scuri.lerp(Color(0.246, 0.25, 0.262), velo * (1.0 - buio))
	chiari = chiari.lerp(Color(0.748, 0.754, 0.762), velo * (1.0 - buio))
	return PackedColorArray([Color(0.0, 0.0, 0.008), scuri, Color(0.5, 0.5, 0.5), chiari, Color.WHITE])
